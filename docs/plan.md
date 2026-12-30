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

## Milestone 0.18.0 (a block's place, a program's exit, an owned process)

- **393. `Markdown` says what a block stands in** (#151). Built (the log's *What a Block Stands In*).
- **406. A string in a bitstring** (#166). Built (the log's *A String in a Bitstring*).
- **407. `ern test` runs one case** (#163). Built (the log's *One Case of a Module*).
- **430. `Io.Invalid` says which argument** (#172). Built (the log's *The Argument That Is Wrong*).
- **431. A program's exit is told as it exits** (#173). Built (the log's *A Program's Exit Is Told as
  It Exits*).
- **432. A process that ends with the one that starts it** (#175). Built (the log's *A Process That
  Ends With Its Owner*).
- **433. `Fs.Kind` tells a device** (#180), **434. a `Float` at a count of decimals** (#186) and
  **435. an address's bytes as text** (#197). Built (the log's *Three Additions to the Library*).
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
- **441. Absolute namespaces.** Built (the log's *Absolute Namespaces, Decided*, and its five
  builds, the last *The Documents Follow the Names*). ernest-httpd and ernest-libsodium add their
  `use` lines by the compiler's helps, each at its first release on 0.18.0, which it then needs,
  since 0.17.2 refuses such a `use`.
- **442. The guide's wait for an answer or an end** (#200). Built (the log's *A Wait in a Process of
  Its Own*).
- **443. A hole takes an expression, and a string either quote** (feedback 386). Built (the
  log's *A Hole Takes an Expression, Decided*, and its builds, the last *The Documents Say the
  Hole*).
- **444. A constant has no place in the order of initialization.** Built (the log's *Three Items
  From Two Reviews of the Report* and *The Constants Leave the Order*).
- **445. The unit that answers a peer after a reload that faults.** Built (the log's *Three Items
  From Two Reviews of the Report* and *An Older Version Answers a Peer*).
- **446. Sentences that promise more than the runtime does.** E.27, E.28, §6.6, §6.9 and §6.10
  say what the runtime does of a lost spawn, a failed load, `Code.running`, a call through a
  node that is lost and a restart that a sibling's fault asks for. E.27 gains the promise that a
  failed monitored spawn has not run its function. The example of a move has `move` and prints
  what it sent. The proposal is `docs/proposals/narrower_promises/` (the
  log's *Three Items From Two Reviews of the Report*). To build.
- **447. A peer's lambda that a node refused once.** A lambda refused for a binding without a
  value is refused for the node's life, though a later load gives the value, since the node links
  what a lambda calls once, as it arrives (§12.7). On a shell started with `--config-dir` over a
  build, `:load Caller` mends the refusal of a peer's `Caller.call`, and not that of
  `fn() = Caller.call() <> "!"`. A lambda whose two calls are linked to two versions, after a
  `:reload` that faults, is refused so too. The node is to keep no lambda that it refuses, and
  the next spawn then links it anew. The report is silent on it and gains its sentence first (the
  log's *An Older Version Answers a Peer*). To build, after 446, and before entries 387 to 391 of
  the language feedback are taken up.

## Milestone 0.19.0 (the map's square, a socket's sending side)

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
  short (`docs/otp_bugs.md`, report 31, erlang/otp#12302, open). Moved from 0.18.0 with the user,
  2026-12-29, since it waits for a release of OTP that sends the record. Once Ernest requires one,
  `Tcp` gains the function.
