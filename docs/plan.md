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
- **398. The advice where a package's example is built** (#159). Of a file in a package's
  `examples`, `ern build` gives three refusals in turn, and what each advises leads to the next:
  to start in the package, to write `use Src.Leaf`, and to build `src/leaf.ern`, which writes no
  `src/leaf.erc`. Each gives advice that works when it is followed, a command with the source
  root, the build root and the load path in it, and none names a module of the package under
  `Src` (§11.2, §11.5).
- **399. A package's own examples in the guide** (#160). §9.6 gains a paragraph with the commands
  that build and run a program of `examples` against the package it stands in, item 398's.
- **402. A failed `Test.equal` says which element differs** (#164). Over two tuples or two lists
  the failure names the first element that differs and its two values (Appendix E.24). A case of
  several checks compares two tuples, as item 395's help will say, and its failure now gives a
  character to count to. The failure's words go to the user before the build.
- **400. What a failed `Fs.write` leaves** (#161). A write that fails partway leaves the beginning
  of the new bytes and nothing of the old. Appendix E.17 and the page say so, and that a program
  that must keep the old file writes another beside it and renames it over the first.
- **401. A reset over TLS** (#169). Appendix E.18 says that what had arrived before a reset is read
  first. Over TLS the host's `ssl` drops what it had not yet handed over, so the promise is
  narrowed to what the host keeps, in the report and on the page of `Tcp.read`.
- **403. `split` and `splitOnce` say "as whole graphemes"** (#162), as `contains` does, with an
  example, and name `Bytes.split` for a protocol's separator (Appendix E.5).
- **404. A part of a `Bytes` keeps the whole** (#165). Appendix E.20 and the page of `Bytes` say so,
  and that `Bytes.repeat(part, 1)` answers the same bytes in memory of their own.
- **405. A deadline over several reads** (#168). The guide's *Sockets* shows the form for a message
  that comes in several reads, the time taken from `Clock.monotonic` once and what is left of it
  given to each read.
- **408. A socket has no end of its sending side alone** (#170). A server that has answered and
  reads on before it closes, as Appendix E.18 advises, leaves a client that reads to the
  connection's end waiting until the server closes. E.18 and the page of `Tcp.close` say so, and
  that a client told the answer's length, or sent it in parts whose last is marked, does not wait.
- **410. The page of the releases nears the server's bound.** Its file is 407,724 bytes at 0.17.1,
  and the deploy stops at a file over 419,430 (`site/deploy/README.md`, step 5), so the notes of
  the next release may pass it. To decide with the user before 0.17.2's deploy: that the page is
  parted, which is recommended, or that the server's caps change.
- **411. `ern` starts through a link to its directory** (#199). Where `bin` itself is reached
  through a link, the launcher looks for the tree beside the link and goes on to start the host,
  which ends in a boot fault. It follows the link as the system does, and where it finds no tree
  it says so in its own words and starts nothing (`docs/design/install.md`).
- **412. The help for a call in a `receive`'s guard** (#181). It says to receive the message and
  `match` it, which takes messages the guard would have left. Where the call names none of the
  pattern's variables, the help says to bind it with `let` before the `receive` (§11.5).
- **413. A mismatch over an integer literal says what to write** (#189). Where `1` in a list fixed
  a type variable as `Int` and a later argument is a `Float`, the error stands at the later one.
  The help names the literal and says `write 1.0` (§11.5).
- **414. The refusal of one application held twice names a remedy** (#196). Where one of the two
  stands under `--libs-dir` alone, the refusal says to leave that option out, as `--load-path`'s
  does (§11.9). It calls a package that `ern install` entered "the named package", where the
  reader has named none. It says "the installed package" there.
- **415. `ern install` says that it replaced a package of the same version** (#190). It writes its
  line where another version stood, and nothing where the version is the same and the contents are
  not (§11.9).
- **416. Where a page lists a type's constructors** (#192). They follow the whole doc block, so
  under a block with an `Examples` they read as a part of it. They stand before the block's first
  heading (§11.4).
- **417. A long signature on a manual page** (#193). It is one line, which `man` cannot break. One
  past the page's width is laid out as `ern format` lays it out, a parameter to a line (§11.4).
- **418. What a failed handshake leaves to ask** (#171, #179). Appendix E.18 comes to say that
  `remote` and `local` answer at once during a handshake. Where it failed over the listener's own
  file they most often answer `Left(Closed)`, and the first read says why. It also says that a file
  the host could not read is read again at the next handshake.
- **419. What a program that `Os` starts takes with it, and what outlives it** (#174, #184).
  Appendix E.23 says that it has the capabilities `ern` was started with, and that a process it
  put in another group, by a shell's job control or `setsid`, is not killed with it. The
  deployment guide says how the operator drops the capabilities.
- **420. The wait after a write that timed out** (#176). One write of no bytes, given a long time,
  answers once the program has taken what waits. Appendix E.23 and the page of `Os.write` say so.
- **421. How a server reads its limit of open files** (#185). The deployment guide's *Under a
  service manager* shows it, by `Os.run` of `ulimit -n` in `sh`.
- **422. Stopping a process that may have ended** (#182). The guide's *`monitor` and `Down`* shows
  the form: monitor it, send it the message, and wait for its `Down`, which comes at once where it
  had ended. Beside it stands the form for a process that answers and lives on: its answer comes to
  an adapted address, and one `receive` takes the answer or the `Down`, whichever comes first.
- **423. A `<-` block whose steps fail with different types** (#178). The guide's *Handle failure*
  shows how it is written, each step's error put in words by `Either.mapLeft`.
- **424. Memory a foreign value holds** (#188). §10 says that what a value of a foreign type holds
  outside the heap brings no collection nearer, and that the host frees it once the process that
  held it has been collected and has then given up its scheduler.
- **425. `Path.from` reads no `..` away** (#183). It answers `None` for `/srv/log/../site/key.pem`
  from `/srv/site`, so `None` does not show that a path stands outside a directory. Its page says
  so.
- **426. Comparing two values of an abstract type in a test** (#191). A failure writes both as
  `<abstract>`. The page of `Test.equal` says to compare what a function of the type's module
  answers for each, as its text.
- **427. How a temporary directory is removed** (#194). The page of `Fs.makeTempDir` says "its
  files first" and shows no form. It gains one.
- **428. Text the host answers as a list** (#187). `Foreign.toString` takes a binary alone. Its page
  and the guide's *Foreign types and functions* say so, and show the binding of
  `unicode:characters_to_binary/1` that makes one.
- **429. A package's old address on the site** (#195). `/projects/<package>/` answers 404, and
  release notes link to it. Each such address gets a page that leads to `/packages/<package>/`, as
  `/projects/` has one.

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
