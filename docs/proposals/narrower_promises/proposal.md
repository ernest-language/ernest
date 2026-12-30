# Sentences that promise more than the runtime does

Five sentences of the report say more than the runtime does, or are silent where a program meets the difference. Each is answered by a narrower promise, and no code of the runtime changes. One of them, on a lost spawn, also gains a promise that the runtime keeps already. The example of a move to new code prints more than it knows, and takes the same correction. Two findings change no rule: a monitor has no handle, and `Process.run` can miss a restart.

Two reviews of the report at `640d203a` found them. Each was read against the code and the log at `19b361b7`. One sentence, of a lost spawn, promises something new. It is item 446 of the plan, in Milestone 0.18.0. *What is decided, and what is next* lists the decisions.

| Piece | The report | Beside it |
|---|---|---|
| 1. `Code.running` reads no single moment | E.28, §6.10 | The guide, the tour, `code.ern` |
| 2. The example of a move | | Its call and its name, two guides, their tests |
| 3. A failed load | E.28 | The guide |
| 4. A lost spawn | E.27 | Tests |
| 5. A call through a node that is lost | §6.6 | The guide, a test |
| 6. A sibling's fault undoes a move | §6.9 | The deployment guide, a test |
| 7. What stands | | The guide, the log, the known issues |

## 1. `Code.running` reads no single moment

E.28 says that `running(f)` answers the processes whose stack holds a frame of `f` "at the moment of the call". `running/1` lists the node's processes and then reads each stack by itself (`src/runtime/ern_code.erl:1275` and `:1301`), and nothing holds the other processes meanwhile. So the answer can be `[]` while a process ran `f` at every moment of the call:

| Event | A | B |
|---|---|---|
| The call begins | Outside `f` | Inside `f` |
| A's stack is read | Outside `f` | Inside `f` |
| A enters `f`, and B leaves it | Inside `f` | Outside `f` |
| B's stack is read | Inside `f` | Outside `f` |

**The implementation stays.** The host has no read of every stack at once, and Ernest follows the host. A read at one moment would not make an empty list prove a move complete either. A process spawned on `count` holds no frame of `count` until its lambda calls it, and a restart enters `f` again.

**E.28** (`report/library.md:1369`) loses "at the moment of the call", and loses "The answer is a snapshot, as every list of processes is (Appendix E.21)". E.21 says "snapshot" of `status` alone, and means that it may have changed when it is read. In their place:

> The call reads each process's stack once, each at a moment of its own, so a process that starts during the call, or enters or leaves such a frame during it, may be listed or not. A process listed may have left the frame or ended when the list is read.

**§6.10** (`report/language.md:1143`): "moves every process on `count`" becomes

> sends an `Upgrade` to every process that the call lists on `count`.

**The other documents:**

- **The guide's §8.4.** `guide/language.md:3198` loses "At the moment of the call" and says that the call reads each stack once. At `:3250`, the sentence that ends "until `Code.running(count)` finds none" says instead that an empty list shows only that this call found none. One sentence teaches the acknowledgement: a lambda at `next` that sends a message before it calls the new loop.
- **The tour.** `tour/README.md:644` says that `count` "may go once `Code.running(count)` is empty on every node", and takes the same narrower wording.
- **`src/stdlib/code.ern`.** Lines 16 and 202 say "at the moment of the call", and line 213 says "snapshot".
- **The deployment guide** says what one session shows, and stands.

## 2. The example of a move

**Its call.** `examples/upgrade/v2/counter.ern:78` discards a call that may time out, under a comment that only an answer makes true:

```ernest
// the call is answered from count, so the counter runs count when Code.running looks
let _ = Address.call(counter, Get, 1000);
```

It becomes `let _ = Address.callForever(counter, Get);`. The counter is the program's own, on its own node, so the wait has no peer to lose. The guide's program takes the same change (`guide/language.md:3208`). The later call, whose `Some(5)` is printed, stays.

**Its name.** `moved()` sends an `Upgrade` to each process it finds and answers how many, and the tool prints `1 moved`. The name and the line say more than the function knows, which is what piece 1 corrects in the report.

The function becomes `move`. The style guide gives a function that does something a verb, whatever it answers, and the tour's own counter has `export fn move() : Unit`. So the example and the tour share one name. The tool's lines become `here: Upgrade sent to 1` and `b: Upgrade sent to 1`.

The rename reaches:

- `examples/upgrade/v2/counter.ern`: the module's doc, `main`, `moved` and its doc comment;
- `guide/language.md`, §8.4: the output at `:3245`, and the prose at `:3270` to `:3272` and `:3341`;
- `guide/deployment.md`: the session at `:386` to `:393`, and `:512` to `:521`;
- `test/ern_deployment_tests.erl:287`, `test/ern_nodes_tests.erl:10376`, and what `make test-guide` checks.

`ToolMsg.Moved`, `moving`, `told` and `no word of the move` stay: a peer tells that it has made its move.

## 3. A failed load

E.28 says of a failed `Code.load` that "every process the evaluation started is killed as a shell's load kills them and has ended before the load answers" (`report/library.md:1348`). §11.2 makes the exception that a process spawned on a peer runs on there. E.28 does not say it, and "has ended before the load answers" is false of that process.

- **E.28's bullet** becomes:

  > every process the evaluation started on this node is killed as a shell's load kills them and has ended before the load answers, and a process spawned on a peer runs on there (§11.2);

  "A process spawned on a peer" covers one that a process of the evaluation spawned there, as §11.2's "directly or through one it started" does on this node.

- **The load within a load** (`report/library.md:1360`), "every process its evaluation started is killed", takes "on this node" too.
- **The guide** (`guide/language.md:3339`) gains one sentence:

  > A failed load undoes the bindings it evaluated and ends the processes it started on its node. What it wrote, sent or started on another node is not undone.

## 4. A lost spawn

E.27 says of a spawn whose time ran out or whose connection was lost: "where the connection lasts, it is killed as soon as its answer arrives (§6.9), and where the connection was lost, it runs on, and no one holds its address" (`report/library.md:1284`). Two things are wrong.

- **A monitored spawn does not run on.** Its process waits for the spawner's word before it runs `f` (`released_by_spawner/4`, `src/runtime/ern_peer.erl:1181`). The spawner gives the word only as it answers `Right` (`started/4`, line 364). At a loss, or where the spawner ends, the process returns without running `f`. Where the time ran out, it is killed as its answer arrives, still waiting.
- **Someone may hold the address.** A process of a plain spawn can send its own address before the spawner has its answer. The sentence is true of the spawner alone.

The end of that sentence becomes:

> where the connection was lost, a process of `spawn` may run on, and the spawner holds no address of it. A process of `spawnMonitored` runs `f` only after the spawner has its monitor: where the spawn fails, `f` has not run, and a process that started ends.

`src/stdlib/peer.ern` says of `spawnMonitored` "As `spawn`", and of `spawn` that "the process runs on" where the connection was lost. The doc comment of `spawnMonitored` gains that a spawn that fails has not run `f`. The guide's §8.1 gains one sentence where it teaches `Peer.spawnMonitored`: a monitored spawn that fails has not run its function, so the caller may spawn again.

The second sentence is a new promise, decided with the user on 2026-12-30. For it:

- The hold is decided. The log made a monitored spawn's process wait for its spawner's monitor on 2026-10-08, so that it is monitored from its start, as §6.9 says.
- It tells a program whether to spawn again. After a failed `spawnMonitored`, a second spawn runs `f` once. After a failed `spawn`, it may run `f` twice.
- A test holds it.

Against it: the report then promises the hold, where it promised only the monitor. The host's own monitored spawn runs its function at once, so a runtime that took the host's could not keep the promise.

The narrower sentence for both, "it may run on, and the spawner holds no address of it", is not taken.

"May run on" replaced "runs on" as the piece was built. A spawner's own watch can end its wait at the loss before its node has read an answer that had arrived. The node then finds no one waiting, and kills the process.

**The tests**, on two nodes. The function's first act tells a process on the peer that it has begun.

| Case | Plain spawn | Monitored spawn |
|---|---|---|
| The answer held until the spawner's time ran out | May have told | Has not told |
| The connection lost before the answer is taken | May have told | Has not told |

## 5. A call through a node that is lost

A message to an adapted address made on another node goes to that node first (`sent/1`, `src/runtime/ern_rt.erl:553`). A call watches the process behind the address (`process_of/1`, line 800). So the loss of the node that made the address loses the request while the callee lives. `Address.call` answers `None` at its time, and `Address.callForever` waits on.

§6.5 and §8.7 each say half of this. §6.6 (`report/language.md:1047`) says that the wait ends "when the process's node goes out of reach", and a reader of it expects any lost peer on the way to end the call.

- **§6.6** gains one sentence at the end of that paragraph, after the sentences on what `Address.call` then returns and on a callee of another node:

  > Where an adapted address was made on a node other than the callee's (§6.5) and that node goes out of reach, the wait does not end, and a request that the node had not yet sent on is dropped.

- **§8.7** needs nothing: its "A loss ends a call as §6.6 says" points at the sentence.
- **The guide** says the same in §4.5, where it says that a callee that lives on without answering holds a `callForever` caller.
- **Nothing is built.** A watch on each node of the way would be a protocol of Ernest's own, where the host watches the process. It would not close the gap either: the node that made the address can live and lose its own connection to the callee's node.

**The test** needs two nodes and holds nothing on the way. The caller and the callee run on one node, and a peer adapts the callee's address and then ends.

| Call | Expected |
|---|---|
| Direct, to the callee | Answers |
| `Address.call` through the adapted address | `None` at its time |
| `Address.callForever` through it | Waits while the callee lives, and ends when the callee ends |

The behavior was read from the code and not run. This test is its first run, and a result other than the table's goes to the user before the sentence is written.

## 6. A sibling's fault undoes a move

A child of a `Supervisor` that moved to new code is back on its old code when a sibling's fault restarts it, with no fault of its own. A restart that is asked for runs the function given, as a fault's does (`restarts/5`, `src/runtime/ern_rt.erl:7443`).

- **§6.9** (`report/language.md:1103`): "runs the code it started with at its next fault" becomes

  > runs, at its next restart, the code it started with, whether a fault restarts it or the restart is asked for (below).

  One word, "restart" for "fault", was the first draft. The cold reader could not tell from it that a restart asked for is meant, since the paragraph has named only a fault by then, and read "at its next restart" as belonging to "started with" too.
- **The deployment guide's §6.3** (`guide/deployment.md:397`) gains one sentence after "the old code (report §6.9)":

  > A child of a `Supervisor` is back on its old code at a sibling's fault too, where the group's strategy restarts it with that sibling.

- **The FAQ, the tour and *Why Ernest*** stand. The FAQ says it right already, and the other two speak of `restarting` alone, where only a fault restarts.
- **The test**, in `src/runtime/test/ern_supervisor_tests.erl`: a child whose first loop answers `1` is moved to a loop that answers `2`. After a sibling's fault under `OneForAll` its address answers `1`. Under `OneForOne` it answers `2`.

## 7. What stands

**A monitor has no handle.** `demonitor(p)` ends every monitor the caller holds on `p`. The log decided that `demonitor` takes no handle on 2026-10-24 and said it again on 2026-12-03, by principle 5. Its entry of 2026-11-01 answers the comparison with an alarm: an alarm has no other name to cancel it by, and a monitor has its process.

The review adds one argument: two functions of one process cannot each end their own watch on one process. Use does not show the need. No Ernest source of the repository calls `demonitor`. Of the six projects, one file does, `ernest-httpd`'s `session.ern`, twice, each time to end its process's one watch on a shell.

- **The guide** gains one sentence at `guide/language.md:1385`:

  > The watches are the process's: a function that calls `demonitor(child)` ends the watches that every other function of its process holds on `child`.

- **The log** gains a line that the argument was weighed and the decision stands, with the count of use.
- **The known issues get no line**, since the limit is a decided rule.

**`Process.run` can miss a restart.** It stays the known issue it is (`docs/known_issues.md:29`). The review asks for a fix "if the window can be reproduced", and it was not, in 100 runs of the widest case. The line gains what the probe shows:

- **The widest case.** The restart need not come in the instant. A supervisor's ask that comes while the caller computes is taken at the caller's next wait, and a spawn is no such wait. So the ask is taken at the wait of `Process.run`'s own call, straight after the judge is spawned.
- **The count.** A child spins 2 ms and calls `Process.run`, and a sibling faults after 0.2 ms under `OneForAll`. No worker of the old run was left in 40 runs on an idle machine of 24 cores, nor in 60 beside 72 busy processes.
- **Why the judge wins.** Before a restart tells its monitors, it asks the clock, the terminal, each gateway and the reaper in turn (`fresh_run/2`, `src/runtime/ern_rt.erl:7510`). The judge needs one turn to run.

The probe is kept under the project directory's `probes/review_0180/restart/`.

If the user takes it up, the fix can stay in Ernest. The caller first makes a call that the judge answers once its monitor stands, and sends `Run` after. It costs one round trip in each `run` and `runEach`, and needs no private primitive. This shape is read, not built.

## The cold reading

§6.6, §6.9 and §6.10 are rules of §3 to §9. Their sentences, and those of E.27 and E.28, were read cold once on 2026-12-30, by a reader given the paragraphs alone and 22 cases. The sentences above are as mended after it:

- **§6.6.** The sentence stood in the middle of its paragraph, where the next sentence's "`Address.call` then returns `None`" read as following from a wait that does not end. It ends the paragraph now. "The loss of that node" could be either node, and "passed" had no object.
- **§6.9.** As piece 6 says.
- **E.28.** A process that starts during the call was not decided. A process that a process of the evaluation spawned on a peer was not covered by "one it spawned".
- **E.27.** "Only once" read first as a single time. A spawn that fails for lack of code has no process, so "the process ends" became "a process that started ends".

The reader decided the other cases as the tests have them. It marked sentences that the proposal does not touch, which stay as they are: E.27's "Where the spawn or the compute fails, the process never started", which reads as a condition or as a result, is the one that a later reading should take up.

`docs/soundness.md` has no paragraph that leans on the three sentences as they stand: its section 7 on `Code.running` types the addresses and says nothing of the moment. The build reads it again.

## What is not taken

- Three more sentences for §6.10, on the acknowledgement and on a restart. The restart repeats §6.9, and the acknowledgement is advice, which is the guide's.
- A change to how `Code.running` reads the stacks.
- The name `sent` for the example's function, which names the answer of a function that acts.
- A second sentence for §8.7's **Calls**, which §6.6's new sentence makes redundant.
- A handle for a monitor, and a pointer from the guide to `Process.run` for a watch of a function's own, which no program has asked for.
- A private operation of `Process` that starts the judge already watching, and a fix of `Process.run` before 0.18.0.

## What changes where

- **Report:** E.28 twice (pieces 1 and 3), E.27, §6.6, §6.9, §6.10.
- **Guide:** the language guide's §4.5, §8.1, §8.4 and its paragraph on `demonitor`. The deployment guide's §6.3 and §8. The tour's chapter 8.
- **Library:** the doc comments of `src/stdlib/code.ern` and of `spawnMonitored` in `src/stdlib/peer.ern`.
- **Example:** `examples/upgrade/v2/counter.ern`.
- **Tests:** piece 4's, piece 5's and piece 6's, and the tests that quote the example's lines.
- **Log:** one entry for the sentences, with the line on the monitor.
- **`docs/known_issues.md`:** line 29.
- **`CHANGES.md`:** the example's rename. The sentences change no behavior.

Each piece is a commit of its own.

## What is decided, and what is next

**Settled by the reading, 2026-12-30:**

- Every fact that the reviews state about the code holds at `19b361b7`.
- No piece changes the runtime.
- The monitor's rule stands, as the log decided, and `Process.run` stays a known issue.

**Decided with the user, 2026-12-30:**

- Piece 4: E.27 promises that a failed monitored spawn has not run `f`, in the sentence above.
- Piece 2: the example's function is `move`, and its line is `Upgrade sent to 1`.
- Piece 4, as it was built: a process of `spawn` "may run on" where the connection was lost.

- It is item 446 of the plan, in Milestone 0.18.0, built after items 444 and 445 and before feedback 387 to 391.

**Before its sentence is written:** piece 5's test.
