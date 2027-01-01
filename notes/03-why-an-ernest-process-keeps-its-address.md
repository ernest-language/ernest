# Why an Ernest process keeps its address when it restarts

*Ernest technical note 3 · Ernest 1.0.1*

When an Ernest process faults under [`restarting`](../report/language.md#69-death), the same process runs its function again. It keeps its address, so every client that holds the address can go on using it. An Erlang supervisor starts a new process instead, and a client finds that one by a registered name.

We do it this way because nobody knows who holds an address, so nobody could be told of a new one.

It has a price. A new process starts clean, and ours must be made clean. This note says what a restart clears, in which order, what it leaves, and what a client may rely on afterwards. [Technical note 2](02-why-ernest-has-no-gen-server.md) shows the server itself.

## Why the address must hold

An address is a value. This one is `s`.

```ernest
let limit = RestartLimit(restarts = 3, within = 60000);
let s = spawn(restarting(limit, fn() = count(0)));
```

A client can put `s` in a map or send it to a process on another node, which can pass it on. The runtime keeps no list of the copies. If a new process took over, every copy would name a dead one.

There were three other ways.

- **A name to look up**, as [in Erlang](https://www.erlang.org/doc/system/ref_man_processes.html#registered-processes). It costs a look-up at every send, and after a death there is a moment when the name has no process. A client that kept the pid is not helped.
- **A process that forwards** to the current counter. Every message makes an extra hop.
- **A new process behind the old address**, found by the runtime. That too is a look-up at every send. And a client told that the process had died could not know whether its address was dead.

Each of them would have given us a clean process for free. We clean the old one instead. In return an address names its process directly, and lasts as long as the process does.

## What a restart clears

The [runtime](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L7441-L7528) does five things, in this order.

1. It closes what the old run opened and still owns, such as files and sockets. It cancels the process's alarms and monitors, and kills the helpers that the old run started with `Process.spawnOwned`.
2. It empties the mailbox.
3. It ends the calls that wait for an answer from the process.
4. It tells those who watch for restarts.
5. It runs the function again, from the start.

**Why empty the mailbox?** A caller whose call the restart ends gets `None`, and may try again. If its first request were still in the mailbox, the new run would carry out both. Akka Typed stops a failing actor unless told to restart it. When it restarts one, it [keeps the mailbox](https://doc.akka.io/libraries/akka-core/current/general/supervision.html#what-happens-to-the-mailbox), so that only the message in hand is lost. Ernest loses more messages. In return, the new run carries out no request that waited in the mailbox when the process faulted.

**Why tell the watchers last?** A watcher may send a request as soon as it hears of the restart. If the mailbox were emptied after that, the request would be thrown away. If the calls were ended after that, the watcher's own call would end.

Ernest had both wrong at first. It kept the mailbox, and later it told the watchers too early. A test now holds each: [the mailbox](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/test/ern_restart_tests.erl#L266-L305) and [the order](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/test/ern_restart_tests.erl#L193-L231).

## What a restart leaves

No value of the old run is left. An Ernest process keeps its state in its arguments, and `count(0)` gets only what we gave it. Ernest itself has no process dictionary.

Three things do stay.

- A process that the old run started with plain `spawn` lives on.
- What the old run wrote to an ETS table is still there.
- What Erlang code, called from Ernest through a `foreign fn`, did to the process itself [stays](../report/language.md#69-death): an entry in its process dictionary, a flag, a link or a monitor.

A new process would not have the last of these, nor a table that the old one had made itself. Erlang code that leaves such things behind can run in a helper started with `Process.spawnOwned`, which the restart ends.

## What a watcher may rely on

An ordinary `monitor` says nothing of a restart, since the process is alive. [`monitorRestarts`](../report/language.md#69-death) reports it, with the reason `Restarted`, and goes on watching. [A process that lends leases](../guide/language.md#65-a-service) needs this. A borrower that restarts has forgotten its leases, and the lender can take them back.

A watcher that has read `Restarted` may send to the process at once. The notice reaches it before anything that the new run sends.

An answer is less certain. Suppose a watcher asks a store for its stock, gets *seven*, and then reads `Restarted`. The store may have answered before it faulted, or after. [A call takes its answer](../guide/language.md#65-a-service) past the notices that wait in the mailbox, so the watcher cannot tell which. It should ask again, as [the stock example](https://github.com/ernest-language/ernest/blob/v1.0.1/examples/services.ern#L139-L166) does for every item it knows.

```ernest
let known = Map.map(known, fn(key, held) = Option.withDefault(stockOf(key), held));
```

## What `None` means

[`None`](../report/language.md#66-request-reply) from a call means that no answer came. It does not mean that nothing was done.

The old run may have written to an ETS table before it faulted. And a request can still be on its way when the restart ends its call, most often from another node. The new run then takes it.

To try again safely, give each request a number. The server writes the number and the new total to an ETS table in one operation, and ignores a number that is there already. The table is made before `restarting` is called, so that every run has the same one.

## Across nodes

A client that found the process with [`Peer.find`](../report/library.md#appendix-e27-peerern-namespace-peer) keeps its address over a restart too. The process stays offered under its name.

The order above holds across nodes, and that has a cost. Each watcher supplies a function that turns the notice into a message of its own type. The restart waits until that function has returned for every watcher, [on other nodes too](../report/language.md#87-nodes). One that never returns holds up the restart. Across nodes, losing the connection ends the wait.

A lost connection also ends the monitors, with the reason `Unreachable`. If the process is still alive when the nodes connect again, the address works again. The client sets up its monitors anew.

## When the address stops working

The address lasts as long as the process. That ends when its function returns, when it is killed, and when it faults more often than its limit allows, here a fourth time within a minute. It ends with its node too.

Every copy of `s` then names a dead process, and a new counter offered under the same name does not change that. A client that must outlive a service can hold the address of a [`Proxy`](../report/library.md#appendix-g7-libsproxy-namespace-proxy) instead. It is a process that forwards, as in the list above, and it finds the service again. Only the clients that need it pay for the extra hop.
