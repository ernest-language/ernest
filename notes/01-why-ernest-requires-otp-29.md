# Why Ernest requires Erlang/OTP 29

*Ernest technical note 1 · Ernest 1.0.1*

Ernest needs OTP 28 for its priority messages and OTP 29 for its Unicode tables.

This note goes through these two, then three older parts of OTP that Ernest leans on, and last what it means to require a single release. Each section says what we use, why, how it works, what it costs, and what it would have cost to do without.

## Priority messages, from OTP 28

**What.** A supervisor asks a running process to restart with a [priority message](https://www.erlang.org/doc/system/ref_man_processes.html#priority-messages). The process takes it before everything else in its mailbox.

**Why.** Suppose two counters, `visits` and `sales`, must [restart together](../guide/language.md#66-a-supervisor). `visits` faults, and `sales` has ten thousand messages waiting. An OTP supervisor would kill `sales` and start a new process. Ernest runs the function again [in the same process](../report/language.md#69-death), so that every address of it goes on working. An address is Ernest's typed pid. So `sales` must take a message that asks it to restart. If that message came last, `sales` would first handle all ten thousand, and `visits` would wait.

**How.** The process makes an alias that accepts priority messages, and the supervisor sends to it.

```erlang
%% The process
Alias = erlang:alias([priority]).

%% The supervisor
erlang:send(Alias, '$ern_restart', [priority]).
```

The [compiler](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/emitter/ern_emitter.erl#L1337-L1353) adds a clause for the request to every `receive`, before the programmer's own. The restart then empties the mailbox.

One wait has no such clause. A process that waits for the answer to a call takes only messages with the reference of that call. So the supervisor also [looks whether the process waits](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L7285-L7401), and if so wakes it through that reference. It may look just as the wait begins. Therefore the supervisor counts each request in an `atomics` counter before it looks, and the process notes its wait before it reads the counter. One of them always sees the other.

**What it costs.** Priority does not interrupt. If `sales` computes, it takes the request only when it next waits, and nothing bounds that time. A program that cannot accept it has to `kill` the process.

**Without it.** Each `receive` would have to search the whole mailbox for a request before it took a message. We measured that with ten thousand messages waiting. To take them all took about 0.3 ms, and with a search before each one about 150 ms. The other way is the supervisor's in OTP, to kill the process, and then every address of it is dead.

## Unicode tables, from OTP 29

**What.** `Char` and `String` read OTP's own Unicode tables, in the module `unicode_util`. `Char.isAlpha('Å')` asks `unicode_util:category/1`, which answers `{letter, uppercase}`.

**Why.** The two must agree on what a letter is, and they once did not. `String` used Erlang's `string` module. `Char` asked the regular expression engine, whose tables were older. We asked both about every code point, and 4,644 letters were missing from the engine's.

OTP 29 is the first release whose tables are enough. In OTP 28 `unicode_util:is_whitespace/1` answers `false` for the no-break space, so `String.trim` would leave it where it stands. OTP 28 also has Unicode 16, where 29 has 17.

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

**What it costs.** The client does not learn that a late answer came. The server has done the work all the same.

**Without it.** Each call would need a helper process to take the answer and to die with it. Or the late answers would stay in the mailbox, and every later `receive` that looks for something else would search past them.

## Persistent terms, from OTP 21.2

**What.** What many processes read and what seldom changes is kept in [persistent terms](https://www.erlang.org/doc/apps/erts/persistent_term.html): the addresses of a program's services, the standard streams, the names of a node's peers.

**Why.** Every process of a program may read them, and often. A read of a persistent term copies nothing.

**How.** We store such a value once, as a rule when the program starts. What changes often never goes there. A node [counts the connections it refuses](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_carrier.erl#L525-L599) in an `atomics` array. The persistent term holds only the reference to the array, and only the numbers in it change.

**What it costs.** When a persistent term is replaced, the VM looks through every process for the old value. Our shell kept its session in one, and replaced it at every input. With a session of 5,600 words and 100,000 processes alive, that took 99 ms. The session is now a row in an ETS table, which takes 0.07 ms to write.

**Without it.** All of it would lie in ETS tables, and each read would copy the value. For a list of a million elements that took 13 ms, every time.

## Trace sessions, from OTP 27

**What.** [`Test.reaches`](../report/library.md#appendix-e24-testern-namespace-test) lets a test wait until a process has come to a certain point, for instance until it waits for a message. It follows the process with a [trace session](https://www.erlang.org/doc/apps/kernel/trace.html).

**Why.** A test must often wait for another process before it goes on, and only that process's own steps tell when.

**How.** [One process](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L3727-L3842) receives the trace events of all the tests that wait, and tells each test when its processes have changed. They share one session.

**What it costs.** The session stays when the last test has stopped waiting. To destroy it sends a signal to every process on the node, and a process that waits can then look as if it runs, which is just what the next test asks about.

**Without it.** A test would sleep and hope. After 50 milliseconds it knows that 50 milliseconds have passed, and not what the other process has done. Tracing was there before OTP 27, but all tracing on a node shared one set of settings. Ours would have disturbed a trace of the programmer's own.

## One major release

**What.** Ernest 1.0.1 runs on OTP 29 and no other release.

**Why.** Two Ernest nodes must run the same major release of OTP. Ernest sends code between nodes and names each definition by a hash. The hash is taken of what `term_to_binary` gives with the option `deterministic`, which promises equal bytes only within one major release.

**How.** The major release of OTP is part of [the cookie](https://github.com/ernest-language/ernest/blob/v1.0.1/src/nodes/ern_carrier.erl#L182-L202) that two Ernest nodes must share. Nodes on 29.1 and 29.2 connect. Nodes on 29 and 30 will not.

**What it costs.** Most Linux systems have an older OTP, and [the README](../README.md#installing) says where to find 29 for each. We also meet the defects of a new release. One in the compiler [could crash the VM](../docs/otp_bugs.md#27-the-destructive-update-pass-appends-in-place-to-a-literal-binary). [OTP 29.2](https://www.erlang.org/doc/apps/compiler/notes.html#compiler-10-0-9) turned the faulty optimization off, and Ernest [turns it off itself](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/emitter/ern_compile.erl#L230-L246) for those who run an earlier 29.

**Without it.** Each release more would be one more to test in full. And one program could give two answers about a character, one on each release.
