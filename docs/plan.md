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
its log entry, until its release closes it. A change made as soon as it is decided stands here
too, as a built item, so that a milestone names all that its release holds. What an item changes
for a user is a line of [`CHANGES.md`](../CHANGES.md)'s section for the release, written by its
build. A closed item leaves the plan, and the milestone's row in [`history.md`](history.md) names
the log's entries.
An item says what it is, what is left of it and what it waits for, with a pointer to the log
entry that decided it; how it came to be is the log's.

---

## Where we are

**Ernest 1.0.2 is the last release**, of 2027-01-02, a patch of 1.0.1, and the checkout works toward
1.0.3. The tag is `v1.0.2` at `bff0e76a`, published on GitHub with its archive (the log's *Ernest
1.0.2*). A release that breaks a program steps the major number, and nodes of two minors do not
connect (the log's *What a Version Promises, Said in One Place*).

The six projects have released on 1.0.0: ernest-template 1.0.4, ernest-httpd 1.0.0, ernest-http
0.6.0, ernest-epx 0.9.0, ernest-libsodium 0.4.0 and ernest-matrix 0.6.0. Each passes its tests on
1.0.2 as it stands, and none releases for it. The four libraries stay at 0.x, each until its names
have settled (the log's *0.18.0 Is Released as 1.0.0*).

ernest-lang.org shows 1.0.2's site and runs 1.0.2 in the visitor's shell, its server ernest-httpd
1.0.0 on Ernest 1.0.0 (the log's *The Site on 1.0.2*).

---

## Milestone 1.0.3 (macOS, a node beside another directory's programs, and a long line at the shell)

The release waits for the user's trial on a Mac, and the site is built from it. `VERSION` and
`CHANGES.md` name 1.1.0 until the release's review.

- **473. macOS in the README.** No Mac has run Ernest, so neither README speaks of macOS. After the
  user's trial on a Mac the README gains its instructions, and `make service`'s checks for launchd are
  run there. They are mended first, since they wait for a program's end by a pidfd
  (`ern_waits:number_ended/1`), which Linux alone has.
- **474. A node starts beside a directory that no module's name can hold** (the log's *A Node Beside
  Another Directory's Programs*). `ern run --config-dir n1 hello.erc` and `ern test --config-dir` read
  every `.erc` beneath the program's root. They are refused where one lies in a directory such as
  `old-tries/` or the unpacked `ern-1.0.2/`, `path component ... must be words joined by`. A module is
  found by its namespace (§11.2), and none is written so, so the node passes such a file over. §11.2
  gains the sentence. A file that holds another module than its path names is refused as it is now.
- **475. The shell holds a small part of a long line that a program prints** (the log's *The Known
  Issues Read for 1.0.3*). On a terminal of 80 columns, `Io.println(Io.show(List.range(1, 1000000)))`
  takes the shell to 3.3 GB, and a list of 100,000 to 400 MB. `Ernest.Shell.Region.filled` takes the
  whole line apart into graphemes before it cuts the line into rows, and is to cut it as it goes. In
  the same code, a program that prints 4,000 escape sequences alone on a line it does not end takes
  34 s.

---

## Milestone 1.1.0 (the map's square, a socket's sending side, a process's memory, a security review, the processors)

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
- **462. `Os.processors : Int`**, the processors that the program may run on (#216, the log's *Two
  More Lines From the Projects' Reviews, Decided*). §12 of the runtime report states the number
  as a rule, and a program that sizes a pool by it declares a host function today. The tour's
  `Counter.schedulers` does so, and its page needs another host function to show.
