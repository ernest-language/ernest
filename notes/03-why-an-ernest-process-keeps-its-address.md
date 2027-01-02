# Why an Ernest process keeps its address when it restarts

*Ernest technical note 3 · Ernest 1.0.1*

When an Ernest process crashes, the same process can start over, at the same address. An address is Ernest's typed pid. An Erlang supervisor starts a new process instead, and a client finds it by a registered name. [Technical note 2](02-why-ernest-has-no-gen-server.md) shows how a server is written in Ernest.

## What

[`restarting(limit, f)`](../report/language.md#69-death) gives a function that runs `f`, and runs it again in the same process when it faults. *Fault* is Ernest's word for a crash. Here `f` is a counter that starts at zero, `count(0)`. It is run again at most three times in a minute, and `s` is the address of the process.

```ernest
let limit = RestartLimit(restarts = 3, within = 60000);
let s = spawn(restarting(limit, fn() = count(0)));
```

Every client that holds `s` can go on using it.

## Why

Nobody knows who holds an address, so nobody could be told of a new one. An address is a value. A client can put `s` in a map or send it to a process on another node, which can pass it on. The runtime keeps no list of the copies. If a new process took over, every copy would name a dead one.

A new process would be clean from the beginning. But its clients would have to find it, in one of three ways.

- **A name to look up**, as [in Erlang](https://www.erlang.org/doc/system/ref_man_processes.html#registered-processes). The look-up is cheap: on our machine a send took 190 ns by name and 120 ns by pid. But after a death there is a moment when the name has no process, and a client that kept the pid is not helped.
- **A process that forwards** to the new one. Every message makes an extra hop.
- **The old address, which the runtime leads to the new process.** Every send would need one more look-up. And a monitor would report a death, though the address still worked.

Ernest has the first two already, for a process that has died. If a restart started a new process, the clients would need one of them after every fault.

## How

A new process starts clean, and ours must be made clean.

### How a restart cleans the process

Each time the function runs we call a *run*. Between the old run and the new one the [runtime](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L7441-L7528) does five things, in this order.

1. It closes what the old run opened and still owns, such as files and sockets. It cancels the process's timers and monitors, and kills the helpers that the old run started with `Process.spawnOwned`.
2. It empties the mailbox.
3. It ends the calls that wait for an answer from the process.
4. It tells the watchers, the processes that have asked to hear of restarts.
5. It runs the function again, from the start.

**Why empty the mailbox?** A caller whose call the restart ends gets `None`, and may try again. If its first request were still in the mailbox, the new run would carry out both. (A caller that tries again has one more thing to think of, which *A request can slip through* below describes.)

Akka Typed stops a failing actor unless told to restart it. When it restarts one, it [keeps the mailbox](https://doc.akka.io/libraries/akka-core/current/general/supervision.html#what-happens-to-the-mailbox), so that only the message in hand is lost.

**Why are the watchers told only then?** A watcher may send a request as soon as it hears of the restart. If the mailbox were emptied after that, the request would be thrown away. If the calls were ended after that, the watcher's own call would end.

Both are easy to get wrong, and we did at first. Now there is a test for each: [the mailbox](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/test/ern_restart_tests.erl#L266-L305) and [the order](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/test/ern_restart_tests.erl#L193-L231).

### What a client may rely on

**The address lasts as long as the process.** It works after every restart, on other nodes too, and a service that is [offered to other nodes](../guide/language.md#82-services-across-nodes) stays offered. A lost connection does not end it: if the process is still alive when the nodes connect again, the address works again. But a lost connection takes with it the monitors, the calls that wait for an answer, and what was not yet sent. The client sets its monitors up anew.

**A watcher can hear of each restart.** An ordinary [`monitor`](../guide/language.md#52-monitor-and-down) says nothing of a restart, since the process is alive. [`monitorRestarts`](../report/language.md#69-death) reports it, with the reason `Restarted`, and goes on watching. [A process that lends leases](../guide/language.md#65-a-service) needs this. A borrower that restarts has forgotten its leases, and the lender can take them back.

A watcher that has read `Restarted` may send to the process at once. The notice reaches the watcher before anything that the new run sends.

**An answer does not say which run gave it.** Suppose a watcher asks a store for its stock, gets *seven*, and then reads `Restarted`. The store may have answered before it faulted, or after. [A call takes its answer](../guide/language.md#65-a-service) past the notices that wait in the mailbox, so the watcher cannot tell which. It should ask again, as [the stock example](https://github.com/ernest-language/ernest/blob/v1.0.1/examples/services.ern#L139-L166) does for every item it knows. `stockOf` is the question to the store.

```ernest
let known = Map.map(known, fn(key, held) = Option.withDefault(stockOf(key), held));
```

## What it costs

**The process is not quite as clean as a new one.** No value of the old run is left, since an Ernest process keeps its state in its arguments and has no process dictionary of its own. But three things stay.

- A process that the old run started with plain `spawn` lives on.
- What the old run wrote to an ETS table is still there.
- What Erlang code, called from Ernest through a [`foreign fn`](../guide/language.md#85-foreign-types-and-functions), did to the process itself [stays](../report/language.md#69-death): an entry in its process dictionary, a flag, a link or a monitor. Such code can run in a helper started with `Process.spawnOwned`, which the restart ends.

**Messages are lost.** All that waited in the mailbox is dropped, also what had nothing to do with the fault. A supervised Erlang process loses its mailbox too, since it dies. Ours lives on and could have kept it.

**A request can slip through.** One that is on its way when the restart ends its call, for instance from another node, may be taken by the new run. So [`None`](../report/language.md#66-request-reply) from a call says that no answer came, and not that nothing was done. To try again safely, give each request a number. The server keeps its total and the numbers it has taken as one value in an ETS table, so that one `Ets.put` writes both. When a number comes again, it answers and adds nothing. The process makes the table first, outside the function that is run again, so that every run has the same one.

**A watcher can hold up a restart.** Each watcher supplies a function that turns the notice into a message of its own type. The restart waits until that function has returned for every watcher, [on other nodes too](../report/language.md#87-nodes). One that never returns holds up the restart, and no time limit ends the wait. So the function should make the message and do nothing else. Across nodes, losing the connection ends the wait.

**The address dies with the process.** The process ends when its function returns, when it is killed, when its node ends, and when it faults more often than its limit allows, here a fourth time within a minute. Every copy of `s` then names a dead process, and a new counter offered under the same name does not change that. A client that must outlive a service can hold the address of a [`Proxy`](../report/library.md#appendix-g7-libsproxy-namespace-proxy) instead. It is a process that forwards each message, and it finds the service again. Only the clients that need it pay for the extra hop.
