# Why an Ernest process keeps its address when it restarts

*Ernest technical note 3 · Ernest 1.0.1*

A counter faults. It starts again at zero. Nobody sends it another increment. We ask for the total.

Six.

The counter had processed [two messages it should have discarded](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/test/ern_restart_tests.erl#L266-L305). A few weeks later we found [the opposite bug](../docs/log/2026-10-24.md#a-restart-empties-before-it-tells-2026-10-24). A process could discard a message it should have processed.

The first bug was in the design. The second was in the code. In fixing both we kept one rule. Anyone who had the counter's address before the restart could still use it afterwards.

## Who has a copy?

Here is how [the test](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/test/ern_restart_tests.erl#L266-L305) starts the counter.

```ernest
let limit = RestartLimit(restarts = 3, within = 60000);
let s = spawn(restarting(limit, fn() = count(0)));
```

We pass `s` to a client. The client puts it in a map and sends a copy to a process on another node. That process passes it on.

Suppose the counter dies and we start a replacement. Who needs the new address?

We have no way of knowing. The runtime keeps no list of who has been given an address. Even if we could change the binding of `s`, the client would still have the old value in its map.

In Erlang, an [OTP supervisor](https://www.erlang.org/doc/system/sup_princ.html) can start a new child, and the child can [register under the old name](https://www.erlang.org/doc/system/ref_man_processes.html#registered-processes). A client that uses the name can then reach the replacement. A client that kept the old pid cannot.

We [considered giving Ernest a forwarding process](../docs/log/2026-09-27.md#a-sibling-restarts-at-its-next-wait-2026-09-27). Everyone would hold its address and it would keep track of the current counter. Every message would make an extra hop. We could instead have the runtime look up the current process behind an address, as Erlang does for a registered name. That costs a lookup at every send, and there is a moment after a death when the name has no process. We would also have to decide what it meant to monitor that process. Could you be told it had died and still get an answer through its address?

We wanted an address and its process to stay together. In Ernest they are two values. You [cannot compare two addresses](../report/language.md#65-addresses) for equality. An `Address(m)` gives you permission to send a message of type `m`. `Process.fromAddress(s)` gives you the identity of the process. You can compare two such identities and monitor the process. You cannot send to it with that identity alone.

We wanted every copy of `s` to keep reaching the same process. So we kept the process alive. When `count` faults within the limit, [`restarting`](../report/language.md#69-death) calls the original function again in the same process. Here that means calling `count(0)`.

That accounts for the zero. Where did the six come from?

## What was in the mailbox

The counter in the regression test has an unusual clause in its `receive`.

```ernest
Busy -> { receive { Last -> Unit }; fault("busy") }
```

The client sends `Busy`, sends `Plain(5)`, an increment that asks for no answer, and uses `Address.call` to ask the counter to add one and reply. Once the counter takes `Busy`, it waits for `Last`. A helper waits until both increments are in the mailbox and the counter is waiting. Only then does it send `Last`.

The inner `receive` skips the two increments and takes `Last`. The counter faults. The caller gets `None`. The counter starts again at zero.

We had kept the mailbox. There, in order, were the five and the one.

Akka Typed does the same. It restarts an actor in place, and [the same mailbox is there](https://doc.akka.io/libraries/akka-core/current/general/supervision.html#what-happens-to-the-mailbox) afterwards. Only the message in hand is lost. We had kept the address, and the mailbox came along without our asking whether it should.

If the caller took `None` as a reason to try again, the counter could add one twice. Even messages the process had arranged to send to itself were suspect. How would the new run recognize an alarm left in the mailbox by the old one?

We [changed the rule](../docs/log/2026-09-30.md#a-restart-begins-afresh-2026-09-30). A restart empties the mailbox. The test now requires two results, `None` for the call and `0` for the total.

That change caught out [our own supervisor](https://github.com/ernest-language/ernest/blob/v1.0.1/src/stdlib/supervisor.ern#L180-L198). It had been leaving itself a message so that after a restart it could find the process watching its children. Now `Supervisor.group` starts the watcher before it returns the function the supervisor will run. That function closes over the watcher's address. Each run has it from the outset.

## When may a client send again?

Consider [a broker that grants leases](../guide/language.md#65-a-service). If a borrower dies, the broker can reclaim its leases. What if the borrower restarts and forgets it ever held them?

An ordinary `monitor` is silent. The borrower is alive. The broker can use [`monitorRestarts`](../report/language.md#69-death) to hear about restarts as well as death. It can reclaim the leases as soon as it receives `Restarted`. The monitor keeps watching.

[The author of a lease broker](../docs/log/2026-10-24.md#a-restart-empties-before-it-tells-2026-10-24) spotted the second bug. The runtime could tell a watcher about a restart **before** it emptied the mailbox. If the watcher sent a request straight back, the runtime could throw it away.

Emptying the mailbox first would solve only half the problem. Suppose the watcher makes a call as soon as it gets the notice. If the runtime ends outstanding calls after sending the notice, it can end this one too. The new run can then take the request and answer a caller that has already stopped waiting.

The [runtime](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/ern_rt.erl#L7441-L7528) now does five things in order.

1. Clean up the old run. This includes canceling alarms, monitors and subscriptions the process set up, and stopping helpers the run started with `Process.spawnOwned`.
2. Empty the mailbox.
3. End the calls waiting for an answer from the process.
4. Deliver `Restarted` to the restart monitors.
5. Run the original function again.

The process waits until every notice is in its watcher's mailbox. It needn't wait for anyone to read them. So a watcher has `Restarted` before anything the new run sends. Once a watcher reads `Restarted`, it can send a request straight away. Even if the request arrives before step 5, it is safe from this restart.

Our [second regression test](https://github.com/ernest-language/ernest/blob/v1.0.1/src/runtime/test/ern_restart_tests.erl#L193-L231) makes the watcher call the process as soon as it reads each notice. Here `h` is the address of the process, and `Told` is the function that wraps each notice in the watcher's own message type.

```ernest
Told(Down(reason = Restarted)) -> Address.callForever(h, Count)
```

Each run numbers its answers from one. The test asks fifty times, once after each restart. It must get fifty ones.

## Is it as clean as a new process?

"Let it crash" works in Erlang because the replacement is a new process. Nothing in the old one's heap, dictionary or mailbox can follow. Ours is the same process. What could follow?

No value of the old run. An Ernest process keeps its state in its arguments, and `count(0)` gets only what we gave it. The language has no process dictionary. What the process asked of the runtime went in step 1.

Three things do stay. A process the old run started with plain `spawn` lives on. So does what it wrote to an ETS table. And [foreign code](../report/language.md#69-death), called through a `foreign fn`, can leave something on the process itself: an entry in the host's process dictionary, a flag, a link or a monitor. The next run finds it there.

A new process would not have that last problem. Foreign code that leaves such things behind can run in a helper started with `Process.spawnOwned`, which the restart ends.

## Which run answered?

A watcher asks a store how many bolts it has in stock. It gets the answer *seven* and then reads `Restarted`. Can it still trust the seven?

Perhaps the store answered seven and then faulted. Perhaps the notice was already in the watcher's mailbox when it made the call, and the new run answered seven. [A call can take its answer](../guide/language.md#65-a-service) without reading the notices in the caller's mailbox. Both histories look the same to the watcher.

In [the stock example](https://github.com/ernest-language/ernest/blob/v1.0.1/examples/services.ern#L139-L166), `main` keeps the last count it heard for each item. On `Restarted` it asks the store again for every item it knows about.

```ernest
let known = Map.map(known, fn(key, held) = Option.withDefault(stockOf(key), held));
```

A fresh answer replaces the old count. If no answer comes, the old count remains the last one known.

## Across nodes

A client that found the store with [`Peer.find`](../report/library.md#appendix-e27-peerern-namespace-peer) can keep its address. What the store offers its peers under that name survives the restart too.

Keeping the same ordering across nodes has a cost. The store's node [waits for the nodes with watchers](../report/language.md#87-nodes) to finish delivering restart notices. If a watcher's wrapping function, `Told` above, never returns, it can hold up a restart on another machine. Losing the connection ends the wait.

Now put our counter on another node. When we [call it directly](../docs/design/nodes.md#calls-and-computes-across-nodes), the runtime first tells that node we are waiting for an answer. The request itself follows. If the counter restarts between the two, we can get `None` while the increment is still on its way. Emptying a mailbox cannot remove a message that hasn't arrived.

All [`None` tells us](../report/language.md#66-request-reply) is that we got no answer. The new run could still carry out the increment. Even locally, the old run could have written to an ETS table and faulted before answering. To retry an increment safely, we could give it a unique request number. The counter would record that number and the new total in one operation, ignore duplicates and keep both the record and the total across restarts, in an ETS table for instance.

## When does the address stop working?

A [lost connection](../report/language.md#87-nodes) ends the monitors with `Unreachable`. If the same process is still alive when the nodes reconnect, the address works again. The client must set up its monitors again.

Our counter allows three restarts in a minute. If it faults a fourth time within that minute, it dies. A `kill` ends it at once, however many restarts it has left. Either way, every copy of `s` now names a dead process. Starting another counter under the same service name won't change that. A client on another node that must outlive a service can hold the address of a [`Proxy`](../report/library.md#appendix-g7-libsproxy-namespace-proxy) instead, which finds the service again. Restarting the whole node invalidates every address from its previous start.

We can start the counter at zero as often as the limit allows. We can never make an old copy of `s` reach a different counter.
