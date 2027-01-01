# Why Ernest has no `gen_server`

*Ernest technical note 2 · Ernest 1.0.1*

`gen_server` gives an Erlang programmer a loop, a call that waits for its answer, and a place under a supervisor. Ernest has each of these separately, and the compiler checks the type of every message. So it has no `gen_server`.

| Erlang/OTP | Ernest |
|---|---|
| the loop of a `gen_server` or a `gen_statem` | a function that receives a message and calls itself |
| `gen_server:call` | `Address.call` |
| a registered name | a top-level `let` |
| a supervisor with one child | `restarting` |
| a supervisor with several children | the `Supervisor` module |
| `code_change` | a message that carries the new loop |

You can still [call a `gen_server`](#calling-a-gen_server-from-ernest) that you already have.

Ernest's own runtime is written in Erlang, and it has no `gen_server` either. It has [a different reason](#why-the-runtime-has-none-either): it must know what every process is waiting for.

## A server in Ernest

This [counter](../guide/language.md#65-a-service) adds what it is sent and answers the total. It faults on a negative amount, so that we can watch it restart.

```ernest
export type CounterMsg = Add(amount : Int, reply : Reply(Int))

export let counter : Address(CounterMsg) = start()

export fn start() : Address(CounterMsg) =
    spawn(restarting(RestartLimit(restarts = 3, within = 5000), fn() = count(0)))

fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Add(=amount, =reply) ->
            if amount < 0 then
                fault("a negative amount")
            else {
                answer(reply, total + amount);
                count(total + amount)
            }
    }

export fn main() : Unit = {
    let add = fn(amount) = Address.call(counter, fn(reply) = Add(=amount, =reply), 1000);
    Io.println(Io.show(add(2)));
    Io.println(Io.show(add(-1)));
    Io.println(Io.show(add(3)))
}
```

On standard output it prints

```text
Some(2)
None
Some(3)
```

On standard error comes a report of the fault, with the line that spawned the counter.

The second call gets no answer, since the counter faulted. It [ends as soon as the counter restarts](../report/language.md#66-request-reply) and does not wait the full second. The third answer is 3, since the counter began again at zero.

The state is the argument to `count`. A tail call changes it. A state machine has a function for each state, each with its own `receive`.

The protocol is the type `CounterMsg`. `receiving CounterMsg` says that the mailbox takes those messages and no others. The request carries a `Reply(Int)`, so the type of the answer is checked too. `=amount` is short for `amount = amount`.

The name is the top-level `let`, which is [evaluated before `main`](../report/language.md#85-initialization). Nothing is registered. A program that needs a counter for each customer has a process that keeps their addresses in a map.

## When one server faults

`restarting(limit, f)` runs `f`, and runs it again when it faults, here at most three times in five seconds. At the next fault the process dies, and each later call to it answers `None` at once.

An [OTP supervisor](https://www.erlang.org/doc/system/sup_princ.html) starts a new process in place of the dead one, and a client finds it by its registered name. In Ernest the same process runs the function again, so every address that a client holds still works.

[A restart](../report/language.md#69-death) clears most of what the old run had.

- **Gone:** the state, the mailbox and the message in hand. Calls that wait for an answer end. Alarms, which are timers, are canceled, and so are monitors. Files, sockets, listeners and external programs that the old run opened are closed, and the helpers it started with `Process.spawnOwned` are killed.
- **Kept:** the address, the processes started with plain `spawn`, what was written to an ETS table, and what foreign code left on the process, such as an entry in its process dictionary. A message still on its way can reach the new run.

`None` says only that no answer came. The server may have made a payment before it faulted, and a client that tries again must allow for that. `Address.callForever` makes the caller fault instead, with the server's cause.

Ernest has no `link` and no `trap_exit`. A process ends with another only where that one owns it, as a helper started with `Process.spawnOwned` ends with the process that started it. A `monitor` reports that a process has ended, and [`monitorRestarts`](../report/language.md#69-death) reports its restarts too.

## When several must restart together

The [`Supervisor`](../report/library.md#appendix-e22-supervisorern-namespace-supervisor) module restarts a group of processes together. It is [written in Ernest](https://github.com/ernest-language/ernest/blob/v1.0.1/src/stdlib/supervisor.ern). Here are the bindings of [a program with two counters](../guide/language.md#66-a-supervisor).

```ernest
let group : Address(Supervisor.GroupMsg) =
    spawn(Supervisor.group(Supervisor.OneForAll, RestartLimit(restarts = 3, within = 5000)))

let visits : Address(CounterMsg) = spawn(Supervisor.child(group, fn() = count(0)))

let sales : Address(CounterMsg) = spawn(Supervisor.child(group, fn() = count(0)))
```

The strategies are OTP's.

| Strategy | If `visits` faults | If `sales` faults |
|---|---|---|
| `OneForOne` | `visits` restarts | `sales` restarts |
| `OneForAll` | Both restart | Both restart |
| `RestForOne` | Both restart | `sales` restarts |

`RestForOne` goes by the order in which the children were spawned, and `visits` was spawned first.

A child that returns or is killed leaves the group and is not restarted. This is not OTP's `transient`, whose child is restarted when it is killed.

The limit is the group's. When its children fault more often than that, the supervisor faults. If it is itself a child of another group, it restarts, and so do its children. If not, its children are killed.

The program spawns each child itself, so that a fault report names the child's own line and not one in the library.

When `visits` faults under `OneForAll`, `sales` is asked to restart. It does so the next time it waits, in a `receive`, a `Clock.sleep` or a call. `visits` does not run again until `sales` has restarted or ended. [Technical note 1](01-why-ernest-requires-otp-29.md#a-restart-at-the-head-of-the-queue) says how the request gets past a full mailbox.

## Calling a `gen_server` from Ernest

A [`foreign fn`](../guide/language.md#85-foreign-types-and-functions) gives an Erlang function an Ernest type.

```ernest
foreign fn call(server : Foreign.Term, request : Foreign.Term, ms : Int) : Foreign.Term =
    "gen_server:call/3"

fn stock(ms : Int) : Option(Int) =
    Foreign.toInt(call(Foreign.atom("stock"), Foreign.atom("count"), ms))
```

If the server registered as `stock` answers 42, `stock(1000)` is `Some(42)`. The answer is an Erlang term, and `Foreign.toInt` gives `None` for one that is not an integer. If the server takes too long, `gen_server:call/3` exits, and the calling process faults.

The Erlang modules are built with their own tools. `ern run --libs-dir` [puts them on the load path](../guide/faq.md#how-does-ernest-talk-to-erlang-and-to-the-other-languages-on-the-runtime).

## Why the runtime has none either

An Ernest program in which every process waits, and nothing can wake any of them, [ends with a fault](../report/language.md#86-program-termination) that says so. To find that out, the runtime must know what each process waits for and what could wake it: a timer, a socket, a process outside the program.

So the runtime [records what may bring a message](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L4719-L4752) before a wait begins, and removes the record when it ends. With loops of our own we do that where the wait is. An OTP behavior brings a loop, a call protocol, and rules for exits and system messages. We would have had to account for those as well.

One process, [the reaper](../docs/design/runtime.md#the-process-model), monitors every process of the program. When nothing has happened for a while, it reads the records. On a node started with `--config-dir` another node may send work at any time, so the check is off there. It is off too while a shell holds the terminal.

The compiler has no `gen_server` for a simpler reason. It builds something and exits.

The rule, no OTP behavior, is for the processes we write. Where OTP owns the process, we write its callback module, as for [the signal server](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/cli/ern_signals.erl#L1-L28) and for [the logger](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/cli/ern_out.erl#L17-L75).

## What we give up

**A known shape.** An Erlang programmer can open any `gen_server` and know where to look for its start, its calls and its casts. An Ernest programmer has to read the protocol and follow the loop.

**`sys`.** Nothing in Ernest suspends a server, shows its state or traces its callbacks. An operator can [attach a shell](../guide/deployment.md#5-looking-in) and list the processes with `:processes`.

**`code_change`.** A server takes new code as a message, as in [the upgrade example](https://github.com/ernest-language/ernest/blob/v1.0.1/examples/upgrade/v1/counter.ern#L35-L46). The process decides when to change and which state to carry over. But [its next restart](../report/language.md#69-death) runs the function it was started with, so the new loop is lost there.

**A time limit on a restart.** OTP gives each sibling a shutdown time, five seconds for a worker by default, and then kills it. Ours waits for a sibling that computes, for as long as it computes. A program that cannot accept that must `kill` the sibling, which then leaves the group.

**A child that was killed.** OTP restarts it, unless it is `temporary`. Ours is gone from the group, and the program has to start another.

**A last word.** When a group stops, its children are killed, not asked to stop. A `gen_server` that traps exits can save what it holds in `terminate`. An Ernest child must be asked to save it before the group is stopped.

**Age.** OTP's supervisors have run in production for decades. Ours are three months old.
