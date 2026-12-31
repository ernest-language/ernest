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

**Ernest 1.0.0 is the last release**, of 2026-12-31, and the checkout works toward 1.1.0. The tag is
`v1.0.0` at `302b2a4f`, published on GitHub with its archive (the log's *Ernest 1.0.0*). From 1.0.0
on, a release that breaks a program steps the major number (the log's *0.18.0 Is Released as
1.0.0*). ernest-template and ernest-httpd step to 1.0.0 at their first releases on it, and the four
libraries stay at 0.x, each until its names have settled (the same entry).

ernest-lang.org shows 0.17.2's site and runs 0.17.2 in the visitor's shell, its server ernest-httpd
0.8.0 on Ernest 0.17.2. The site, the server and the shell's image move to 1.0.0 together once
ernest-httpd, ernest-epx, ernest-matrix and ernest-libsodium have released on it, on the user's
word. At that deploy `site/deploy/README.md`, `site/deploy/certbot-deploy.sh` and
`docs/design/site.md` cease to say that a renewed certificate is served within 2 minutes (the log's
*A TLS Listener Reads Its Own Two Files*).

---

## Milestone 1.1.0 (the map's square, a socket's sending side, a process's memory, a security review)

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
- **409. A function that ends a socket's sending side** (#170). RFC 9112, section 9.6 has a server
  close in stages, its sending side first. Over TCP the host does it. Over TLS its
  `ssl:shutdown(Socket, write)` sends no `close_notify`, so the far end reads a connection cut
  short (`docs/otp_bugs.md`, report 31, erlang/otp#12302, open). Moved from 1.0.0 with the user,
  2026-12-29, since it waits for a release of OTP that sends the record. Once Ernest requires one,
  `Tcp` gains the function.
- **449. A process limits its own memory** (#206, the log's *A Process Limits Its Own Memory,
  Planned*). A process that takes too much memory ends the whole program (§10). `Process` gains a
  function that a process calls on itself, over the host's `max_heap_size`. Past the limit the
  process ends with a fault that names the limit, and the program lives on. The binaries that the
  process refers to count. The host checks as it collects garbage, so a process can pass the limit
  for a moment, and the report promises no more.

  To decide with the user as it starts: the function's name, the fault's text, and whether the
  limit holds after a restart.
- **450. A security review, with testing** (the log's *A Security Review Once the User Is Cleared,
  Planned*). It starts as soon as the user is approved for Defense Access in Anthropic's
  [Cyber Verification Program](https://support.claude.com/en/articles/14604842-real-time-cyber-safeguards-on-claude),
  before the milestone's other items. `docs/reviews/full.md`'s security reader reads `src/nodes`,
  `src/libs` and `site/`, which it last read at `45f23c36`, and then what else has changed since
  its last reading. What it finds is tried by a program, on machines of the user's own, and no
  load is put on ernest-lang.org. A hole is handled as `docs/reviews/full.md`'s *The findings*
  says, and its fix goes out in a patch.

  To decide with the user as it starts: which parts are tested beyond the reading, and whether
  the projects' repositories are read too.
