# Plan

What will be built, and in what order. Why anything is the way it is belongs to
[`log/`](log/README.md), and what the language is to the report in [`report/`](../report/).
What is done belongs to [`history.md`](history.md), how the code is arranged to
[`architecture.md`](architecture.md), and the commands to [`development.md`](development.md).

Read "Where we are" first, then the milestones to come, in order. A milestone is named by the
release it ends with. A gap stands in the milestone whose item closes it, and a defect of OTP's
in [`otp_bugs.md`](otp_bugs.md). A corner that only a built program meets stands in
[`known_issues.md`](known_issues.md), and a feature declined in a dated entry of the log. Nothing
stands between.

An item stands here while it is to be built or decided. Once built it is one line, which names
its log entry, until its release closes it. What it changes for a user is a line of
[`CHANGES.md`](../CHANGES.md)'s section for the release, written by its build. A closed item
leaves the plan, and the milestone's row in [`history.md`](history.md) names the log's entries.
An item says what it is, what is left of it and what it waits for, with a pointer to the log
entry that decided it; how it came to be is the log's.

---

## Where we are

**Ernest 0.16.1 is the last release**, of 2026-12-25, a patch of 0.16.0, and the checkout works
toward 0.17.0. The tag is `v0.16.1` at `50d1d28c`, published on GitHub with its archive (the
log's *Ernest 0.16.1*). ernest-lang.org shows 0.16.1's site and runs 0.16.1 in the visitor's
shell, its server ernest-httpd 0.7.0 on Ernest 0.16.0, as a patch's deploy leaves it. Ernest
stays at 0.x, with no promise of stability, and 1.0 has no date (the log's *Ernest Stays at
0.x*).

The code half of a full review ran over `45f23c36` on 2026-12-25, and its findings are built
(item 383).

A finding that an item names as a release review's is a line of `docs/findings.md` as it stood
at a commit, by the release the review came before:

| Before | The commit |
|---|---|
| 0.14.0 | `530da03b` |
| 0.14.1 | `40e1dfad` |
| 0.14.2 | `06517cf9` |
| 0.15.0 | `4c10fbde` |
| 0.16.0 | `dd77f6de` |
| 0.16.1 | `09233b93` |
| 0.17.0, the code half of the full review | `3db4dbec` |

---

## Milestone 0.17.0 (the projects' issues and the developer documents)

- **373. The developer documents' sentences**, built (the log's *The Developer Documents'
  Sentences, Built*).

- **383. The full review's findings**, built (the log's *The Full Review's Code Half, Sorted*
  and *The Full Review's Code Half, Closed*).

- **354. A shown constructor's whole name**, built (issue 121, the log's *A Shown Constructor's
  Whole Name, Decided* and *How Far a Whole Name Is Accepted, Decided*).

- **356. The errors of `Io.Error`**, built (issue 123, the log's *The Errors of `Io.Error`,
  Built*).

- **363. A `use` reaches the type of its target's name** (issue 126, the log's *A `use` Reaches
  the Type of Its Target's Name, Decided*, *The Sentences for a `use` That Reaches a Type* and
  *The `use`'s Sentences Read Against the Principles*). The sentences stand in §4.2, §11.1,
  §11.5 and the shell's **Scope**, read cold twice. The build is left, in the checker and the
  build's dependencies.

  The checker looks an unqualified type's name up in the module's declarations and the
  session's, then among the prelude's types and what the `use`s reach. A name found among both
  is refused, under the code `ambiguous-type`, whose row of Appendix I the build writes, and
  `Prelude.` is then taken before the prelude's type and printed so. A `use`'s last segment
  that names a type is that type's shortest form: a qualified form that is not whole is
  refused with the help that writes the segment, and a diagnostic's code and the shell's
  printed type write the segment.

  An unknown type whose name, looked up as a first segment, names a namespace with the whole
  name of a type has the help that writes the type, or the private name's refusal. The help
  of item 362 goes, with its two tests. The nearest name's set gains the segments that name
  a reached type.

  The build has a module depend on the module that exports what a `use` reaches where the
  module writes the segment so, at the prompt too. It reads that module for the help and the
  refusals as well, which closes the known issue of item 362's help. A test of §4.2 holds
  each case of the two cold readings. The guide's paragraph on `use` gains the type, and
  issue 126's program compiles.

  **To decide with the user: the help for a type that the module of its name declares.**
  Under `use Shop.Order`, where `shop/order.ern` itself exports `type Order`, `order : Order`
  is `unknown type Order` with `the nearest name is Ordering`. The type is written
  `Order.Order`. The answer weighed is one more help of the same lookup,
  ``write `Order.Order` ``. The build does not wait for it.

- **366. A fault's cause tested, not matched whole**, built (issue 133, the log's *The
  Standard Library's Findings, Built*).

- **367. A test vector in hexadecimal**, built (issue 134, the log's *A Test Vector Is Written in
  the Bit Syntax, Decided*).

- **375. A package's version for a build between releases**, built (issue 140, the log's
  *A Package's `-dev` Version and `Code.docBlocks`, Built*).

- **380. `Char.isFormat`**, built (the same entry).

- **378. A reader of a module's doc blocks**, built (issue 144, the same entry).

- **381. A name too long matched by its type**, built (issue 146, the same entry).

- **382. A failed build's release line across a minor** (the log's *A Failed Build's Release
  Line Across a Minor, Decided*). §11.9 writes a line where a module does not compile and its
  package's `ernest` names a release earlier than the running `ern`'s. So under 0.16.1 every
  failed build of a project whose manifest names 0.16.0, the template's among them, ends
  `ern build: package.conf: written for ern 0.16.0, and this is ern 0.16.1`, an unlikely cause.
  The line, the root package's and a named or an installed package's, is written only where
  the `ernest` names an earlier minor, by its first two numbers. §11.9's sentence is written
  first.

- **384. The report read whole** (the log's *The Report Read Whole Before 0.17.0, Decided*). In
  the release review before 0.17.0, K of [`reviews/full.md`](reviews/full.md) reads the whole
  report cold, in place of its reading of the diff, and G reads its register. P reads the diff,
  as [`reviews/release.md`](reviews/release.md) has it. The reading waits for the sentences of
  item 383 and for items 354 and 363, which change §4.2. The report is too long for one reader,
  so the session cuts it into parts before the briefs are written, and says how many agents
  run. A sentence is cut where G marks it, and not by its length alone.

- **385. The language feedback decided**, done (the log's *The Language Feedback Is Decided Before
  a Minor's Review* and *Six Entries of the Language Feedback, Dropped*). The six entries are
  dropped, and the file is empty.

---

## Milestone 0.18.0 (the map's square)

- **167. The map's square** (the log's *The Raise's Walk Reported* and *The Sentence Alone
  for the Square*). A raise reads a recursion beneath it whole, OTP's defect
  (`docs/otp_bugs.md`, report 28, not filed), so `List.map` over 80,000 texts that `String.toInt`
  refuses takes 2.7 seconds, against 5 milliseconds where each is an integer. §10 states the
  cost. Where a release of OTP that Ernest requires bounds the walk, the item closes on a
  log line.

  To decide with the user otherwise, between two mechanisms and neither. In the first, the
  primitives that answer a refusal the host raises check before it: `String.toIntBase`,
  `Bytes.fromHex` and `Float.div`. A refusal then takes no raise and each conversion that
  succeeds pays a scan, while `Json.parse` and a foreign function's raise stay. In the second,
  `List`'s recursions become loops, which covers every raise in a function `List` calls and
  leaves a program's own recursion. Item 303 made `partition`, `splitWhile` and `tryMap`
  loops. Neither closes the square, and each is weighed against E.0 rule 1 and against keeping
  no code only for speed.
