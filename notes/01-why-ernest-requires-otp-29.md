# Why Ernest requires Erlang/OTP 29

*Ernest technical note 1 · Ernest 1.0.1*

Ernest needs OTP 28 for its priority messages and OTP 29 for its Unicode tables.

This note goes through these two, then three older parts of OTP that Ernest leans on, and last what it means to require a single release. Each section says what we use, why, how it works, what it costs, and what it would have cost to do without.

## Priority messages, from OTP 28

**What.** A supervisor asks a running process to restart with a [priority message](https://www.erlang.org/doc/system/ref_man_processes.html#priority-messages). The process takes it before everything else in its mailbox.

**Why.** Suppose two counters, `visits` and `sales`, must [restart together](../guide/language.md#66-a-supervisor). `visits` faults, and `sales` has ten thousand messages waiting. An OTP supervisor would kill `sales` and start a new process. Ernest runs the function again [in the same process](../report/language.md#69-death). An address in Ernest is a typed pid, and nobody knows who holds one, so it has to go on working. So `sales` must itself take a message that asks it to restart. If that message came last, `sales` would first handle all ten thousand, and `visits` would wait.

**How.** The process makes an alias that accepts priority messages, and the supervisor sends to it.

```erlang
%% The process
Alias = erlang:alias([priority]).

%% The supervisor
erlang:send(Alias, '$ern_restart', [priority]).
```

The [compiler](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/emitter/ern_emitter.erl#L1337-L1353) adds a clause for the request to every `receive`, before the programmer's own. The restart then empties the mailbox, closes the files and sockets that the process had opened, and cancels its timers and monitors. The ten thousand messages are gone, as when OTP kills a process.

A few waits have no such clause. A process that waits for the answer to a call takes only messages with the reference of that call. For these waits the requests are also counted, in an `atomics` array. The supervisor sends the request, adds one to the counter, and then [looks whether the process waits](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L7285-L7401). If so, it wakes the process through that reference. The process goes the other way: it notes that it waits, and then reads the counter. If the counter has risen, it takes the request instead of waiting. So either the supervisor sees the wait, or the process sees the request.

**What it costs.** Priority does not interrupt. If `sales` computes, it takes the request only when it next waits, in a `receive`, a sleep or a call, and nothing bounds the time until then. A program that cannot accept it has to `kill` the process.

**Without it.** Each `receive` would have to look for a request first. To search the mailbox for it is slow. To take ten thousand waiting messages took about 0.3 ms, and with a search before each about 150 ms.

A counter would do, and it needs no OTP 28. The supervisor counts its request, and each `receive` reads the counter first. When we measured it, that added about 30 ns to each message, and doubled the cost of taking one. Every process that can be restarted would pay that for every message, for a restart that seldom comes.

## Unicode tables, from OTP 29

**What.** `Char` and `String` read OTP's own Unicode tables, in the module `unicode_util`. `Char.isAlpha('Å')` asks `unicode_util:category/1`, which answers `{letter, uppercase}`.

**Why.** The two must agree on what a letter is, and they once did not. `String` used Erlang's `string` module. `Char` asked the regular expression engine, whose tables were older. We asked both about every code point, and 4,644 letters were missing from the engine's.

OTP 29 is the first release whose tables are enough. OTP 28 has no `category/1`, though its `lookup/1` gives the same answer. But its `is_whitespace/1` answers `false` for the no-break space and for the wide space of Chinese and Japanese. Ernest's `String.trim` asks that function, and must remove both. (Erlang's `string:trim` leaves them, on OTP 29 too.) OTP 28 also has Unicode 16, where 29 has 17.

**How.** [`Char`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_char.erl#L1-L38) answers for ASCII itself and asks the tables for the rest. A question takes 1 to 30 nanoseconds, where the regular expression took 0.6 to 3 microseconds.

**What it costs.** `unicode_util` is internal to OTP and can change without notice. Our tests of `Char` would fail on that release, and we would have to follow.

**Without it.** Ernest would carry tables of its own. That would let it run on OTP 28. But they would have to be kept in step with OTP's at each release, and two tables that disagreed were the fault we had mended.

## Aliases, from OTP 24

**What.** Each call to a server has a return address of its own, an [alias](https://www.erlang.org/doc/apps/erts/erlang.html#alias/1), which stops working when the call ends.

**Why.** A client waits one second for an answer, and the server answers after two. That answer must not lie in the client's mailbox for good.

**How.** One reference is both a monitor of the server and the alias, as in `gen_server:call`.

```erlang
Reply = erlang:monitor(process, Callee, [{alias, demonitor}]).
```

When [the call](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L1024-L1043) ends, the monitor is removed and the alias with it. A late answer is dropped.

**What it costs.** The client does not learn that a late answer came.

**Without it.** Each call would need a helper process to take the answer and to die with it. Or the late answers would stay in the mailbox, and every later `receive` that looks for something else would search past them.

## Persistent terms, from OTP 21.2

**What.** The value of each top-level `let` is kept in a [persistent term](https://www.erlang.org/doc/apps/erts/persistent_term.html). Often it is the address of a service, but it can be any value. The runtime also keeps there what seldom changes, such as the names of a node's peers.

**Why.** Every process of a program may read such a value, and often. A read of a persistent term copies nothing.

**How.** A top-level `let` is computed once, before `main` runs, and then stored. What changes often never goes there. A node [counts the connections it refuses](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_carrier.erl#L525-L599) in an `atomics` array. The persistent term holds only the reference to the array, and only the numbers in it change.

**What it costs.** When a persistent term is replaced, the VM looks through every process for the old value. Our shell kept its session in one, and replaced it at every input. With a session of 5,600 words and 100,000 processes alive, each replacement cost 99 ms of processor time. The session is now a row in an ETS table, which takes 0.07 ms to write.

**Without it.** The values would lie in an ETS table, and each use of a top-level `let` would copy its value. For a list of a million elements one copy took 13 ms.

## Trace sessions, from OTP 27

**What.** [`Test.reaches`](../report/library.md#appendix-e24-testern-namespace-test) lets a test wait until a process has come to a certain point, for instance until it waits for a message. It follows the process with a [trace session](https://www.erlang.org/doc/apps/kernel/trace.html).

**Why.** A test must often wait for another process before it goes on, and only that process's own steps tell when.

**How.** [One process](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L3727-L3842) receives the trace events of all the tests that wait, and tells each test when its processes have changed. They share one session.

**What it costs.** Once a test has waited, the session and its process stay for the life of the node. To end the session would send a signal to every process on the node. A process that waits can then look as if it runs, and that is just what the next test asks about.

**Without it.** A test would sleep and hope. After 50 milliseconds it knows that 50 milliseconds have passed, and not what the other process has done. Tracing was there before OTP 27, but all tracing on a node shared one set of settings. Ours would have disturbed a trace of the programmer's own.

## One major release

**What.** Ernest 1.0.1 runs on OTP 29 and no other release.

**Why.** A program should give the same answer about a character on every machine. On two releases it could give two. And each release more would be one more to test in full.

**How.** Two nodes must run the same major release too. Ernest sends code between nodes and names each definition by a hash. The hash is taken of what `term_to_binary` gives with the option `deterministic`, which promises equal bytes only within one major release. So the major release is part of [the cookie](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_carrier.erl#L182-L202) that two nodes must share. Nodes on 29.1 and 29.2 connect. Nodes on 29 and 30 will not.

**What it costs.** Most Linux systems have an older OTP, and [the README](../README.md#installing) says where to find 29 for each. And when Ernest moves to OTP 30, a node that has moved will not reach one that has not.

**Without it.** Someone who has OTP 28 could use Ernest without installing another release. But Ernest would need Unicode tables of its own, and a node on 28 could still not talk to one on 29.
