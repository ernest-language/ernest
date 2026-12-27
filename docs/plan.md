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

**Ernest 0.17.0 is the last release**, of 2026-12-27, and the checkout works toward 0.18.0. The
tag is `v0.17.0` at `72f235c9`, published on GitHub with its archive (the log's *Ernest
0.17.0*). Ernest stays at 0.x, with no promise of stability, and 1.0 has no date (the log's
*Ernest Stays at 0.x*).

ernest-lang.org shows 0.16.1's site and runs 0.16.1 in the visitor's shell, its server
ernest-httpd 0.7.0 on Ernest 0.16.0. The site, the server and the shell's image move to 0.17.0
together once the five projects have released on it, on the user's word.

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
| 0.17.0 | `c52fd7b7` |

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
