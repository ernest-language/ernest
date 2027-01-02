# Why Ernest requires Erlang/OTP 29

*Ernest technical note 1 · Ernest 1.0.2*

Ernest needs OTP 28 for its priority messages and OTP 29 for its Unicode tables.

This note goes through these two, and then some features of OTP 21 to 27 that Ernest leans on. Each section says what we use, why, how it works and what it costs.

## Priority messages, from OTP 28

**What.** An Ernest [supervisor](../guide/language.md#66-a-supervisor) asks a process to restart by sending it a [priority message](https://www.erlang.org/doc/system/ref_man_processes.html#priority-messages). We call that message the *request*. The process takes the request before all the ordinary messages in its mailbox.

**Why.** Suppose two supervised processes, `visits` and `sales`, must restart together. `visits` crashes, and begins again once `sales` has restarted. `sales` has ten thousand messages waiting. An OTP supervisor would stop `sales` and start a new process. An Ernest supervisor sends `sales` a request to restart [in the same process](../report/language.md#69-death). An address in Ernest is a *typed pid*. Nobody knows who holds a copy of it, so it must still work after the restart.

So `sales` has to take the request itself, from its mailbox. If the request came last there, `sales` would first handle all ten thousand messages, and `visits` would have to wait.

There are two other ways to get the request taken first.

- **Do a selective receive for the request before each ordinary `receive`.** When there is no request, which is nearly always, it searches the whole mailbox in vain. Taking ten thousand waiting messages took about 0.3 ms, and about 150 ms with a selective receive before each.
- **Count the requests, and read the counter before each `receive`.** The counter would be an [`atomics`](https://www.erlang.org/doc/apps/erts/atomics.html) array, which processes can read and change without sending a message. This needs only OTP 21.2. In our measurement a process received an ordinary message in about 30 ns, and in about 65 ns when it read the counter first. Every process that can be restarted would pay that for every ordinary message, though a request seldom comes.

**How.** Ernest's runtime gives each process that can be restarted an [alias](https://www.erlang.org/doc/apps/erts/erlang.html#alias/1), an extra address, that accepts priority messages. The supervisor sends the request to it.

```erlang
%% In the process, as it starts
Alias = erlang:alias([priority]).

%% In the supervisor, when it asks
erlang:send(Alias, '$ern_restart', [priority]).
```

The [compiler](https://github.com/ernest-language/ernest/blob/v1.0.2/src/toolchain/emitter/ern_emitter.erl#L1337-L1353) adds a clause for the request to every `receive`, before the programmer's own. The restart then empties the mailbox, closes the files and sockets that the process had opened, and cancels its timers and monitors. The ten thousand messages are gone, as when OTP stops a process.

The clause covers every `receive` in the program. But a process can also wait inside Ernest's runtime, for instance for the answer to a call. There it takes only messages with the [reference of that call](#aliases-from-otp-24), so the VM can skip everything that came before the call. With a clause for the request it would have to search the whole mailbox at every call.

So here the runtime does count the requests, in an `atomics` array. It reads the counter once for each wait, and not for each message.

The supervisor sends the request, adds one to the counter, and then [looks whether the process is waiting there](https://github.com/ernest-language/ernest/blob/v1.0.2/src/runtime/ern_rt.erl#L7378-L7401). If it is, the supervisor wakes it through that reference. The process goes the other way round: it first notes that it is waiting, and then reads the counter. If the counter is ahead of the requests it has taken, one is waiting, and the process takes it at once. So either the supervisor sees that the process is waiting, or the process sees the request. If the call ends just then, the process takes the request at its next wait.

**What it costs.** Priority does not interrupt. If `sales` is busy computing, it takes the request only when it next waits, in a `receive`, a sleep or a call. Nothing limits how long that takes. A program that cannot accept that has to [`kill`](../guide/language.md#53-kill) the process. Each call also reads the counter once, which takes about 35 ns.

## Unicode tables, from OTP 29

**What.** [`Char`](../report/library.md#appendix-e6-charern-namespace-char) and [`String`](../report/library.md#appendix-e5-stringern-namespace-string) read OTP's own Unicode tables, in the module `unicode_util`. `Char.isAlpha('Å')` asks `unicode_util:category/1`, which answers `{letter, uppercase}`.

**Why.** The two must agree on what a letter is, and they once did not. `String` used Erlang's `string` module. `Char` asked the regular expression engine, whose tables were older. We asked both about every code point, and 4,644 letters were missing from the engine's.

OTP 29 is the first release with tables that are enough for us. In OTP 28 `unicode_util:is_whitespace/1` answers `false` for the no-break space, and for the wide space used in Chinese and Japanese. Ernest's `String.trim` relies on that function, and must remove both. (Erlang's own `string:trim` leaves them, on OTP 29 too.) OTP 28 also has Unicode 16, where 29 has 17. `category/1` is new in 29 as well, but that alone would not have decided it, since OTP 28 has another function that gives the same answer.

With tables of our own Ernest could run on OTP 28. But they would have to be kept in step with OTP's at each release, and two tables that disagreed were the very problem we had just solved.

**How.** [`Char`](https://github.com/ernest-language/ernest/blob/v1.0.2/src/runtime/ern_char.erl#L1-L38) answers for ASCII itself and asks the tables for the rest. A question takes 1 to 30 nanoseconds, where a compiled regular expression takes about 250.

**What it costs.** `unicode_util` is internal to OTP and can change without notice. If it does, our tests of `Char` fail, and we have to follow.

## Aliases, from OTP 24

**What.** Each [call to a server](../guide/language.md#45-addresscall) has a return address of its own, an [alias](https://www.erlang.org/doc/apps/erts/erlang.html#alias/1), which stops working when the call ends.

**Why.** Suppose a client waits one second for an answer, and the server answers after two. That answer must not lie in the client's mailbox for good, where every later `receive` that looks for something else would have to search past it. Without an alias, each call would need a helper process, which takes the answer and dies with it.

**How.** One reference is both a monitor of the server and the alias, as in `gen_server:call`.

```erlang
Reply = erlang:monitor(process, Callee, [{alias, demonitor}]).
```

When [the call](https://github.com/ernest-language/ernest/blob/v1.0.2/src/runtime/ern_rt.erl#L1024-L1043) ends, the monitor is removed and the alias with it. A late answer is dropped.

**What it costs.** The client does not learn that a late answer came.

## Persistent terms, from OTP 21.2

**What.** A [top-level `let`](../report/language.md#85-initialization) names a value that every process can use, often the address of a service. We keep the value in a [persistent term](https://www.erlang.org/doc/apps/erts/persistent_term.html). The runtime also keeps there what seldom changes, such as which other nodes it may connect to.

**Why.** Many processes read such a value, and often. A read of a persistent term copies nothing. From an ETS table, each use of a top-level `let` would copy its value. For a list of a million elements, one copy took 13 ms.

**How.** A top-level `let` is computed once, before `main` runs, and then stored. What changes often never goes there. A node [counts the connections it refuses](https://github.com/ernest-language/ernest/blob/v1.0.2/src/nodes/ern_carrier.erl#L525-L599) in an `atomics` array. The persistent term holds only the reference to the array, and only the numbers in it change.

**What it costs.** When a persistent term is replaced, the VM looks through every process for the old value. Ernest's shell used to keep its whole session in one, and replaced it each time something was typed in. With a session of 5,600 words and 100,000 processes alive, each replacement cost 99 ms of processor time. The session is now a row in an ETS table, which takes 0.07 ms to write.

## Trace sessions, from OTP 27

**What.** [`Test.reaches`](../report/library.md#appendix-e24-testern-namespace-test) lets a test wait until a process has come to a certain point, for instance until it waits for a message. It follows the process with a [trace session](https://www.erlang.org/doc/apps/kernel/trace.html).

**Why.** A test must often wait for another process before it goes on, and only that process's own steps tell when. A test that sleeps for 50 milliseconds knows that 50 milliseconds have passed, and not what the other process has done.

Tracing was there before OTP 27, but all tracing on a node shared one set of settings. Ours would have disturbed a trace of the programmer's own.

**How.** [One process of the runtime](https://github.com/ernest-language/ernest/blob/v1.0.2/src/runtime/ern_rt.erl#L3727-L3842) has a single trace session for all tests. It receives the trace events, and tells a test when a process that the test follows has done something.

**What it costs.** Once a test has waited, the session and its process stay for the life of the node. Ending the session would send a signal to every process on the node. A process that waits could then look as if it runs, and that is just what the next test asks about.

## One major release

**What.** Ernest 1.0.2 runs on OTP 29 and on no other major release.

**Why.** On two releases, one program could give two answers about the same character, since their Unicode tables differ. Each further release would also have to be tested in full. And little would be gained, since Ernest lets only nodes on the same major release connect. The reason is below.

**How.** Ernest sends code between nodes, and names each definition by a hash. The hash is made from what `term_to_binary` gives with the option [`deterministic`](https://www.erlang.org/doc/apps/erts/erlang.html#term_to_binary/2), which promises equal bytes only within one major release. This is one reason why the major release is part of [the cookie](https://github.com/ernest-language/ernest/blob/v1.0.2/src/nodes/ern_carrier.erl#L182-L202) that two nodes must share. Nodes on 29.1 and 29.2 connect. Nodes on 29 and 30 will not.

**What it costs.** Someone who has OTP 28 has to install another release. Most Linux systems have an older OTP, and there OTP 29 has to be built from source, as [the README](../README.md#getting-erlangotp-29) says. And when Ernest moves to OTP 30, a node that has moved will not reach one that has not.
