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

**Ernest 0.17.1 is the last release**, of 2026-12-27, a patch of 0.17.0 of the same day, and the
checkout works toward 0.18.0. The tag is `v0.17.1` at `983aa70a`, published on GitHub with its
archive (the log's *Ernest 0.17.1*). Ernest stays at 0.x, with no promise of stability, and 1.0
has no date (the log's *Ernest Stays at 0.x*).

ernest-lang.org shows 0.17.1's site and runs 0.17.1 in the visitor's shell, its server
ernest-httpd 0.8.0 on Ernest 0.17.1, since 2026-12-28 (the log's *The Site on Ernest 0.17.1*).
Its packages' pages are those of the five releases on 0.17.

---

## Milestone 0.17.2 (a patch of what the projects meet on 0.17)

What the projects meet as they release on 0.17, where a patch may change it: no library's
listing, no type of the standard library's, not the form's version and not the protocol's
(§12.5).

- **395. A discarded test result's help says what to write** (#157). Built (the log's *Five Helps
  That Say What to Write, Built*).
- **387. Where a release's digest stands** (#156). Built (the log's *The Library's Sentences and
  the Guides, Built*).
- **388. `ern install` names the command that opens a checkout's files** (#149). Built (the log's
  *What the Installation Says, Built*).
- **396. A package with no name is held against no other** (#158). Built (the log's *What the
  Installation Says, Built*).
- **397. `make install` over a link left behind.** Built (the log's *What the Installation Says,
  Built*).
- **389. `each` names `forEach`** (#147). Built (the log's *Five Helps That Say What to Write,
  Built*).
- **390. A misplaced compiled module's refusal names its path** (#148). Built (the log's *What
  the Installation Says, Built*).
- **391. The words of `shallow-heading`** (#150). Built (the log's *Five Helps That Say What to
  Write, Built*).
- **392. Where a file of data stands** (#152). Built (the log's *A Package's Example and Its
  Pages, Built*).
- **398. The advice where a package's example is built** (#159). Built (the log's *A Package's
  Example and Its Pages, Built*).
- **399. A package's own examples in the guide** (#160). Built (the log's *A Package's Example
  and Its Pages, Built*).
- **402. A failed `Test.equal` says which element differs** (#164). Built (the log's *A Failed
  `Test.equal` Names the Element, Built*).
- **400. What a failed `Fs.write` leaves** (#161). Built (the log's *The Library's Sentences and
  the Guides, Built*).
- **401. A reset over TLS** (#169). Built (the log's *The Library's Sentences and the Guides,
  Built*).
- **403. `split` and `splitOnce` say "as whole graphemes"** (#162). Built (the log's *The
  Library's Sentences and the Guides, Built*).
- **404. A part of a `Bytes` keeps the whole** (#165). Built (the log's *The Library's Sentences
  and the Guides, Built*).
- **405. A deadline over several reads** (#168). Built (the log's *The Library's Sentences and
  the Guides, Built*).
- **408. A socket has no end of its sending side alone** (#170). Built (the log's *The Library's
  Sentences and the Guides, Built*).
- **410. The page of the releases nears the server's bound.** Built (the log's *A Page for Each
  Release, Built*).
- **411. `ern` starts through a link to its directory** (#199). Built (the log's *What the
  Installation Says, Built*).
- **412. The help for a call in a `receive`'s guard** (#181). Built (the log's *Five Helps That
  Say What to Write, Built*).
- **413. A mismatch over an integer literal says what to write** (#189). Built (the log's *Five
  Helps That Say What to Write, Built*).
- **414. The refusal of one application held twice names a remedy** (#196). Built (the log's
  *What the Installation Says, Built*).
- **415. `ern install` says that it replaced a package of the same version** (#190). Built (the
  log's *What the Installation Says, Built*).
- **416. Where a page lists a type's constructors** (#192). Built (the log's *A Package's Example
  and Its Pages, Built*).
- **417. A long signature on a manual page** (#193). Built (the log's *A Package's Example and
  Its Pages, Built*).
- **418. What a failed handshake leaves to ask** (#171, #179). Built (the log's *The Library's
  Sentences and the Guides, Built*).
- **419. What a program that `Os` starts takes with it, and what outlives it** (#174, #184).
  Built (the log's *The Library's Sentences and the Guides, Built*).
- **420. The wait after a write that timed out** (#176). Built (the log's *The Library's
  Sentences and the Guides, Built*).
- **421. How a server reads its limit of open files** (#185). Built (the log's *The Library's
  Sentences and the Guides, Built*).
- **422. Stopping a process that may have ended** (#182). Built (the log's *The Library's
  Sentences and the Guides, Built*).
- **423. A `<-` block whose steps fail with different types** (#178). Built (the log's *The
  Library's Sentences and the Guides, Built*).
- **424. Memory a foreign value holds** (#188). Built (the log's *The Library's Sentences and the
  Guides, Built*).
- **425. `Path.from` reads no `..` away** (#183). Built (the log's *The Library's Sentences and
  the Guides, Built*).
- **426. Comparing two values of an abstract type in a test** (#191). Built (the log's *The
  Library's Sentences and the Guides, Built*).
- **427. How a temporary directory is removed** (#194). Built (the log's *The Library's Sentences
  and the Guides, Built*).
- **428. Text the host answers as a list** (#187). Built (the log's *The Library's Sentences and
  the Guides, Built*).
- **429. A package's old address on the site** (#195). Built (the log's *The Library's Sentences
  and the Guides, Built*).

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
- **406. A string in a bitstring** (#166). A `utf8` segment takes a `Char`, so a word in a pattern
  is written a character at a time (§5.11). Erlang's `<<"HTTP/"/utf8, Rest/binary>>` is what a
  reader who knows the host predicts (principle 1), and the parser takes the string already. A
  string literal would stand for its characters' segments, in a pattern and in an expression, for
  `utf16` and `utf32` too. To decide with the user: that it is built, which is recommended, or
  that the refusal's help writes the characters out.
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
  mend. To decide with the user: that `Invalid` carries a text, as `BadFile` does, which is
  recommended. It changes a type that programs match.
- **431. A program's exit under a terminal** (#173). `Os.read` answers `Exited` once the program has
  exited and nothing holds its terminal (Appendix E.23). A job that a shell left behind holds it, so
  the exit is told when the job ends. To decide with the user: that under `startTerminal` `Exited`
  is answered at the program's own exit, after what it had written, which is recommended, or that
  the exit has an answer of its own. How the runtime's helper tells the two apart is read first.
- **432. A process that ends with the one that starts it** (#175). The runtime has such a start, and
  the toolchain's libraries alone bind it (Appendix E.21). A program writes a monitor, a
  constructor, a clause and a test for each. To decide with the user: that a program has it too,
  which is recommended, and its name.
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
- **436. A TLS listener reads its own two files.** The host reads them, through its one file
  server and at most every 2 minutes, and a named pipe put in a file's place holds that server
  (`docs/known_issues.md`, *`Tcp` and TLS*). The runtime reads the pair by `ern_fs:read/1` at
  each handshake and gives the host what it decoded, under a listener opened so. Probed: a
  connection takes 2 ms either way. E.18 then has a listener serve a new pair at the next
  handshake, and its sentence on who is trusted goes. Decided 2026-12-28 (the log's *The
  Runtime Read for Its Safety*).
