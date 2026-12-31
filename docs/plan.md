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

**Ernest 1.0.0 is the last release**, of 2026-12-31, and the checkout works toward 1.0.1. The tag is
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

## Milestone 1.0.1 (what the projects found as they moved to 1.0.0)

It holds what a patch may (`docs/reviews/release.md`, *The number*), and goes out on the user's word.

- **451. A help where a fold's step is written element first** (#211, the log's *Five Lines From
  Three Projects' Reviews, Decided*). Erlang gives a fold's step the element first and the
  accumulator last, and Ernest gives the accumulator first. Where a lambda does not fit the
  function it is given to, and would fit with its last parameter moved first, the refusal's help
  says so and writes the parameters, `fn(below, row)`. It covers `List`'s folds and `Map.fold`,
  and both refusals, `type-mismatch` and `infinite-type`.
- **452. `:doc` and `:browse` of a namespace name a module that is not loaded** (#214, the same
  entry). Once `Greet.Loud` is loaded, `:doc Greet` lists the namespace and does not say that a
  module `Greet` stands under the source root or on the load path. The list then ends with
  `:load Greet puts it in scope`, as §11.2 answers a name that names nothing. §11.2 gains the
  sentence.
- **453. The style guide chooses two forms**: `String.toUtf8("hi")` for a text's bytes, and a `let`
  for an `if` that a hole would read (#202, #203). Built (the log's *Four Lines From ernest-http on
  1.0.0, Decided*).
- **454. The page of `Tcp.read` says when `Closed` is the program's own end** (#205). Built (the log's
  *A Socket the Program Ended Still Reads as `Closed`*).
- **455. An owned process may run on for a moment after its owner**, said in the report and on its
  page (#207). Built (the log's *Two Lines From ernest-httpd's Move to 1.0.0, Decided*).
- **456. The style guide says when a `let` stays out of the hole** (#208). Built (the same entry).
- **457. The page of `Ansi` shows how styles are taken away** (#209). Built (the log's *`Ansi` Shows
  How Styles Are Taken Away*).
- **458. The guide's unit for systemd signals the node alone** (#210). Built (the log's *The Guide's
  Unit Signals the Node Alone*).
- **459. A joined value may hold more memory than its octets**, said in the report and on two pages
  (#212). Built (the log's *Five Lines From Three Projects' Reviews, Decided*).
- **460. `Bytes.repeat` that holds its scheduler is a known issue**, since the host has mended it for
  a later OTP (#213). Built (the same entry).
- **461. The help for a missing `else` names `else Unit`** (#215). Built (the same entry).
- **463. The refusal of a library that another release built names what mends it** (#217). Built
  (the log's *Two More Lines From the Projects' Reviews, Decided*).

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
