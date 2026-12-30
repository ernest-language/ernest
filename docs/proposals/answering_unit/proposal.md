# The unit that answers a peer after a reload that faults

A node holds one definition in several units after reloads. §11.2 says that a peer that names the definition by its identity finds it "in the latest version whose bindings, as its code reads them, have their values". The node answers from the latest unit whose initializers have run. Where a reload faulted and left that unit without a binding, the node refuses, though an older unit holds the definition with its value.

The proposal has the node try the older units, as §11.2 says. It takes four words out of §11.2 that the fix makes false.

A review of the report at `640d203a` found it by reading. A probe shows it, run again at `19b361b7`. It is item 445 of the plan, in Milestone 0.18.0.

## The problem

A shell on node `b` loads `Probe` and reloads it twice. Node `na` holds the first version and asks `Peer.compute("b", Probe.read, 5000)` after each.

```ernest
let gate : Int = 1
let base : Int = 40 + 2

export fn read() : Int = base
```

The second version has `let base : Int = 40 + 3`. The third has the first version's `base` again, under `let gate : Int = 1 / List.size([])`, which faults before `base` is evaluated.

| Version on `b` | `base` | The answer | §11.2 |
|---|---|---|---|
| 1, loaded | `40 + 2`, has its value | `Right(42)` | `Right(42)` |
| 2, reloaded | `40 + 3`, has its value | `Right(42)` | `Right(42)` |
| 3, reloaded, `gate` faults | `40 + 2`, no value | `Left(Io.NotLoaded("the binding Probe.base has no value on the peer b"))` | `Right(42)` |

In version 3, `base` and `read` have the identities they had in version 1, where `base` has its value. Node `b` writes `the binding Probe.base has no value here` while its first unit holds that binding, of that identity, with its value.

After version 2 the peer is answered from the first unit, since that unit alone holds its `read`. So an older unit answers for an older identity already. Version 3 breaks this only because its unit holds the identity too and is later.

## The rule stands

The log decided it on 2026-10-10: "Neither the first unit nor the latest is the rule; the value is." It called the refusal of that day "a false line, where the identity had its value a few rows down". This is the same false line, after a reload that faults.

## The cause

`answering/1` (`src/runtime/ern_code.erl:888`) takes the latest unit that `ern_rt:is_initialized/1` passes. A reload whose initializer faults leaves a unit that passes and lacks a binding. The check of the reach (`absent_binding/2`, line 814) then refuses, and the comment above `answering/1` says that no other unit is tried.

A binding is found by its value already (`holder_with_value/1`). A function is not.

## The fix

Among the units that hold the definition, the latest loaded whose reach has its values answers.

- **The check is of the function's reach.** A binding that the function does not read holds nothing up.
- **Where no unit passes, the refusal stands**, with the line it writes today.
- **Both ways to a unit take the change:** a function the node holds (`spawnable/1`, line 550) and one that an exchange links to (`linkable/1`, line 578).
- **Nothing else moves.** No identity changes, nothing is evaluated because a peer asked, and no binding of one unit is read from another.

## What it costs

A node that runs a program holds each unit once, and nothing more is read for it. Where several units hold the definition and its reach names a binding, the reach is checked as the unit is chosen, one walk of the units that the chosen unit calls. It is the walk that the spawn makes today, which the log measured on 2026-10-10 as a fraction of the spawn's round trip. A reach that names no binding is checked by no walk.

## The report

§11.2 (`report/shell.md:199`) loses "as the session does", and its first sentence takes the test that its second states:

> Where the session holds a definition in two versions, a peer that names it by its identity (§8.7) finds it in the latest version in which each binding its reach names has its value, in the unit that version's code reads it from. A function runs for a peer in no other unit, and is refused where there is none.

The second sentence stands in place of "A function runs for a peer only where each binding its reach names has its value in the unit its code reads it from." The third stays.

A cold reader, given the paragraph without the four words, could not decide the case of a binding that the function does not read. "Whose bindings, as its code reads them" reads as the version's bindings, all of them, or as those the function reads. The first sentence and the second then named the test in two wordings, which could pick two versions.

The four words were true of the case of 2026-10-10, where the peer got the unit that the session itself uses. They are false after a reload that faults: the session reads its latest version, where `base` has no value and a use of it faults, and the peer is answered from the first version. 
§11.2 is no rule of §3 to §9. The log's entry of 2026-10-10 gains a line that the code now keeps its rule after a reload that faults.

## Who meets it

A session that reloads a change and then takes part of it back, in a reload that faults higher up in the module, while a peer still holds the first version. It is a corner, and it lasts until the next reload that does not fault. It is also a sentence of the report that the node answers falsely, and a line that the node writes falsely, and the fix is in one function.

## The tests

On two nodes, each citing §11.2:

| Case | Expected |
|---|---|
| The three versions above, asked after each | `Right(42)` each time |
| Versions 1 and 3 both have the value | Version 3 answers |
| Version 3 lacks a binding that the function does not read | Version 3 answers |
| No version has the value | `NotLoaded`, with the line of today |
| The binding is a constant (§4.6) | It answers |
| A function value that a running process holds | It keeps its unit |
| The binding named at the session's prompt | It faults, as §11.2 says |
| A function that an exchange links to, held in versions 1 and 3 | It links to version 1 |

The last two rows keep the fix narrow: the choice of a unit for a peer changes nothing for code that already runs or for a name at the prompt.

## Alternatives

- **A narrower promise.** §11.2 would say that the latest version the session evaluated answers, and refuses where a binding of the reach has no value. It needs no code. It leaves the node refusing an identity that it holds with its value, and it makes a reload that faults take away from a peer what the reload before it gave. The log refused that line on 2026-10-10.
- **A reload that faults keeps the value of any version.** Today a binding keeps a value only from the previous version, where its hash did not change (§11.2). With the value of any version, the third version's `base` would be 42, and the session and the peer would agree. It changes a rule of the shell for this corner, and a value from two reloads back is harder to predict than none.
- **A known issue's line.** The corner is narrow enough for one. The fix is small, and the false line was once already called a defect and mended.

## What changes where

- **Report:** two sentences of §11.2.
- **Log:** a line under the rule of 2026-10-10.
- **`docs/design/code.md`:** *Arrivals* says that a definition of another unit links "to a unit that exports its function", and gains which one.
- **Code:** `ern_code.erl`'s `answering/1`, and what `spawnable/1` and `linkable/1` give it.
- **Tests:** the table above, among the tests of the nodes and the shell.
- **`CHANGES.md`:** one line.

The probe is kept under the project directory's `probes/review_0180/reload/`. It goes when the tests hold its three versions.

## What is decided, and what is next

**Settled by the reading and the run, 2026-12-30:**

- The node answers `NotLoaded` where §11.2 gives `Right(42)`.
- The rule of 2026-10-10 stands, and the code follows it.

**Decided with the user, 2026-12-30:**

- It is an item, not a line of the known issues.
- "as the session does" leaves §11.2.

**Settled by the cold reading, 2026-12-30:**

- §11.2's first two sentences name one test in one wording, as *The report* has them.

- It is item 445 of the plan, in Milestone 0.18.0, built after item 444 and before feedback 387 to 391.
