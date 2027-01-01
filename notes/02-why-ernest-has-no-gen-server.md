# Why Ernest has no `gen_server`

*Ernest technical note 2 · Ernest 1.0.1*

For a while, Ernest asked the terminal five times a second whether it had changed size.

We had decided against using OTP behaviors for the toolchain's own processes. We took that to mean we could not install a handler in Erlang's signal server. So we polled.

The [fix](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_tty_signal.erl#L1-L23) was a small `gen_event` handler. When the operating system sends `SIGWINCH`, OTP calls the handler. The handler sends `resized` to the terminal process. Only then does the process ask for the new dimensions.

We had taken [the rule](../docs/log/2026-09-25.md#no-otp-in-the-toolchain-2026-09-25) too far. What matters is who owns the loop.

## Two decisions

Ernest is implemented largely in Erlang. We could have built the runtime as an OTP application with a supervision tree. Independently, we could have given Ernest programmers an application model built around `gen_server`, `gen_statem`, `supervisor` and `application`.

We did neither. For the runtime, the difficulty was accounting for every wait. For the language, it was deciding how much machinery a programmer should have to learn to write a server.

### Inside the toolchain

Suppose every process in a program is waiting and every mailbox is empty. Is the program deadlocked?

Perhaps a timer will fire. A socket may have a read outstanding. A monitor may be waiting for a process outside the program. A message may already be on its way.

[Section 8.6 of the language report](../report/language.md#86-program-termination) says when the runtime must conclude that no progress is possible. To implement that rule, the runtime has to know both what a process is waiting for and what could wake it. A process blocked in a read cannot answer a question about the read. The runtime [records the source of a possible message](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L4719-L4752) before the operation starts and removes it when the operation ends.

One process watches over the whole program. We call it [the reaper](../docs/design/runtime.md#the-process-model), and it monitors every process the program spawns. When a process ends, the reaper tells the processes that monitor it. It also kills the helpers the dead process had started for itself with `Process.spawnOwned`. When nothing has happened for a while, it reads those records to see whether the program is deadlocked.

Deadlock detection has limits. On a node started with `--config-dir`, another node may send work at any time. Ernest disables deadlock detection there, and while a shell holds the terminal.

What does this have to do with OTP's behaviors? Explicit loops let us put the bookkeeping where the wait begins and ends. They also let the runtime implement one set of rules for faults and restarts. An OTP behavior brings a loop, a call protocol and its own rules for exits and system messages. We would have had to account for those as well as our own.

Much of the toolchain has a simpler reason. A compiler invocation builds something and exits. The compiler has no long-lived services of its own for an application supervisor to restart.

### Where we use OTP behaviors

The [coding rule](../docs/code_style.md#erlang) applies to the processes we write. Where OTP owns the process, we write its callback module. There are three.

| Module | Behavior | What OTP calls it to do |
|---|---|---|
| [`ern_tty_signal`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_tty_signal.erl) | `gen_event` | Forward terminal resize notifications. |
| [`ern_signals`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/cli/ern_signals.erl#L1-L28) | `gen_event` | Handle termination and hangup. On a configured node, hangup requests a reload. |
| [`ern_out`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/toolchain/cli/ern_out.erl#L17-L75) | `logger_handler` | Route host warnings and errors to standard error, leaving standard output to the program. |

## What an Ernest programmer writes

This [counter](../guide/language.md#65-a-service) deliberately faults on a negative amount.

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

On standard output we get

```text
Some(2)
None
Some(3)
```

The fault goes to standard error. The second call [ends as soon as the counter restarts](../report/language.md#66-request-reply). It needn't wait for the one-second timeout. `Address.callForever` would have faulted the caller with the same cause.

Why is the last answer 3? And how did the caller know where to send the third request?

### The name is a binding

Top-level bindings are [initialized in dependency order](../report/language.md#85-initialization) before `main`. In this example the top-level `let` calls `start()`. It binds `counter` to an `Address(CounterMsg)`. The compiler resolves the name and checks the messages sent through it. `export` determines which other modules can use the name. A test can call `start()` to get a counter of its own.

That is a local service. There is no separate declaration and no registry. A program that needs a counter per customer can put the addresses in a map and decide for itself when to add and remove them.

The counter's state is the argument to `count`. Its protocol is `CounterMsg`, and `receiving CounterMsg` in the type of `count` says that its mailbox takes those messages and no others. In the pattern, `=amount` is short for `amount = amount`. The request carries a one-shot `Reply(Int)`, so the compiler also checks the type of the answer.

An OTP server gets its loop from `gen_server` and supplies callbacks. Here the programmer writes the loop. A message that needs no answer omits the reply address. For a state machine, give each state its own function and `receive`. A tail call changes state. The type checker sees ordinary functions and messages in each case.

### What survives a restart?

`restarting(limit, f)` returns a function. `spawn` starts the process. If `f` faults and the limit permits another run, the process runs the original `f` again. Here that means `count(0)`. The third request adds 3 to zero.

An [OTP supervisor](https://www.erlang.org/doc/system/sup_princ.html) normally starts a new child process in place of one that died. The old pid still denotes the dead process. An Erlang client that needs to find the replacement can use a registered name. In Ernest the original process survives the restart. The caller already has the right address. [Technical note 3](03-why-an-ernest-process-keeps-its-address.md) argues that choice.

We originally kept the mailbox too. That [turned out to be a mistake](../docs/log/2026-09-30.md#a-restart-begins-afresh-2026-09-30). Suppose a caller has been told that its call ended and tries again. If the old request is still in the queue, the new run might carry out both requests. An alarm set by the old run can be equally misleading. The same note tells how we found out.

The [restart rule](../report/language.md#69-death) draws the boundary as follows.

- The process keeps its identity and address. The new run starts with an empty mailbox. The message in hand is lost. Calls waiting for an answer from the process end.
- The runtime cancels the process's alarms, monitors and subscriptions. It closes files, sockets and listeners that the old run opened and still owns, ends external programs it started and still owns, and kills helpers it started with `Process.spawnOwned`.
- Ordinary spawned processes live on. So do writes to an ETS table. A message in flight can reach the new run.

`None` means the caller got no answer. A server may have made a payment, written a file or updated a table before it faulted. A client that retries must allow for that possibility. `None` does not say why, either. `Address.callForever` faults with the cause, and a `monitor` tells it.

What if the counter has already restarted three times in the last five seconds and faults again? Nothing else restarts it, so the process dies. The binding now names a dead process, for the rest of the program. `Address.call` returns `None` at once.

Ernest exposes no links or exit signals. [Ownership](../guide/language.md#65-a-service) works in one direction. An owned helper dies with its owner. If the helper dies first, the owner runs on.

An ordinary `monitor` reports the process's end. [`monitorRestarts`](../report/language.md#69-death) also reports `Restarted`. A process that grants a lease needs to know when its holder has forgotten the lease, even if the holder is still alive.

## When two services must restart together

Our [first design](../docs/log/2026-09-14.md#against-otp-as-a-language-feature-2026-09-14) left supervision entirely to the programmer. We soon [changed our minds](../docs/log/2026-09-26.md#a-supervisor-in-the-standard-library-and-fault-2026-09-26). Every program with dependent services would end up writing much the same supervisor. We put one in the standard library and left the strategy and the limit as explicit arguments.

Here are the three bindings from [a program with two counters](../guide/language.md#66-a-supervisor).

```ernest
let group : Address(Supervisor.GroupMsg) =
    spawn(Supervisor.group(Supervisor.OneForAll, RestartLimit(restarts = 3, within = 5000)))

let visits : Address(CounterMsg) = spawn(Supervisor.child(group, fn() = count(0)))

let sales : Address(CounterMsg) = spawn(Supervisor.child(group, fn() = count(0)))
```

Why does the program call `spawn` itself? A fault report and a `Down` message identify the [site of the spawn](../docs/log/2026-09-27.md#the-supervisors-shape-2026-09-27). If a library function spawned every child, every report would point to that same function. Here the report points to the binding of `visits` or `sales`.

Each child joins the group as it starts. A child that returns or is killed [leaves the group](../report/library.md#appendix-e22-supervisorern-namespace-supervisor). Neither event triggers a restart. In OTP's terms every child is `transient`, and a `kill` counts as a normal end. The group lives on one node. [`supervisor.ern`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/stdlib/supervisor.ern) implements the following strategies in Ernest.

| Strategy | If `visits` faults | If `sales` faults |
|---|---|---|
| `OneForOne` | `visits` restarts | `sales` restarts |
| `OneForAll` | Both restart | Both restart |
| `RestForOne` | Both restart | `sales` restarts |

The last row depends on **spawn order**. `visits` was spawned first. It makes no difference which child happened to join first.

The library decides which siblings to restart, and asks the runtime to restart them.

Inside [`Supervisor.child`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/stdlib/supervisor.ern#L455-L470) we find `restarting(Unlimited, ...)`. Why unlimited? The group owns the limit. Each new run of a child first asks the supervisor whether it may go on. When the group's limit is finite, [the supervisor](https://github.com/ernest-language/ernest/blob/v1.0.1/src/stdlib/supervisor.ern#L254-L267) counts each fault and sets an alarm to remove it from the count when the time window expires. A [separate watcher](https://github.com/ernest-language/ernest/blob/v1.0.1/src/stdlib/supervisor.ern#L339-L402) remembers the children and their pending requests across a restart of the supervisor.

When `visits` faults under `OneForAll`, the supervisor asks `sales` to restart. This request counts against no fault limit. It takes effect at the [next eligible wait](../report/language.md#69-death), such as a `receive`, a `Clock.sleep` or a wait for a call's answer. A wait in `Peer.find` runs to completion or timeout first. Until `sales` restarts or ends, `visits` waits. If `sales` never waits or ends, `visits` never resumes. [The first note](01-why-ernest-requires-otp-29.md) explains how OTP priority messages help and where they cannot help.

If the group exceeds its limit, the supervisor faults. A parent group may restart it in place, and then its children run again at the addresses they had. If the supervisor dies, the watcher kills the children in reverse spawn order.

## Finding a service on another node

The program knows what a counter accepts. The operator knows where to look for one. Those decisions change for different reasons.

A node can offer a local address with `Peer.offer`. The value made by [`Peer.service`](https://github.com/ernest-language/ernest/blob/v1.0.1/src/stdlib/peer.ern#L100-L117) carries a name and a hash of the message type. The offer lasts for the life of the process, including its restarts.

On a client node, this fragment of [`ernest.conf`](../report/runtime.md#appendix-c-configuration), a JSON file, gives the search order.

```json
{
  "services": { "counter": ["storeA", "storeB"] }
}
```

[`Peer.find`](../report/library.md#appendix-e27-peerern-namespace-peer) asks `storeA` first. If it is unreachable, has no such service or offers it at the wrong type, the caller tries `storeB` with the time left. The first matching address wins.

Listing two peers starts no processes and replicates no state. Reloading the configuration changes future searches. A client that already holds an address keeps it. The optional [`Proxy` library](../report/library.md#appendix-g7-libsproxy-namespace-proxy) can give clients a stable local address and find the service again after it dies.

## Can I still call my `gen_server`?

Yes. A [`foreign fn`](../guide/language.md#85-foreign-types-and-functions) names a function of the host and gives it an Ernest type.

```ernest
foreign fn call(server : Foreign.Term, request : Foreign.Term, ms : Int) : Foreign.Term =
    "gen_server:call/3"

fn stock(ms : Int) : Option(Int) =
    Foreign.toInt(call(Foreign.atom("stock"), Foreign.atom("count"), ms))
```

If the server registered as `stock` answers 42, `stock(1000)` is `Some(42)`. The answer is an Erlang term, and `Foreign.toInt` gives `None` for one that is not an integer. If the server takes too long, `gen_server:call/3` raises and the calling process faults. `Address.call` would have returned `None`.

The Erlang modules are built with their own tools. `ern run --libs-dir` [puts them on the load path](../guide/faq.md#how-does-ernest-talk-to-erlang-and-to-the-other-languages-on-the-runtime).

## What we give up

An Erlang programmer can open an unfamiliar `gen_server` and know where to look for initialization, calls and casts. An Ernest programmer has to read the protocol and follow the loop. There is no general equivalent of OTP's `sys` interface for suspending a server, inspecting its state or tracing its callbacks. An operator can [attach a shell](../guide/deployment.md#5-looking-in) and inspect processes with `:processes`.

There is no `code_change` callback either. In the [upgrade example](https://github.com/ernest-language/ernest/blob/v1.0.1/examples/upgrade/v1/counter.ern#L35-L46) the counter receives a new loop in a message and calls it with the current total.

```ernest
Upgrade(=next) ->
    next(total)
```

The process decides when to change code and which state to carry across. If a process runs under `restarting` or `Supervisor.child`, [its next restart](../report/language.md#69-death) runs the original function. A loop installed by message is lost at that point.

An OTP supervisor that restarts a group gives each sibling a shutdown time and then kills it. Ours waits for a sibling that computes, for as long as it computes. A program that cannot accept that has to `kill` the sibling, which then leaves the group.

When a group stops, its children are killed, not asked to stop. An OTP supervisor tells a child to shut down and gives it time to do so. A `gen_server` that traps exits can use that time in `terminate` to save what it holds. Our supervisor gives no such time. A child that needs to save its state must receive a request to do so before the group is stopped.

OTP's supervisors have run in production for decades. Ours are three months old.

## Who restarts the node?

We deploy [a program's compiled `.erc` files alongside `ern`](../guide/faq.md#where-are-ets-tracing-observer-global-pg-logger-back-pressure-and-releases). There is no OTP application callback to start the program and no `.appup` file to describe how to upgrade it. An Ernest program has an entry process. When it ends, the program ends. Processes that need time to finish can subscribe with [`Os.subscribeTermination`](../report/language.md#86-program-termination). A deployed node runs in the foreground. We leave restarting the whole node to the [operating system's service manager](../guide/deployment.md#15-under-a-service-manager).

When the counter restarts in place, its clients still hold the right address. When the node restarts, remote clients must find the counter again.
