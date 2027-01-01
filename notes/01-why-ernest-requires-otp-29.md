# Why Ernest requires Erlang/OTP 29

*Ernest technical note 1 · Ernest 1.0.1*

We [chose OTP 29](../docs/log/2026-09-20.md#otp-29-and-why-the-terminal-stays-ours-2026-09-20) before we needed it. Ernest was new, so there was no one running it on an older release.

Now we do need it. A supervisor asks a child to restart [by a priority message](../docs/log/2026-09-27.md#a-sibling-restarts-at-its-next-wait-2026-09-27), which OTP 28 introduced. And `Char` calls a function that only OTP 29 has.

This note goes through what Ernest uses of the newer OTP releases, why, and what the alternative was. The most important comes first.

## A restart at the head of the queue

Suppose two counters, `visits` and `sales`, belong to a [`OneForAll` group](../guide/language.md#66-a-supervisor). The first faults. Its supervisor asks the second to restart. There are ten thousand ordinary messages in the second counter's mailbox.

Which message should it take next?

In Ernest [a restart](../report/language.md#69-death) runs the child's original function again **in the same process**. Killing the child and spawning a replacement would invalidate every address already handed out. The child has to take part in its own restart.

[OTP 28 priority messages](https://www.erlang.org/doc/system/ref_man_processes.html#priority-messages) let us give the restart request precedence over the ten thousand messages. The child and the supervisor each do their part. The supervisor is the standard library's [`Supervisor`](../report/library.md#appendix-e22-supervisorern-namespace-supervisor), written in Ernest, and it asks through [one private function of the runtime](https://github.com/ernest-language/ernest/blob/v1.0.1/src/stdlib/supervisor.ern#L320-L324).

```erlang
%% The child creates a private address for restart requests.
Alias = erlang:alias([priority]).

%% The supervisor sends through that address.
erlang:send(Alias, '$ern_restart', [priority]).
```

A sender that knows only the pid cannot jump the queue. The send option marks this particular message for priority delivery. Once accepted, it goes behind any earlier priority messages and ahead of ordinary messages. The [Ernest compiler](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/emitter/ern_emitter.erl#L1337-L1353) emits a clause for it before the programmer's clauses in every `receive`.

Priority changes queue order. It cannot interrupt running code or make an unmatched message match. If `sales` is computing, it runs on until it reaches a wait that handles restarts. Until `sales` restarts or ends, `visits` cannot begin its next run. Nothing bounds that time.

### What if the child is waiting for a reply?

A call waits in the runtime, not in a `receive` the compiler wrote. Its wait takes only messages that carry a fresh reference. It passes over the restart request, even at the head of the queue. `Clock.sleep` and two waits of the `Test` library do the same.

So the supervisor must also wake a child in such a wait. What if it looks just as the child enters one?

The [restart protocol](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L7285-L7401) closes the gap with a single atomic counter in each child.

1. The supervisor sends the priority message, increments the counter and looks for a current wait. If it finds one, it also sends a numbered wake-up through the reference that wait accepts.
2. The child publishes its wait reference **before** reading the counter. If more requests have been counted than it has taken, it knows a priority message is waiting.

Either the supervisor sees the wait or the child sees the count. If both happen, the number lets the child discard a stale wake-up. A single restart request must never turn into two restarts.

Two earlier additions to OTP make this practical. [`atomics`](https://www.erlang.org/doc/apps/erts/atomics.html) arrived in **21.2**. In [**26.2**](https://www.erlang.org/doc/apps/erts/notes.html#erts-14-2), `process_info(Pid, {dictionary, Key})` made it possible to read just the entries that describe the child's restart and wait.

### An open file has a simpler problem

A process serving an open file watches its owner. If the owner dies, there is no point in draining a queue of reads first. [`ern_fs`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_fs.erl#L244-L291) uses the other form of priority reception we need, a priority monitor, also from OTP 28.

```erlang
MonitorRef = erlang:monitor(process, Owner, [priority]).
```

The owner's `DOWN` takes precedence over queued requests. A read already in progress can finish first.

A restart and an open file are all we use priority for. Everything else in the runtime makes do with ordinary messages. That includes the process that monitors every process of a program.

## Is Å a letter?

```ernest
Char.isAlpha($Å)
```

Ernest [answers `true`](../report/library.md#appendix-e6-charern-namespace-char). Where does it look that up?

We used to ask the regular expression engine whether a character was a letter. For operations on strings, we used Erlang's `string` module. The two read different Unicode tables, and the engine's were older.

They agreed about Å. When we [checked every Unicode code point](../docs/log/2026-09-30.md#char-reads-the-hosts-tables-2026-09-30), we found 4,644 letters that Erlang's tables knew about and the regular expression engine's tables did not. The letters had been added in Unicode 17.

[`ern_char`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_char.erl#L1-L38) now handles the easy ASCII cases directly. For Å it calls `unicode_util:category/1` and gets `{letter, uppercase}`. `Char` and `String` now use the same tables. On the machine we used, testing one character took 0.6 to 3 microseconds with a compiled regular expression and 1 to 30 nanoseconds with the tables.

The function appears in the exports of [OTP 29](https://github.com/erlang/otp/blob/OTP-29.0/lib/stdlib/uc_spec/gen_unicode_mod.escript#L283-L286). It is absent from [OTP 28](https://github.com/erlang/otp/blob/OTP-28.4/lib/stdlib/uc_spec/gen_unicode_mod.escript#L278-L281), where the call fails with `undef`. It is the only function Ernest calls that OTP 28 lacks. The [literal printer](https://github.com/ernest-language/ernest/blob/v1.0.1/src/shared/ern_literal.erl#L141-L156) uses it too, to recognize invisible format characters that need escaping.

You can check the difference in an Erlang shell.

```erlang
lists:member({category, 1}, unicode_util:module_info(exports)).
```

There is a price. `unicode_util` is an internal module. OTP can change it without notice. If it does, a test should fail: ours ask about a character new in Unicode 17.

## Where does a late reply go?

A client [calls a server with a deadline](../report/language.md#66-request-reply) of one second. The server answers a second too late. Without some care, that answer will sit in a mailbox whose owner has stopped looking for it.

[Process aliases](https://www.erlang.org/doc/apps/erts/erlang.html#alias/1), introduced in **OTP 24**, give a process a return address it can retire. [`Address.call`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L1024-L1043) uses one reference for two jobs.

```erlang
Reply = erlang:monitor(process, Callee, [{alias, demonitor}]).
```

It is a monitor on the callee and an alias for the caller. When the call ends, the [cleanup code](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L1486-L1499) removes the monitor. This deactivates the alias. The caller also drains any replies that got through before then. Later replies sent to the alias are dropped. `gen_server:call` has done the same since OTP 24. The alternative was a helper process for each call, or a mailbox where answers that no one waits for pile up. [Peer requests](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_peer.erl#L238-L279) also use `alias([reply])`, which expires on its first reply.

Retiring the return address cannot undo anything the server has already done.

## What belongs in a persistent term?

OTP 21.2 introduced `persistent_term`, `atomics` and `counters`. Ernest uses the first two.

[`persistent_term`](https://www.erlang.org/doc/apps/erts/persistent_term.html) makes a value cheap to read from many processes without copying it to each reader's heap. Replacing or erasing a complex value can make every process on the node look for references to the old one. That is a poor bargain for a value that changes on every request. The shell used to keep its session there and replaced it at every input. With 100,000 processes alive, [each replacement took 99 ms of CPU](../docs/log/2026-10-03.md#the-hardening-built-2026-10-03). The session is now a row in an ETS table.

The alternative was an ETS table for everything. A table copies the value to the reader at every read, which [took 13 ms for a list of a million elements](../docs/log/2026-10-03.md#the-hardening-built-2026-10-03).

Compiled Ernest code uses persistent terms too. The value of the shell's last input, `it`, has a [generated getter](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/emitter/ern_emitter.erl#L264-L276), and [initializers](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/emitter/ern_emitter.erl#L880-L910) store top-level values.

The [inventory](../docs/design/runtime.md#what-the-runtime-keeps-and-where) makes more sense grouped by lifetime.

| Lifetime | What we keep there |
|---|---|
| A loaded unit of code | [Top-level values](../report/language.md#85-initialization) that need storage, the address of every service among them. A constant the compiler can put directly in the code needs no lookup. The shell is the awkward case, since a unit can come and go on almost every input. |
| Until a node reloads its configuration | Peer names, node identities and the peers to ask for each [service](../guide/language.md#82-services-across-nodes). |
| A job or a launch | Standard streams, the destination of diagnostics, the load path and the process identifiers of runtime services. |
| A compiler or runtime instance | The compiler build identity, the standard library's interfaces, the type checker's initial environment and the toolchain's own modules. |

### Three counters for a whole node

Suppose a node [refuses a thousand incoming connections](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_carrier.erl#L482-L503) with unlisted keys in under a minute. We want [the first report immediately](../report/runtime.md#125-the-carrier). We also want to know whether it happened once or a thousand times.

[`ern_carrier`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_carrier.erl#L525-L599) stores a reference to an `atomics` array in `persistent_term` [once at startup](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_carrier.erl#L238-L245). There are three cells, one each for an overloaded handshake queue, an unlisted key and a certificate naming the wrong host.

Each cell starts at −1. The caller that gets zero from `atomics:add_get/3` logs the event and starts a 60-second timer. Other callers increment the same cell. At the end of the minute `atomics:exchange/3` restores −1 and returns the number of repeats. In our example the second line reports 999 more refusals.

A thousand keys cost us the same three cells as one. The reference stays put while the counts change.

Our [parallel test runner](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/test/ern_eunit.erl#L45-L75) uses the same increment for a different purpose. Each worker claims the next test by its index when it finishes the previous one. There is no dispatcher.

Why not the [`counters` module](https://www.erlang.org/doc/apps/erts/counters.html), also from OTP 21.2? We need the value returned by the increment and the old value returned by the reset, each in one indivisible operation. `counters:add/3` returns `ok`. A separate read would introduce a race.

## A test that must know when a process is waiting

Sleeping for 50 milliseconds in a test tells us that 50 milliseconds have passed. It tells us very little about what another process has done.

[`Test.reaches`](../report/library.md#appendix-e24-testern-namespace-test) lets a test wait for a predicate on the statuses of a group of processes. The runtime uses the [trace sessions introduced in OTP 27](https://www.erlang.org/doc/apps/kernel/trace.html) to follow execution, message reception and process events. A [router](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L3727-L3842) shares one session among the active watches. The events go to the router, not to the program, and a test can run a trace of its own beside ours. Before OTP 27 a node had a single trace session, and the two would have interfered with each other.

The session stays when the last watch ends. Why? Destroying it sends a cleanup signal to every process on the node. A status check just then can report a waiting process as running. The test would be observing the effect of its own instrument.

## Which versions can talk to one another?

A node that runs [a release of Ernest](../report/language.md#87-nodes) includes the OTP major version in its [compatibility check](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_carrier.erl#L182-L202), beside Ernest's own major and minor version. Erlang distribution's own compatibility rules are wider.

Why are ours narrower? Ernest sends program code to other nodes, and names each definition by a hash of its form. Two nodes must agree on that name, and on what will be there when the code runs. OTP gives equal terms equal bytes only within one major release.

Two otherwise compatible nodes on different minor releases of OTP 29 can connect. Even if we ported Ernest to 28, [the present rule](../guide/faq.md#what-does-a-version-number-promise-and-why-do-nodes-need-the-same-minor-release) would keep those nodes from connecting to nodes on 29. It will keep nodes on 29 from nodes on 30 as well.

## Which release of 29?

Any of them, but they do not all compile alike. One of our tests [ran into a compiler defect](../docs/otp_bugs.md#27-the-destructive-update-pass-appends-in-place-to-a-literal-binary) that could crash the VM. [OTP 29.2 disabled the offending optimization](https://www.erlang.org/doc/apps/compiler/notes.html#compiler-10-0-9). Ernest 1.0.1 [disables it explicitly](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/emitter/ern_compile.erl#L230-L246), since it must also run on the releases before 29.2.

## Other parts of OTP we use

Each table is in order of importance. Each version dates the particular facility or change of behavior. Some of the modules are much older. Each release number links to OTP. The examples link to the code that uses it.

### Processes, code and distribution

| What Ernest uses it for | Since OTP |
|---|---|
| The [compiler](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/checker/ern_canonical.erl#L122-L131) encodes a definition's canonical form with `term_to_binary` and `deterministic` before hashing it. Equal terms must give the same bytes across runs on the same OTP major release. | [24.1](https://www.erlang.org/doc/apps/erts/erlang.html#term_to_binary/2) |
| [`Code.load`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_code_load.erl#L332-L357) uses `code:atomic_load/1` to install a batch of BEAM modules together or none of them. | [19](https://www.erlang.org/doc/apps/kernel/code.html#atomic_load/1) |
| Our [incoming connection handler](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_tls_dist.erl#L210-L248) gets OTP's distribution TLS options through `inet_tls_dist:get_ssl_server_options/1`, performs the handshake and hands the connection to `net_kernel`. This is an internal interface. | [28](https://github.com/erlang/otp/blob/OTP-28.0/lib/ssl/src/inet_tls_dist.erl#L31-L37) |
| [`net_kernel:start/2`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_carrier.erl#L234-L250) lets a node start Erlang distribution with long names and omit the listener on a node that only dials out. | [25.1](https://www.erlang.org/doc/apps/kernel/net_kernel.html#start/2) |
| The [code exchange](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_exchange.erl#L111-L124) and selected [runtime processes](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L1910-L1925) use `async_dist` so a congested peer cannot suspend them. Those sends lose the VM's usual flow control. | [25.3](https://www.erlang.org/doc/apps/erts/erlang.html#process_flag_async_dist) |
| [Tagged asynchronous suspension](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L1940-L1986) lets the runtime keep working while it waits for processes to stop running. | [21](https://www.erlang.org/doc/apps/erts/erlang.html#suspend_process/2) |
| The [clock](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_clock.erl#L37-L57) uses monotonic time for durations and monitors changes to the system time offset so it can reschedule wall-clock alarms. | [18](https://www.erlang.org/doc/apps/erts/time_correction.html) |
| A [TLS connection](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_tcp.erl#L1247-L1280) can pause at the client's first handshake message and resume with the certificate and key for that connection, even if the listener has since closed. The [client](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_tcp.erl#L890-L897) uses OTP's HTTPS wildcard rules for certificate names. | [21](https://www.erlang.org/doc/apps/ssl/ssl.html#handshake_continue/3) |
| [Tagged monitors](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_tcp.erl#L217-L231) let the TCP listener distinguish the death of a caller from the death of the worker accepting its connection. | [24](https://www.erlang.org/doc/apps/erts/erlang.html#monitor/3) |
| [`Peer.computeAnywhere`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/stdlib/peer.ern#L253-L264) favors the less busy of two randomly drawn eligible peers. The [default load estimate](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_gateway.erl#L552-L567) takes `statistics(total_active_tasks)`, subtracts the measuring process and divides by the number of online schedulers. | [18.3](https://www.erlang.org/news/101) |
| When a configuration reload removes peers, [the carrier](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_carrier.erl#L386-L399) asks `net_kernel` to disconnect them asynchronously. It uses the internal `net_kernel:async_disconnect/1` so a stalled connection cannot hold up the signal handler. | [25.1](https://github.com/erlang/otp/blob/OTP-25.1/lib/kernel/src/net_kernel.erl#L344-L348) |
| The [clock](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_clock.erl#L37-L42) keeps queued messages off its heap so garbage collection need not copy a burst of alarms. | [19](https://www.erlang.org/doc/apps/erts/erlang.html#process_flag_message_queue_data) |
| [Logger](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/cli/ern_out.erl#L46-L75) sends host warnings to standard error. The explicit [`logger_handler` behavior](https://github.com/erlang/otp/blob/OTP-27.0/lib/kernel/src/logger_handler.erl#L28-L36) dates from 27. | [21](https://www.erlang.org/doc/apps/kernel/logger.html) |
| [`os:set_signal/2`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_tty_signal.erl#L13-L23) lets a terminal resize wake the terminal process. The function is from 20, and `SIGWINCH` came to it in 28. | [28](https://www.erlang.org/doc/apps/kernel/os.html#set_signal/2) |
| [The terminal](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_tty.erl#L651-L662) can ask `io:getopts/1` about standard input and output separately. A program reading from a pipe may still be writing to a terminal. | [27](https://github.com/erlang/otp/blob/OTP-27.0/lib/stdlib/src/io.erl#L440-L454) |
| [`ets:lookup_element/4`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L3404-L3423) supplies a default when a process record has already gone away. | [26](https://www.erlang.org/doc/apps/stdlib/ets.html#lookup_element/4) |
| [`ets:select_replace/2`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/cli/ern_cli.erl#L2708-L2716) helps suppress duplicate warnings about the same module. | [20](https://www.erlang.org/doc/apps/stdlib/ets.html#select_replace/2) |

### Compiler, shell and libraries

| What Ernest uses it for | Since OTP |
|---|---|
| OTP 27 supplied `json`. [`ern_conf`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/builder/ern_conf.erl#L53-L69) retains object members in order so it can diagnose duplicate keys. OTP 27.1 added formatting and 27.2 added the key-value list formatters. [`Json`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/libs/json/ern_json.erl#L79-L109) uses them to print keys in sorted order. | [27, 27.1 and 27.2](https://www.erlang.org/doc/apps/stdlib/json.html) |
| OTP switched `re` to PCRE2. That determines the pattern language of [`Regex`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/libs/regex/regex.ern#L129-L151). The library translates a byte offset in a rejected pattern to a grapheme position. | [28](https://www.erlang.org/doc/apps/stdlib/re.html) |
| OTP 24 introduced map-backed sets, 27 added `sets:map/2` and 28 made maps the default. [`Set`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/stdlib/set.ern#L40-L49) uses the default constructors and [walks the resulting map](https://github.com/ernest-language/ernest/blob/v1.0.1/src/stdlib/set.ern#L198-L223) directly. Here a change of default matters as much as a new function. | [24, 27 and 28](https://www.erlang.org/doc/apps/stdlib/sets.html) |
| [`float_to_list(F, [short])`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/shared/ern_literal.erl#L25-L36) gives the printer the shortest digits that round-trip to the same float. [`filelib:ensure_path/1`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_fs.erl#L108) creates missing directories along a path. | [25](https://www.erlang.org/doc/apps/erts/notes.html#erts-13-0) |
| [The emitter](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/emitter/ern_docs.erl#L1-L31) writes an EEP 48 `Docs` chunk into each compiled module. `ern doc` and the shell's `:doc` read the same documentation. | [23](https://www.erlang.org/blog/otp-23-highlights/) |
| [Map iterators](https://github.com/ernest-language/ernest/blob/v1.0.1/src/stdlib/set.ern#L198-L223) let a search stop at the first match without building a list. [`uri_string`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/libs/uri/ern_uri.erl) parses URIs. [`calendar:system_time_to_rfc3339/2`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/shared/ern_job_line.erl#L43-L49) timestamps diagnostics. | [21](https://www.erlang.org/doc/apps/stdlib/maps.html#iterator/1) |
| The [type checker](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/checker/ern_typecheck.erl#L13731-L13745) ranks possible corrections to a misspelled name by Jaro similarity. [Triple-quoted strings](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/checker/ern_prelude.erl#L29-L54) keep the documentation for built-in types readable. [`file:read_file/2`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_code.erl#L155-L162) reads compiled units in raw mode. | [27](https://www.erlang.org/doc/apps/stdlib/string.html#jaro_similarity/2) |
| The [shell](https://github.com/ernest-language/ernest/blob/v1.0.1/src/shell/ern_shell.erl#L3500-L3516) uses `maybe` and `?=` to abandon a sequence of checks as soon as one fails. | [25](https://www.erlang.org/doc/system/features.html), on by default in 27 |
| The [shell](https://github.com/ernest-language/ernest/blob/v1.0.1/src/shell/ern_shell.erl#L5489-L5501) uses map generators with ordered iterators to visit definitions in a predictable order. [`binary:encode_hex/2`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_carrier.erl#L173) writes lowercase identifiers. | [26](https://www.erlang.org/doc/apps/stdlib/maps.html#iterator/2) |

We also use small functions that came in 23, 24 and 25, such as `file:del_dir_r/1`, `maps:from_keys/2` and `lists:enumerate/1`.

OTP 28 gave us the restart mechanism. To run [Ernest 1.0.1](../README.md#installing), use OTP 29.
