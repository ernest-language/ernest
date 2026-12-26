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

The code half of a full review ran over `45f23c36` on 2026-12-25, and its findings are open in
[`findings.md`](findings.md). They come before the milestone's other items (item 383).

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

---

## Milestone 0.17.0 (the projects' issues and the developer documents)

- **373. The developer documents' sentences**, built (the log's *The Developer Documents'
  Sentences, Built*).

- **383. The full review's findings** ([`findings.md`](findings.md), the log's *The Full Review's
  Code Half, Sorted*). Its lines stand by build. Each build is an agent's, from a brief that
  names its lines.
  Its decisions are taken and built. The security lines stand outside the repository, in the session's
  notes, until their fix is pushed. Built, each with its entry in the log from 2026-12-25: the
  canonical form and the emitter, the checker, `ern install` with `ern unpack`, the
  runtime's processes, sockets, files, programs and the terminal, and code, peers and nodes.
  Built on 2026-12-26: the builder, the command line, the shell, what the runtime
  says, an or-pattern's guard, the standard library, the libraries, the front end, the site, the tools and the tests.
  What is left: the decisions' builds and the other builds. `make test-full` runs before the commit
  that closes the item.

- **354. A shown constructor's whole name**, built (issue 121, the log's *A Shown Constructor's
  Whole Name, Decided* and *How Far a Whole Name Is Accepted, Decided*).

- **356. The errors of `Io.Error`**, built (issue 123, the log's *The Errors of `Io.Error`,
  Built*).

- **363. A `use` reaches the type of its target's name** (issue 126, the log's *A `use` Reaches
  the Type of Its Target's Name, Decided*). A `use` whose target shares its namespace with a
  type reaches that type in a type's place, so `use Epx.Window` lets `Window` name `Epx.Window`
  there. §4.2's sentence is written first, with where a type of that name already in scope
  stands, and read cold once. Its build reads the type's module, which closes the known issue
  of item 362's help.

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

- **385. The language feedback decided** (the log's *The Language Feedback Is Decided Before a
  Minor's Review*). Entries 376 to 381 of [`language_feedback.md`](language_feedback.md) are
  decided before the release review starts, one at a time with the user: a report change, an
  item, a line of the known issues or a drop. What a decision builds in this release is built
  before the review too, and item 384's reading waits for it. An entry that the review adds is
  decided with its findings, before the tag.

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
