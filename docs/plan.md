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

**Ernest 0.17.0 is the last release**, of 2026-12-27, and the checkout works toward 0.17.1, a
patch. The tag is `v0.17.0` at `72f235c9`, published on GitHub with its archive (the log's
*Ernest 0.17.0*). Ernest stays at 0.x, with no promise of stability, and 1.0 has no date (the
log's *Ernest Stays at 0.x*).

ernest-lang.org shows 0.16.1's site and runs 0.16.1 in the visitor's shell, its server
ernest-httpd 0.7.0 on Ernest 0.16.0. The site, the server and the shell's image move to 0.17.1
together once the five projects have released on 0.17, on the user's word.

---

## Milestone 0.17.1 (a patch of how the release's archive is made)

- **386. How the release's archive is made**, built (the log's *The Archive Is Root's, and Git
  Tracks Plain Files, Built*). The patch holds this item alone, and changes nothing of the
  language, the library or `ern`.

## Milestone 0.17.2 (a patch of what the projects meet on 0.17)

What the projects meet as they release on 0.17, where a patch may change it: no library's
listing, no type of the standard library's, not the form's version and not the protocol's
(§12.5).

- **395. A discarded test result's help says what to write** (#157). A test with two `Test.equal`
  lines is refused as `discarded-value`, rightly, and the help offers `let _ = ...`. Followed, it
  drops the first check, and `ern test` says `passed` where that check fails. Where the value is a
  `Test.Result`, the help names instead one `Test.equal` over both as tuples, or a case for each
  check (§11.5, Appendix E.24).
- **387. Where a release's digest stands** (#156). The guide's *A release* has a package's README
  give its archive's own digest, and that README stands in the archive, so the steps cannot be
  completed. The digest stands beside the archive, in `leaf-1.3.0.tar.gz.sha256`, and the page
  says how the README's entry points at it.
- **388. `ern install` names the command that opens a checkout's files** (#149). A checkout made
  under a mask of 077 is refused with a line for each file and no remedy (§11.9). The refusal
  stays, since it keeps a private file from every user, and a last line names the `chmod`. At the
  directory's top the job leaves such a file out and says nothing, so a package can stand
  installed without its license. It installs as now, and names each file it left out.
- **396. A package with no name is held against no other** (#158). `ern install` of a directory
  whose `src` is missing or holds two namespaces does not know which package it was given. Where
  that package is installed, a second line then calls its own `.beam` another package's (§11.9).
  Without a name the job leaves out that test, and the first line stands alone.
- **397. `make install` over a link left behind.** Where `lib/ernest` under the prefix was removed
  by hand and `bin/ern` was not, `make install` stops at `ln`'s own error with the tree half
  installed. The link is Ernest's own, as the job has just tested, so it is written again.
- **389. `each` names `forEach`** (#147). An unknown name `each` under a namespace that exports
  `forEach` gets a help as `length` has one under a namespace that exports `size` (§11.5). It is
  this one name, and no table of other languages' names (the log's *The First Hour Decided*).
- **390. A misplaced compiled module's refusal names its path** (#148). `ern run`, `ern test` and
  `ern shell` say which file they would take (§11.1).
- **391. The words of `shallow-heading`** (#150). The message says `the level of the page's title`,
  and Appendix E.0's rule 6 gives the level of `Examples`.
- **392. Where a file of data stands** (#152). `ern build` and `ern format` of a directory take
  every `.ern` file under it but in a directory whose name begins with a dot (§11.1). The guide
  says that a file that is data goes there, and the error at such a file says so where that can
  be done without a guess.

## Milestone 0.18.0 (the map's square, a block's place, a package's archive)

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

- **393. `Markdown` says what a block stands in** (#151). `Markdown.located` answers the blocks in
  a quote or a list among the others, with each one's line and not its place (Appendix G.2). A
  tool that holds a document's sections then reads the heading's source line again. To decide
  with the user: `located` says of each block what it stands in, or a second function answers the
  blocks at the top alone. The first changes a type that programs match.

- **394. A job that writes a package's archive** (#155). `ern unpack` and `ern install` hold an
  archive to §11.9's rules, and no job writes one. A package of Ernest alone is packed by
  `git archive`, as the guide has it, and one with Erlang or C by ernest-template's `make release`,
  which states the rules a second time. It needs a proposal first. To decide with the user: that
  the job is built at all, what it packs, and what it leaves to a package's own build.
