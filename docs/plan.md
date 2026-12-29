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

**Ernest 0.17.2 is the last release**, of 2026-12-29, a patch of 0.17.1, and the checkout works
toward 0.18.0. The tag is `v0.17.2` at `45935b1d`, published on GitHub with its archive (the
log's *Ernest 0.17.2*). Ernest stays at 0.x, with no promise of stability, and 1.0 has no date
(the log's *Ernest Stays at 0.x*).

ernest-lang.org shows 0.17.2's site and runs 0.17.2 in the visitor's shell since 2026-12-29. Its
server is ernest-httpd 0.8.0 on Ernest 0.17.2 since the same day (the log's *Ernest 0.17.2*, *The
Server on Ernest 0.17.2*). Its packages' pages are those of the five releases on 0.17.

---

## Milestone 0.18.0 (a block's place, a package's archive)

- **393. `Markdown` says what a block stands in** (#151). `Markdown.located` answers the blocks in
  a quote or a list among the others, with each one's line and not its place (Appendix G.2). A
  tool that holds a document's sections then reads the heading's source line again. Decided with
  the user, 2026-12-29: `located` answers a `Located` for each block, its line, the block and
  `within`, the quotes and the items around it. A second function for the blocks at the top alone
  would be a second way, and a tool of sections needs both answers. Every call changes.

- **394. A job that writes a package's archive** (#155). `ern unpack` and `ern install` hold an
  archive to §11.9's rules, and no job writes one. A package of Ernest alone is packed by
  `git archive`, as the guide has it, and one with Erlang or C by ernest-template's `make release`,
  which states the rules a second time. It needs a proposal first. To decide with the user: that
  the job is built at all, what it packs, and what it leaves to a package's own build.
- **406. A string in a bitstring** (#166). Built (the log's *A String in a Bitstring*).
- **407. `ern test` runs one case** (#163). The log dropped such an option, since a test runs at the
  prompt (*N 17*, 2026-12-04), and that holds only of a test its module exports: the shell refuses a
  private one, and nearly every test is private. To decide with the user: that an option
  names the cases to run, which is recommended, and whether it takes a binding's name or the
  case's text.
- **409. A function that ends a socket's sending side** (#170). RFC 9112, section 9.6 has a server
  close in stages, its sending side first. Over TCP the host does it. Over TLS its
  `ssl:shutdown(Socket, write)` sends no `close_notify`, so the far end reads a connection cut
  short (`docs/otp_bugs.md`, report 31, erlang/otp#12302, open). To decide with the user: that
  `Tcp` gains the function once a release of OTP that Ernest requires sends the record, which is
  recommended, that it gains it for TCP alone before, or that item 408's sentence is the answer.
- **430. `Io.Invalid` says which argument** (#172). `Tcp.listen` answers `invalid argument` for a
  port of 70000 and for a host with a space after it, so a server cannot tell its operator what to
  mend. Decided with the user, 2026-12-29: `Invalid` carries a text, as `BadFile` does, in every
  function that answers it, and `Io.errorText` writes it. A program that matches it writes
  `Io.Invalid(_)`.
- **431. A program's exit is told as it exits** (#173). `Os.read` answers `Exited` once the program
  has exited and nothing holds its output (Appendix E.23). A job that a shell left behind holds its
  terminal, so the exit is told when the job ends. Decided with the user, 2026-12-29, for `start`
  and `startTerminal` alike: `Exited` is answered at the program's own exit, after what it had
  written by then, and the terminal is then hung up. What a job writes after is lost. The host says
  without a wait whether anything written is unread, tried on Linux alone. A job that writes without
  end must not hold the exit back.
- **432. A process that ends with the one that starts it** (#175). A program writes a monitor, a
  constructor, a clause and a test for each helper that should end with its owner. Decided with the
  user, 2026-12-29: `Process.spawnOwned(f)`, `spawn`'s type and answer. The process is killed as its
  owner ends or restarts, as a socket is, and `Process.owned` lists it. The runtime's
  `ends_with_caller` only marks a process for that list and ends nothing, so the ending is to be
  built. `Proxy` then uses it, and the mark goes, with Appendix E.21's sentence on it.
- **433. `Fs.Kind` tells a device** (#180). `stat` answers `Other` for a device and for a named pipe,
  and `append` takes the one and refuses the other (Appendix E.17). The host tells a device from the
  rest. To decide with the user: that `Kind` gains `Device`, which is recommended. It changes a type
  that programs match.
- **434. A `Float` at a count of decimals** (#186). `Float.toString` writes the shortest digits that
  read back, `0.6666666666666666`, and a table or a report wants `0.67`. To decide with the user:
  that `Float` gains the function, which is recommended. Its entry says how it rounds and what it
  answers for a number the host's own refuses, `1.0e300` among them.
- **435. An address's bytes as text** (#197). `Tcp.ipAddress` reads an address's text as its bytes,
  and nothing writes them back (Appendix E.18). To decide with the user: that `Tcp` gains the
  inverse, which is recommended, `None` for a count other than 4 or 16.
- **436. A TLS listener reads its own two files.** Built (the log's *A TLS Listener Reads Its Own
  Two Files*). At the release's deploy, `site/deploy/README.md`, `site/deploy/certbot-deploy.sh`
  and `docs/design/site.md` cease to say that a renewed certificate is served within 2 minutes.
- **437. A read says that a connection over TLS was cut.** Built (the log's *A Read Over TLS Tells
  a Cut From a Close*). At the release, advisory GHSA-f9v9-rhgj-4x46 names it as the version that
  ends the limit.
- **438. What `Json.parse` holds.** Built (the log's *What `Json.parse` Holds, Mended*). It gets no
  limit.
- **439. The help for `0.0` in a fold that begins with a tuple.** Built (the log's *A Tuple That
  Fixed the Type*).
- **440. The help for `0.0` wherever the literal is the cause.** Built (the log's *The Literal That
  Is the Cause*).

## Milestone 0.19.0 (the map's square)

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
