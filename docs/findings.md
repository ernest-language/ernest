# The findings of the release review before 1.0.0

Found on 2026-12-31 over commit `d457b45e`, by the release review of [`reviews/release.md`](reviews/release.md). The lines sorted from the readers' lists come first, and the lists stand whole below. A finding is named by its list's letter and its number, as its list writes it.

Some lines stood outside the repository until each fix was made, as [`reviews/full.md`](reviews/full.md)'s *The findings* says: the lists of S1 and S2, C5-5 and W6. All are fixed.

The readers' briefs, their scratch directories and the checklist are kept outside the repository, in the session's probes directory, `release_100/`. In the lists `P` is that directory, `CLONE` the review's clone and `S` the session's scratch directory.

## The readers

Twenty-four readers, each an agent of its own with a brief of its letter. P, K, N, F, U, L and M ran on the stronger model, the others on the coding model at the stronger effort. W ran alone after them.

| Reader | What it read | What it found |
|---|---|---|
| P | the report's diff against §0's five principles, and the counts | 3 defects, 10 of clarity |
| K | the changed sections of the report and `soundness.md`, cold | 5 defects, 13 of clarity; no soundness hole |
| N | a newcomer: the README, the guide, *Why Ernest* and the FAQ, and a program, a routing network, 748 lines in six modules | 7 defects, 12 of clarity, 9 of the language |
| F | the first reader of each changed paragraph | 63 sentences rewritten |
| U | the guides and `CHANGES.md` against the report and the code | 5 defects, 8 of clarity |
| L | an Erlang programmer: the README, the guides, the tour | 2 defects, 14 of clarity |
| M | a Gleam programmer: the same | 3 defects, 8 of clarity |
| KI | each of the 113 lines of `known_issues.md` against the code | none fixed; 17 findings |
| MIG | copies of the six projects moved to 1.0.0 | all pass; 6 findings |
| C1 | the lexer, the parser, the formatter, the Emacs mode, the emitter | 8 defects, 7 of clarity |
| C2 | how names resolve | 8 defects, 4 of clarity |
| C3 | the runtime and its helper | 4 defects, 9 of clarity |
| C4 | the shell's Erlang and the installation's | 7 defects, 4 of clarity |
| C5 | the builder and the shared code | 6 defects, 6 of clarity |
| C6 | the nodes | 5 defects, 7 of clarity |
| C7 | the tests, the tools, the site, the Makefiles | 9 defects, 6 of clarity |
| C8 | the command line and doc examples | 7 defects, 4 of clarity |
| C9 | the checker: types, mailboxes, helps | 9 defects, 4 of clarity |
| E1 | the libraries | 5 defects, 11 of clarity, 7 of the language |
| E2 | the standard library, the examples, the tour | 7 defects, 10 of clarity, 8 of the language |
| E3 | the shell's and the tools' Ernest | 4 defects, 12 of clarity, 8 of the language |
| S1, S2 | security: the runtime and the library; the shell, the command line and the builder | outside the repository |
| W | the peak and the time against the input | 6 costs, one of them this release's; one limit of the host's |

No reader read `src/nodes`, `src/libs` or `site/` for security. Their next such reading still counts from `45f23c36`.

## The checks

On nike, OTP 29.1.3, in a fresh clone at `d457b45e`. `make` passed, and `make test-full` passed in 504 seconds. The listings were made there and handed to the readers.

Step 6: no OTP release came after 29.2.1, and none of the 44 followed issues changed since 2026-12-28.

Step 2 ran on 2026-12-31 over `d457b45e`, on an idle machine. `make sections`, `make sanitize`, `make service`, `make load` and `make test-browser` passed, every load flat. The projects' tests are MIG's: each project's own sources need the changes that `CHANGES.md` names, and its moved copy passed.

`make bench` stopped at its part `code` in each of three runs. **B1, done 2026-12-31:** its probe traces two functions by their arity, `ern_arrival:received` and `ern_code:loaded`, and this release gave each one more argument. Mended, every part ran three times. No row of Ernest's own is slower in every run than 0.17.2's by a fifth but one, the load of an arrival's module, 602 to 652 µs where it was 459, which is the host's `code:atomic_load/1`.

The panel against a real shell is still to be tried by hand.

## The lines

A line to fix is made at once: a sentence or prose by the session, code and tests by agents, one build at a time. A line marked *new* is a regression that 1.0.0 itself made, and is fixed before the tag whatever else waits.

### Decided with the user

- **D1. The space character, `$ `** (P4, K's third section, C1 1, E1-20, E2-22, E3-19, and P3 with K2). Its text cannot be seen at a line's end, and editors delete it. Decided 2026-12-31: a space is written `$\s`, and a `$` with whitespace after it is refused. `\s` stays an error in a string. Done the same day.
- **D2. A build deletes a compiled form it only reads** (C5-4, KI 11). A library's `build` copied beside `src` is taken for stale, and removed. Decided 2026-12-31: only a `.erc` under the build root is ever stale. Done the same day with build O.
- **D3. Which quote a string takes that holds a `"`** (E1-21, U6). The style guide and the language guide differed. Decided 2026-12-31: one that holds a `"` and no `'` stands between single quotes. The two guides say so, and build R sweeps the sources.

### To fix, the builds

- **A. Doc examples. Done 2026-12-31.** C8-1 to C8-5, C8-9, C8-10, C1 6. The report's sentences: K7, C8-6, C8-7.
- **B. The helps of a hole. Done 2026-12-31**, but C1 15, which is no defect: §11.5's row speaks of a name directly after an expression. KI 3 *new*, C1 2, C1 3, C1 4, C1 7, C1 15, P5, N4, L10, E3-5, and the message for `fault("x")` in a hole (K19). §11.5's paragraph on holes follows.
- **C. The help of a character. Done 2026-12-31.** The help is given at a lambda and not at a call, whose argument may be right as it is, and a literal that a `let` bound before has none (N1). U2, N1 and MIG2, C9-7: ``a character is written `$a` `` in a lambda, through a `let` and in a named field.
- **D. The helps of a name. Done 2026-12-31.** K10 and K11 have their sentences. U1 *new*, K5 with C2-2, C2-3 (one sentence of §4.2, read cold), C2-4 to C2-8, C4-2, C4-3, M5, M11, MIG3, MIG4, MIG5. The names C2-9 to C2-12.
- **E. `:reload` and `use`. Done 2026-12-31.** C2-1 with C4-1, C4-4, C4-5 with N7, M1, the four behaviors that C4 names without a test, and C4-6 to C4-11.
- **The costs.** W1 to W4, done 2026-12-31, but the parts of W3 and W4 that the known issues have. W1: a module of many functions over many bindings, and a long string literal, build in half the time and a third of the memory where the emitter writes a binary as one string. W2 *new*, W3 and W4 go through the builder's own `read_once`. W5 is done with build M: 3,000 modules take 35 ms. W6 is done with the hardening. The host's limit of 1,025 holes is a known issue.
- **F. The help of a literal. Done 2026-12-31**, but C9-8, which is a known issue. C9-1 *new*, C9-5, C9-6, C9-8, C9-10, C9-11, C9-13.
- **G. The compiler's crashes. Done 2026-12-31**, but KI 5, which stands in the known issues. C9-2, C9-3, C9-4, KI 5.
- **H. The nodes. Done 2026-12-31.** C6-1, C6-2, C6-6 to C6-12.
- **I. The runtime. Done 2026-12-31.** C3-3, C3-4, C3-5 to C3-8, C3-10 to C3-12.
- **J. The texts of `Io.Invalid`. Done 2026-12-31.** C3-2 *new*, C3-9 with E2-15, E2-3, E2-4.
- **K. The standard library. Done 2026-12-31**, but E2-7, which is a known issue. KI 9, E2-7, E2-9 to E2-13, E2-17, KI 10's assertion in `process_memory_test`.
- **L. The libraries. Done 2026-12-31**, but E1-11's readers of a `Char`, which are taste. E1-1, E1-3, E1-7 to E1-16.
- **M. The shell's Ernest. Done 2026-12-31**, but E3-11's `let package` and E3-15's walk of `.` and `..`, which stay. E3-1 to E3-4, E3-6 to E3-13, E3-15, E3-16.
- **N. Guessed names and habits. Done 2026-12-31**, but `List.lenght`, which no measure reaches. N3, M6, L9.
- **O. The builder's advice. Done 2026-12-31.** D2, C5-1 with C5-8, C5-2, C5-3, C5-7, C5-9 to C5-12.
- **P. Tools, tests, the site and Emacs. Done 2026-12-31.** With it §6.2 and §6.6 say which message to an adapted address a loss drops: P11's mend had said it of a message that a node which lives still sends on. C7-2 to C7-8, C7-10 to C7-15, C1 5, C1 9 to C1 14, C9-9, C9-12.
- **R. The quotes of D3**, about 108 strings, 80 of them in `json.ern`. It comes after the builds that touch the same files.
- **The hardening. Done 2026-12-31.** S1's three lines, S2-1 to S2-5 with S2-6, C5-5, E3-4 and W6, which stood outside the repository until their fix was made. A host of `0x` and other letters, `a.0xhost`, is still a name.
- **Q. The manifest's minor. Done 2026-12-31.** P2: the line about an earlier release tests the first number alone.

### To fix in the text

- **What a release of Ernest promises**, as the log's *0.18.0 Is Released as 1.0.0* settled it: P1, K14, U4, U7, L3, KI 17, and C7-1, which the archive carries.
- **The report**: K1, K3, K4 with C6-3, K6, K8 to K13, K15, K17, P6, P11, P13's gloss, KI 2, KI 4, KI 6, C3-1, E1-4, and the sentences P, K and F read twice.
- **`soundness.md`**: K's four places.
- **`known_issues.md`**: KI 11 to KI 16, C5-6, C6-5.
- **`CHANGES.md`**: U3, U5, U11, C6-4, C1 8, MIG1, MIG6.
- **The guides, the tour and the README**: U8 to U10, U12, M2 with L1, M3 with N5, M4, M7 with N2, L2 and L15, M8 to M10, N6, N8 to N19, L4 to L6, L8, L11 to L14, L16, F's sentences. "Ernest is young" goes.
- **The library's pages**: E1-2, E1-5, E1-6, E2-1, E2-2, E2-5, E2-6, E2-14, E3-14.
- **The runbook and the design notes**: C7-9, C7-12, C7-13.

### Felt

Each was held against the log.

- **Built 2026-12-31, as *Helps for Three Guesses, and No Literal for a Map* decides**: KI's `result.output`, C8's `=>`, P14 with C4's `Process.sleep`. N28 is dropped there.
- **The guide**: M13, done 2026-12-31. §4.1 says that an input at the prompt runs in a process of its own, so an annotation alone gives the address of a process that has ended.
- **Decided before, with nothing new against the decision**: N20, N21, N24, N26, N27, L18, L19, E1-17 to E1-19, E1-22, E2-18, E2-20, E2-24, E2-25, E3-17, E3-18, E3-20 to E3-22, E3-24, M12, and the other retries of C4, C8, C9 and KI.
- **Decided before, with an argument the decision did not weigh**, kept here and reopened by nobody:
  - N22: a fault's process number says nothing to a reader who logged none.
  - N25: an alias in a page's own signature.
  - L17: the refusal of an old constructor after a reload says nothing of versions.
  - E1-23: a trim of a chosen set of characters.
  - E2-19: a check that gives an `Either`.
  - E2-23: nobody predicts that `Bytes.repeat(part, 1)` is the copy.
  - P15: a doc block whose one example lacks the word `ernest` says `no tests`.
- **New, and no stranger would ask**: N23, whether the other processes are idle; E2-21, a draw from a list; E3-23, whether a value is of one constructor.

### Dropped

- **E2-8 with KI 10's line on `Process.run`**: the log of 2026-12-29 decided it, *Item 432*. `Process.owned` would list a process that the pages say it does not.
- **P7, P8, P9, P12**: stated rules, weighed by the reader, who asks for no fix.
- **P10**: a source beside `src` has no default, and the help names the command.
- **K16, K18, K20, K21**: §4.2 and §2.5 decide each.
- **L7**: the page says it, and the line is written before the limit is known.
- **E2-16**: the report and the code agree.
- **C3-13**: two tables of laws.
- **KI 1, KI 7, KI 8 and the rest of KI 10**: they stand in the known issues, and nothing about them has changed.
- **N's names**: each was decided, and the log has it.
- **U13**: the release's own step.

## The lists

### P: the principles

#### Reader P, the principles: report on Ernest 1.0.0 at `d457b45e`

Report files are under `CLONE/report/`. My programs are under `P/scratch/P/` (`t1` to `t8b`, `chart`). Every program was run with the clone's `bin/ern`, and one with the installed 0.17.2.

##### Defects

**P1. The report does not say what a release of Ernest promises, and three things a later 1.x can do are breaks.**
1. Place: `toolchain.md:929` (§11.9 **Versions**); `language.md:491-495` (§4.2 taken namespaces); §5.9 coverage; `language.md:1352` (§8.7 floor).
2. Quote: "A version of a package from 1.0.0 on keeps every name that a version from 1.0.0 on before it exports, at its type and with what it does."
3. That is a package's promise. No sentence states Ernest's own, though the common brief says a break steps the major number. Under any reading, three ordinary changes break a program:
   - a new standard library module takes a root namespace;
   - a new constructor on a library type breaks every covering `match`;
   - each minor moves the floor, so 1.0 and 1.1 nodes never connect.

   This release did the second twice (`Io.Truncated`, `Fs.Device`). §11.9's own wording does not say whether "at its type" lets a sum type grow. Who meets it: every user, from 1.1.0 on.
4. Shown:
   - `t6/peer.ern` gives `ern build: peer.ern: Peer is the standard library's namespace, and begins no module's; give peer another name`.
   - `t8a/kind.ern`, a `match` on the four constructors of `Fs.Kind`, prints `file` on 0.17.2. On 1.0.0 it gives `[non-exhaustive-match] match on Fs.Kind is not exhaustive; missing Fs.Device`.
   - `t7`: a manifest entry `json` gives `the entry for json names Json, which a library of the toolchain's own provides`, so a new toolchain library breaks a package of that name.
5. Fix: one paragraph in §11.9 that says what a release of Ernest keeps, and whether a minor may add a module, add a constructor, or move the floor. The text alone changes nothing a user sees; the decision behind it may.

**P2. A compile error gains a line about the manifest's minor, which from 1.0.0 on names no cause.**
1. Place: `toolchain.md:860-862`.
2. Quote: "its package's `ernest` names a release of an earlier minor than the running `ern`'s, by their first two numbers".
3. The rule dates from when any minor could break. If only a major breaks, a package at `"ernest": "1.0.0"` under ern 1.1.0 gets the line after every typo. The toolchain's own principle is that a job says nothing else. Who meets it: a first user, from 1.1.0 on.
4. Shown in `chart/` with `"ernest": "0.17.0"` and an unknown name `m`: after the error comes `ern build: package.conf: written for ern 0.17.0, and this is ern 1.0.0-dev`. I could not show a 1.1.0.
5. Fix: from 1.0.0 on, test the first number alone. This changes what a user sees: the line goes.

**P3. A doc example whose value is the space character cannot pass.**
1. Place: `toolchain.md:252`; `library.md:297` (`Io.show`); `shell.md:36`.
2. Quote: "The line an example ends in, and each line of its value, is read without the spaces and tabs it ends with."
3. `Io.show` writes a space `Char` as `$ `, and the value line loses its last space. The shell's input got an exception for this (`shell.md:36`); the example's value did not. The build also compiles an example whose last line is `$ `, where this sentence would leave `$` alone, an error. Who meets it: one who documents a function that answers a space.
4. Shown in `t2/sp.ern`: `ern test sp.erc` prints `Sp.space example 1: failed: expected $, got $ `, and `Sp.third example 1: compiled` for a body that is `$ ` alone.
5. Fix: give §11.2's sentence the exception §11.2.2 has, the character after a final `$`. This changes what a user sees: the example passes.

##### Matters of clarity

**P4. `$ ` at a line's end is a character the text does not show (principle 3), and the formatter writes such a line.**
1. Place: `language.md:189` (§2.5); §11.6.
2. Quote: "a space `$ `".
3. An editor that strips trailing spaces turns it into `$` and a line break, which is an error, so it is not silent. Two rules exist only for this spelling: the shell's exception, and the one P3 lacks. Who meets it: a first user who writes a space character last on a line.
4. Shown in `t2/sp2.ern`: `ern format` lays `export fn space() : Char = $ ` out as two lines, the second `    $ ` with its trailing space.
5. Fix: the formatter writes `$\u{20}` where the space would end a line; or §2.5 refuses `$ ` before a line break with that help. Either changes what a user sees, slightly.

**P5. The help of a hole that does not close names the wrong fix in three cases §2.5 itself gives.**
1. Place: `toolchain.md:587` (§11.5); `language.md:193`.
2. Quote: "a string in a hole takes the other quote, `'...'` in `"..."`; a raw string takes `\{` as written".
3. For `$"` in a hole the fix is `$\"`. For a raw string that holds the quote, the user did write a raw string. At a third level both quotes are taken. Who meets it: a first user who writes a quote character in a hole.
4. Shown in `t1/e3.ern` (`Char.toString($")`), `e4.ern` (a raw string holding `"`) and `e2.ern` (`"a \{'b \{"c"} d'} e"`): all three print that same help.
5. Fix: where the early quote stands after `$`, the help writes `$\"`; where it stands in backticks or at a third level, it says to bind the value first. Help text only.

**P6. An owned process has no monitored start, so its reason can be lost.**
1. Place: `library.md:977` (E.21); `language.md:978`, `1081`.
2. Quote: "The end of the process does nothing to the caller".
3. `spawnMonitored` exists because a `monitor` after `spawn` can give `Unknown`. `spawnOwned` reopens that race and has no closed form. A reader who knows `spawn` and `spawnMonitored` predicts one. `Process.run` covers only the caller that waits. Who meets it: a first user of `spawnOwned` who wants a worker's fault.
4. Shown in `t1/o1.ern`: `Process.spawnOwned(fn() = fault("boom"))`, then `monitor` 50 ms later, prints `quick: Unknown`.
5. Fix: a sentence in E.21 that says so, which changes nothing; or a decision on a fourth spawn.

**P7. Second ways the diff adds (principle 2).** All are stated rules; each is shown.
- A qualified name has every form that resolves (`language.md:535`). `t3/src/forms.ern` writes one function as `Price.format`, `Shop.Price.format` and `Acme.Shop.Price.format`, and one type as `Price`, `Shop.Price` and `Acme.Shop.Price`. It prints `$1$2$3` and three equal values.
- A module's own declaration is plain or qualified (`language.md:487`): `helper(1)` and `Forms.helper(7)` both build.
- From the two quotes, weighed as consequences only:
  - two interpolation forms;
  - `\'` and `\"` valid in both kinds;
  - `$"` beside `$\"`;
  - `'a'` beside `$a` wherever a hole or `Io.show` takes either;
  - `Io.show` always writes `"`.
- `ern format` keeps the quote as written (`t1/f1.ern` keeps `'single'` beside `"double"`), so a formatted file has no one spelling.
- `<<"HTTP/":utf8>>` equals `String.toUtf8("HTTP/")` (`t1/b1.ern` prints `true`). The pattern side has no other spelling but one segment a character, which §0's first case admits.
- A hole's call beside a `let` before the string. The hole enters by "breaks a string at each value".
- Fix for the first two: none asked for; see the relic of `Prelude.x` below. No user-visible change.

**P8. Three things a `use` does that a reader of the line would not predict (principles 1 and 3).** All stated, all with a help.
- One written path names two namespaces in one file. In `t5/src/m.ern`, under `use Acme.Lib` and `use Lib.Box`, the program prints `Lib.Box.seal is acme, Box.seal is root`.
- A `use` puts a standard module out of reach for the file. In `t3`, `use Shop.List` gave `unknown name Shop.List.map` with `drop the use to reach the root's List`. The old rule, no taken name at any depth, kept this from happening.
- The type is reached and its constructor is not: `let p : Price = Shop.Price(4)` builds, and `Price(7)` is `unknown constructor Price`, help `write Shop.Price`.
- Who meets it: one who names a module as a standard one, or a type as its module. Fix: none needed in the text.

**P9. Code in a hole is not laid out.**
1. Place: `toolchain.md:720`.
2. Quote: "An interpolation is one token, written whole as it was written, and a field in its holes is made no pun."
3. Follows from a hole that holds any expression. The formatter's one layout now stops at a string's quote. Who meets it: every user of holes.
4. Shown in `t1/f1.ern`: after `ern format` the hole still reads `\{  String.join( [a,b] ,', ')  }` and `P(name = name, age=age)`, while the line above became `P(=name, =age)`.
5. Fix: none cheap. It is a cost of the hole.

**P10. Building a package's example takes three options, and six sentences of help exist only to teach them.**
1. Place: `toolchain.md:160`, `134`; §11.5 near line 431.
2. Quote: "`ern build src && ern build --source-root examples --build-root examples/build --load-path build examples/hello.ern`".
3. The help names what to write, so principle 3 holds. The rules exist only because a source beside `src` has no default. Who meets it: a first user of any package with an example.
4. Shown in `chart/`: `ern build examples/hello.ern` is refused with that command. The command builds. `ern run examples/build/hello.erc` is then refused with `--load-path build finds Chart`. The fourth command prints `###`.
5. Fix: a default for a source beside `src`, namely its directory as source root, `build` under it, and the package's build on the load path. This changes what a user sees.

**P11. A `callForever` can wait without end on a request that was dropped.**
1. Place: `language.md:1047` (§6.6); `language.md:956-962` (§6.2).
2. Quote: "the wait does not end, and a request that the node had not yet sent on is dropped."
3. §6.2 says the one silence is of an act that asks nothing back. This act asks an answer. The promise is narrow and stated, but §6.2's list does not hold it. Who meets it: one who builds three nodes with an adapted address made on the middle one.
4. Not shown: it needs three nodes.
5. Fix: add the case to §6.2's list. No user-visible change.

**P12. An annotation makes a type more general.**
1. Place: `language.md:970`.
2. Quote: "`fn idle() : Address(n) = spawn(fn() = Unit)` has type `() -> Address(n)`".
3. The reader of SML and OCaml predicts that an annotation only restricts. Stated, so principle 1 is kept. Who meets it: one who builds it.
4. Shown in `t1/g1.ern`: with the annotation, `send(idle(), 5); send(idle(), "x")` builds. In `g2.ern`, without it, `expected Never, found Int`.
5. Fix: none; the help in `g2` could name the annotation.

**P13. Small ones.**
- §2.5's block writes `hole = '\{' Expr '}'`, a lexical rule that holds a non-terminal and admits a same-quote string that the prose refuses. A maintainer alone meets it.
- `Bytes.repeat(part, 1)` is the copy (`library.md:923`); the text of such a call shows no purpose.
- The gloss of *taken namespace* leaves out that `Prelude` is refused at any depth (`toolchain.md:184`).

##### Where the language made the work harder

**P14.** I looked for the bytes of a string in `Bytes`, wrote `Bytes.fromString`, and got `unknown name Bytes.fromString` with no help. The function is `String.toUtf8`. E.0 puts it in the source type's module; a reader looks in the result's.

**P15.** A fenced block in a doc block without the word `ernest` is no example. `ern test` said `no tests` and nothing else. The rule is at `toolchain.md:268`; I had not read it. A first user who leaves the word out gets no check and no word.

##### Things that exist for a reason a later rule removed

- **`Prelude.x` refused where `x` is not hidden** (`language.md:535`, code `overqualified-name`). It is what is left of "one form or whole". Every other longer form is now accepted. `t3`: `Prelude.Some(1)` gives `[overqualified-name] ... help: write Some`.
- **The minor test of P2.**
- **The five types a hole converts unwritten** (`language.md:197`). When a hole held a name alone, the call could not be written. Now `\{Int.toString(n)}` can. The rule still buys the commonest hole, so I would keep it; it is the one unwritten conversion in the language.
- **`Process.run`'s process ends with its caller and is not `owned`** (`library.md:987`). Two mechanisms end one process with another, and only one has a name.
- **The error code `empty-character`** now means a `$` at a line's end.
- **Six glossary terms the report uses nowhere else**, all older than the diff: concat operator, cons operator, generalization, start number, structural equality, restart limit.

New rules that exist only for another rule:
- the shell's kept space after `$` (for `$ `);
- `$\"` and `$\'` (for the scan of a hole);
- `Prelude` refused at any depth (for `Prelude.x`);
- "no pun in a hole" (for the one-token interpolation);
- §5.2's place for a hole's expression;
- the `ambiguous-type` refusal (for a `use` that reaches a type the prelude names).

##### Principle 4: the quotes, the hole and the lexer

I found no backtracking and no lookahead the prose does not name. Appendix A's 56 productions did not change. What the lexer holds:

- **To find a string's end:** one bit, "the last character was `\`". It scans to the first quote of the opening kind not passed over, on the line. That scan is the token's own extent, and `language.md:193` names it.
- **To find a hole's end:** the interpolation's end, already found, and one counter of `{` against `}` tokens. It needs the ordinary tokens, because `$}`, `` `}` `` and a nested interpolation each hold a `}` that is no token. It needs nothing of the parser.
- **At any depth:** braces nest without bound, so the counter is unbounded. Interpolations nest at most two deep, since there are two quotes and a hole may not hold the one around it. So the state is two ends and two counters. The report implies the limit and does not state it.
- Each character of a hole is read at most three times. `t1/k1.ern` runs a block in a hole in an interpolation in a block in a hole, and prints `a x 1 y } } b`.

The cost is a refusal that a reader does not predict: `"\{String.join(rows, ", ")}"`. The report states it and the error names the other quote. That is a fair price for a lexer that needs no parser.

##### The counts

Each was taken by one method on `d44f8d42` and on `d457b45e`; the old figures match the brief's.

| Count | `d44f8d42` | `d457b45e` | What moved it |
|---|---|---|---|
| Reserved words, and read by position | 17 + 5 | 17 + 5 | nothing |
| Names with a meaning at a place; specifiers | 4; 11 | 4; 11 | nothing |
| Productions of Appendix A | 56 | 56 | nothing |
| Glossary terms | 207 | 212 | plus alternative, format character, shortest resolving form, stop, waiting frame, whole name; minus service binding |
| Lexical rules of §2 | 24 | 24 | none added; `string` has 3 alternatives for 2, `interpolation` 2 for 1, `hole` holds `Expr` |
| Prelude functions; members | 16; 23 | 16; 23 | nothing |
| Prelude types, §9.1; §9.2; declared | 9; 3; 9 | 9; 3; 9 | nothing |
| Taken top-level namespaces | 30 | 30 | nothing |
| Standard library declarations; types | 393; 32 | 396; 32 | plus `Float.toStringDecimals`, `Tcp.ipAddressText`, `Process.spawnOwned` |
| Constructors of `Io.Error` | 20 | 21 | plus `Truncated`; `Invalid` now holds a `String` |
| Library declarations, Appendix G | 57 | 57 | none; `Markdown.located` changed type; G's type lines went 19 to 21 (`Located`, `Container`) |
| Jobs; options; shell commands; frames | 12; 17; 14; 17 | 12; 18; 14; 17 | plus `--case` |
| The form's version | 6 | 6 | did not move, though Appendix H changed three sentences on what is hashed (a derived `compare`'s place in a group, the order of a scheme's variables, a library's types by hash); I could not tell from the report alone whether a hash moved |
| Error codes | 160 | 160 | plus `letter-after-character`, minus `multi-character-literal` |

Also moved: `Fs.Kind` has 5 constructors for 4.

##### Each rule weighed

| Rule | What it buys a program | What is lost without it | Verdict |
|---|---|---|---|
| A hole holds any expression (§2.5) | the value is computed where it is shown | a `let` for every computed value | much; costs P5, P9 and five rules of its own |
| A character is `$a` | frees `'` for strings; the Erlang reader predicts it | the second quote | much; costs P3, P4 |
| A name read from the file alone (§4.2) | a name keeps its meaning when a module is added beside the file; the rule is three sentences | names between siblings without a `use` | much |
| A `use`'s target written whole | each `use` reads alone, in no order | nothing; `t4` shows the help `write use Acme.Shop.Price` | much, cheap |
| Every form that resolves accepted | adding a `use` breaks no name already written | one spelling of a name | a real trade against principle 2; leaves the `Prelude.x` relic |
| A `use` reaches a type | `Window` for `Epx.Window` in a type, where a type and a module share a name | three characters and a dot per annotation | little: it only shortens, serves one naming idiom, and brings three rules (the prelude clash, the constructor left out, §3.1's check) |
| A taken name only at the first segment | `shop/list.ern` | such file names | fair; lets a `use` hide a standard module (P8) |
| A string literal in a `utf` segment (§5.11) | a literal prefix matched in bytes | a segment a character | much; the helps for `<<"abc">>` and `<<s:utf8>>` are right |
| A binding that waits for no constant (§8.5) | an order the text states exactly; `t1/i1.ern` prints `b runs`, `a runs`, `d runs` | nothing a program sees | little, and harmless |
| An owned process (§6.9, E.21) | a helper that cannot outlive its starter, without its help; what libraries alone had | leaked helpers | much; one gap, P6 |
| A kept mailbox variable by annotation (§6.2) | a function that answers an address of any type | that function | little; P12 |
| A program's version (§11.9) | says the promise is a package's | nothing | little; the larger gap is P1 |
| `--case` | one case run | running a whole module | fair |

##### What I read

- **Whole:** both briefs; `language.md` §0 to §5.11, §6.1 to §6.3, §6.6, §6.9, §8.5, §9 and Appendix A; `library.md` E.21; `toolchain.md` lines 850 to 931 of §11.9.
- **Every changed sentence**, by a sentence diff of my own against `d44f8d42`, in all five files.
- **In part only** (changed sentences, not the section whole): §6.5, §6.10, §7, §8.4, §8.6, §8.7, Appendix F, §11 to §11.8, all of `shell.md`, all of `runtime.md`, and Appendix E and G but E.21.
- **Not at all:** Appendix B, the unchanged sections of the library, `citations.txt` past its first fifty lines. I read `terms.txt` whole.
- I did not read `report_p.diff` itself. I made the same diff by `git diff` and by sentences, which showed more. I read no log, plan or code.
- I left no process running, and removed the large diffs I made.

### K: the changed report, cold

#### Reader K, the cold reader: report on Ernest 1.0.0 at `d457b45e`

No finding below is one a first user is likely to meet; the rules of §2.5, §4.2 and §8.5 decided every case I built, and the clone did what they say. I found five small defects, thirteen matters of clarity, and one case the argument leaves out, which is no unsoundness.

Scratch: `P/scratch/K`. Every program was run with `CLONE/bin/ern`, one at a time, and all have exited.

##### Defects

**K1. §4.2 and §11.1 disagree on `Prelude` below the first segment.**
- Place: `report/language.md` §4.2 against `report/toolchain.md` §11.1.
- Quote: "Below the first segment a taken name is free" against "`Prelude` is refused at any depth".
- Wrong: `Prelude` is a taken namespace, so §4.2 alone makes `shop/prelude/x.ern` free. §4.2's later "No module … is named `Prelude`" does not cover a middle segment. Met by one who builds the case on purpose.
- Shown: `shop/prelude/x.ern` and `shop/prelude.ern` under `ern build .` both give `…: Prelude is the prelude's namespace, and no module's; give prelude another name`.
- Fix: §4.2, "Below the first segment a taken name but `Prelude` is free". No change for a user.

**K2. A doc example cannot show a value that ends in a space, `$ ` among them.**
- Place: `toolchain.md` §11.2 against `shell.md` §11.2.2.
- Quote: "The line an example ends in, and each line of its value, is read without the spaces and tabs it ends with."
- Wrong: the prompt keeps "the character after a `$` that would end it"; the example's value line does not. Met by a library author who documents a function that answers a space.
- Shown: a doc example `$ ` with `// => $ ` gives `Ex.pairs example 7: failed: expected $, got $ `.
- Fix: one clause in §11.2, as the prompt has it. It changes what a user sees: that example passes.

**K3. The shell prints a shadowed type under a name that now reads as a character literal.**
- Place: `shell.md` §11.2.6 and §11.2.7 against §2.5.
- Quote: "prints under the input that declared it: `$Input2.T`".
- Wrong: `$I` is now a character literal, and §11.2.6 does not say the name cannot be written. Met by a shell user who declares a type twice and types the printed type back.
- Shown: `type T = A`, `let a = A`, `type T = B`, `a` prints `A : $Input1.T`. Then `let b : $Input1.T = a` gives ``[letter-after-character] `n` cannot follow a character literal directly``.
- Fix: a sentence in §11.2.6 that the name is printed and never written, or a help at that refusal. The second changes a message.

**K4. E.28's example of `Invalid(text)` is not what `ern run` says of that file.**
- Place: `library.md` E.28.
- Quote: "`text` is in the words of `ern run` where it refuses the file (§11.2), `m.ern is not a compiled module`".
- Wrong: §11.2's words for `m.ern` are another refusal, and "is not a compiled module" is §11's, for a `.erc`. A builder must guess whether `Code.load` tests the name's ending. Met by a builder of a toolchain.
- Shown: `Code.load(Path("main.ern"))` gives `Left(Io.Invalid("main.ern is not a compiled module"))`; `ern run main.ern` gives `ern run: main.ern does not end in .erc; build it first: ern build main.ern`.
- Fix: write the example `m.erc` and cite §11, or say `load` does not test the ending. No change for a user.

**K5. A help writes `Int.toString(...)` where a `use` gives `Int` to another module.**
- Place: `toolchain.md` §11.5.
- Quote: "writes each name in its *shortest resolving form* where the error stands … A name no form reaches there is printed as a diagnostic prints a name".
- Wrong: the code the help writes names the user's function, and following it builds. Met by one who names a module after a standard one and `use`s it.
- Shown: `shop/int.ern` exports `toString` answering `"MINE"`. Under `use Shop.Int`, `let s : String = 5` has ``help: write `Int.toString(...)` ``, and `Int.toString(n)` there answers `MINE`. A hole `\{n}` still answers `5`.
- Fix: where no form reaches the function, leave the help out or name the `use` to drop. It changes a help.

##### Matters of clarity

**K6. A stale "too" in §11.5.** "…`Shop.Order is a type Shop keeps private`, under a `use` of `Shop.Order` too." The case can now arise only under a `use`. Shown: under the `use` the refusal comes; without it the type is `unknown type Order`. Fix: drop "too". No change.

**K7. A doc example's value over several lines leaves three guesses (§11.2).**
- An example that ends `// => [#(1,` then `// refused: type-mismatch`: both rules match. The clone reads a refusal: `expected the refusal type-mismatch, and it compiled`.
- After a bare `// =>`, "after one space" would give a leading space. The clone drops it.
- An empty `//` line gives two spaces: `expected [#(1, "n1"),  #(2, "n2")]`.
- Fix: a sentence for each. No change.

**K8. A module that names itself reads as depending on itself.** §11.1 "A module depends on each module a qualified name in its source names"; §4.1 forbids a cycle; §4.2 allows `Net.Http.parse` in `net/http.ern`. Shown: `shop/order.ern` naming `Shop.Order.parse()` builds. Fix: "another module". No change.

**K9. §8.5 names a member "where an operator resolves to it (§4.8)", and prefix `-` is §5.1's.** Shown: `let x = -D(1)` is evaluated after the binding `D.negate` reads, and a cycle through it is refused. The same paragraph says twice that a constant is not evaluated. It does not say what a function "depends on", nor that a local `fn`'s body counts as a lambda's does. Fix: add "or a prefix `-`", drop one of the two sentences. No change.

**K10. §4.2's help for a name unknown under a `use`.** "Where none stands at the root … the help writes after its `;` the name through that module." Whether the first clause still stands when no namespace stands at the root is a guess. Not shown.

**K11. Two pairs of helps have no stated order (§11.5).** For an unknown unqualified type, "write `Shapes.Shape`" against "write `Order.Order`; Order here is the namespace…". For a name unknown at the root, §4.2's "which hides the library Json" against "Supervisor here is the root's Supervisor". Not shown.

**K12. Appendix F has no entry for *closest*,** which §11.5 now defines in italics.

**K13. §6.9 says "A process the program spawns has no owner"** and next gives `Process.spawnOwned` an owner. Fix: "spawns with `spawn`".

**K14. §11.9 "A program's version promises what the program's own documents say."** The report does not tell a program from a package. It also nowhere says what a version of Ernest itself promises; §8.7 and §12.5 speak only of the floor and a patch. A maintainer decides.

**K15. Appendix I gives `pattern-hole` to §5.10, which has no sentence on a hole.** The rule is §2.5's "no literal" with Appendix A's `AtomPat`. Fix: a sentence in §5.10. Outside the diff.

**K16. `Status.Open` on the module's own `type Status` is `no module Status`, with no help.** §4.2 decides it. One from Rust or Elm writes it. Outside the diff.

**K17. E.21 "by its function's return too".** "Its" reads as the owned process's; it is the caller's.

**K18. §2.5's EBNF admits `"\{f("x")}"` and the prose refuses it.** The prose is explicit, so there is no guess. An unterminated string inside a hole is not named; the clone says `malformed-hole`.

##### Where the language made the work harder

**K19.** I wrote a `"` string inside a hole of a `"` string three times: `String.join(["a", "b"], ', ')`, `Path("a")`, `note("hole", late)`. Each was refused as `malformed-hole` with a help that names the fix. The message for ``fault(`x`)`` in a hole writes `` `fault("x")` ``, which that hole does not take.

**K20.** `"\{f($")}"` ends the string at the quote; `$\"` is the form. A raw string in a hole cannot hold the opening quote alone: `` `\"` `` is two characters.

**K21.** Interpolations nest two deep. In a hole of the inner one only a raw string stands.

##### Kept for a reason a later rule removed

- K6's "too".
- The error code `overqualified-name` now names one rule, `Prelude.x`. The name is from the removed shortest-form rule.
- §11.5, the prompt's help `` `Box` names Top.Box, by the session's `use`; `:forget Box` ends that `use` `` is now reached only by a one-segment `use Box` typed under a session `use Top.Box`. Not shown.

##### The three sections worked through

**§2.5.** Every case was decided by the sentence named.
- Each token kind in a hole runs: int, float, char, either string, raw string, bool, negation, tuple, list, bitstring, block, `if`, lambda called, update, selection, pipe, comparison, `match`, a `receive`, a nested interpolation ("A hole holds one expression").
- A `}` in a literal does not end the hole: `` `}` ``, `$}`, `${` ("the first `}` token").
- A quote in a quote, one level: `'say "hi"'`, `"don't"`.
- Two levels: the other quote or backticks; the same quote is `malformed-hole`; `\"` outside a literal is `illegal-character`; inside a literal it stands ("passed over").
- Three levels: backticks alone ("a quote that opened no interpolation around the hole").
- A hole in a pattern: `pattern-hole`.
- In a doc example and at the prompt: as in a file, and a line break in a hole asks for no more input.
- Not ended: a string at a line's end is `line-break-in-literal`, at the file's or the input's end `unclosed-delimiter`; a hole is `malformed-hole` at either; `$` is `empty-character`.
- `$ab`, `$a1`, `$a_`, `$\nx` are `letter-after-character`; `$\u{D800}` is `non-scalar-escape`; a comment in a hole is `a hole holds no comment`.
- `ern format` keeps `$ ` at a line's end and makes no pun in a hole.

**§4.2.** Every case was decided, from the file alone.
- One segment, a type: the module's, then the prelude's and what a `use` reaches. A constructor is never reached through a `use`.
- Two segments without a `use`: the root. In `shop/cart.ern`, `Order.parse` is the root's `order.ern`.
- Three segments: descent. `Acme.Shop.Price.format`, `Shop.Price.format` and `Price.format` name one function under the two `use`s.
- A library: `Json.encode` is the library's beside a source directory `json/`, and `Json.X.f` is the source's ("a directory hides nothing").
- The module itself: `Shop.Cart.total` and a private name so written build. `App.here` without a `use` is `no module App`, with ``help: write `here` ``.
- A type: never a namespace (K16).
- An outer directory: `use Acme.Shop` on a directory alone builds, and hides the root's `Shop`.
- Refused: `use Io`, `use Acme` (`shortens nothing`), a type or a constructor as target, a target that names nothing, two of one last segment, `use Shop.Price` under `use Acme.Shop`.
- Two modules that `use` each other and name nothing build. Two that name each other are a `module cycle`.

**§8.5.** One module of nineteen bindings ran in exactly the order "the first declared of those not yet evaluated whose dependencies all have their values" gives. A constant was never evaluated. Dependencies through a function called, a function only named, a lambda's body, a hole, `+`, `<`, `compare` and prefix `-` all held. Cycles through a hole and through `negate` are `cyclic-initializer`.

##### The argument

I found no step that breaks a claim. Four places are looser than the rules.

- **6.2, last paragraph.** "no value is sent to the process: a `send` would fix the variable to the type of what it sends." A send can fix it to a type that holds a free variable, and a value is then sent:
  ```
  fn start(f) = spawn(f)
  fn begin() : Unit = {
      let p = start(fn() = receive { _ -> Io.println("took one") });
      send(p, None)
  }
  ```
  It builds and prints `took one`. I1 holds, since `None` is a value of every `Option(b)`, as 6.1 says of `[]`. The paragraph does not say so.
- **Section 5**, "a member counting as named where it is supplied". §8.5 also counts where an operator resolves, and prefix `-` (K9).
- **6.2's list for `Never`** cites §6.2 and §3.11. `Process.spawnOwned`, `run` and `runEach` come under it by E.21, which it does not cite.
- **Section 7, *Code that crosses*,** did not change, and §8.7 and §12.7 did. Its sentences still match §12.7. The new rules only narrow what runs: a function lacked again, and a load that keeps nothing. I could not run this, having one node.

The other changed paragraphs follow from the sections they cite: the interpolation (a `receive` in a hole runs, left to right) and the alternatives. So do `<-` (one `τ₁` follows from "`rest` has the block's type"), the constants, `spawnOwned` as the spawn step and its end as a kill.

##### Sentences read twice

1. §2.5 "A quote that did open one stands in the hole only where it is passed over: `'say \"hi\"'`, `$\"`." Points back, and the example needs a hole around it.
2. §8.5 "The binding that a module evaluates next is the first declared of those not yet evaluated whose dependencies all have their values." Word order.
3. §8.7 "the peer lacks it again (§12.7), and links what crosses to what it holds by then." Two pronouns point back.
4. §12.7 "A function that an exchange brought, and that no other unit exports, is lacked where no unit that exports it reads a value for every binding of its reach." Two negations.
5. §4.2 "the help writes after its `;` the name through that module, the closest such module". Points back, with an apposition.
6. §6.9 "What the process started or opened so before the old run began lives on." The word "so".
7. E.1 "A program's argument or a variable's value is named by its place or its variable, and not written." Possessives, two ideas.
8. E.1 "`Truncated` is a read's, of a connection over TLS…". A possessive for a verb.
9. E.17 "…or to give up a lease on a file, which a file server takes on Linux." What takes what.
10. E.24 "says of its two values what it would say of them alone".
11. E.27 "a process of `spawn` may run on … A process of `spawnMonitored` runs `f` only after…". "A process of".
12. §11.2.6 "For `:doc` a module exports the name where it exports anything by it, and for `:browse`, which takes a module, none does."
13. §11.2.8 "finds it in the latest version in which each binding its reach names has its value, in the unit that version's code reads it from."
14. §11.2 "The value `v` goes on over the `//` lines that follow to the example's end, the text of each, without the spaces and tabs before it, after one space; it may begin on the first of them". Four ideas.
15. §11.2 "A module whose initializer faults has named no case, so where one did and no case ran, the job says the fault alone." "One did".
16. §11.5 "A literal is one of them only where the types leave it no `Int`."
17. §11.5 "It writes a tuple inside in the same way, and each other part as a call's argument is written below."
18. §11.9 "with each entry at the directory's top that is refused or holds one that is".
19. §10 "once each process that held the value has been collected, and has then waited or given way to another process".

##### What I read

- **Whole:** the two briefs; `report_k.diff`, `soundness.diff`, `unchecked.txt`, `edits.txt`, `report_k_sections.txt`; `docs/soundness.md`; `language.md` §0 to §9 and Appendices A and B; `toolchain.md` §11.1; `runtime.md` §12.7; `library.md` E.21.
- **In part:** `toolchain.md` §11.2 to "Under `--config-dir` the runs are one node", and §11.5 to "A parse error names"; `shell.md` §11.2.1 to the opening of §11.2.8; Appendix F, the changed entries and searches.
- **The diff's lines alone, not the section whole:** `library.md` E.0, E.1, E.5, E.9, E.17, E.18, E.20, E.23, E.24, E.27, E.28, G.2, G.6, G.7; `runtime.md` §10, §12.1, Appendix H; the rest of `shell.md`; `toolchain.md` §11, §11.4, the rest of §11.5, §11.6, §11.7, §11.9, Appendix I. The brief asked for each of these whole with what cites it, and I did not do that.
- **Not at all:** anything outside the report and the argument.
- **Not run:** two nodes, a reload, TLS, a terminal's keys, completion.

### N: the newcomer

#### Reader N, the newcomer: report on d457b45e

`CLONE` is `CLONE`. Every command below was run by me with `CLONE/bin/ern` and `HOME` under my scratch directory.

Overall: the guide taught me enough to write a 748-line program in six modules that built, passed its 22 test cases and ran. Most compiler messages told me the fix. The findings below are what remained.

##### Defects

**N1. A one-character `'a'` where a `Char` is wanted gets no help.**
1. Place: the compiler's `[type-mismatch]`; guide `guide/language.md:231` teaches `$a`.
2. Quote: `expected Char, found String`.
3. A first user from almost any other language writes `'a'` for a character. 1.0.0 makes that a string. The message does not name `$a`.
4. `let c = 'a'; Io.println(Bool.toString(Char.isDigit(c)))` printed:
   `s03.ern:3:43: [type-mismatch] the argument does not fit Char.isDigit: expected Char, found String`, with the label `Char.isDigit : (Char) -> Bool` and no help line.
5. Fix: add a help, "a character is written `$a`", where a string literal of one character meets `Char`. It changes what a user sees.

**N2. The guide's manifest names 0.11.0, and `ern` 1.0.0 accepts it.**
1. Place: `guide/language.md:3739` and `:3808` (§9.6).
2. Quote: `{"ernest": "0.11.0", "packages": []}`, "the least release of Ernest the package is written for".
3. 1.0.0 breaks 0.x programs on purpose, so no package is written for 0.11.0 and 1.0.0 both, except by luck. A first package author copies the line.
4. In a package directory, `ern build src` printed nothing and exited 0 with `"ernest"` set to `0.11.0`, `0.17.2` and `1.0.0`. With `1.0.1` it printed `ern build: package.conf: written for ern from 1.0.1, and this is ern 1.0.0-dev`.
5. Fix: write `"1.0.0"` in both manifests of §9.6. That changes the guide only. Whether a floor below the major should be refused is a question I cannot settle from what I read.

**N3. `[unknown-name]` helps for some guessed names and says nothing for others.**
1. Place: the compiler's `[unknown-name]`.
2. Quote: `unknown name Map.insert`.
3. A first user guesses names from another language. Some guesses get the right name, and their neighbors get nothing.
4. Got a help: `List.length`, `String.length`, `List.head`, `List.first`, `Int.parse`, `String.fromInt`, `List.concat`, `List.fold`, `Io.printLn`, `Io.print_line`, `show`. Got no help: `Map.insert`, `Map.lookup`, `Map.has`, `Map.foldLeft`, `Set.insert`, `Set.member`, `List.append`, `List.lenght`, `List.nth`, `String.concat`, `String.padLeft`, `String.substring`, `Option.unwrap`, `Option.getOrElse`, `toString`, `Process.self`, `Clock.time`.
5. Fix: give the nearest-name help, which `Io.printLn` already gets, to every module (`Map.foldLeft` to `Map.fold`, `List.lenght` to `List.size`), and a line for `insert`, `lookup` and `append`. It changes what a user sees.

**N4. The `[malformed-hole]` help does not fit a hole whose text holds the outer quote.**
1. Place: the compiler's `[malformed-hole]`; guide `:235`.
2. Quote: "a string in a hole takes the other quote, `'...'` in `"..."`; a raw string takes `\{` as written".
3. Met by one who joins with `", "` inside a hole. I had already taken another quote, a raw string. The help repeats the rule and does not say the fix.
4. ``Io.println("quoted: \{String.join(names, `", "`)}")`` printed `s18.ern:3:25: [malformed-hole]` with that help. `'\"hi\"'` in the hole built and printed `she said "HI"`.
5. Fix: add to the help "write the outer quote as `\"`, or bind the text with a `let` first". It changes what a user sees.

**N5. A wrong section reference.**
1. Place: `guide/language.md:731`.
2. Quote: "an address (§4), a reply (§5.1)".
3. §5.1 is Ping-pong. A reply is taught in §4.3, as line 434 says. A first reader follows it and finds nothing.
4. No program.
5. Fix: write `§4.3`. Text only.

**N6. A promise of §9.3 that §9.3 does not keep.**
1. Place: `guide/language.md:147`.
2. Quote: "the number of the session, which counts the sessions a node has had. In a plain shell the number is 1 (§9.3)".
3. §9.3 never mentions the number again. I never learned when it is 2. A first reader meets it on the shell's first line.
4. A search of the guide for "sessions a node" and "number of the session" finds line 147 alone.
5. Fix: say at line 147 when the number is more than 1, or drop the reference. Text only.

**N7. `:browse` writes one type two ways in one listing.**
1. Place: the shell's `:browse` of a module of mine.
2. Quote: `type alias Table.Table = Map(String, Route)` beside `Table.own(name : String) : Map(String, Table.Route)`.
3. A user copies `Route` from the first line and it is unknown at the prompt. Met by a first user who browses a module of their own.
4. `:load Net.Table`, `use Net.Table`, `:browse Net.Table` printed both lines.
5. Fix: write the right-hand side of a type line as a caller writes it. It changes what a user sees.

##### Clarity

**N8. The README's first session cannot be followed from the README.**
1. Place: `README.md:20-53`, and `:149`.
2. Quote: "`> :load Counter` / `Counter, compiled from counter.ern`".
3. The text never says to save the counter as `counter.ern`, nor where. The two directories and the start of `foo` come a hundred lines later, or in the tour. A first user who types what is shown gets nowhere.
4. I followed it with the four forms of line 149 and a guess at the file name: `ern config` four times, `ern run --config-dir foo`, then the three inputs. It printed `far : Address(Counter.CounterMsg)` and `Some(5) : Option(Int)`. So the example is right, and only the way in is missing.
5. Fix: add "saved as `counter.ern` in the directory the shell starts in" and move the four commands above the transcript. Text only.

**N9. The README opens on what Erlang lacks.**
1. Place: `README.md:13`.
2. Quote: "It exists for two things Erlang does not quite give:".
3. A reader who knows another language and not Erlang cannot weigh either bullet. The second, on versions of a module, means little without Erlang's purge.
4. No program.
5. Fix: say what Ernest does first, "A process started on another node brings its code along", and Erlang after. Text only.

**N10. What the README told me too little of.**
1. Place: `README.md:15`, `:40`, `:80`, `:97`, `:103`.
2. Quotes: "Code is known by its hash"; "session 1"; "a process's end arrives as a message from a monitor"; "Ernest is young."; "needs a kernel of 5.3 or later".
3. A first reader. The hash is of what? `Right`, `Left`, `Some` and `None` are used with no word that they are the cases of two types. `peer` and `monitor` are never said. The kernel gets no reason. Windows is not named at all. "Young" does not say whether anyone runs it. On Debian 13 the reader must build OTP 29 from source first, which the README says honestly, and it put me off.
4. No program.
5. Fix: a clause each, and "not Windows" if that holds. Text only.

**N11. §2.2 relies on words taught five chapters later.**
1. Place: `guide/language.md:279-283`.
2. Quote: "`compare` and `negate` after the dot of a member's name, and those two and `show` after the dot of a requirement".
3. `derives`, member, requirement and bitstring segment are taught in §2.5, §7.2, §7.3 and §8.7. I was lost here, in the section on `let`.
4. No program.
5. Fix: keep the reserved words here, and move the three bullets to §7.3. Text only.

**N12. Three rules are named by number, with nothing of what they say.**
1. Place: `guide/language.md:602`, `:1672`, `:2259`.
2. Quotes: "Admission rule 2 of report Appendix E.0 gives a published specification to a library"; "shape rule 8"; "shape rule 6".
3. A first reader does not know what an admission rule or a shape rule is. Line 602 I could not parse at all.
4. No program.
5. Fix: say the rule in the guide's own words and keep the reference. Text only.

**N13. Code and words used before the text says what they are.**
1. Places: `guide/language.md:1517` (`///`, explained at 2259); `:1472` (`adapted`, explained in §5.5, and `let came <- Process.run(...); came`, never explained); `:3022` (`Io.log`, explained at 3094). And `:2233` ("Directory mode", never explained); `:867` ("1 MB or more is queued for that node", in §4.1, before a reader has nodes); `:438` ("the runtime's exact equality").
2. Quote: "Directory mode compiles the modules in the order their dependencies need".
3. A first reader. Each is small. Together they are where I stopped and searched.
4. No program.
5. Fix: a clause at each first use. Text only.

**N14. The guide does not say whether a message sent at a `Restarted` reaches the new run.**
1. Place: `guide/language.md:2035` and `:2091`.
2. Quotes: "The new run begins with an empty mailbox"; "The `Restarted` reaches the watcher before anything the new run sends".
3. Met by one who builds a protocol on restarts. My routers send the restarted neighbor its link again when they read `Restarted`. If the restart emptied the mailbox after that send, the link would be lost.
4. My test "a router that faults runs anew and learns its routes again" passed on every run, 8 runs in a row. I could not show a loss.
5. Fix: one sentence, "what a watcher sends after it reads `Restarted` reaches the new run", if it holds. Text only.

**N15. Three things I wanted and did not find in the guide.**
1. Places: `guide/language.md:179` (`Os.exit`), `:237` (`String.padStart`), `:1929` (the fault's line).
2. Quote: "`String.padStart` lays text out in columns."
3. A first user. (a) `Os.exit` has every type, `(Int) -> a`, as `fault` has, but only `fault` is said to. I guessed, and it built. (b) `padStart` and `padEnd` take a third argument, the pad, which no line shows. (c) Nothing says how to tell which of several processes spawned at one site a fault's line names.
4. `:type Os.exit` printed `Os.exit : (Int) -> a`. `String.padEnd(destination, 6)` printed `[argument-count] String.padEnd takes 3 arguments, not 2`. My five routers all fault as `the process <process.163> of Net.Router.start:35`.
5. Fix: a clause for each. Text only.

**N16. The guide is long where a first program needs least.**
1. Place: `listings/lengths.txt`; `guide/language.md` §8, §9.6.
2. Quote: "45349 guide/language.md:9"; "11481 ... ## 8. Cross boundaries"; "2450 ... ### 9.6 Packages".
3. §8 is a quarter of the guide, more than §2, §3 and §4 together (10504 words). Only two places tell a first reader what may wait (lines 789 and 2897). I wrote my whole program from §1 to §7.
4. No program.
5. Fix: a line at the head of §8 that says which parts a first program on one node can pass over. Text only.

**N17. One sentence on bindings I could not follow.**
1. Place: `guide/language.md:295`.
2. Quote: "So a binding that names a later one waits for it, and no other binding moves."
3. A first reader. "Moves" from where?
4. No program.
5. Fix: give a two-line example. Text only.

**N18. Two places open on what is absent before what Ernest does.**
1. Places: `guide/why.md:191`; `guide/language.md:3999`.
2. Quotes: "There is no shared secret, no port mapper and no mesh. The distribution as Erlang sets it up assumes a trusted network"; "There is no `hibernate`."
3. In why.md the list of absences and Erlang's assumptions come before "A node's `ernest.conf` lists the peers it knows". The line on `hibernate` says nothing of what Ernest does. The other comparisons I read, with Gleam and OTP, say Ernest's part first.
4. No program.
5. Fix: move "A node's `ernest.conf` lists..." up; give `hibernate` a clause or drop it. Text only.

**N19. Bare appendices.**
1. Place: `guide/language.md:3369`, `:3466`, `:4060`.
2. Quote: "shown with shorter documentation in Appendix D".
3. The guide has no appendix. These are the report's. A first reader looks in the guide.
4. No program.
5. Fix: write "report Appendix D". Text only.

##### Where the language made the program harder

**N20. Every request needs a hand-written client function.** A named-field constructor is no function, so each call is `Address.callForever(quiet, fn(reply) = Watch(=name, =process, =reply))`. I wrote four such wrappers (`net/quiet.ern`, `net/router.ern`). It is one form repeated at site after site.

**N21. Another module's constructor is always written with the module's name.** `Table.Route(cost = 12, via = "a")`, `Router.Arrived(=hops)`, `Topology.Link(=left, =right, =cost)`, in patterns and in expressions. `use` brings in no name. My tests in `report.ern` and `net/router.ern` are noisy with it. I expected a way to name a constructor once.

**N22. A process has no name of its own.** Five routers share the site `Net.Router.start:35`. The fault's line says `<process.163>`, which no reader can turn into "router e". I printed lines of my own to say which.

**N23. A program cannot ask whether other processes are idle.** I wrote `net/quiet.ern`, 113 lines of counting, to know when the routers had settled. `Test.reaches` does this for a test alone. The runtime already knows when every process waits.

**N24. `if` has no form without `else`.** `if always || table != state.table then tell(...) else Unit;` and `if Quiet.await(...) then Unit else Io.println(...)`. The guide's own code writes it at line 1147.

**N25. An alias disappears wherever a type is printed.** I named `Table.Table` for my readers. `ern doc` prints `Routes(Reply(Map(String, Net.Table.Route)))` and `:browse` prints `Map(String, Table.Route)`. The guide says so (§2.3), and I still expected the documentation to keep the name.

**N26. The one layout pushes a callback far right.** `ern format` wrote `List.filterMap(links,` and then the lambda's `if` chain from column 24. A lambda whose body is a `match` or a block stays at the left. To keep an `if` body readable I would name the function.

**N27. No `let` takes three known elements from a list.** Three tests wrote `match row(quiet) { [a, b, c] -> ... | _ -> Test.Failed("no row") }`. Partly my design: a tuple would have served.

**N28. Maps have no literal.** `Map.fromList([#("a", ...), #("b", ...)])` is most of my test data.

##### Names I could not have predicted

- `Process.run`, `Process.runEach`: I expected `Process.compute`. `Peer.compute` is the same operation on a peer, so one operation has two verbs.
- `Unknown` of `Reason`: it means "had ended before `monitor` was called". I expected `Gone` or `AlreadyEnded`.
- `Io.show`: the requirement is `a.show`, and it does no I/O. I expected `show(x)`. The compiler's help for `show` exists, so others guess it too.
- `Io.errorText`: the library's rule says a conversion is a `toX`. I expected a `toString`.
- `Either`, `Left`, `Right`: I expected `Result`, `Error`, `Ok`. `Left` does not say failure.
- `Clock.alarm`: I expected `Clock.after` or `Clock.timer`. An alarm elsewhere names a time of day, and this takes a delay.
- `demonitor`: I expected `unmonitor`. It is Erlang's word.
- `Os.getEnv`: the one `get` prefix and the one abbreviation beside `Os.arguments` and `Os.workingDirectory`. I expected `Os.variable`.
- `adapted`: I looked for `Address.map` or `Address.adapt`.
- `Tcp.give`: I expected `Tcp.transfer`.

Predicted right, unseen: `List.indexed`, `List.unique`, `Map.keys`, `Map.forEach`, `Map.isEmpty`, `Map.size`, `String.padEnd`, `Either.andThen`, `Map.contains`.

##### Kept for a reason a later rule removed

- **`"ernest": "0.11.0"`** in §9.6's manifests (N2): a floor from before the break.
- **`*Since 0.x.0.*`** in the library's documentation and in `Shift-Tab` (`guide/language.md:3702`, "the release it appeared in"). `:doc Process.runEach` prints `*Since 0.14.0.*`, `:doc Map.fold` prints `*Since 0.4.0.*`. Its use is to choose a manifest's floor. After 1.0.0 no floor below 1.0.0 means anything, so every such line tells a 1.0.0 user nothing. This is my reading; I did not read the report.
- **"Directory mode"** (`guide/language.md:2233`): a term the guide uses once and defines nowhere, which reads as left from an earlier text.
- **A candidate only:** `guide/language.md:2251`, "A `use` also reaches the type that its target names". Beside `Order.Order` it reads as a second way to write a type. I could not tell from the guide what it is kept for.

##### The mistakes I made, with the messages

Made while writing:
1. Exercise 5.7(b): `spawnMonitored(...)` as a statement. `[discarded-value] ... expected Unit, found Address(a)`, help `` `let _ = ...` discards it on purpose``. The help told the fix.
2. `Map.map(fn(route) = route.cost)`. `[type-mismatch] ... a function of 1 argument where one of 2 was expected ((String, Route) -> w against (a) -> b)`. No help line; the label with `Map.map`'s type told the fix.
3. `String.padEnd(destination, 6)`. `[argument-count] String.padEnd takes 3 arguments, not 2`, help ``this one lacks `pad : String` ``. Told the fix.
4. `" "` inside a hole of a `"..."` string. `[malformed-hole]`, help "a string in a hole takes the other quote". Told the fix.
5. I named a function `kill` and called the prelude's inside it. `[argument-count] kill takes 2 arguments, not 1`, label "kill here is this module's value, and the prelude's is Prelude.kill". The label told the fix. The help line, "there is no partial application", was beside the point.
6. A slip of logic: the demo printed `router c does not answer`, since I left the killed router in the map. No message, rightly.
7. `ern format --check .` refused all six files as first written, and each line named the command that lays the file out.

Tried on purpose, 18 small files in `slips/`: `if` without `else`, assignment, `return`, `+` on strings, a tuple's `.0`, `x -> ...`, two clauses, `==` on addresses, a missing case, positional call of named fields, a record in a hole, a `receive` with no mailbox. Each told the fix. The exceptions are N1, N3 and N4.

Two messages I want to praise: the deadlock report on a planted bug (`Main.main faulted: deadlock`, then `Net.Quiet.await:43 on Net.Quiet.start:26`, `1 process of Net.Quiet.start:26 waits in Net.Quiet.count:46`, `5 processes of Net.Router.start:35 wait in Net.Router.route:44`), and the `Prelude.kill` label.

##### The program

- Path: `P/scratch/N/routes`
- 748 lines in six modules: `Main` (`main.ern`, 176), `Report` (`report.ern`, 55), `Net.Quiet` (`net/quiet.ern`, 113), `Net.Router` (`net/router.ern`, 216), `Net.Table` (`net/table.ern`, 101), `Net.Topology` (`net/topology.ern`, 87).
- What it does: a distance-vector routing network, a process for each router. Routers tell their neighbors what they reach, with split horizon and an infinity of 16. A counting process answers once the network is quiet. `main` builds a network from text (built in, or a file named on the command line), prints each table in columns, and sends a packet that reports its path. Then it faults router `e` on purpose, which restarts in place under `restarting` and learns its routes again through `monitorRestarts`. Then it kills `c`, and the others route around it. `--main console` obeys lines of input: `table a`, `send a d`, `fault e`, `kill c`, `quit`.
- It built (`ern build --build-root build .`, status 0). `ern test build` printed `22 cases, 0 failed`, doc examples included. `ern run build/main.erc` ran with status 0 and ended `a packet for d arrived by a -> e -> d, 2 hops` and `a packet for c was dropped at a, having passed a`. The console ran too; four faults of one router within five seconds ended it at the restart limit, as §6.5 says. `ern format --check .` passes.

Other directories under `scratch/N`: `ex` and `ex2` (the exercises), `slips`, `readme` (the README's session), `pkg`, `trap`, `dead` (the planted deadlock), `fmt`. All are small. The one node I started, `foo`, I stopped with `ern stop --config-dir foo` and checked by its process number. No process of mine is left.

##### What I read

- Whole: `CLONE/README.md`; `CLONE/guide/language.md`, all 4062 lines, in ranges; `CLONE/guide/why.md`; `CLONE/guide/faq.md`; both briefs; `listings/lengths.txt` and `listings/terms.txt`.
- The exercises: I ran §1.5, §2.11, §3.6, §4.8(c), §5.7(b), §6.7, §7.4(c) and §8.10, and each agreed with §12. §4.8(a) and (b), §5.7(a), §7.4(a) and (b) I answered by reading only.
- In part, through `ern` alone: `:help`, `:browse` of `Io`, `Process`, `Float` and my own modules, `:doc` of about a dozen names, `ern --help`, `ern doc` of two of my modules.
- Not at all: the report, the log, the plan, the proposals, `CHANGES.md`, the tour, the style and deployment guides, the toolchain's code, the library's sources, the examples, the 0.17.2 installation, and any other reader's work.
- Not tried: two nodes beyond the README's session, sockets, foreign code, `ern install` (the clone refuses it, as §9.6 says), the shell at a real terminal with its keys and completion.

### F: the first reader

#### Reader F, the first reader: report

Every mark below is a matter of clarity. Each is met by a first reader (the rows of deployment §7 by an operator). None has a program that shows it, and I ran none. Each fix changes only the text of the page. Paths are under `CLONE` = `CLONE`. Rules are named as `docs/writing.md` names them.

##### Matters of clarity

**F1. `guide/language.md:295`**
"A module evaluates next the first declared of those bindings whose references all have their values. So a binding that names a later one waits for it, and no other binding moves."
Read three times. The adverb and the object are out of order ("evaluates next the first declared of"), and "moves" has nothing it moves from. Rule: *Keep normal word order*; *Name the thing again*.

Rewrite: "A module evaluates one binding at a time. It takes the first declared of the bindings whose references all have their values. So a binding that names a later binding waits for that binding, and every other binding keeps its declared place."

**F2. `guide/language.md:1422`**
"A program that stops a process, and goes on once it has ended, watches it before it sends the message. The process may have ended already, and `Address.callForever` of it would fault (§4.5). Its `Down` comes in either case, and no time is given:"
Three "it" with two referents in the first sentence. "The message" is not yet named. "Either case" leaves the two cases to the reader. "No time is given" has no actor. Rule: *Name the thing again*; *The actor is the subject*.

Rewrite: "A program that stops a process, and goes on once the process has ended, monitors the process before it sends the stopping message. The process may have ended already, and an `Address.callForever` to an ended process would fault (§4.5). The `Down` comes whether the process had ended or not, and the wait is given no timeout:"

**F3. `guide/language.md:2039`**
"A process that has a helper, a reader of its socket for one, starts it with `Process.spawnOwned(f)`. It is `spawn(f)`, but the helper is killed when the process that started it ends or restarts, as a socket is closed, so none is left behind. The helper's own end does nothing to that process, which monitors the helper where it must know (report Appendix E.21)."
"For one" reads as a count before it reads as "for example". "It" is the helper, then the function. "None" and "must know" leave their objects out. Rule: *Name the thing again*.

Rewrite: "A process that has a helper, such as a reader of its socket, starts the helper with `Process.spawnOwned(f)`. `Process.spawnOwned(f)` is `spawn(f)`, but the helper is killed when the process that started it ends or restarts, as a socket is closed, so no helper is left behind. The end of the helper does nothing to the process that started it. That process monitors the helper where it must know of the helper's end (report Appendix E.21)."

**F4. `guide/deployment.md:397`** (a paragraph that grew)
"A child of a `Supervisor` is back on its old code at a sibling's fault too, where the group's strategy restarts it with that sibling. Such a service takes new code as a new service, started when the new build's binding is evaluated."
"At a sibling's fault" hides the verb. The new sentence stands between "A service under `restarting`" and "Such a service", so the pointer now lands on the supervisor's child. Rule: *Keep the verb a verb*; *Name the thing again*; *Rereading*.

Rewrite: "A child of a `Supervisor` goes back to its old code when a sibling faults too, where the strategy of the group restarts the child with that sibling. A service that the runtime restarts takes new code as a new service, started when the new build's binding is evaluated." If only the first kind was meant, write "A service under `restarting`".

**F5. `guide/language.md:3938`**
"`ern install` holds it to every rule that `ern unpack` holds an archive to but the digest's, so a fault in it is found here and not by the first user. Of an archive without a fault it says nothing:"
"To but the digest's" stacks two prepositions before a possessive with no noun. "Fault" has meant a process's failure since §6.3. The last sentence opens with its object. Rule: *One possessive to a phrase*; *Keep normal word order*.

Rewrite: "`ern install` checks the archive against every rule that `ern unpack` checks, except the rule of the digest. What is wrong with the archive is therefore found here and not by the first user. `ern install` says nothing of an archive with nothing wrong:"

**F6. `guide/language.md:2245`**
"Without a `use`, `Order` there is `order.ern` at the root. Where none stands, the refusal says what to write, ``help: write `use Shop.Order`, and `Order` then names it``."
"None" can be no `use` or no `order.ern`. "The refusal" comes before anything is refused. Rule: *Name the thing again*.

Rewrite: "Without a `use`, `Order` in `shop/cart.ern` is `order.ern` at the root. Where the root holds no `order.ern`, `Order.parse` is refused, and the refusal says what to write, ..."

**F7. `guide/language.md:2249`**
"A `use` brings in nothing that the module declares, so `parse` alone means nothing of `Shop.Order`."

"A `use` hides the module of its last segment at the root: under `use Shop.Io`, the standard library's `Io` is out of the module's reach."

"Report §4.2 has the rest, a directory as a target among it."
"The module" is the module that writes the `use` in the sentences around, and the module the `use` names here. "The module of its last segment at the root" chains three links. "Among it" stopped me. Rule: *Name the thing again*; *One possessive to a phrase*.

Rewrite: "A `use` brings in nothing that its target declares, so `parse` alone means nothing of `Shop.Order`."

"A `use` hides the module at the root that has the name of its last segment: under `use Shop.Io`, the module that writes the `use` cannot reach the standard library's `Io`."

"Report §4.2 has the rest, such as a `use` whose target is a directory."

**F8. `guide/deployment.md:202`, `:204`, and the row at `:414`**
"A node writes each of three lines as soon as its event first happens: that line, the refusal for a key no peer has, ..."

"The first one after those 60 seconds is written at once again."

"It writes the line again for another reason, or once the peer has connected in between."
"That line" points back over a paragraph break. "The first one" names no noun. "In between" has no two ends. Rule: *Name the thing again*; *Keep normal word order*.

Rewrite: "A node writes each of three lines as soon as its event first happens: the line for a closed connection above, the refusal for a key no peer has, ..."

"After those 60 seconds the node again writes the line at once for the first such event."

"It writes the refusal again where the reason is another, or where the peer has connected since the node last wrote it."

**F9. `guide/language.md:1452`**
"A process that answers and lives on sends its answer to an adapted address (§5.5), and one `receive` takes the answer or the `Down`, whichever comes first. That wait stands in a process of its own here, by `Process.run`. What comes second is then sent to a process that has ended, and is dropped. In the mailbox of `main` it would stay, and the next such wait, for another process, would take it for its own:"
The first sentence does not say whose `receive`. "By `Process.run`" trails. The last sentence opens with its place and uses "it" twice. Rule: *The actor is the subject*; *Keep normal word order*.

Rewrite: "... and one `receive` of the asking process takes the answer or the `Down`, whichever comes first. Here `Process.run` runs that wait in a process of its own. Whichever of the two comes second is then sent to a process that has ended, and is dropped. In the mailbox of `main` the second message would stay, and the next such wait, for another process, would take that message for its own:"

**F10. `guide/language.md:915` to `:922`** (a list that grew)
"The definition that the spawn is written in fixes `n`, or leaves it for each call to fix:" The lead names one actor. The four bullets name four others: the first `send`, a call, the process, an annotation.
`:919`: "`fn standIn(...)` answers its own address or a new process's, so the two addresses have one type. It is a `(Bool) -> Address(a) receiving a`..." A function has no address, and the possessive hangs.
`:922`: "Where nothing fixes it by the end of that definition, ..." "It" points back over the list.
Rule: *Rereading*; *One possessive to a phrase*; *Name the thing again*.

Rewrite: "Within the definition that the spawn is written in, one of these fixes `n` or leaves `n` for each call to fix:"

"`fn standIn(...)` answers the address of the process that runs it or the address of a new process, so the two addresses have one type. `standIn` is a `(Bool) -> Address(a) receiving a`..."

"Where nothing fixes `n` by the end of that definition, or of the input at the prompt, and the definition does not leave `n` to its calls, ..."

**F11. `guide/language.md:3256` and `:3270`**
"An adapted address (§5.5) that takes a function of the state alone gets the state out after the message type has changed:" The address is the subject of "gets the state out", which a program does.
"`stateOf` sends a function that answers the total and returns, which ends the old counter." "Returns" reads first as `stateOf` returning.
Rule: *The actor is the subject*.

Rewrite: "Through an adapted address (§5.5) whose message is a function that takes the state alone, a program gets the state out after the message type has changed:"

"`stateOf` sends a function that answers the total and then returns, and that return ends the old counter."

**F12. `README.md:97`**
"From 1.0.0 on, a release that refuses a program the last one accepted, or changes what it does, steps the major number. A defect mended to do as the report says does not."
"The last one" and "it" point at two things. The second sentence drops its verb, and makes the defect do what the report says. Rule: *Name the thing again*.

Rewrite: "From 1.0.0 on, a release steps the major number where it refuses a program that the release before it accepted, or changes what such a program does. A release that mends a defect, so that Ernest does as the report says, steps no major number."

**F13. `guide/deployment.md:154`**
"No function of Ernest's answers the limit, and the host's shell does. A server that is told how many connections to take compares the two at its start:"
"Answers the limit" reads as replying to it. "And" stands where a contrast is meant. One of "the two" is two sentences back. Rule: *Name the thing again*; *Keep the verb a verb*.

Rewrite: "Ernest has no function that returns the limit, but the host's shell gives it. A server that is told how many connections to take compares that number with the limit when it starts:"

**F14. `guide/deployment.md:164`**
"`setpriv` of util-linux drops it before it starts the program, with the program and its arguments after the two options:"
Two "it", one the capability and one `setpriv`. Rule: *Name the thing again*; *One idea to a sentence*.

Rewrite: "`setpriv` of util-linux drops the capability and then starts the program. The program and its arguments follow the two options:"

**F15. `guide/language.md:2858`**
"A program that picks a peer as soon as the program starts first asks each peer that its configuration lists."
"Starts first asks" reads as one run of verbs. Rule: *Keep normal word order*.

Rewrite: "Where a program picks a peer as soon as it starts, the program first asks each peer that its configuration lists."

**F16. `guide/language.md:2323`**
"`Test.reaches([worker], check, 1000)` gives `check` a list, the status of each process listed as `Process.status` reads it (§5.2), at the call and each time the worker stops running."
"Listed as `Process.status` reads it" reads as one phrase. Rule: *One idea to a sentence*.

Rewrite: "`Test.reaches([worker], check, 1000)` gives `check` a list that holds the status of each process in `[worker]`, as `Process.status` reads that status (§5.2). `check` gets the list at the call and each time the worker stops running."

**F17. `guide/language.md:2303`**
"A long `v` goes on over the `//` lines after it, each joined to it by one space, or begins on the line after a `// =>`."

"An example with neither is reported `compiled` where it compiles."
"It" is the line, then `v`. "Neither" lost its two after the new sentence came between. Rule: *Name the thing again*; *Rereading*.

Rewrite: "A long `v` goes on over the `//` lines after the `// =>` line, and each such line is joined to `v` by one space. A long `v` may instead begin on the line after a `// =>`."

"An example with neither a `// =>` nor a `// refused:` line is reported `compiled` where it compiles."

**F18. `guide/language.md:1937`**
"Beneath a fault's line `ern run` writes the fault's trace: where the fault arose, one line for each *frame*, a call in progress, the innermost first."
Four phrases hang on one colon, a gloss among them. Rule: *One idea to a sentence*.

Rewrite: "Beneath a fault's line `ern run` writes the fault's trace, which shows where the fault arose. The trace has one line for each *frame*, a call in progress, and the innermost frame comes first."

**F19. `guide/language.md:1547`** (42 words)
"The listing names each process's *frame*, the call it is in (§6.3), its queued messages, the callee of each call and how long that call has waited, and writes a line for each cycle of calls with no time limit (report §11.2)."
The gloss "the call it is in" reads as a second item of the list. Rule: *One idea to a sentence*; *A gloss alone is a definition* (here a gloss inside a list).

Rewrite: "The listing names the *frame* of each process, which is the call the process is in (§6.3), and the messages queued for the process. It names the callee of each call and how long that call has waited, and it writes a line for each cycle of calls with no time limit (report §11.2)."

**F20. `guide/deployment.md:325`**
"After `in` stands the frame the process is in, and where messages wait in its mailbox their count, `, 1 message queued`."
Verb before subject, then a clause with no verb. Rule: *Keep normal word order*.

Rewrite: "After `in`, the listing gives the frame the process is in. Where messages wait in the mailbox of the process, the listing then gives their count, `, 1 message queued`."

**F21. `guide/language.md:3620`**
"A far end that sends a byte now and then would hold a reader that gave `ms` to each read for as long as it liked."
A clause inside a clause, and "it" three nouns back. Rule: *Old information comes first*; *Name the thing again*.

Rewrite: "Had the reader given `ms` to each read, a far end that sends a byte now and then would hold the reader for as long as the far end liked."

**F22. `guide/language.md:3626`**
"A read answers `Left(Io.Closed)` where it said so, and `Left(Io.Truncated)` where the connection ended without it, as when someone on the network cut it. The second does not prove a cut: ..."

"So a message carries its length or a mark that ends it, and the program knows by that, not by the end of the connection, that the message is whole"
"It" is the far end, the saying and the connection in turn. "The second" and "by that" point back. Rule: *Name the thing again* ("the latter" in other words).

Rewrite: "A read answers `Left(Io.Closed)` where the far end said that it was done. A read answers `Left(Io.Truncated)` where the connection ended and the far end had not said so, as when someone on the network cut the connection. `Left(Io.Truncated)` does not prove a cut: ..."

"So a message carries its length or a mark that ends it. The program knows by the length or the mark, not by the end of the connection, that the message is whole"

**F23. `guide/language.md:3622`** (37 words)
"Bytes the far end sends as the socket ends reset the connection too, so a program whose far end may send reads until a read answers `Left(Io.Closed)`, or `Left(Io.Truncated)` over TLS, before it closes (report Appendix E.18)."
"May send reads until a read" reads as one run. Rule: *One idea to a sentence*.

Rewrite: "Bytes that the far end sends as the socket ends reset the connection too. So where the far end may send, a program reads until a read answers `Left(Io.Closed)`, or `Left(Io.Truncated)` over TLS, and closes only then (report Appendix E.18)."

**F24. `guide/language.md:2774` and `tour/README.md:546`**
Guide: "Otherwise the compute answers `Left(Io.NotLoaded(text))`, and the peer says on its standard error what it lacked, in the same words, with `here` for the peer."
Tour: "... answers `Left(Io.NotLoaded("the binding $Session1.below has no value on the peer foo"))`, with the peer that the compute fell on. That peer says so on its terminal too, with `here` for its name."
"The same words" names no other words. "With the peer" and "with `here` for" hang. Rule: *Name the thing again*.

Rewrite, guide: "Otherwise the compute answers `Left(Io.NotLoaded(text))`. The peer says on its standard error what it lacked, in the words of `text`, and its line says `here` where `text` names the peer."

Rewrite, tour: "... answers `Left(Io.NotLoaded("..."))`, which names the peer that the compute fell on. That peer writes the same words on its terminal, with `here` where the answer names the peer."
`guide/language.md:3692` says the same thing clearly.

**F25. `guide/faq.md:19`**
"Alone where a type is written, `Order` then names a type `Order` that `shop.ern` exports (the guide's §7.1)."
The sentence opens with its condition. It follows "brings in none of the module's names" and seems to take that back. Rule: *Keep normal word order*; *Old information comes first*.

Rewrite: "Under that `use`, an `Order` that stands alone where a type is written names a type `Order` that `shop.ern` exports (the guide's §7.1)."

**F26. `guide/language.md:2251`** (37 words)
"`use Shop.Order` then reaches that type too: `Order` alone where a type is written, as in `let order : Order`, names the type of `shop.ern`, unless the module with the `use` declares an `Order` of its own."
Two ideas on one colon. Rule: *One idea to a sentence*.

Rewrite: "`use Shop.Order` then reaches that type too. `Order` alone where a type is written, as in `let order : Order`, names the type `Order` of `shop.ern`, unless the module with the `use` declares an `Order` of its own."

**F27. `guide/language.md:1842`**
"A caller that acts on which step failed is given a type of the program's own, `type Error = Unread(Io.Error) | NotANumber(String)`, and the step then takes the constructor in place of `Io.errorText`."
"Is given a type" has no actor, and "the step" and "the constructor" are each one of several. Rule: *The actor is the subject*; *One idea to a sentence*.

Rewrite: "Where a caller acts on which step failed, the block fails with a type of the program's own, `type Error = Unread(Io.Error) | NotANumber(String)`. A step then takes a constructor of that type in place of `Io.errorText`."

**F28. `guide/language.md:3660`** (a bullet that grew)
"Every `.ern` file under the directory is a module. One that is data, as a program's input or a template is, stands in a directory whose name begins with a dot, `src/.data`, which `ern build`, `ern doc` and `ern format` pass over (report §11.1)."
The second sentence seems to take back the first, and "stands" hides an instruction. Rule: *One idea to a sentence*; *Name the thing again*.

Rewrite of the second: "Put an `.ern` file that is data, such as a program's input or a template, in a directory whose name begins with a dot, `src/.data`. `ern build`, `ern doc` and `ern format` pass over such a directory (report §11.1)."

**F29. `guide/language.md:606`**
"An `Option` and an `Either` are no containers: each has `map`, `andThen`, `withDefault` and `forEach`, a few such as `Option.isSome` and `Either.mapLeft` beside them, and a `match` does the rest."
"A few" has no noun, and the phrase breaks the list. Rule: *One idea to a sentence*.

Rewrite: "An `Option` and an `Either` are no containers. Each has `map`, `andThen`, `withDefault` and `forEach`, and a few more functions such as `Option.isSome` and `Either.mapLeft`. A `match` does the rest."

**F30. `guide/language.md:233` and `:235`** (a paragraph that grew)
"A text that holds one quote is written between the other, `'say "hi"'`. Its escapes include ..."

"A hole writes a value's text into the string: ..."
"One quote" reads as one character, and the example holds two. "Its" pointed at the `String` before the new sentence came between. "A hole" opens its paragraph as a known word, and "the string" has none before it. Rule: *Name the thing again*; *Rereading*.

Rewrite: "A text that holds quotes of one kind is written between quotes of the other kind, `'say "hi"'`. A string's escapes include ..."

"A *hole*, `\{count}`, writes a value's text into its string: ..."

**F31. `guide/language.md:789`**
"The next two rules matter once a program has processes (§4), and a first reading may pass over them."
The paragraph holds two rules and the next paragraph a third. I could not tell where "two" ends. Rule: *Name the thing again*.

Rewrite, if the two are this paragraph's: "The two rules of this paragraph matter once a program has processes (§4), and a first reading may pass over them."

**F32. `guide/language.md:3371`**
"`Foreign.toString` takes a binary alone. Much of Erlang answers text as a list of characters, `io_lib:format/2` among it, and a second binding makes a binary of such an answer:"
"A binary alone" reads as one argument. "Among it" stopped me. "Binding" has meant a `let` since §2.2, and here it is a `foreign fn`. Rule: *Keep normal word order*; *Name the thing again*.

Rewrite: "`Foreign.toString` takes only a binary. Much of Erlang answers text as a list of characters, as `io_lib:format/2` does. A second `foreign fn` makes a binary of such an answer:"

**F33. `guide/language.md:3489`**
"A word stands in a `utf` segment as a string literal, which is its characters one after another: ..."
"Which" and "its" may be the word, the segment or the literal. Rule: *Name the thing again*.

Rewrite: "A `utf` segment may hold a word as a string literal, and the segment is then the characters of the literal one after another: ..."

**F34. `README.md:15`**
"A process started on another *node*, a running program that others may reach, brings its Ernest code along, even where that node has none of the program installed."
The gloss stands between subject and verb, and reads first as a gloss of "a process". Rule: *One idea to a sentence*; *A gloss alone is a definition* (so it stays in the sentence).

Rewrite: "A *node* is a running program that others may reach, and a process started on another node brings its Ernest code along, even where that node has none of the program installed."

**F35. `README.md:51`**
"Written in one input, `{ send(far, Counter.Inc(5)); Address.call(far, Counter.Get, 1000) }`, the two are sent by one process, and keep their order."
"The two" points back, and the actor is in a "by". Rule: *The actor is the subject*; *Name the thing again*.

Rewrite: "Where both stand in one input, `{ ... }`, one process sends the `Inc` and the `Get`, and they keep their order."

**F36. `examples/README.md:39`**
"The other three build into `build/`, `ern build --build-root build mandelbrot.ern`, and run from there, since a node reads every compiled module under its program's root as it starts. A node refuses a compiled file whose module is not the one the file's path names: `upgrade/v1/counter.erc` holds `Counter` and not `Upgrade.V1.Counter` (report §8.7, §11.2)."
The "since" gives half of the reason, and the other half is the next sentence. I joined them on the second reading. Rule: *One idea to a sentence* (a reason is said whole).

Rewrite: "The other three build into `build/`, `ern build --build-root build mandelbrot.ern`, and run from there. A node reads every compiled module under its program's root as it starts, and refuses a compiled file whose module is not the one the file's path names. `upgrade/v1/counter.erc` is such a file: it holds `Counter` and not `Upgrade.V1.Counter` (report §8.7, §11.2)."

**F37. `guide/deployment.md:378`** (37 words)
"The second, `v2/counter.ern`, is the counter with a new loop, `countAloud`; a function `move`, which sends each counter of its node the message that moves it to the new loop, and answers how many; and a tool."
Three items, one with two clauses inside it. Rule: *One idea to a sentence*; *Parallel items are a list*.

Rewrite: "The second, `v2/counter.ern`, adds three things to the counter: a new loop, `countAloud`, a function `move` and a tool. `move` sends each counter of its node the message that moves the counter to the new loop, and answers how many counters it sent the message to."

**F38. `guide/deployment.md:395`**
"The spawn carries `countAloud` to a peer at the first build, which lacks it and keeps it."
"Lacks it and keeps it" reads as a contradiction. Rule: *One idea to a sentence*.

Rewrite: "The spawn carries `countAloud` to a peer at the first build. Such a peer lacks `countAloud`, and keeps it once the spawn has brought it."

**F39. `guide/deployment.md:304`**
"Every peer `b` lists may attach to it, as every one may spawn on it, and `b` may spawn on `ops` as well, so `b` may run anything in the shell."
"It", "every one", "it", then two more clauses. Rule: *Name the thing again*; *One idea to a sentence*.

Rewrite: "Every peer that `b` lists may attach to `b`, as every such peer may spawn on `b`. `b` may spawn on `ops` as well, so `b` may run anything in the shell."

**F40. `guide/deployment.md:426`** (a row of §7)
"Where the node refused it before the TLS handshake gave the key, the line names the address it came from instead, ... Where this node dialed and its table had room for a part of the dial alone, the line may name no peer, ..."
"It" has no noun in its sentence. "A part of the dial alone" puts "alone" where "only" belongs. Rule: *Name the thing again*; *Keep normal word order*.

Rewrite: "Where the node refused the connection before the TLS handshake gave the key, the line names the address the connection came from instead, ... Where this node dialed and its table had room for only a part of the dial, the line may name no peer, ..."

**F41. `guide/why.md:191`** (a paragraph put in a new order)
"What is Ernest's is who connects, and when."

"A node's `ernest.conf` lists the peers it knows, each by a name, a public key and an address."
"Is Ernest's is" reads twice. The second sentence now follows three clauses on Erlang's nodes, and "a node" reads first as one of those. Rule: *Keep normal word order*; *Old information comes first*.

Rewrite: "Ernest's part is who connects, and when."

"The `ernest.conf` of an Ernest node lists the peers the node knows, each by a name, a public key and an address."

**F42. `guide/why.md:311`**
"A `foreign fn` took from 6.5 nanoseconds where the result it checks is an `Int` to 32 where it is an `Option(Int)`, and the host's call took 6.4."
"From ... where ... to ... where" holds two figures and two conditions in one span. Rule: *One idea to a sentence*.

Rewrite: "A `foreign fn` took 6.5 nanoseconds where the result it checks is an `Int`, and 32 where the result is an `Option(Int)`. The host's call took 6.4."

**F43. `guide/language.md:2247`**
"A name is accepted in every form that resolves to it."
"It" is the name, so a name resolves to itself. Rule: *Name the thing again*.

Rewrite: "A declaration may be named in every form that resolves to it."

**F44. `guide/language.md:2319`** (37 words before its example)
"Where the cause holds what the test cannot know, such as the host's own words in a foreign function's fault, `Test.faultsWith(run, check)` takes a function `check` where `Test.faults` takes `cause`, and passes the cause to `check`: ..."
Two "where" of two meanings. Rule: *One idea to a sentence*.

Rewrite: "The cause may hold what the test cannot know, such as the host's own words in a foreign function's fault. `Test.faultsWith(run, check)` then takes a function `check` where `Test.faults` takes `cause`, and passes the cause to `check`: ..."

**F45. `guide/language.md:1669`**
"In a wrap too, the three belong to the process that the message is for;"
"The three" are named two lines up, across a new sentence and a list item. Rule: *Name the thing again*.

Rewrite: "In a wrap too, `self()`, `Process.current()` and `monitor` belong to the process that the message is for;"

**F46. `guide/language.md:1385`**
"The watches are the process's: a function that calls `demonitor(child)` ends the watches that every other function of its process holds on `child`."
The possessive has no noun. Rule: *One possessive to a phrase*.

Rewrite: "The watches belong to the process: a function that calls `demonitor(child)` ends the watches that every other function of its process holds on `child`."

**F47. `guide/language.md:997`**
"So does one that never got the request. A request through an adapted address (§5.5) goes by the node that made the address, and is lost where that node goes out of reach (§8.2)."
"So does one" needs the whole predicate of the sentence before. "Goes by" reads as "passes by". Rule: *Name the thing again*.

Rewrite: "A callee that never got the request holds such a caller too. A request through an adapted address (§5.5) goes through the node that made the address, and is lost where that node goes out of reach (§8.2)."

**F48. `guide/language.md:1054`** (a paragraph that grew)
"`fault(text)` ends the process with the cause `text` (§6.3):"
The paragraph is on `Process.run` and `first`. Its last sentence turns to `fault` and hands over to the code, and nothing says why. Rule: *Old information comes first*; *Rereading*.

Rewrite: "The code below also calls `fault(text)`, which ends the process with the cause `text` (§6.3):"

**F49. `guide/language.md:4001`**
"The runtime itself sends the `Down`, and that one way serves across restarts in place and across nodes alike (§5.2)."
"That one way" has no way before it. Rule: *Name the thing again*.

Rewrite: "The runtime itself sends the `Down`, and this one way of sending serves across restarts in place and across nodes alike (§5.2)."

**F50. `guide/language.md:617`**
"In the shell, `:doc List.sort` prints the function's documentation, which says so too, and its examples, each with what it answers."
A clause stands between the two objects. "So", "its" and "it" each point elsewhere. Rule: *One idea to a sentence*.

Rewrite: "In the shell, `:doc List.sort` prints the function's documentation, which says that the sort is stable too. `:doc` also prints the function's examples, each with what the example answers."

**F51. `guide/language.md:3936`**
"`ern install` of the checkout installs it so, and `ern install` with no argument then says `ern install: leaf 1.4.0-dev is installed`."
"So" points at a version named a sentence back. Rule: *Name the thing again*.

Rewrite: "`ern install` of the checkout installs the package under its `-dev` version, and `ern install` with no argument then says `ern install: leaf 1.4.0-dev is installed`."

**F52. `guide/language.md:231`**
"A `Char` is one Unicode scalar value, a code point other than a surrogate, written `$a`, and a space `$ `."
The last phrase has no verb, and the space inside the backticks is easy to miss. Rule: *One idea to a sentence*.

Rewrite: "A `Char` is one Unicode scalar value, a code point other than a surrogate, written `$a`. A space is written `$ `."

**F53. `guide/language.md:237`**
"Any other value is given as its text, `\{Io.show(items)}`."
No actor. Rule: *The actor is the subject*.

Rewrite: "The program gives any other value as its text, `\{Io.show(items)}`."

**F54. `guide/language.md:279`**
"Other words are reserved only in the one place where the grammar reads each, and are names everywhere else: `alias`, `use`, `derives`, `needs` and `receiving`."
"Reads each" trails a plural subject. Rule: *Keep normal word order*.

Rewrite: "Five other words are each reserved only in the one place where the grammar reads it, and are names everywhere else: `alias`, `use`, `derives`, `needs` and `receiving`."

**F55. `guide/language.md:875`**
"§4.4 shows the mark it puts elsewhere, a `+`."
"Elsewhere" does not say on what. Rule: *Name the thing again*.

Rewrite, checked against §4.4's own paragraph: "§4.4 shows the `+` that a printed type puts on such a variable where no `Address` shows the same."

**F56. `guide/language.md:3666`**
"`ern format file.ern` lays the module out in the one layout report §11.6 states, within 100 columns where it can, and `ern format src` every module under `src`."
The new phrase pushes the second clause too far from its verb. Rule: *One idea to a sentence*.

Rewrite: "`ern format file.ern` lays the module out in the one layout report §11.6 states, within 100 columns where it can. `ern format src` lays out every module under `src`."

**F57. `guide/language.md:3893`**
"`--load-path build` is where the job finds `Leaf`, and without it `ern build examples` is refused with these commands in its help."
An option is called a place. Rule: *The actor is the subject*.

Rewrite: "The job finds `Leaf` through `--load-path build`. Without that option `ern build examples` is refused, and the help of the refusal gives these commands."

**F58. `guide/language.md:2690`**
"A clone of the repository is a development build of `ern`, which connects only to nodes of the same build of `ern`."
A clone is a checkout, not a build, and the chapter has named no repository. Rule: *Name the thing again*.

Rewrite: "An `ern` built from a clone of Ernest's repository is a development build, which connects only to nodes of the same build of `ern`."

**F59. `guide/deployment.md:526`**
"The two peers' lines come in the order they answer, each saying that the peer's one counter was sent its message."
"They" is the peers, not the lines, and "the peer's one counter" reads twice. Rule: *Name the thing again*; *One idea to a sentence*.

Rewrite: "The lines of the two peers come in the order the peers answer. Each line says that the one counter of its peer was sent its message."

**F60. `examples/snake.ern:20`**
"With one number, every game places the same apples."
"One number" reads as "a number given", and means "the same number". Rule: *Name the thing again*.

Rewrite: "Every game that is given the same number places the same apples."

**F61. `examples/upgrade/v2/counter.ern:27` to `:29`**
"It waits five seconds at most for each process to tell how many it sent to, and names each peer whose process did not tell."
"How many it sent to" has no noun, and "tell" no object. Rule: *Name the thing again*.

Rewrite: "It waits five seconds at most for each process to tell how many counters it sent an `Upgrade` to, and names each peer whose process told nothing."

**F62. `examples/services.ern:56` to `:58`**
"The line `the store restarted, and holds apples 0` may come after `apples: 0`, shown below it, since `main` reads the restart only once it waits for a line."
I went back to the transcript to see which line is below which. Rule: *Name the thing again*.

Rewrite: "The line `the store restarted, and holds apples 0` may come after the line `apples: 0`, which the run above shows below it, since `main` reads the restart only once it waits for a line."

**F63. `tour/README.md:644`**
"It may go once no counter on any node runs it, and an empty `Code.running(count)` says only that this call found none."
"This call" has no call before it in the sentence. Rule: *Name the thing again*.

Rewrite: "It may go once no counter on any node runs it, and an empty `Code.running(count)` says only that the one call found none."

##### Kept from an earlier state

- The fact that a peer's line says `here` where the answer names the peer now stands in four places in four wordings: `guide/deployment.md` §4.3, `guide/language.md:2774`, `guide/language.md:3692` and `tour/README.md:546`. Two of the four are the marks of F24.
- After `moved` became `move`, the prose that said "how many it moved" was cut to "how many" with no noun, in `guide/deployment.md:378` and `:395` and in `examples/upgrade/v2/counter.ern:22` and `:28`. The words "the move", "moves a counter" and `c: no word of the move` still stand beside "`Upgrade` sent to". F37 and F61 are the two that stopped me.
- `README.md:108` to `:115` installs 0.17.2, while the transcript at `README.md:40` says `Ernest 1.0.0`. That is the release step's to change, and outside my brief.

##### What I read

- Whole: both briefs, `docs/writing.md`, `listings/lengths.txt`, `diffs/guides.diff` and `diffs/site_pages.diff`, `README.md`, `examples/README.md`, and the `//!` blocks of the seven examples whose blocks changed (`mandelbrot`, `philosophers`, `services`, `sharded_store`, `shout`, `snake`, `upgrade/v2/counter`).
- In part: `guide/language.md`, `guide/deployment.md`, `guide/faq.md`, `guide/why.md` and `tour/README.md`. I read every changed paragraph in the diff with its context lines. I read again in the file, with its neighbors, each paragraph I marked and the larger new passages (§2.1, §3.4, §4.1, §4.2, §5.2, §7.1, §8.4, §8.8, §9.6 of the guide; §1.5, §2, §5, §6 of the deployment guide). I did not read these five files from top to bottom.
- Not at all: `guide/README.md`, `site/templates/home.html` and `site/packages.md`, which `git diff --stat d44f8d42 d457b45e` shows unchanged. `site/example.md` changed one console line and `site/unrunnable.md` gained one list entry, with no prose. The `//!` blocks of the examples that did not change. `guide/style.md`, which is not mine. The code in the guides' blocks and its `///` comments, which I did not mark.
- I ran no `ern`, wrote no Ernest and started no process. My scratch directory `P/scratch/F` is empty.

### U: the guides

#### Reader U, the guide: report on d457b45e

The guides and the tour hold up well against the report and the code. Everything I ran from them printed what they show. The findings are mostly in `CHANGES.md`'s section 1.0.0: one refusal without the help the opening promises, one help claim that 0.17.2's own `examples/wc.ern` contradicts, and three breaks or limits the note leaves out.

All runs used `CLONE/bin/ern` (it prints `1.0.0-dev`) and `~/opt/ernest-0.17.2/bin/ern`, with `HOME` under my scratch directory.

##### Defects

**U1. A fill from the module's own namespace is refused without a help, and the opening does not name fills.**
1. Place: `CHANGES.md:15` and `:37`; the checker's `fill-lacks-field` refusal; report §4.2 (*Qualified lookup*), §5.6.
2. Quote: "`ern build` refuses each name and each `use` that names nothing, and its help says what to write."
3. Wrong: in `shop/order.ern`, which declares `type Order`, `Ops(..Order)` built on 0.17.2. On 1.0.0 it is refused as if `Order` were a namespace that lacks the field, with no help. §4.2 says "A type's nested namespace is never found so", so the first segment is found nowhere. This is the note's own example at line 37. Met by whoever moves a nested module that fills a record from itself.
4. Shown:
   ```
   // shop/order.ern
   export type Order = Open(Int) | Closed(reason : String)
   type Ops = Ops(parse : (String) -> Order)
   export fn parse(text : String) : Order = Closed(reason = text)
   let ops : Ops = Ops(..Order)
   export fn again(text : String) : Order = Order.parse(text)
   ```
   `ern build .` printed:
   ```
   shop/order.ern:7:23: [fill-lacks-field] `Ops(..Order)` lacks parse: Order has no parse
   shop/order.ern:9:42: [unknown-module] no module Order under the source root or on the load path
     | = help: write `parse`
   ```
   In a module with no type of its own name (`shop/thing.ern`, `Ops(..Thing)`) the fill gets `[unknown-module]` with ``help: write `use Shop.Thing`, and `Thing` then names it``.
5. Fix: refuse the fill as the qualified name is refused, with a help that writes `..Shop.Order`, and name the fill in the opening's paragraph on names. Changes what a user sees.

**U2. The help ``a character is written `$a` `` is missing in the commonest lambda form.**
1. Place: `CHANGES.md:11`, and line 58; report §11.5.
2. Quote: "Where a `Char` is expected, `ern build` refuses it, with the help ``a character is written `$a` ``."
3. Wrong: where the one-character string is compared inside a lambda, the refusal has the generic help. 0.17.2's own `examples/wc.ern` line 82 meets it. A first user meets it.
4. Shown, each a one-line module:
   - `List.size(List.filter(String.toList(text), fn(char) = char == '\n'))` gives `expected (Char) -> Bool, found (String) -> Bool`, `help: the types differ at Char and String`.
   - `List.any(String.toList(text), fn(char) = char >= '0' && char <= '9')` gives the same help.
   - `fn isA(char : Char) : Bool = 'a' == char` gives ``help: write `Char.toString(char)` ``, which builds but is not what was meant.
   - `char == 'a'`, `List.contains(chars, 'a')`, `String.fromList(['a', 'b'])` and a pattern `'+' ->` all get the promised help.
5. Fix: give the help where the mismatch is `Char` against `String` and a one-character string literal stands in the refused expression; or narrow the sentence. Changes what a user sees.

**U3. A doc example with a comment line after its value passed on 0.17.2 and fails on 1.0.0, and the opening does not say so.**
1. Place: `CHANGES.md:56`, and the opening at lines 9 to 23; report §11.2.
2. Quote: "Such an example was compiled and not run, so a wrong value passed unseen."
3. Wrong: the line presents the change only as a gain. Any `//` line after `// => v` is now part of the value. `ern test` goes from status 0 to status 1. Met by a first user who wrote a remark under a value.
4. Shown:
   ```
   /// ```ernest
   /// J.f()
   /// // => 1
   /// // one, since nothing is added
   /// ```
   export fn f() : Int = 1
   ```
   1.0.0: `J.f example 1: failed: expected 1 one, since nothing is added, got 1`, `1 case, 1 failed`, status 1. 0.17.2: `J.f example 1: compiled`, `1 case, 0 failed`, status 0.
5. Fix: one sentence in the opening. `guide/language.md:2303` could say that no comment follows the value. Text only.

**U4. The 1.0.0 note does not say what the release is to an installation or a fleet.**
1. Place: `CHANGES.md:5-23`, against the file's own line 3 ("A note says what the release is").
2. Quote: "A program written for 0.17.2 writes its character literals anew and, where its modules stand in directories, some of its names."
3. Wrong: both 0.17.x notes say three things this one leaves out. Programs are built again. `make install` keeps the installed packages and `ern install` builds them again, and here they need the same source changes first. And which nodes connect: by report §8.7 a floor is one major and minor release, so 1.0.0 and 0.17.2 do not. Met by every user who upgrades.
4. Shown for the first: `ern run hello.erc` on a module 0.17.2 built printed `ern run: hello.erc: compiled by ern 0.17.2, and this is ern 1.0.0; ern build compiles it again`. The floor could not be shown, since a development build stands on a floor of its own.
5. Fix: three sentences in the opening. Text only.

**U5. Two promises the report narrowed are not in the note.**
1. Place: `CHANGES.md` section 1.0.0, *The library*; report Appendix E.28 (`Code.running`) and §6.6.
2. Quote (report, new): "The call reads each process's stack once, each at a moment of its own, so a process that starts during the call, or enters or leaves such a frame during it, may be listed or not." And §6.6: "the wait does not end, and a request that the node had not yet sent on is dropped."
3. Wrong: 0.17.2's report called the list "a snapshot", and its guide taught making the move "again until `Code.running(count)` finds none". The guides now teach both limits (`guide/language.md:997`, `:3198`, `:3252`, `tour/README.md:644`); the note names neither. Met by one who wrote an upgrade loop as 0.17.2's guide taught.
4. Not shown by a run; this is the report's diff since v0.17.2 read against the note.
5. Fix: two lines under *The library*, as 0.17.2 listed its page changes. Text only.

##### Matters of clarity

**U6. A string that holds a double quote is taught two ways.**
1. Place: `guide/language.md:233` against `guide/style.md:50`.
2. Quotes: "A text that holds one quote is written between the other, `'say "hi"'`." And: "A string is written between double quotes, and between single quotes only in a hole".
3. Wrong: the two guides contradict each other. The library follows the style guide: every single-quoted string in `src/stdlib`, `src/libs`, `examples` and `tour` stands in a hole, and `src/libs/markdown/markdown.ern:3697` writes `"<a title='\"'\tb>"`. A first user reads the language guide first.
4. `Io.show(#("say \"hi\"", 'say "hi"'))` printed the same text twice, so both are accepted.
5. Fix: the language guide says a string is written between double quotes, a quote in it as `\"`, and takes single quotes in a hole. Text only.

**U7. The floor is defined in two wordings.**
1. Place: `guide/language.md:2690`, `guide/why.md:24`, against `guide/deployment.md:208` and report §8.7.
2. Quote: "A floor is one minor release of `ern`, at any patch" against the report's "one major and minor release of `ern`".
3. From 1.0.0 the major number moves, so the difference now matters to a reader. `deployment.md:364` was updated; these two were not. An operator meets it.
5. Fix: "one major and minor release" in both places. Text only.

**U8. `guide/style.md:15` cites the wrong section.** "A string stands as it was written, the expressions in its holes too (report §2.5)". The rule is §11.6's ("An interpolation is one token, written whole as it was written"). Maintainer alone. Fix: cite §11.6.

**U9. `guide/deployment.md:435` gives a move that a later rule widened.** For `the binding Q has no value here` the move is "Run that program on this node, or place the work with a compute on a node that runs it." By §8.7 and §12.7 (`CHANGES.md:41`) a load on the node now mends it too, where 0.17.2 needed a restart. An operator meets it. Not run. Fix: add the load to the row.

**U10. `guide/language.md:955` advises what the compiler stopped advising.** "For more, receive the message and `match` it." Since 0.17.2 the help for a computed value that names nothing of the message is ``bind it with a `let` before the `receive`, and compare the name``. The guide's own next sentence gives the reason against matching. Fix: name the `let` first.

**U11. Two sentences of the note are loose.**
- `CHANGES.md:21`: "One answer changes with no refusal to show it" is followed by two changes, `Os.read` and the proxy's reason.
- `CHANGES.md:15`: "since 0.17.2 refuses a `use` of a module beside the one that writes it" gives one of two reasons. 0.17.2 also refuses the whole target of a module beneath: `use Shop.Cart.Item` in `shop/order.ern` gave `[overqualified-name] ... help: write Cart.Item`. The advice, to write the name whole, is right, and a tree written so built on both.

**U12. `guide/language.md:3679` lists `ern test`'s options without `--case`**, which §7.1 teaches. One who reads §9 as the reference meets it.

**U13. For the release step, maintainer alone.** `README.md` shows `Ernest 1.0.0, session 1` and names 0.17.2 as the newest release to install. Every guide prints `Ernest 1.0.0`, where this build prints `1.0.0-dev`.

##### Where the language made the work harder

- A string in a hole cannot take the quote around it. I wrote `"\{Path("p")}"` and was refused `[malformed-hole]`. The help named the way out.
- A module in a directory cannot fill a record from itself without its whole namespace or a `use` of itself (U1).
- `'a'` is silently a `String` wherever nothing asks for a `Char`, and in a lambda the refusal points away from the literal (U2).

##### Kept for a reason a later rule removed

- `guide/language.md:2317`: "compiled in a module of its own at the root, as a caller's code is". "At the root" mattered while lookup started from a module's place; the report dropped that sentence from §11.2.
- The refusal of `Prelude.Some` where nothing hides `Some` (`overqualified-name`; `guide/language.md:2257`, `CHANGES.md:35`). It is the one case left of "a name has one form", beside §4.2's "No form is an error for its length". It looks kept on purpose; I name it only.
- The words `shortens nothing` and the code `use-shortens-nothing`. They now fire for a one-segment target alone, `use Io`.
- `Process.run:455` stands in report Appendix E.21 and twice in `guide/language.md` (1941, 1979). It is a line number of `src/stdlib/process.ern` restated in two documents, and has moved from 366 through 410 to 455.

##### What holds, by run

- **Tour, chapter 1**: the whole session in the shell's line mode. Both refusals are character for character as printed.
- **Deployment guide, §8**, end to end on loopback (ports 18755 and 18756 in place of 8655 and 8656). `:processes` printed `Counter.serve receiving in Counter.count:37, 2904 bytes`. The tool printed `here: Upgrade sent to 1`, `inc 3`, `total: Some(5)`, `b: Upgrade sent to 1`, `c: Upgrade sent to 1`, status 0. The reload printed `ernest.conf was read again` and `the peer d was added`.
- **Deployment guide, §6.3**: `:reload`, then `Counter.move()` answered `1 : Int` and `0 : Int`.
- **Language guide, §7.1**: every sentence on names, each with its help. `shop/io.ern` and `shop/supervisor.ern` build, and `shop/prelude.ern`, `io.ern`, `fs/entry.ern`, `ernest.ern`, `ernest/shell.ern` are refused in the report's words.
- **Tests**: `--case "adds two"` printed `1 case, 0 failed, 6 passed over`. A wrong value over several lines fails on 1.0.0 and was `compiled` on 0.17.2.
- **Other guide statements**: the `Ansi` refusal; `src/.data` passed over by build, doc and format; `old/counter.erc holds Counter, not Old.Counter`; the types of `standIn`, `idle` and `start` in §4.2; the unchecked fragments of `why.md`; `openFiles` of `deployment.md:157`.
- **`CHANGES.md` 1.0.0**: every help and message I tried is as quoted but for U1 and U2. Tried: lines 13, 17, 19, 34, 36, 39, 40, 49 to 52, 54 to 58, 65, 74 to 78, 80, 81. `Os.run` of `sh -c '(sleep 3; echo late) & echo early'` answered in 0.26 s with `early` alone. I found no wrong section number. Line 61 cites §3.3 for a speed, which that section does not state.

##### Ten programs of 0.17.2 moved by the opening alone

From `v0.17.2:examples/`. All twelve examples build on 0.17.2.

| Program | Steps | Left out by the opening |
|---|---|---|
| `hello`, `mandelbrot`, `philosophers`, `word_frequency`, `services`, `sharded_store`, `file_sync`, `shout`, `remote_counter` | none | build again (U4) |
| `interpreter` | 11 literals, three builds | none |
| `snake` | 4 literals | none |
| `wc` | 1 literal | the help (U2) |

Output is the same on both releases for the eight I ran, but for the time on a line. `snake`'s two tests pass.

My own nested program (`main.ern`, `shop/order.ern`, `shop/cart.ern`, `shop/cart/item.ern`, `shop/json.ern`) took six steps: `use Shop.Order`; `use Shop.Cart.Item` in two modules; the fill written whole (U1, the one step no help gave); `use Shop.Json`, found by a type mismatch as the opening says; and `// => Some($a)`. Each build reports one unknown first segment a module, so it took five builds.

##### Changed rules of the report that no guide teaches

A first user's program meets it: yes, no, or only on purpose.

- §2.5, a letter after a character is an error, `$ab`: on purpose.
- §2.5, a hole takes no line break and no comment, and a raw string may stand in one: on purpose.
- §4.2, a module may `use` its own namespace: on purpose.
- §4.2 and §5.6, the namespace after `..` is read as a qualified name's: yes, in a nested module that fills (U1).
- §7.4 and Appendix E.1, `Io.Invalid(text)`: on purpose. No guide names `Invalid`.
- Appendix E.17, `Fs.Kind` gains `Device`; `Fs.append` to a terminal may answer `resource temporarily unavailable`: on purpose.
- Appendix E.23, `Os.read` and `Os.run` answer at the program's exit: on purpose, with `sh -c 'job &'`.
- Appendix E.9, `Float.toStringDecimals`; Appendix E.18, `Tcp.ipAddressText`: yes for the first. The guide's only word on formatting is "A hole does no formatting. `String.padStart` lays text out in columns."
- Appendix G.2, `Markdown.Located`; Appendix G.6, `Json.errorText`'s quote and the 190 bytes; Appendix G.7, a proxy ends `Killed`: on purpose.
- §8.7 and §12.7, a load on a peer mends a spawn refused for a binding (U9): on purpose.
- §11.9, what a package's and a program's version promise from 1.0.0: yes, for one who releases a package. `guide/language.md` §9.6 does not state it.
- §11.4, a type's constructors listed before its doc block's first heading: on purpose.
- §11.5, the helps for `List.head`, `0` against `0.0`, a `use` of each of the closest three, `--source-root src`: yes, as helps; none needs teaching.
- §11.2, `Tab` after `use` and in a hole; the help of `:doc` and `:browse`: yes, at the prompt; `guide/language.md` §9.3 does not say it.
- §11.2, a doc example's comment after its value is its value (U3): yes.
- §11.1, a module cycle names where each module names the next: on purpose.

##### What I read

- **Whole**: both briefs; `CHANGES.md` lines 1 to 228; the three listings; `guide/style.md`; `tour/README.md`; report §4.2 and the doc-example rules of §11.2.
- **Whole, in a word-level form I made** from `git diff d44f8d42 d457b45e`: the report's diff for all five files, and the guides' diff for every guide, the tour and the README. I did not read `report_p.diff` or `guides.diff` line by line in their own form.
- **In part**: `guide/language.md`, about a quarter: §2.1 and §2.2, §4.2, §6.5, §7.1, parts of §7.3, §8.1, §8.2, §8.7 to §8.9, §9.1 to §9.3, and every line a search for a changed rule's terms found. `guide/deployment.md` §6.2, §6.3, §8 and the rows of §7 on spawns. `guide/why.md` and `guide/faq.md` only at the lines the diff or a search named. `src/stdlib` and `src/libs` by search and by `:doc`, never a module whole.
- **Not at all**: the log, the plan, the other diffs. Most checked `ernest` and `console` blocks of the guide I did not run, since the listing says `ern_guide_tests` checks 231 of them. Tour chapters 2 to 8 I read and did not run. `CHANGES.md` lines 41 to 43, 60, 61 and 69 to 73 I did not run.

Every node I started has ended. The clone is unchanged. My scratch directory holds 2.5 MB.

### L: the Erlang programmer

#### Reader L, the Erlang programmer: report on Ernest 1.0.0 at `d457b45e`

The tour, the deployment guide's §5, §6.3 and §8, and every whole program of *Why Ernest* ran as the pages print them. I found two defects, both in the language guide's text, and no defect in `ern`. The rest is clarity.

CLONE is `CLONE`. My scratch is `P/scratch/L`.

Two departures from the pages:
- **Ports.** Another reader held 8655 and 8656, so my nodes listened on 28655 and 28656.
- **Banner.** The clone says `Ernest 1.0.0-dev` where the pages print `Ernest 1.0.0`. I take that as the release step's.

##### Defects

**L1. A cross-reference names a part that no longer exists.**
1. `guide/language.md:3134`, §8.2, *A loss*.
2. "*A node's end waits for neither*, below, says what such an end may drop."
3. The part below is titled "**A node's end waits only for its peers' answers.**" (line 3154). `guides_lm.diff` line 1409 shows the title was renamed since `4c0a1070` and the reference was left. A reader of §8.2 searches for a title that is not there.
4. `/usr/bin/grep -n "waits for neither\|waits only for its peers" CLONE/guide/*.md` prints line 3134 with the old title and line 3154 with the new.
5. Fix: write the new title at line 3134. Changes only the page.

**L2. The guide's two manifests name `"ernest": "0.11.0"` as the package's floor.**
1. `guide/language.md:3739` and `:3808`, §9.6.
2. `echo '{"ernest": "0.11.0", "packages": []}' > leaf-1.2.0/package.conf`, beside "The manifest's `ernest` is the least release of Ernest the package is written for".
3. A first package author copies the line. 1.0.0 breaks source on purpose, so a package written now is not written for 0.11.0. An older `ern` then meets syntax errors where the field would have refused it cleanly.
4. In `scratch/L/pkg/leaf-1.2.0` I added one function with a `$?` literal to the page's `leaf`:
   - `"ernest": "0.11.0"`, clone's `ern build src`: status 0.
   - `"ernest": "1.1.0"`, clone's `ern build src`: `ern build: package.conf: written for ern from 1.1.0, and this is ern 1.0.0-dev`, status 1. So the field is held.
   - `"ernest": "0.11.0"`, `~/opt/ernest-0.17.2/bin/ern build src`: `src/leaf.ern:7:58: [illegal-character] illegal character `$``, then `ern build: package.conf: written for ern 0.11.0, and this is ern 0.17.2`.
5. Fix: both manifests say `"1.0.0"`. Changes only the page and whatever fixture its test holds.

##### Clarity

**L3. The README's version promise is silent on what a minor release costs a running fleet.**
1. `README.md:97`.
2. "From 1.0.0 on, a release that refuses a program the last one accepted, or changes what it does, steps the major number."
3. An operator from Erlang, where two OTP majors share a cluster, reads this as "1.1 drops in". The deployment guide says otherwise:
   - §6.1 (line 364): "Nodes on two floors never connect … Either every node is stopped and started again on the new floor, or a second fleet starts beside the first".
   - §1 (line 21): "`ern run` refuses a compiled form that another build of `ern` wrote, even another patch release".
   The README never uses the word *floor*.
4. No program; the two pages side by side.
5. Fix: one sentence in *Where it stands*, that a minor release is a new floor and each release builds a program again, pointing to the deployment guide's §6.1. Changes only the page.

**L4. The tour prints "floor" once and never says what it is.**
1. `tour/README.md:608`.
2. "the attach below is told `the peer foo is unreachable, or refused this node's key or its floor`".
3. A first user meets the word in an error line. `grep floor` finds it once in the tour, never in the README, and in `why.md` only at line 24.
4. I ran the attach before the reload and got that line, status 1. `foo` said `a node with the key 34bab0… was refused: no peer has its key`.
5. Fix: a clause after the quoted line, "a floor is one minor release of `ern` on one major release of OTP (the deployment guide's §2.2)". Changes only the page.

**L5. A version's number is written one way in a frame and the opposite way in a type.**
1. `tour/README.md:375`; also `guide/why.md:99` and the deployment guide's §5, *A site and its version*.
2. "A trace numbers every version but the first. A type is numbered only where the version that holds it is no longer current."
3. I read the paragraph three times. On one screen the first version is `Counter` in a frame and `Counter$1` in a type, and the current version is `Counter$2` in a frame and `Counter` in a type. A first user meets it at the tour's chapters 4 and 5.
4. *Why Ernest*'s reload session, typed in `scratch/L/why2`, then `:processes`:
   ```
   > send(old, Counter.Reset)
   input 5:1:11: [type-mismatch] the argument does not fit send: expected Counter$1.CounterMsg, found Counter.CounterMsg
   > :processes
   $Session1.input 2:1 receiving in Counter.count:4, 2816 bytes
   $Session1.input 4:1 receiving in Counter$2.count:4, 2816 bytes
   ```
   The old process, of type `Counter$1.CounterMsg`, waits in `Counter.count`.
5. Fix: the tour shows these two lines beside its rule. Changes only the page.

**L6. The README's Erlang comparison gives half of the guide's own sentence.**
1. `README.md:18`.
2. "A message that is not of the mailbox's type is a compile error, and not, as in Erlang, a message that sits in the mailbox forever."
3. An Erlang reader thinks of `handle_info`, where a stray message is logged or crashes, and suspects a trick. The guide's §10 (line 3991) adds the honest half: "A message of the mailbox's type that no clause takes still sits there". The README, where the reader decides whether to go on, leaves it out.
4. `scratch/L/faq/tick.ern`: a request that drops its reply compiles. Under `ern run` it ends `Tick.main faulted: deadlock`, `Tick.main:21 on Tick.main:16`.
5. Fix: add the §10 sentence to the README. Changes only the page.

**L7. A child that will run no more is reported "faulted, restarted".**
1. `guide/language.md:2154`, §6.6, *The limit*.
2. "The fault that made the supervisor give up is reported `faulted, restarted` as the others are. Yet the child that faulted runs nothing more".
3. I did not believe it, so I ran it. An operator reading a log meets a line that says `restarted` for a process that is finished.
4. The page's `pair.ern` with `restarts = 0`, in `scratch/L/sup`:
   ```
   Some(2) Some(5)
   … the process <process.160> of Pair.visits:7 faulted, restarted: a negative amount
       Pair.count:15
   None
   … the process <process.159> of Pair.group:5 faulted: supervisor restart limit reached
   None None
   ```
5. The page is right about what happens. A fix would be in the line the runtime writes, and would change what a user sees. I leave it as a sentence I tripped on.

**L8. Nothing links the Erlang reader to the guide's §10.**
1. `README.md:80`; `guide/why.md:16`.
2. "[The questions](guide/faq.md) say what stands in place of the behaviors"; "The guide's §10 and [the questions](faq.md) say what an OTP programmer finds".
3. §10, *From Erlang*, is the most useful 1,220 words for me. It sits after 44,000 others. The README does not name it, and `why.md` names it without a link.
4. `grep 'from-erlang\|§10' README.md guide/why.md guide/faq.md tour/README.md` finds only the two unlinked mentions, `why.md:16` and `faq.md:41`.
5. Fix: link `guide/language.md#10-from-erlang` in both places. Changes only the pages.

**L9. Some Erlang habits get a message with no fix.**
1. `ern build` and the shell.
2. See the list below.
3. A first user from Erlang meets them in the first hour. Most habits got an exact help line; these did not.
4. Each typed by me, in `scratch/L/habits` or at the prompt:
   - `spawn(Counter, count, [0])`: `[argument-count] spawn takes 1 argument, not 3`, no help.
   - `exit(counter, kill)` and `exit(normal)`: `[unknown-name] unknown name exit`, no help.
   - `length(l)`: `unknown name length`, no help.
   - `spawn_link(fn() = Unit)`: `unknown name spawn_link`, no help.
   - `integer_to_list(x)`: `unknown name integer_to_list`, no help.
   - `if x > 0 -> 1; true -> 0 end`: `expected `then` instead of `->``, no help.
   - `fn f(x : Int) : Int when x > 0 = x`: `expected `=` instead of the reserved word `when``, no help.
   - `receive Inc(a) -> … end`: `expected `{` instead of the type name `Inc``, no help, though clear.

   These told me the fix: `!`, a trailing `.`, `Counter:count`, `{inc, 5}`, `X = 5`, `let X`, `fun() -> end`, `io:format`, `-module`, `case … of`, `[H | T]`, `%`, `++`, `=:=`, `=<`, `/=`, `andalso`, `div` and `not`. So did list comprehensions, `#{}`, an atom as a constructor, `try`/`catch`, two clauses of one function, `kill(counter)`, `spawn(Counter.count(0))`, an `after` outside the braces, and `q().` (after a second Enter, `:quit ends the shell`).
5. Fix: a help line for each of the eight. Adds a line a user sees.

**L10. A quote inside a string gets a help about calls.**
1. `ern build`; the rule is the guide's §2.1, line 235.
2. `= help: a call is written `f(x)`, and statements are separated by `;``.
3. A first user who writes `"… "a" …"` is not told that the string ended at the inner quote. The either-quote rule is new in 1.0.0.
4. `scratch/L/habits/h13.ern`, line 3 `Io.println("char \{c} and "a" too")`: `h13.ern:3:32: [unexpected-token] the name `a` cannot follow an expression`, with the help above.
5. Fix: where a name or a string follows a string literal directly, the help says the string ended there and names the other quote. Changes a help line.

**L11. *Why Ernest* gives the cost of kept versions as memory only.**
1. `guide/why.md:73`.
2. "The cost is memory, since a version stays loaded while its node lives."
3. An Erlang programmer's first question is the atom table. The deployment guide's §4.2 answers it: four host tables that never shrink, a line at four fifths, and "ends the node at once". *Why Ernest* and the FAQ (line 107) name only memory and the known issues.
4. Not shown: I did not fill a table.
5. Fix: one clause at `why.md:73` naming the host's counts and the deployment guide's §4.2. Changes only the page.

**L12. The mailbox claim argues with Gleam for three paragraphs.**
1. `guide/why.md:140-170`.
2. "`process.receive(subject, 1000)` compiles wherever a subject is in hand, and panics at run time if another process made the subject with `process.new_subject()`".
3. A reader from Erlang knows none of `Subject`, `Selector`, `actor.new` or `process.named_subject`. This is where I would close the page. The Erlang reader's concerns (`handle_info`, `'DOWN'`, timers, replies) are answered elsewhere, by wraps and `Reply`.
4. None.
5. Fix: the Gleam detail moves to the FAQ's Gleam question, and one paragraph stays. Changes only the pages.

**L13. The FAQ's "Where are…" question leaves out `logger` and crash dumps.**
1. `guide/faq.md:43`.
2. "Where are ETS, tracing, `observer`, `global`, `pg`, back pressure and releases?"
3. An operator asks for both in the first minute. The answers exist: "There is no `logger`" (the guide's §10, line 3998) and "The host writes no crash dump" (the deployment guide's §1.2, line 53).
4. None.
5. Fix: two sentences in that answer. Changes only the page.

**L14. The tour starts its bare nodes in the directory that holds the program.**
1. `tour/README.md:128`.
2. "In two more terminals, run `ern run --config-dir foo` in one … they hold none of the counter's code".
3. `foo` runs where `counter.ern`, and from chapter 5 `counter.erc` and `tally.erc`, lie. I suspected it read them.
4. It does not. I started `foo` from the empty `scratch/L/empty` with `ern run --config-dir …/tour/foo`. From `a`, `let far <- Peer.compute("foo", fn() = Counter.start(), 5000)` answered `far : Address(Counter.ClientMsg)`, and `Counter.apply(far, "report")` answered `"kiwis: 4"`. No `epmd` ran (`pgrep -a epmd` printed nothing).
5. Fix: a clause, "from any directory: a bare node reads no program". Changes only the page.

**L15. Old release numbers stand in the deployment guide's examples.**
1. `guide/deployment.md:208`, `:350`, `:448`.
2. "so `0.11.0` and `0.11.1` connect, and `0.11.x` and `0.12.0` do not"; "A shell of `0.11.1` attached to a node of `0.11.0`"; "compiled by ern 0.14.0, and this is ern 0.14.1".
3. In a 1.0.0 guide they read as left over. A reader alone meets them.
4. None.
5. Fix: `1.0.0`, `1.0.1`, `1.1.0`. Changes only the page.

**L16. "Prints the output shown after it" does not hold for the process number.**
1. `guide/language.md:13`; for example `guide/why.md:349`.
2. "A complete program is shown whole, compiles as it is, and prints the output shown after it."
3. The pages print `<process.84>` throughout. My runs printed `<process.158>` to `<process.160>` (24 schedulers here). The tour says a number may differ; the guide's opening does not.
4. `ern run shares.erc`: `the process <process.158> of Shares.main:4 faulted, restarted: division by zero`.
5. Fix: the guide's opening says a process's number differs from run to run. Changes only the page.

##### Where the language made the work harder

**L17. After a reload changes a message type, the old process cannot be asked anything.** Tour chapter 5. `far`'s counter on `foo` held 5. `send(far, Counter.Inc(5))` then answered `[named-fields] Counter.Inc has named fields`, and `Address.call(far, Counter.Get, 1000)` likewise. No constructor of `Counter$3.CounterMsg` can be written. The page's next line is `kill(Process.fromAddress(far))`, and the 5 is lost.

**L18. A process that takes new code and is reached from a peer needs two message types.** Tour chapter 6. The `Upgrade` door binds `CounterMsg` to its node, so the counter gains `ClientMsg`, a `Client` wrapper, `start` with `adapted`, and a `handle`. `Peer.spawn` of the loop is refused with `[node-bound-value]`, and the spawn becomes a `Peer.compute` of `start`. The help said exactly that.

**L19. Two forms repeat in the tour's own code.** `if amount < 0 then fault("a negative amount") else Unit;` stands in chapters 4, 5 and 6. `let _ = apply(counter, "inc apples 2");` drops a `String` four times in the tests.

##### Kept for a reason that is gone

- The `"ernest": "0.11.0"` of L2 and the `0.11.x` and `0.14.x` of L15: numbers from the releases where the text was written.
- `README.md:55` and `:101` both say the front page runs a shell in the browser.
- I found no helper, table or check of that kind in the pages I read.

##### The reading, as the Erlang programmer

###### Where I would close each page, and my first unanswered question

| Page | Where I would close it | First question it does not answer |
|---|---|---|
| README | Line 80, "A plain Erlang node cannot be a peer", if I have a running OTP system. Otherwise *Installing*: OTP 29 only, built from source on Debian 13. | How does my existing Erlang system talk to an Ernest node, if not by distribution? Second: who runs this, and where do I report a bug? |
| Why Ernest | The Gleam paragraphs (L12). | What stops a node that is sent code for ever (L11)? |
| Tour | Chapter 5, "That process is killed", and the version paragraph (L5). | What must a second machine have (L4)? The tour runs on `127.0.0.1` alone. |
| FAQ | "There is no tracing and no `observer`." | Logger and crash dumps (L13). |
| Language guide | §3.3's bullets, or §4.2's four bullets on what fixes `n`. | None for §10, which answered every question I brought. |
| Deployment guide | Nowhere. | None. Its §6.1 answers the rolling-upgrade question plainly: there is none across a minor release. |

###### What it shows that Erlang cannot do

- A spawn on a node that holds none of the program, with the code sent by hash: README, tour chapters 2 and 6. I ran it with `foo` in an empty directory.
- A send of the wrong type refused at compile time, and a receiving function refused in a process of another mailbox: tour chapter 1.
- A deadlock of the whole program ended with a trace that names the waiting processes: `dead.erc`, `mutual.erc`, and the tour's planted test.
- A restart in the same process, so the address holds with no registry: tour chapter 4, `<process.289>` twice.
- More than two versions of a module loaded, and no load ends a process: the reload session of `why.md`.
- A foreign function's answer checked against its declared type as it returns: `the return of foreign function erlang:system_info/1 does not match String: is 24`.
- A service found by its name and the hash of its message type, answering `Io.OtherType` where two builds disagree: guide §8.2. I did not run it.
- A compute that names no node: tour chapter 7. Here `foo` ran one and `bar` two.

###### What only restates what I have

- The receive loop with its state in arguments, selective receive and `after`.
- `monitor` and `Down`; `kill`.
- `Address.call` as `gen_server:call`, answering `None` in place of an exit.
- The three supervisor strategies.
- The attached shell, which is `erl -remsh` with the files kept local.
- `Ets`; bitstring syntax; `$a`.
- An upgrade by a message that carries a fun. `why.md:48` says so itself.
- An unbounded mailbox, and a send that waits on a busy connection.
- The 45 to 75 seconds to find a silent peer, which is `net_ticktime`, here with no setting.
- TLS distribution without `epmd` or a mesh, which OTP's flags give me by hand. What is new is the key as the identity and the cookie granting nothing.

###### What I have that the pages say Ernest lacks

Tracing, `observer`, `sys`, `logger`, crash dumps, `hibernate`, links, `global`, `pg`, releases, a mixed-release cluster, an Erlang node as a peer, a `'DOWN'` ordered after the last message, a new message added to a running process, and code ever unloaded.

###### Sentences I suspected of a trick

- `README.md:18`, "sits in the mailbox forever": half of the truth (L6).
- Tour chapter 2 and `README.md:43-48`: `Inc`, then `Get`, then `Some(5)`. The order is not promised, and both pages say so.
- Tour chapter 2: the nodes share the program's directory. No trick (L14).
- Tour chapter 7, "`foo` ran all three": admitted as the first telling's artifact.
- Tour chapters 4 and 8 together: the restart that keeps the address and the move that keeps the state do not compose. The counters of chapter 8 are "spawned plain" so that the move holds. The tour (line 488), `why.md:48` and the deployment guide's §6.3 all say so. Arranged, and admitted.
- `why.md`, the deadlock claim: only without `--config-dir`, so not on a real node. The claim says so in its second sentence.
- `why.md:311`, the benchmark figures: not shown, since I ran no `make` target.

###### Guide sentences I tripped on or did not believe

- §2.3: "A constructor takes one positional value or named fields". Tried `Point(Int, Int)`; refused, with a good help.
- §3.3: "A lambda that a `let` binds is typed at its `let`, before the call that holds the `let` is typed."
- §3.4: "An effect variable that stays open as a type argument settles as `Never`."
- §4.1: a function that calls `self` receives, except where §5.5's three conditions hold.
- §4.4: `receiving e+`.
- §5.2: "it has no order with that process's own messages". I did not believe it until §10 confirmed that Erlang differs.
- §5.5, *Where the function runs*: three owners for one `self()`.
- §6.6: L7, and "A sibling that never waits is never restarted".
- §7.1: "A `use` also reaches the type that its target names". Ran it in `scratch/L/use`: `let order : Order = Shop.Order(3)` builds, and `Order(3)` is refused with `write `Shop.Order``.
- §8.2: L1, and "a call whose request waits for room in the buffer is held past its deadline".
- §9.6: L2.

###### What convinced me

- The tour ran line for line across five terminals and eight chapters, faults and refusals included. The deployment guide's §5, §6.3 and §8 did too, down to `2904 bytes`.
- Nearly every Erlang habit I typed got its fix in the help line.
- Each claim of `why.md` ends with its cost.
- The deployment guide gives each line a node writes its move.

I would try Ernest: for a new small distributed tool, on an evening. I would not try it for an existing OTP system, which it cannot join, nor in production yet.

###### Is 1.0.0 believable?

Half. For the number: the break rule is stated; the pages are tested, and what no test checks in my area I ran, and it held; the tools did what the pages said every time; the messages are finished work.

Against it, on these pages:
- "Ernest is young" (`README.md:97`).
- "On macOS the steps below are expected to work"; OTP 29 and nothing older.
- No language server, and one editor.
- No tracing, `observer`, `logger` or crash dump.
- Code is never unloaded, so a node that is sent code must be restarted on a schedule.
- A minor release splits a fleet, and a patch release rebuilds every program (L3).
- The soundness argument is "prose that no machine checks".
- The two headline demonstrations do not compose.
- The 0.x numbers of L2 and L15.

To an Erlang operator, 1.0.0 here means "the source will not break", not "run it".

##### What I read and ran

**Read whole:** both briefs; `README.md`; `guide/why.md`; `tour/README.md`; `guide/faq.md`; `guide/language.md`, lines 1 to 4062, §0 included though it did not change; `guide/deployment.md`, §3 included though it did not change; `listings/lengths.txt`; `listings/unchecked.txt`.

**Read in part:** `diffs/guides_lm.diff`, by its hunk headers through a script and one grep, not line by line. Outside my brief, I looked at the first 12 lines of `CLONE/CHANGES.md` and the clone's top-level file list.

**Ran:**
- The tour's eight chapters at a terminal, with the files of `tour/1` to `tour/8`.
- The eight whole programs of `why.md` and its reload session.
- The deployment guide's §8, §5 and §6.3, on a copy of `examples/upgrade`.
- Four blocks that no test checks: `why.md:175`, `deployment.md:157`, `language.md:2308` and `language.md:645`.
- The strays of L9.
- One build with the installed 0.17.2, in my scratch.

**Not read:** the report, the log, the plan, the code, the known issues, the soundness argument, `site/packages.md`, the style guide, `guide/README.md`, and the examples' sources.

**Not run:** `make bench`; the install steps; the systemd unit and `setpriv`; the `/etc` and `/srv` commands of the deployment guide's §1; anything on two machines or on macOS.

**Housekeeping:**
- When 8655 came free I started a node on it by mistake, for about twenty seconds, and stopped it with `ern stop`.
- Every node, shell and tmux server of mine is stopped: `pgrep` finds none.
- The clone's `git status` is empty.
- My scratch holds 764K.

### M: the Gleam programmer

#### Reader M, the Gleam programmer: report on Ernest 1.0.0 at `d457b45e`

Every transcript I typed came back as the page prints it, apart from keys, process numbers, the `-dev` in the version line and the time stamps of a piped standard error. That covers the tour's eight chapters, the deployment guide's §5, §6.3 and §8, and Why Ernest's sessions. I found three defects, all small, and no line of Gleam that is not Gleam's.

`CLONE` is `CLONE`. My scratch directory is `P/scratch/M`.

##### Defects

**M1. At the prompt, the help for a missing `compare` sends the user away from the fix.**
1. Place: the shell's `[missing-member]` help. Why Ernest's *Little else* (`CLONE/guide/why.md:388-405`) prints the file form.
2. Quote: `= help: hold it in a type of your own that declares \`compare\``
3. Wrong: the type is the user's own, declared one input earlier. In a file the same mistake gets `give Color a compare, \`derives compare\` on its declaration or \`fn Color.compare\``, which is the fix and works at the prompt too. A first user meets it by trying *Little else* at the prompt.
4. Shown, in `ern shell`:
   ```
   > type Color = Red | Green
   > List.sort([Green, Red])
   input 2:1:1: [missing-member] List.sort needs Color.compare, and Color has no compare
     | = help: hold it in a type of your own that declares `compare`
   > fn Color.compare(a : Color, b : Color) : Ordering = Less
   Color.compare : (Color, Color) -> Ordering
   > Red < Green
   true : Bool
   ```
   `Red < Green`, `OrderedSet.fromList` and a `needs a.compare` function of my own get the same help. `List.sort([Path("b"), Path("a")])` gets it too, where it is right.
5. Fix: give a type the session declared the help a module's own type gets. It changes the help line a user sees.

**M2. A pointer names a part by a title it no longer has.**
1. Place: `CLONE/guide/language.md:3134`.
2. Quote: `*A node's end waits for neither*, below, says what such an end may drop.`
3. Wrong: the part is now titled `**A node's end waits only for its peers' answers.**` (line 3154). The diff since `4c0a1070` renames the heading and leaves the pointer. Every reader of §8.2 meets it.
4. Shown: `/usr/bin/grep -n 'waits for neither'` over the guides finds line 3134 alone.
5. Fix: write the new title in the pointer. Document only.

**M3. A pointer for "a reply" goes to the wrong section.**
1. Place: `CLONE/guide/language.md:731`.
2. Quote: `an address (§4), a reply (§5.1), or an abstract type of another module (§7.2)`
3. Wrong: §5.1 is *Ping-pong*. A reply is taught in §4.3, *A reply*, and line 438 points there. A first reader meets it.
4. No program.
5. Fix: `(§4.3)`. Document only.

##### Matters of clarity

**M4. Two pages give a reason for unordered inputs that a third page contradicts.**
1. Place: `CLONE/README.md:51`, `CLONE/tour/README.md:149`, against `CLONE/tour/README.md:591` and `:624`.
2. Quotes: `Each input runs in a process of its own, so nothing promises that the \`Inc\` reaches the counter before the \`Get\`.` Against: `The next input, the \`report\`, was answered after the \`Upgrade\`. A \`send\` puts its message in the mailbox before it returns, and the shell runs an input only once the one before it has ended`.
3. Wrong: the reason given in chapter 2 holds of chapter 8's counter too, yet there the order is promised. What differs is the other node, and neither place says so. Chapter 6 then prints `"apples: 3, pears: 1"` for `far` after three inputs, which by chapter 2's rule is not promised. I did not believe one of the two sentences until I worked it out. A first reader of the tour meets it.
4. Could not show: I saw no reorder in any run.
5. Fix: in chapter 2 and the README, say that the order is unpromised because the counter is on another node. Document only.

**M5. A lowercase module with a snake_case name gets no help.**
1. Place: the compiler's `[unknown-name]`.
2. Quote: `unknown name int`
3. Wrong: this is the Gleam and Elixir habit. The help comes only where the function's name happens to exist. A first user from either language meets it on the first line.
4. Shown at the prompt: `int.toString(3)` answers `= help: a module's name begins with an uppercase letter, \`Int.toString\``. `int.to_string(3)`, `list.length([1])` and `result.try(...)` answer the bare `unknown name int` (or `list`, `result`). `Int.to_string(3)` then does help: `the nearest name Int exports is \`Int.toString\``.
5. Fix: give the uppercase-module help whenever the lowercase word names a module in scope, whatever follows the dot. It changes the help a user sees.

**M6. Three Gleam forms are refused with no help.**
1. Place: the compiler's messages.
2. Quotes: `` `_` is a pattern, not an expression``; ``expected an expression instead of `.` ``; ``illegal character `@` ``.
3. Wrong: none tells the fix. The first is how Gleam's own documentation writes a call's request, `process.call(subject, 100, SayHello(_, name))`. A first user from Gleam meets all three.
4. Shown: `Address.call(counter, Counter.Get(_), 1000)`; `1.0 +. 2.0` and `3 <. 4`; `@external(erlang, "erlang", "system_time")` in a file.
5. Fix: a help line each: a lambda `fn(reply) = ...`; `+` serves `Float` too; `foreign fn`. It changes what a user sees.

   Every other Gleam habit I typed got a message that told the fix: `pub`, `import`, `case`, `let assert`, `Ok`, `Error`, `Nil`, `True`, `todo` and `panic`. So did `[first, ..rest]`, `name: value`, `-> Int`, `fn(x) { }`, `Point(Int, Int)`, `type T { }`, `String.length`, `List.fold`, `Int.parse`, `list.map`, `Process.send`, a missing `;`, a trailing `;`, clauses without `|`.

**M7. The pages of 1.0.0 still write the numbers of earlier releases.**
1. Place: `CLONE/guide/language.md:3739` and `:3808`; `CLONE/guide/deployment.md:208`, `:350`, `:448`.
2. Quotes: `{"ernest": "0.11.0", "packages": []}`; `` so `0.11.0` and `0.11.1` connect, and `0.11.x` and `0.12.0` do not``; `compiled by ern 0.14.0, and this is ern 0.14.1`.
3. Wrong: the manifest's `ernest` is "the least release of Ernest the package is written for". A reader who copies the line declares a new package written for 0.11.0, across a major step. A first author of a package meets it.
4. Shown: `ern build src` accepts `"ernest": "0.11.0"` and `"1.0.0"`. For `"1.0.1"` it says `package.conf: written for ern from 1.0.1, and this is ern 1.0.0-dev`.
5. Fix: write `1.0.0` in the manifests and 1.0.x and 1.1.0 in the floor examples. Document only.

**M8. One refusal is told three times.**
1. Place: `CLONE/guide/language.md:2766`, `CLONE/guide/deployment.md:84` and `:366`.
2. Quote: `It refuses to start where an \`.erc\` on its load path holds a module whose namespace differs from the one the file's path gives.`
3. Wrong: in the language guide it stops the lesson of §8.1 for a paragraph. A reader of both guides meets all three.
4. Shown: it holds. In the directory of §7.1's shop, `ern run --config-dir a square.erc` says `build/main.erc holds Main, not Build.Main; remove it, or keep a build root outside the program's root`.
5. Fix: keep the rule in the deployment guide's §1.3, and one clause and a pointer in §8.1. Document only.

**M9. Sections too long for what they show** (words from `lengths.txt`).
- Guide §8.2, 3296 words: two programs, then from *A loss* on about 1100 words of rules with no program.
- Guide §7.1, 2528: about 1100 of them teach `ern test`, doc examples and five functions of `Test`, under the title *Modules and namespaces*. I looked for testing and did not find it by its title.
- Guide §5.5, 1672: `Clock.alarm`, `Clock.cancel`, the time and *What does not deliver* stand under *A process's addresses*.
- Guide §4.5, 1601: *Pacing* and *Fan-out* stand under *`Address.call`*, the second with no program.
- Guide §4.2, *A process that receives nothing*: four bullets and a paragraph to arrive at `Address(Never)`.
- Guide §9.6, 2450: a whole release procedure inside *Tools*.
- Why Ernest, *Little else*, 1050: its `stack.ern` is the guide's §7.2 stack again, less `pop`.

Fix: a heading of its own for testing, for the clock and for pacing. Document only.

**M10. Sentences in the guide I tripped on or did not believe.** Where I did not believe one, I ran it, and each held.
- `language.md:1927`: "a call known never to return, such as a call of `fault`, is refused as an argument". Not believed. `Io.println(fault("x"))` answers ``[never-returns] `fault("x")` never returns, so Io.println is never called``.
- `:2154`: "The fault that made the supervisor give up is reported `faulted, restarted` as the others are. Yet the child that faulted runs nothing more". Not believed. With `restarts = 1` my run printed `faulted, restarted` twice, then `Pair.group:6 faulted: supervisor restart limit reached`.
- `:733`: a lambda bound by `let` inside a callback "does not yet know the type of the callback's `size`". Not believed. Refused as printed.
- `:237`: "A hole does not fix the type of its value". Tripped, holds.
- `:2251`: "A `use` also reaches the type that its target names", to the end of the paragraph. I read it three times. `use Shop.Order` reaches a type of `shop.ern` and not the `Order` that `shop/order.ern` exports.
- `:1389`: "A `receive` with `after 0` can therefore miss an end that has happened", and the two sentences after it. The "therefore" did not follow for me, and "by calling the child that faulted" points forward.
- `:1422`: "and no time is given".
- `:1452` and `:1470-1478`: the paragraph before the doors, and `let came <- Process.run(...); came`, which nothing explains.
- `:1655-1670`, *Where the function runs*: "`self()`, `Process.current()` and `monitor` belong to one process, which also owns what the function opens".
- `:871-875` and `:789`: *What receives*, and "An effect variable that stays open as a type argument settles as `Never`".
- `:3132`: "by the runtime's own frames between the nodes". Everywhere else in this guide a frame is a call in progress.
- `:3152`: "A process that dies while its message waits to be placed has sent that message. The rest of the message is placed as the wait would have placed it."
- `:3265`: `Address.callForever(old, fn(reply) = fn(total) = answer(reply, total))`.
- `deployment.md:228`: "its new run begins at `the peer b was lost`". `:354`, the paragraph on when an input's code goes.

**M11. The refusal of a reserved file name is hard to parse.**
1. Place: `ern build`.
2. Quote: `test.ern: Test is the standard library's namespace, and begins no module's; give test another name`
3. Wrong: "and begins no module's". `test.ern` is a first user's first file name. §1 says only "lowercase words joined by `_`".
4. Shown: `test.ern`, `process.ern` and `code.ern` holding hello-world are each refused so.
5. Fix: "no module's namespace may begin with it". It changes the message.

##### Where the language made the work harder

**M12.** To wait for one `Down` in `main` I declared a type, a constructor to wrap it, and `receiving MainMsg` on `main`. This was my change to §6.6's `pair.ern`. In Gleam it is one `select_specific_monitor`. The guide teaches the form, and it compiled the first time.

**M13.** `let me = self()`, the line every program of the guide writes, is refused at the prompt: `[unsettled-binding] the type of me is not determined by this input`. The help tells the fix.

##### Things kept for a reason an earlier milestone had

- The numbers of M7. They are the releases that brought packages and floors, kept because the checks still pass.
- A suspect I could not show: the `let` before a hole in `language.md:1955-1956`, `let ended = outcome(...); Io.println("\{job}: \{ended}")`. A hole now holds any expression.
- A suspect I could not show: the rule of `:2251`, a `use` reaching a type of the parent module. It reads like a rule from before a qualified name was read from the file that writes it.

##### The documents, as a Gleam programmer

**README.** It shows a counter, a spawn on a node with nothing installed, and `other.ern` refused. I built `other.ern` and got the printed message. It asserts the browser shell and the soundness argument. The line on `Subject` is Gleam's. It is the right length.

**Why Ernest.**
- *Code travels* shows what Gleam lacks whole. Its reload session ran as printed: `send(old, Counter.Reset)` is refused with `Counter$1.CounterMsg is of a previous version of Counter`. The three unchecked fragments compile in a program of mine.
- *The mailbox in the function's type.* What I can see on the page that a `Subject` does not give:
  - `count` called from a process of another mailbox is refused at build, where `process.receive` panics at run time.
  - A `receive` takes messages out of order, where Gleam's documentation sends me to two subjects or to Erlang.
  - A test's mailbox is in its type.
  - A foreign function's answer is checked. I declared `erlang:system_time/0` as `: String` and got `the return of foreign function erlang:system_time/0 does not match String: is 1798672667716999311`.

  With `actor`, which the page describes fairly, the first of these is a mistake I seldom make. The costs are on the page: `receiving e` on every callback annotation, and a library that waits needs a process of its own. There a `Subject` is simpler, and the guide's §4.5 shows the price, a `Process.run` and a helper for each server.
- *Distribution* is asserted here and shown in the tour.
- *A deadlock* and *A restart* are shown, with programs and output. Each has a paragraph of cost that I believed.
- *Little else.* A requirement is not convincing to me as "not a type class", and the page does not ask me to believe it: "A requirement is the constraint of a type class". What I see is nine built-in constraints, passed down as a dictionary ("passes on the member it was given"), with no way to declare a tenth. That is less than a class and more than Gleam's passing `int.compare` by hand. The cost shown is real: `Io.debug` in a generic function was refused in `firsts`, then in `outer`, each with `add \`needs a.show\``. The guide's §7.3 and the FAQ never use the words the page uses.

**The tour.** Read in forty minutes, run in ten. Eight chapters, every block equal to the page.
- Chapter 2 is what Gleam lacks, shown: a typed address back from a node that held no code.
- Chapter 5 shows the deadlock in a test and the old address refused the new protocol.
- Chapter 7 files a checked foreign answer under the mailbox claim, where I saw no mailbox.
- Chapter 8 convinced me most: the same process, its tally kept, moved from a prompt on `foo`.
- Strays: an attach before the reload gave the printed refusal, and `foo` said `a node with the key 084d… was refused: no peer has its key`. `let far3 = Peer.spawn(...)` then `send(far3, ...)` was told `the value is in the \`Right\``. `:load counter` was told `:load Counter`.

**The questions.** Fair to Gleam throughout. It names what Ernest lacks beside it: a JavaScript target, hex, labeled arguments, `use`, `actor`'s system messages, a `Name`, the string-prefix pattern and a language server. The answer on type classes is shorter and less frank than Why Ernest's.

**The guide.** I read all fourteen chapters, since all but §0 changed.
- §0 to §3 are quick for a Gleam reader. §3.3's limits are the price of `+` on two types, which Gleam pays with `+.`.
- §4 and §5 are the best part and the longest (M9). Selective receive, `Reply`, and `adapted`, which is a `select_map` done at the sender.
- §6's three ways to fail are clear. In place restart is shown twice.
- §7.1's `use` was easy. Each of my five wrong `main.ern` files got the exact fix.
- §8 is all new ground. §8.1 and the first half of §8.2 show it, and I ran `square`, `store` and `desk` on two nodes as printed. The second half of §8.2 asserts.
- §9.6 is an operator's manual.
- §10 is for someone else.

**The deployment guide.** Gleam has nothing here. It is exact: `:processes` printed `Counter.serve receiving in Counter.count:37, 2904 bytes`, to the byte. §2 and §7 quote lines and run none. §4.2 says plainly that a node keeps all it loads and ends at a host limit.

##### Gleam, checked

I read gleam_erlang 1.3.0's `process`, gleam_otp 1.3.0's `actor` and README on hexdocs.pm, and the language tour at tour.gleam.run. Every form the pages name is Gleam's as documented: `process.spawn` answering `Pid`, `process.new_subject()`, `process.named_subject`, `Name`, `process.receive(subject, 1000)` with its panic for a subject not owned and no message on a named one, `process.call` and its two panics. So are `actor.new`, `Selector`, the two ways to another order, `Result(value, error)`, `"inc " <> rest`, `use`, the opaque type and `const`. None is wrong.

##### What convinced me, and whether I would try it

Chapters 2 and 8 of the tour convinced me, along with the fact that nothing on any page failed to run. So did the compiler's help for my habits, and the cost paragraphs. The mailbox in the type over `actor`, and the requirement, did not move me.

I would try Ernest for a tool that must run code on machines where nothing is installed. I would not move a Gleam service to it.

##### Is 1.0.0 believable

Half. For it: the pages are exact, the report stands behind them, the versioning promise is stated, and what is wrong is listed. Against it, on these pages:
- "Ernest is young".
- It is tested on Linux alone; macOS is "expected to work".
- An install builds from source and wants OTP 29, which Debian 13 does not ship.
- Emacs is the one editor, and there is no language server.
- A node never unloads code and ends when a host table fills.
- Nodes of two minor releases never connect, so each minor release stops a fleet or doubles it.
- A silent peer holds a restart "with no bound".
- The soundness is prose.
- The numbers of M7.

It reads as a 1.0 of the definition, not yet of the ecosystem.

##### What I read and ran

- **Whole:** both briefs, `lengths.txt`, `unchecked.txt`, `README.md`, `guide/why.md`, `tour/README.md`, `guide/faq.md`, `guide/language.md` (lines 1 to 4062) and `guide/deployment.md` (its unchanged chapter 3 too).
- **In part:** `guides_lm.diff`, every hunk header and the added lines of its lines 380 to 1000.
- **Not at all:** the report, `CHANGES.md`, the log, the plan, the code, and the sources under `examples/` and `tour/1` to `tour/8` beyond copying them to run.
- **Not run:** the README's install, the manual pages, the browser shell, `C-c`, `Tab`, two machines, and most of the guide's own programs, which its tests run.
- **One overrun:** a shell of mine waited about two minutes, idle, in a `receive` I had typed at its prompt. I stopped it by its process number.
- **Cleanup:** no process of mine is left, ports 8655 and 8656 are free, and the clone is unchanged.

### KI: the known issues

#### KI, the known issues, read against `d457b45e`

`Lnn` is the line of `docs/known_issues.md`. The file has 113 lines in 12 families.

**The result.** I found no line that a change has fixed. Every line I could run or read against the code still holds. I hunted no flakes. Six lines need changed words (KI 11 to KI 16). Five need a sentence of the report (KI 4 and KI 6). Seven have a small mend in the code (KI 5 and KI 7 to KI 10).

##### Defects

**KI 1. L22, "A type variable first named in a local `fn`'s annotation".**
- Quote: "where §3.9 makes it the local `fn`'s own and rigid".
- Wrong: the checker accepts what §3.9 refuses. One who annotates a local `fn` meets it. The programs are sound.
- Shown: `fn keep(xs) = { fn more(x : a) : List(a) = x :: xs; more(1) }` builds, and running it prints `[1, 2]`.
- Fix: make the variable rigid in the checker, or have §3.9 say what the code does. Making it rigid refuses programs that build today, so choose before 1.0.0 (see KI 17).

**KI 2. L15, "An interpolation that is one hole and no text".**
- Quote: "is read as a constant where the hole holds a `String` constant".
- Wrong: top-level bindings run in another order than §2.5, §4.6 and §8.5 give. Only one who builds the case meets it.
- Shown: with `let a = Io.println(c)`, `let b = Io.println("b")` and `let c = "\{'a'}"`, the run prints `a`, `b`. The report gives `b`, `a`.
- Fix: one sentence in §4.6 that such an interpolation is the hole's expression. No behavior changes. Mending the code instead changes a program's order.

**KI 3. L21, "A help that writes a string for a place in a hole".**
- Quote: "its text cannot be pasted into a hole of a string between double quotes".
- Wrong: the help misleads. It is new in 1.0.0, and a first user meets it without trying.
- Shown: `"\{Bytes.size(<<'a'>>)}"` is refused with ``write `"a":utf8` ``. Pasting that gives `[malformed-hole]`, whose own help says a string in a hole takes the other quote.
- Fix: the help writes `'a':utf8` for a node inside a hole. The checker must be told which quotes stand around, so it is small to medium. Only the help changes.

**KI 4. L20, "The order of a module's declarations still decides".**
- Quote: "whether two kinds of program build".
- Wrong: §3.9 says nothing of order within a group of functions that use one another. A first user could meet the first kind. The second is built on purpose.
- Shown: both kinds. `B.compare` before `T.compare` gives `[unnameable-requirement] compare needs a.compare, at the a of T(a)`. The other order builds.
- Fix: a sentence in §3.9. A later mend only accepts more, so it can wait.

**KI 5. L24, "A function that needs more than 255 parameters".**
- Wrong: `ern: internal error … {too_many_arguments,256}`, status 70. §10 states no such limit. Only generated code meets it.
- Shown: a `fn` of 256 parameters fails and one of 255 builds. A local `fn` that reads 256 outer values fails too.
- Fix: a sentence in §10 and a refusal with a position. It is small for a declared `fn`. The user sees a refusal in place of an internal error.

**KI 6. Four lines where the report is silent or promises more.** Each wants one sentence, and nothing else changes for a user.
- L46, §12.5: the report says the node that dialed writes `it closed the connection`. `ern_carrier:dial_words/1` answers `none` for `recv_challenge_ack_failed`. Read, not run.
- L45, §12.5: the count of closed waiting connections may be one too high (`ern_tls_dist:room/1`, `settled/1`). Read, not run.
- L58, §8.6: a program under `closeInput` stops counting before its exit is read. Shown: `startTerminal`, `closeInput`, then a receive, faults `Hang2.main faulted: deadlock` after 0.36 s. The line now has a program.
- L104, §11.9: "the last stands" does not hold for a first `VERSION` over 4 KiB. Shown: `leaf-1.0.0/VERSION is not one line that holds a version`.

L19 is a choice between §11.1 and the code. An incremental build passes where a fresh one says `[ambiguous-type]`, and the reverse case holds too. Either §11.1 gains a sentence, or `ern_build`'s staleness test is mended.

**KI 7. L25, "A bitstring whose size is past the host's limit".**
- Shown: `segment 6 of type 'integer': the size 18446744073709551616 is too large`, for the second segment written.
- Fix: `ern_emitter` writes the literal as one segment. OTP alone then says `segment 2`, which I ran. Small. The fault's text changes.

**KI 8. L11, "A page and `:browse` do not show".**
- Shown: `tagged.md` says `Tag(p) derives equality` before and after the hidden change, while the dependent's page says `Tagged.Tag(a=)`. The client's `==` is then refused, `[no-equality]`. A library's author and its users meet it.
- Fix: `ern doc` and `:browse` print `Tag(p=)`. Small to medium. The page changes.

**KI 9. L77, `String.repeat("", n)` and `Bytes.repeat(<<>>, n)`.**
- Shown: both fault for 2^70, `foreign function binary:copy/2 raised error:badarg`. E.5 and E.20 give the empty value. Built on purpose.
- Fix: answer the empty value first, at `string.ern:351` and `bytes.ern:298`. Two lines of code.

**KI 10. Other small mends in the code, each for the next item that touches it.**
- L30: `Process.run`'s window. 1.0.0 brings `Process.spawnOwned`, which ties a process to its owner's run at the spawn, so the window can now be closed. Medium. Read.
- L82: the reader's readiness sent as a message, in `shell.ern`'s `firstPrompt` and `dropInterrupts`. Small. Read.
- L61: `ern_fs:cut/2` calls `file:truncate`. The runtime's own `ern_fs_open.c` could cut the file. Small. Read.
- L136: `process_memory_test` still asserts `Dropped >= Size`, which §10 does not promise. Drop that assertion. One line.

##### Clarity: lines whose words are stale

**KI 11. L108, a `.erc` under a `--load-path` directory.** The line says the `.erc` is removed. The build removed the directory too, once it was empty. Shown: `removed libs/leaf.erc`, status 0, and `libs` is gone. Where the program names the module, the build refuses it instead and keeps the file. Fix: say both.

**KI 12. L119, a library module renamed or removed.**
- "The present format, which 0.14.0 brought" is stale. 0.14.0 to 0.17.2 write format 16, and 1.0.0 writes 17.
- "Every build there then ends with status 70" is true of a project's build. The library's own build ended with status 0 and kept the file. I ran both in a copy.
- No library module was removed or renamed since 0.17.2, so a checkout of 0.17.2 does not meet it now.

**KI 13. L134, suspensions of the reaper.** The list of suites lacks `ern_owned_tests`, new in 1.0.0, which suspends the reaper at lines 148, 361 and 391. Fix: add it.

**KI 14. L33, children that send while the parent spawns.**
- The cost shows only where the message holds nothing. With a constructor of no fields, 64,000 took 0.71 s and 128,000 took 2.3 s. With `Hello(Int)`, 128,000 took 0.6 to 0.95 s.
- I did not reproduce 8.8 s. Fix: say "one message that holds nothing", and measure again.

**KI 15. L99, `ern install` and a swapped link.** The reason "needs the runtime's helper, since the host's `file:open` has none" is out of date. The runtime now has its own open in C, `ern_fs_open.c`, where an open that follows no link is a small addition. This is the one reason I found that an earlier milestone had and a later change removed. The decision in §11 still stands.

**KI 16. Small wording.**
- L138: a comma or "and" is missing between "`ern_os_tests`" and "`ern_open_file_tests`'".
- L100: the job now also says `ern install: leaf 1.0.0 is installed; ern install writes its pages`, status 1. Running it again mends it.
- L18: the whole build took 3.13 s here, where the line says 4.4 s.

**KI 17. `README.md:97` and `CHANGES.md:7` differ.** README says "A defect mended to do as the report says does not" step the major number. CHANGES says any release that refuses a program the last one accepted does. L22 and L15 fall between the two. Fix: CHANGES takes README's sentence.

The names of functions and tests that I looked up in the code exist. So do the `otp_bugs.md` numbers and the log headings the file cites. The programs and messages I ran are in 1.0.0's spelling.

##### Lines a reader would take for a reason not to use Ernest

1. **L51, a failed TLS handshake.** A wrong certificate gives `Io.Other("TLS client: In state wait_cert_cr at ssl_handshake.erl:2314 generated CLIENT ALERT: Fatal - Bad Certificate selfsigned_peer")`. A first user meets it. The mend is a constructor of `Io.Error`, medium. A new constructor refuses every full `match` on `Io.Error`, so after 1.0.0 it costs 2.0.0. It is decided in E.18, but this is the last cheap moment to ask again.
2. **L108, a build deletes a compiled module it did not write.** One who keeps a `.erc` without its source meets it. The mend is to spare `--load-path` directories, a change of §11.1. Looks small; I did not read how far it reaches.
3. **L67, L71 and L72, peak memory.** `String.toLower` of 3 MB peaked at 553 MB, and `Regex.split` of 31 MB at 727 MB. A 1 MB Markdown paragraph peaked at 353 MB. The first two are the host's. Working in pieces would mend `toLower`, medium.
4. **L92, a long line in the shell.** A program that prints a 1 MB line took the shell to 576 MB, from 124 MB at rest. Printing a large JSON value does it. The mend is to cut the line before it is split into graphemes, medium.
5. **L12 and L13, no help for a callback that receives.** The refusal is right and gives no way on. A first user meets it. Decided. Small to medium.
6. **L96, a library that uses an installed package.** `leaf 1.0.0 is not under lib; ern unpack puts it there`. The message tells the way. Decided.
7. **L59, `Os.run` has no bound on output.** 200 MB of output peaked at 498 MB. Decided in E.23. A bounded function can be added later without a break.
8. **L78, `String.lastIndexOf`.** 8,000 letters `a` in 16,000 took 3.5 s, and the time is quadratic. Built on purpose, but it reads badly for a server. Medium.
9. **L57, a stray `erl_child_setup: failed with error 32`.** Seen in 2 of 25 runs. The host's, report 1.

L21 and L20 (KI 3, KI 4) also belong high here. By the file's own first paragraph, L21 does not belong in it, since nobody builds it on purpose and nobody decided it.

##### Every line, in the file's order

"R" marks a line that I read only. All others I ran, some at a smaller scale.

**Language**
- L11 page hides equality: holds. Code (KI 8).
- L12 receiving callback, no help: holds. Decided.
- L13 two functions with no help: holds. Decided.
- L14 string split by `<>`: holds. Decided, §4.6 states it.
- L15 one-hole interpolation: holds. Report (KI 2).
- L16 mismatch at `Never`: holds. Decided.
- L17 thousands of clauses: holds. 4,000 in 1.27 s and 16,000 in 10.6 s, whole builds. Code, `ern_exhaust:grouped_useful/3`.
- L18 16,000 constructors: holds. Code, `ern_canonical:constructor/4` and `ern_emitter:constructor_at/2`.
- L19 incremental build passes: holds. Report or `ern_build` (KI 6).
- L20 order of declarations: holds. Report (KI 4).
- L21 help's quotes: holds. Help (KI 3).
- L22 local annotation: holds. Code or report (KI 1).
- L23 doubling types: holds. 17 lines took 1,554 MB and 2.7 s. Code.
- L24 255 parameters: holds. Report and code (KI 5).
- L25 segment number: holds. Code (KI 7).

**Processes**
- L29 `Test.reaches` in a flood: R. The host's.
- L30 `Process.run`'s window: holds, R. Code (KI 10).
- L31 crowd of faults: holds. A spawn waited up to 2.5 s here, on a loaded machine, so that is no new figure. Code.
- L32 many owned processes: holds, quadratic. 25,000 took 0.63 to 0.69 s. Code.
- L33 children that send: holds, words changed (KI 14). The host's.
- L34 no wait for an alarm: holds. Decided.

**Foreign**
- L38 host's name in a fault: holds. Decided, §8.4 and §12.3 state it. The number in `$type_3` depends on the program.

**Nodes**
- L42 a node grows: holds, R. Decided.
- L43 peer without limit: holds, R. §12.5 states it.
- L44 distribution buffer: R. The host's.
- L45, L46: hold, R. Report (KI 6).

**Tcp and TLS**
- L50 socket not given back at once: holds. Decided, E.18.
- L51 handshake text: holds. Decided, E.18.

**Fs, Os, Io**
- L55 no lock: holds. Decided.
- L56 variable not UTF-8: holds. Decided.
- L57 `erl_child_setup`: holds. The host's.
- L58 `closeInput` and deadlock: holds, now shown. Report (KI 6).
- L59 `Os.run` unbounded: holds. Decided, E.23.
- L60 loop of links: holds. E.17 states it. The text misleads.
- L61 `Fs.copy` on FUSE: holds, R. Code (KI 10).

**Rest of the library**
- L65 `trimEnd`: holds, 131 ms. Code.
- L66 searches: hold, 11 to 26 ms. Code.
- L67 `toLower`: holds. The host's.
- L68 `LIMIT_HEAP`: holds. The host's, G.13 states it.
- L69 no `Regex` quote: holds. Decided.
- L70 digests whole: holds. Decided.
- L71 `Regex.split` memory: holds. The host's.
- L72 `Markdown.parse` memory: holds. Code.
- L73 full collections: holds at 6 MB. The host's.
- L74 `- | -`: holds. Decided, G.2 states it.
- L75 `toAsciiLower`: holds. Decided.
- L76 no-break space: holds. The text misleads.
- L77 `repeat`: holds. Code (KI 9).
- L78 `lastIndexOf`: holds. Code, `ern_string:match_at/4`.

**Shell**
- L82 dropped interrupt: holds, R. Code (KI 10).
- L83 two units for a `let`: holds, R. Code.
- L84 and L85 narrow windows: R. Code.
- L86 no test for a failed trim: holds, R. Tests.
- L87 file numbers in 32 bits: holds, R. The host's.
- L88 binding of an old version: holds, exact text. Code.
- L89 unfinished input from a pipe: holds. 1,000 lines took 1.42 s. Code.
- L90 long sessions: holds. 1,000 `let`s took 8.06 s. Code.
- L91 standing fault: answered right in my one run. A flake, not hunted.
- L92 long line: holds. Code.

**Packages**
- L96 package over the installation: holds. Decided.
- L97 name not UTF-8 in `lib`: holds. Code.
- L98 helper and the lock: holds, R. Code, `ern_exec.c`'s `hold_job_lock`.
- L99 swapped link: holds, R, reason changed (KI 15). Decided.
- L100 file at `share/man`: holds, words changed. Code.
- L101 directory times: R. The host's, report 42.
- L102 kept copy: holds, `permission denied` until the mode is mended. Code.
- L103 `priv` one directory too deep: holds, R. Code, `ern_code:without_application/1`.
- L104 two `VERSION`s: holds. Report (KI 6).
- L105 many members: holds at small scale. 8,000 took 2.05 s. Code.
- L106 foreign `package.conf`: holds. Code.
- L107 sparse file: holds. The error's text.

**Toolchain**
- L108: holds, words changed (KI 11). §11.1 states it.
- L112 `ern doc` by times: holds, both cases. Decided, §11.4.
- L113 source edited in a build: R. Code.
- L114 crafted interface: holds, status 70 in `ern_interface:normalized_scheme`. Code.
- L115 flipped bit: R. My one flipped bit was refused in words. The host's.
- L116 unit names no source: holds, R. Code; the `dialyzer --raw` crash is the host's.
- L117 leftover manual page: holds, R. Tools.
- L118 leftover `.beam`: holds, R. Tools. No module moved since 0.17.2.
- L119: holds, words changed (KI 12). Tools.
- L120 `ern doc --verbose` silent on `Int`: holds. Code.
- L121 no dependency on `Int`: holds. After a function was added to `int.ern`, `Process` was not compiled again and `Process.runEach` faulted `error:undef`. Code. Only one who edits the library meets it.
- L122 long literal with one call: holds. 4,999 integers took 2.18 s. The host's.
- L123 many `let`s, long pipes: holds. 5,000 `let`s took 2.24 s. The host's.
- L124 many string literals: read against a build of 8,000 parts, 0.99 s. That is too small to show the square. The host's.
- L125 `--emit-erl` size: holds for a call with a second argument. 1,000 made 2.5 MB and 4,000 made 40 MB. A call of one argument grows linearly. The host's.
- L126 private examples: holds. 60 took 3.12 s against 0.75 s exported. Code.
- L127 `module cycle: Other, Shapes`: holds, exact text. Code.
- L128 body that begins with `(`: holds, exact text. §11.2 states it. The help misleads.
- L129 space `Char`: holds, exact text. §11.2 states it. A first user who documents such a function meets it, and a help would do.
- L130 `ern format -` on a directory: holds, both cases, ended by `timeout`. The host's, report 39.

**Tests and tools**
- L134: holds, R, list changed (KI 13).
- L135, L139, L140, L144, L145: flakes, not hunted. The tests they name in `ern_cli_tests`, `ern_restart_ends_tests`, `ern_node_tests` and `ern_tcp_tests` exist.
- L136: holds, R (KI 10).
- L137 unquoted paths: holds by the `Makefile`'s own comment.
- L138: holds, R. The counts are right: four places in `ern_rt_tests`, one in `ern_peer_tests`, three in `ern_tcp_tests`.
- L141 `link/1` in `ern_fs:opening/4`: holds, R.
- L142 `make unchecked`: holds, R. I did not check that the documents hold no empty block.
- L143 `make edits`: not checked beyond the target's existence.
- L146 one trace pattern for the node: holds, R.
- L147 catch-alls that cannot come: decided. I did not count them again.
- L148 launchd checks: holds, R. They need a Mac.
- L149 screen drops past the last column: holds, R, `pty.ern`'s `isOnScreen`.

**Site**
- L153 sideways scroll: not checked. It needs a browser.
- L154 and L155 `shell.sh` killed: hold, R.
- L156 link check: holds, R, `check.ern`'s `valuesOf` and `links.ern`'s `unquoted`.

These lines are already stated whole in the report and could leave the file: L14, L38, L43, L50, L59, L60, L68, L74.

##### Where Ernest made the work harder

- A string in a hole must take the other quote. I hit `[malformed-hole]` three times. The help told the way each time.
- `Regex.Regex` gives `unknown type` with no help. The type is `Regex.Pattern`.
- `result.output` on `Os.Finished` gives `has no field` and does not name the fields `status`, `stdout` and `stderr`.
- `List.length` was helped at once: "`List.size` counts".

##### What I read and did not read

- **Whole:** `docs/known_issues.md` and its diff.
- **In part:** the report sections the lines cite, and the functions and tests they name.
- **Not at all:** the plan, any other reader's files, and the machines and the site as deployed. Of the log I matched headings only, by a script, and read no entry.
- **Large figures:** I did not repeat those over a few seconds or a few GB.
- **State:** I edited nothing in the clone, and its status is clean. For L119 to L121 I built in a copy in my scratch directory, now removed. No Erlang host was running when I last looked.

### MIG: the projects moved

#### Reader MIG: the projects moved to 1.0.0

This is the full report again. It corrects three details of the first copy: the count of libraries whose pages I compared, the wording of MIG2's places, and MIG6's functions. No finding changed.

All six projects move, and all six pass their tests on 1.0.0 with the same case lines as on 0.17.2. No case fails because of a fault in Ernest. The one case that failed after the move was foretold by the opening of the changes. I met one silent change the opening does not name: over TLS, `Left(Closed)` can now be `Left(Truncated)` (MIG1).

##### The tests' counts

| Project | 0.17.2, unmoved | 1.0.0, moved |
|---|---|---|
| template | 1 + 61 | 1 + 61 |
| http | 176 + 61 | 176 + 61 |
| httpd | 243 + 61 | 243 + 61 |
| epx | 149 + 61 + 2 | 149 + 61 + 2 |
| matrix | 93 + 61 | 93 + 61 |
| libsodium | 936 + 61 | 936 + 61 |

- 0 failed everywhere. The 61 are the cases of `tools/docs.ern`, one file that all six share byte for byte.
- httpd's first run on 0.17.2 stopped because `lib/` held no http 0.5.0. I took the published archive from an earlier session's scratch directory. Its sha256 is the one in `package.conf`.

##### Findings of Ernest

###### Defects

**MIG1. The opening of the changes leaves out a silent change: over TLS, `Left(Closed)` can now be `Left(Truncated)`.**
1. Place: `CLONE/CHANGES.md`, section 1.0.0, the opening.
2. Quote: "One answer changes with no refusal to show it. `Os.read` answers `Exited`…". `Truncated` stands in the opening only as a clause that a full match gains.
3. What is wrong: a program that matches `Left(Io.Closed)` and has a `_` or `Left(error)` clause still builds, and does something else. The library bullet further down says so, but the opening does not. A first user meets it in any client that reads a body to the close from a server that sends no closing alert.
4. Shown: http's example `fetch` against a loopback HTTPS server that closes without the alert.
   - 0.17.2 printed `body: 8 bytes` and the shape, status 0.
   - 1.0.0 printed `fetch: cannot read the response's body: truncated`, status 1.
   - With the alert sent, both print the body.
   - The cause is `http.ern:1221`, `Left(Socket(Io.Closed)) -> Right(#(bytes, <<>>))`.
5. Fix: name it in the opening beside `Os.read`. That changes the note alone.

**MIG2. A character compared inside a lambda is refused without the help that the opening promises.**
1. Place: the compiler's type-mismatch help, and the opening of `CHANGES.md`.
2. Quote: "Where a `Char` is expected, `ern build` refuses it, with the help ``a character is written `$a` ``."
3. What is wrong: for `fn(char) = char == '/'` the help is `the types differ at Char and String`. The whole lambda is marked, not the literal. It was met in three of the four modules whose characters were refused: `http.ern:1574`, httpd's `static.ern:259` and `tools/docs.ern:1029`. A first user meets it.
4. Shown: `List.filter(String.toList(text), fn(char) = char != '/')` prints
   ```
   [type-mismatch] the argument does not fit List.filter: expected (Char) -> Bool, found (String) -> Bool
   = help: the types differ at Char and String
   ```
   - The same help comes for `match char { '/' -> 1 | _ -> 0 }` in a lambda, and for `List.contains(['a', 'b'], char)` in one.
   - `fn(char) = if char == ' ' then true else Char.isAlpha(char)` has no help at all, and marks the innocent `char` of `Char.isAlpha(char)` (`docs.ern:1405`).
5. Fix: where the types differ at `Char` and `String` and a one-character string literal in the lambda fixed the type, give the character help at that literal. It changes a message.

###### Clarity

**MIG3. Only the first unknown module of each function is reported, so the names take many builds.**
1. Place: the `unknown-module` check.
2. Quote: "`ern build` refuses each name and each `use` that names nothing" (the opening).
3. What is wrong: `fn g() : Int = B.one + C.one + D.one` reports `B` alone. httpd's first build wrote 256 messages in 1,544 lines. 249 of them asked for a `use`, and they came to 36 distinct lines. Five more `use` lines came out over rounds 2 to 6. A first user with modules in directories meets it.
4. Shown: my probe `m.ern` with four unknown modules never named `C`, though three functions wrote it.
5. Fix: report every unknown module of a function, and each module once a file with its count of places. It changes the output.

**MIG4. The mark of a list pattern misses the character it speaks of.**
1. Place: the pattern's position in a type mismatch.
2. Quote: `'.' :: extension ->` is marked from `::` on, column 13, and the `'.'` stands at column 9.
3. What is wrong: the help says ``a character is written `$.` `` and the mark lies on the other half. 0.17.2 marks the same place, but there the help did not name the literal. A first user meets it.
4. Shown: `config.ern:298`, `static.ern:440` and `http.ern:1592`.
5. Fix: mark the pattern from its first character, or the literal. It changes the mark.

**MIG5. `Io.Invalid` without its text has no help.**
1. Place: type-mismatch where a constructor lacks its argument.
2. Quote: `expected Io.Error, found (String) -> Io.Error`.
3. What is wrong: nothing says that `Io.Invalid` takes a text. For a `<-` the message is longer and has no help either: `found Either((String) -> Io.Error, #(Http.Response, Bytes))`. The opening does tell of it. A first user who wrote a bare `Io.Invalid` meets it.
4. Shown: `fn invalid() : Io.Error = Io.Invalid`, and httpd's `shell.ern:970` and `1297`.
5. Fix: ``help: `Io.Invalid` takes a String``, for any constructor whose result is the type expected. It changes a message.

**MIG6. A match with many character clauses is refused one clause a build.**
1. Place: type checking of a `match`.
2. Quote: `'"' -> Some(#('2', '2'))`, the first of the clauses at `http.ern:1611` to `1622`.
3. What is wrong: only the first mismatch of such a match is reported. Doing just what each help says, the two functions `encoded` and `encoding` of http took 36 builds. A person mends the whole match at the first message, so this costs little. The opening could say to move every literal at once.
4. Shown: a script that applied each help and built again. Rounds 1 to 36 each mended one or two literals.
5. Fix: one sentence in the opening. It changes the note alone.

###### Where the language made the work harder

- The pair pattern `fn(#(lineNumber, block)) = match block {` became `fn(Markdown.Located(line = lineNumber, =block)) = match block {`. It no longer fits the line, so `ern format` moved three whole matches 15 columns to the right.
- The 82 changed lines of `docs.ern` are mostly that layout.

###### Kept for a reason that is gone

I met nothing of the kind in my area.

##### What moved, project by project

Every project also takes the moved `tools/docs.ern` (43 lines in, 39 out): 15 characters, and the places that read `Markdown.located`.

| Project | Own files changed | Lines and rule | Builds until it built |
|---|---|---|---|
| template | 0 | only `tools/docs.ern` | 3 |
| http | 2 and `package.conf` | 34 lines, 66 characters | 1 after the script |
| httpd | 11 and `package.conf` | 41 `use` lines in 9 files; 9 characters in 8 lines; 1 whole name; 3 `Io.Invalid`; 1 expected text | 8 |
| epx | 0 | none | 1 |
| matrix | 0 | none | 1 |
| libsodium | 29 | 36 `use` lines | 3 |

- **The names' help was right every time.** In httpd's `static.ern:110` it rightly gave the whole name, `ErnestHttpd.Static.contentTypes`, instead of a `use`.
- **The report was never needed.** The opening gave the shape `Markdown.Located(=line, =block)`, where the messages said only that the types differ.
- **The script for the characters** tells code from strings, raw strings and comments, and got no line wrong. It does not read a doc example's code, and it cannot tell a one-character string already in 1.0.0's form, `'a'`, from an old character. A plain search and replace would get one line wrong: httpd's `config.ern:1486`, where `'o'` stands inside a string.

**To get past the floors and the packaging:**
- A floor of 0.17.x does not refuse 1.0.0. After a failed build it says `written for ern 0.17.0, and this is ern 1.0.0-dev`.
- I set the floor to 1.0.0 in http and httpd, which `1.0.0-dev` accepts.
- `make release` refuses a `-dev` version, and its recipe refuses a development build of `ern` too. So I packed http by hand as 0.6.0, and named it with its checksum in httpd's `package.conf`.
- With the published http 0.5.0, httpd's build fails in `lib/http`, and says plainly `name a later release of http`.

##### The silent changes met

- **`Left(Truncated)` over TLS:** MIG1.
- **`Json.errorText`'s quotes:** httpd's refusal of a configuration now reads `unexpected "x" at line 1, column 15`, where it was `'x'`. The opening says so. It failed one httpd case, "writes a text that is not JSON in words". Cause: the move.
- **Characters in `utf8` segments:** 24 literals of `http.ern` and one of `web_server.ern`, such as `<<'\n':utf8>>`, build unmoved as strings. The bytes are the same, so nothing changes.
- **Not met:** a name that reaches another module, a match that lost a case, a program that waits, or a doc example that passes for another reason. The refused doc examples name their code, and each is still refused with that code.

**Compared under both releases:**
- httpd's answers to 18 requests, plain, redirect and TLS; a shell session over a WebSocket; its access log, its standard error, and 7 configurations it refuses. Only the `Json.errorText` quotes and the shell's own version and `Char` output differ.
- The examples' output of http, epx, matrix and libsodium. Only `clock_face` (the time) and `password` (random salts) differ.
- The module pages of http, httpd, epx, matrix and libsodium. Only the version line differs.

##### For each project's people

- **template.** Only `tools/docs.ern` changes: write its 15 characters with `$`, and read `Markdown.located` through `Markdown.Located(line = lineNumber, =block)`. `longSentencesOf` then takes a `List(Markdown.Located)`, and `blocksOf` answers one. Run `ern format` after. The five others copy the file.
- **http.** Write all 66 characters with `$` in one pass, the `utf8` segments too, since those give no refusal. Decide what `readToClose` (`http.ern:1221`) does with `Truncated`: today a body cut without the alert becomes an error. Then reword `http.ern:60`, `http.ern:954` and `docs/design.md:113`, which still say that a cut cannot be told "over TLS too". Set the floor to 1.0.0.
- **httpd.** Release http first, then name its new version and checksum. Add the `use` lines the messages ask for, and build again until no new one comes, about seven times. Give the three `Io.Invalid` of `shell.ern` a text, and change the expected text at `config.ern:1486`. `docs/design.md:119` quotes the old `Json.errorText` form too.
- **epx.** Nothing in `src/`, `examples/`, `test/` or `probe/` changes. Take the template's `tools/docs.ern`.
- **matrix.** Nothing in `src/`, `examples/` or `demo/` changes. Take the template's `tools/docs.ern`.
- **libsodium.** Add the 36 `use` lines the messages ask for, in two rounds, then run `ern format`. Take the template's `tools/docs.ern`. The moved source no longer builds on 0.17.2, which refuses `use Libsodium.RandomBytes` beside it, so set the floor to 1.0.0.

##### What I read

- **Whole:** the two briefs, and the first section of `CHANGES.md` down to the guides. My brief allows only its opening, so I knew more than a user would. I took each mend from the messages and the opening.
- **In part:** the Makefiles, and the sources at the places that changed or that use a changed name.
- **Not at all:** the report, the projects' other documents beyond a few lines a search found, and the C and Erlang under `erl/`.
- **Not run:** `make demo`, epx's probe and `make release` to the end, and httpd's shell over TLS in my own comparison. `demo/plot.ern` and `probe/window.ern` were built and not run.

The patches are in `P/scratch/MIG/patches/`, and the logs are in `P/scratch/MIG/logs/`. I left the moved copies uncommitted in `S/projects/`. No process of mine is left, and the large trees in my scratch directory are removed.

### C1: the lexer, the parser, the formatter, Emacs, the emitter

#### C1: lexer, parser, formatter, Emacs mode, emitter

I found no program that runs otherwise than its text says, no crash, no hang and no quadratic time. Eight defects follow, none of them silent. The first two are what a first user meets.

Paths are under `CLONE`. Every program was run with `CLONE/bin/ern`.

##### Defects

**C1 1. In Emacs, Return deletes the space of `$ `.**
1. `editors/emacs/ernest-mode.el:1232`, the mode's setup.
2. `(setq-local electric-indent-chars (append '(?} ?\) ?\] ?| ?>) electric-indent-chars))`
3. Emacs has `electric-indent-mode` on by default. At Return it deletes the spaces that end the line, so a space's character literal loses its space. The file is then refused, `` `$` needs a character after it``. A first user in Emacs meets it who writes `1 -> $ ` or `let space = $ ` and presses Return. No test of the mode presses Return. `delete-trailing-whitespace` leaves the space alone.
4. Batch Emacs 30.1, `electric-indent-mode` on, the mode loaded, `let space = $ ` inserted, `newline` called, then `| 2` typed. The buffer was `"let space = $\n| 2"`. `        1 -> $ ` in a `match` gave `        1 -> $\n        | 2`.
5. Fix: put the space back after a newline where the line above ends in a `$` outside a string and a comment, with a case in `editing.el`. A user sees it.

**C1 2. `\"` in a hole is given the wrong help.**
1. `src/toolchain/lexer/ern_lexer.erl:238`, `illegal_help/2`; §11.5's paragraph on holes.
2. `"a raw string, between backticks, takes a backslash as written"`
3. Escaped quotes in a hole are likely the commonest mistake of a user from another language. The help tells them to make a raw string, where the fix is the other quote. The code follows §11.5's sentence. A first user meets it.
4. `fn f(xs : List(String)) : String = "a \{String.join(xs, \", \")}"` printed ``1:57: [illegal-character] illegal character `\` `` and that help. With `", "` unescaped the help is the right one, ``a string in a hole takes the other quote, `'...'` in `"..."` ``.
5. Fix: before `"` or `'`, give the other-quote help. It changes §11.5's sentence and what a user sees.

**C1 3. In a hole of a hole, two helps send the user back and forth.**
1. `src/toolchain/lexer/ern_lexer.erl:598-605`, `malformed_hole/1`.
2. `"a string in a hole takes the other quote, " ++ Within ++ " in " ++ Around`
3. The help reads only the innermost quote. Between both quotes only a raw string stands (§2.5), and neither help says so. A user meets it with a lambda in a hole that itself holds an interpolation.
4. Three versions of one line:
   - `"a \{String.join(List.map(xs, fn(x) = '<\{if x == '' then '-' else x}>'), ', ')}"` is refused at the inner `\{`: ``takes the other quote, `"..."` in `'...'` ``.
   - Written so, `if x == "" then "-"`, it is refused at the outer `\{`: ``takes the other quote, `'...'` in `"..."` ``.
   - With `` `` `` and `` `-` `` it builds, and prints `a <a>, <->`.
5. Fix: where both quotes stand around the hole, the help says that a string there stands between backticks. A user sees it. §11.5 says the example is "written by the quote around the hole", so its sentence changes too.

**C1 4. A line break in a hole is refused without a word of the line.**
1. `src/toolchain/lexer/ern_lexer.erl:598-605`; §11.5.
2. `` `\{` needs an expression followed by `}` ``
3. A first user who breaks a long hole over two lines is told about quotes and raw strings. As text, the same break has `a line break in a string literal`, with the help ``use `\n` ``.
4. `"a \{n +` and, on the next line, ` 1}"` printed `` 1:29: [malformed-hole] `\{` needs an expression followed by `}` `` with the help on quotes.
5. Fix: where the line's end, not a quote, cuts the hole, say that a hole stands on one line and to bind the value first. It changes §11.5 and what a user sees.

**C1 5. The bit count of a bitstring leaves out its `utf` segments.**
1. `src/toolchain/checker/ern_typecheck.erl:11119`.
2. `" bits, not a multiple of 8"`
3. The refusal is right and the number is wrong. 0.17.2 says the same of `'a':utf8`. A string in a `utf` segment is new, so more will meet it.
4. `fn f() = <<"a":utf8, 1:size(4)>>` printed `[unaligned-bitstring] the bitstring is 4 bits, not a multiple of 8`. It is 12 bits. A pattern says `the pattern is 4 bits`.
5. Fix: count a literal's bytes, or say `4 bits beside its utf segments`. A user sees it.

**C1 6. A block comment that opens a doc example's body is put on a line of its own.**
1. `src/toolchain/formatter/ern_format.erl:152-172`, `example/2`.
2. `case {string:trim(Declared), body(Body, Before)} of`
3. The body begins at its first token, so a comment before that token is laid out with the declarations. §11.6 says a block comment "that opens a line stays beside what follows it there". No meaning changes. Only one who writes such an example meets it.
4. In a `///` block, the example `/* c */ g( 1 )` became `/* c */` and `g(1)` on two lines. In a function's body the same line stays `/* c */ g(1)`.
5. Fix: begin the body at the comments that stand on its first token's line. A user sees it.

**C1 7. `$\(` is told how to write a hole.**
1. `src/toolchain/lexer/ern_lexer.erl:679`.
2. ``"a hole is written `\\{...}`"``
3. A character holds no hole. A user with a regular expression's habit writes `$\(` for `$(`.
4. ``let open = $\(`` printed `` unknown escape `\(` `` and ``help: a hole is written `\{...}` ``.
5. Fix: in a character, name `$(`. A user sees it, and §11.5's sentence gains "in a string".

**C1 8. A line of `CHANGES.md` has a broken code span.**
1. `CHANGES.md:57`.
2. ``or `None```. It had no help``
3. The span opens with two backticks and ends in three, so it does not close there. A reader of the release notes meets it.
4. Read, not rendered. `/usr/bin/grep` for three backticks inside a line finds this line alone in `CHANGES.md`, the report, the guides, `README.md` and `docs/diagnostics.md`.
5. Fix: a space before the last two backticks. Only the page changes.

##### Matters of clarity

**C1 9. Changed behavior that no test holds.** I took each piece out in a copy in my scratch directory and ran the clone's test module of that component over it. All its tests still passed. A maintainer alone is concerned. By hand each of the first three behaves rightly today.
- `ern_lexer.erl`, `char_body/4`: `$\` cut short at a hole's end being the malformed hole.
- `ern_lexer.erl`, `string_end/3` and `after_string/4`: a carriage return ending a string's line.
- `ern_parser.erl`, `is_alias_body/1`: `type T = (Int)` having no alias help. A mutant that gives the help passes.
- `ern_parser.erl`, `use_target/2`: `use Lib.{` wanting a `use`'s target for completion.
- `ern_pretty.erl`, `fits/3`: a block comment of several lines in a bracket breaking the bracket. The mutant lays `type Ab_c(compare, /* 0` on one line.
- `ern_format.erl`, `lead_opening/2`: the space before a comment led by the next token, `x= /* 1`, where the mutant writes `x=/* 1`.
- `ern_format.erl`, `is_followed_down/1`: a comment after a `<-` going to the next line.

Fix: a case for each. Nothing a user sees.

**C1 10. `string_segment_test` holds no change.** `src/toolchain/formatter/test/ern_format_tests.erl:215`. 0.17.2's `ern format -` lays out that text exactly the same, so the test passes with the `utf` literal taken out. It is a fair guard, and its comment could say so.

**C1 11. `Within` and `Around` mean opposite things in two files.** In `ern_lexer.erl:599`, `Within` is the string inside the hole. In `ern_parser.erl:3059-3073`, `Within` is the quotes around the text, and `Around` is the same list one quote shorter. In `ern_parser.erl:599-1473`, `Within` is also what a declaration stands in, a module or an input. The tests call the quotes `opened`. Fix: `Opened` for the quotes everywhere.

**C1 12. `documented/1` is two things.** In `ern_parser.erl:1018` it answers a doc block's text and lines. In `ern_docs.erl:356` it answers whether a declaration is listed. Fix: `doc_and_lines/1` in the first, `is_listed/1` in the second.

**C1 13. `#printer.code` is a column.** `src/toolchain/formatter/ern_pretty.erl:75`, `code = 0`. In `ern_format.erl` beside it, `code` is the source's tokens. Fix: `code_column`.

**C1 14. The comment on `help_text/1` leaves out a hole.** `src/toolchain/parser/ern_ast.erl:172` names "an argument or a callee". `ern_typecheck.erl:5468` calls it for a hole too, and `docs/code_glossary.md:12` still says "a hole's name". Fix: "an argument, a callee, or a name or a field that a hole holds" in both.

**C1 15. A capitalized name is called two things.** `ern_parser.erl`, `refuse_operand/2`, now says ``the name `Io` cannot follow an expression``, since such a name is most often a module's or a constructor's. `{ let x Some }` still says ``instead of the type name `Some` ``, and `ern_parser_tests.erl:1551` holds it. The same reason applies there. A user sees it. Low.

**An earlier milestone's leaving.** `ern_literal:escape/2` takes the quote around a literal. Since a character has no closing quote, its one caller with a quote is `string_text/1`, with `"`. Every other caller passes `none`. The parameter could go into `string_text/1`.

##### Where the language made the work harder

- `$ ` ends a line in a space that nobody sees, and tools that trim lines break it (C1 1). The known issue at `docs/known_issues.md:129` is the same cause.
- Two levels of holes use up both quotes. Only the raw string is left, which takes no escape (C1 3).

##### Would each new test fail without its change?

This is by reading, but for the 49 mutations I ran.
- **Lexer, parser, page.** The tests of `$a`, either quote, holes, words in a hole, headings by underline, alias helps, doc blocks beside a bar, `use` targets and helps with nested quotes would fail. 24 of 31 mutations here were caught. One that was not changes nothing.
- **Formatter and printer.** 12 of 18 mutations were caught. Three that were not are in C1 9. Three others changed no layout of 1,026 generated programs.
- **Emitter.** I ran no mutation. By reading, `clause_function_frames_have_lines_test`, `docs_chunk_host_names_test`, `let_order_constant_test`, `let_order_first_fault_test`, the hole programs and the `utf` programs would fail. `constant_forms_test` holds the checker and the emitter to one answer.
- **`spawnOwned`'s site** is held by `ern_owned_tests`, not by the emitter's tests.
- **Generated programs**, grammar, lexical and typed, derive holes, both quotes and `$` characters.

##### What I tried that held

- About 100 texts through the lexer and 80 expressions in and out of a hole: the same trees, the right columns, none asking for more input.
- Ten seeds of about 1,026 generated programs with random comments through `ern format`: the same tree, laid out once. One report was my own check's error, over a pun.
- Each source under `src`, `examples`, `tour` and `tools` with its white space thrown about, twice, 208 runs: none bad. In a copy of the repository, what `--check` refuses is under `docs/proposals`, `test/build` and `editors/emacs/test/half_typed`.
- 60,000 mutated source lines: no crash. 17 shapes of holes to 8,000: linear.
- The Emacs mode's strings against the lexer's over 1,203 texts: no difference. 61 buffers laid out through the mode: as `ern format` writes them.
- Of 1,020 generated layouts without comments, the mode reindents 46 otherwise. Those I looked at are an `if` or a lambda as another `if`'s or a `match`'s operand, which nobody writes.
- The order of top-level bindings with constants in every form, faults in guards and holes, `spawnOwned`'s site as a call, a value, a pipe and in a hole: as §8.5, §5.9 and E.21 say.

##### What I read

- **Whole:** `ern_lexer.erl`, `ern_format.erl`, `ern_pretty.erl`, `ernest-mode.el` but its first 100 lines, `docs/design/emacs_mode.md`, `docs/code_style.md`, `test/ern_grammar_programs_tests.erl`, my diff, the report's §2, §4.6, §5.11, §8.5, §11.6 and Appendix A, and `CHANGES.md` 1.0.0.
- **In part:** `ern_parser.erl`, `ern_emitter.erl` and `ern_docs.erl` (the changed functions and what stands around them), `ern_literal.erl`, the checker's constants and holes, §11.2, §11.4, §11.5, the glossary (searched), `known_issues.md` (searched for each defect), `CHANGES.md` 0.17.2 and 0.17.1 (my part's lines), the four listings.
- **Not at all:** the unchanged parts of the parser and the emitter, §11.1 but by search, the unchanged tests, `otp_bugs.md` but one search. None of my defects is the host's.

I changed nothing in the clone. No process of mine is left running, and my large files are removed.

### C2: how names resolve

#### C2: how names resolve. Report

I ran everything with `CLONE/bin/ern`, and `HOME` stood in my scratch. The programs stand under `P/scratch/C2`, trees `t1` to `t18`. No process is left running and no large file was made.

I found no qualified name in a build that reaches another thing than §4.2 says, and no sound name refused. The defects are one stale answer in the shell and seven wrong helps.

##### Defects

**C2-1. After `:reload`, a declaration that names an alias through a session's `use` keeps the alias's old body.**
1. `src/shell/ern_shell.erl:5888-5905`, `named_types/1`.
2. `false -> [maps:get(Name, Types, [Name]) | Acc]`
3. An unqualified type name is read as the session's own or as `[Name]`, never as what a `use` reaches. `Size` under `use Geo.Size` gives `['Size']`, while the changed alias is `['Geo','Size']`. shell.md:181 says a declaration "that names an alias whose body the reload changes" is compiled again. A first user meets it where a module and an alias share a name, as `geo.ern` with `Size` and `geo/size.ern`.
4. Tree `t13`, `Size` changed from `Int` to `String` between the inputs:
```
> use Geo.Size
> type Reached = Reached(Size)
> type Whole = Whole(Geo.Size)
> fn area(w : Size) : Int = 1
> fn plain(w : Geo.Size) : Int = 1
> :reload
Geo, compiled again
input 5, compiled again
input 7, compiled again
> Reached : (Int) -> Reached
> Whole : (String) -> Whole
> area : (Int) -> Int
> plain : (String) -> Int
```
   0.17.2 does the same for the two types. A changed type, not an alias, is compiled again rightly in both forms. A build is right too (`t14`).
5. Fix: read `Name` among the scope's and the input's `use`s before `[Name]`. It changes what a user sees. `reload_through_aliases_test_` writes only the whole form.

**C2-2. A help writes a library's name that a `use` has given to another module.**
1. `src/toolchain/checker/ern_typecheck.erl:13337-13341`, `code_name/4`, with its callers at 7978, 8008, 8034, 8171 and 8234. Report §11.5, toolchain.md:704.
2. "A name no form reaches there is printed as a diagnostic prints a name (above)."
3. Under `use Shop.Int`, `Int` is `Shop.Int`, and the help still writes `Int.toString(n)`. The code follows the report's sentence, and the help misleads. `shop/int.ern` and `shop/process.ern` could not be built in 0.17.2, so two of this release's changes meet here. A first user meets it with a module of their own named `Process`, `Path`, `List` or `Test`.
4. Trees `t17`:
```
use Shop.Int
export fn a(n : Int) : String = n
  = help: write `Int.toString(n)`
```
   Written so, it is refused: ``unknown name Shop.Int.toString ... drop the `use` to reach the root's Int``. I saw the same with `Int.toFloat(n)`, `\{Io.show(xs)}`, `Char.toString(c)`, `String.toUtf8(s):bytes`, `Path.toString(p)` and `Process.fromAddress(a)`. `Prelude.Path.nope(p)` under `use Shop.Path` has ``write `Path.nope` ``.
5. Fix: where `ern_resolve:reaching/2` answers `none`, give no such help, or add that the `use` is to be dropped. It changes the help and the report's sentence. No test holds the case.

**C2-3. A name unknown under a target is told to drop a `use` that it was not written through.**
1. `src/toolchain/checker/ern_resolve.erl:173-204`, `out_of_reach/4`. Report §4.2, language.md:545.
2. "the target the name was written through, the longest of those before it"
3. The comment is false. The code takes the longest target that begins the whole name, however the name was written. Since every resolving form is accepted, the name may be written whole or through a shorter `use`. The report's sentence is as wide as the code. A first user meets it where the root holds a module of the same last segment.
4. Tree `t11`, with a root `box.ern`:
```
use Libsodium.Box
export fn f() : Int = Libsodium.Box.open(1)
  = help: Box here is Libsodium.Box, which this module's `use` names; drop the `use` to reach the root's Box
```
   Without the `use`, the same name is refused again, now with no help. Under `use Acme.Shop` and `use Acme.Shop.Price`, `Shop.Price.rootOnly()` gets the help about `Price` (`t1`). At the prompt, `Libsodium.Box.open(1)` gets `:forget Box reaches the root's Box`. A misspelt `Libsodium.Box.sael` gets the right nearest name, and then the same false end.
5. Fix: keep the name's written namespace in the diagnostic, and give this help only where its first segment is that `use`'s last. The report's sentence gains "written through it". It changes the help. `use_hides_near_name_test` says it checks "the `use` the name was written through", and tries only names written by the last segment.

**C2-4. The help of two `use`s of one last segment does not look at the module's other `use`s.**
1. `ern_resolve.erl:429-454`, `told_apart/3` and `told_by/3`.
2. `told_by(Target, Count, _Uses) ->`, and `{none, shortest(Target, Uses)}`
3. It writes a `use` that another `use` collides with, or a whole name that another `use` hides. Someone with three such `use`s meets it.
4. Tree `t3`. `use Zed.A`, `use Other.A.B.C`, `use Other.B.C` gives ``write `use Other.A`, and name them `A.B.C` and `Other.B.C` ``. Followed, it is `[duplicate-use] the `use`s of Zed.A and Other.A both give the name A`. `use Zed.Lib`, `use Lib.Box`, `use Top.Box` gives ``name them `Lib.Box` and `Top.Box` ``. Followed, it is `unknown name Zed.Lib.Box.open`.
5. Fix: use `reaching/2` for the whole name, and pass over an `Above` whose last segment is in `Uses`. Give no help where neither form is left. It changes the help.

**C2-5. `use Box` beside `use Lib.Box` is told to write the `use` that already stands.**
1. `src/toolchain/builder/ern_build.erl:2758-2769`, `target_hinted/2`.
2. `[Module | _] -> Diagnostic#diagnostic{help = "write `use " ++ ern_namespace:text(Module) ++ "`"`
3. The module's `use`s stand in the `#lookup{}` it is given, and it does not read them. A first user may meet it. It is new: 0.17.2 gave no help here.
4. Tree `t18`:
```
use Lib.Box
use Box
  = help: write `use Lib.Box`
```
   Followed, it is `[duplicate-use] Lib.Box has two `use`s`.
5. Fix: pass over a module whose last segment a `use` gives, or say that `Box` names it already. It changes the help.

**C2-6. A name written through a `use` is refused as an alias that the program did not write there.**
1. `ern_typecheck.erl:6200-6217`, `alias_segment/3` and `segment_alias/2`.
2. "a qualified name whose first segment names no module here ... but an alias of the module's"
3. The code tests the first segment of the resolved namespace, not of the written one. One who builds the case meets it: the `use`'s target must be a directory with no module of its own. 0.17.2 does the same.
4. Tree `t5`:
```
use Shop.Util
type alias Shop = Int
export fn f() : Int = Util.nope()
[alias-namespace] Shop is an alias, which is no namespace
  = help: write `Int.Util.nope`
```
   The fill `Ops(..Util)` gives `Int.Util` in the same way.
5. Fix: test `written`'s first segment, and only where no `use` gives it. It changes the refusal to `unknown name Shop.Util.nope`.

**C2-7. `use Prelude.Some` is helped with a name that is then refused.**
1. `ern_resolve.erl:238-251` and 373-392, `declared/1` and `declaration_named/3`.
2. `case sets:is_element(Name, Declared) of true -> {plain, "Prelude." ++ ...`
3. `Declared` holds types, aliases and constructors in one set. A type `Some` of the module's hides no constructor `Some`. One who builds the case meets it. 0.17.2 does the same.
4. Tree `t18`. `use Prelude.Some` over `type Some = Some2` gives `` `Prelude.Some` names it without a `use` ``. Then `Prelude.Some(1)` is refused, ``[overqualified-name] ... help: write `Some` ``.
5. Fix: keep types and constructors apart in `declared/1`, and ask by `Kind`. It changes the help.

**C2-8. `..Prelude.Some` is told to write `..Some`, which names no namespace.**
1. The `prelude-namespace` refusal of a fill, in `ern_typecheck.erl`. I did not note its line.
2. ``write the namespace after `..` as it is, `..Some` ``
3. The help is given for a constructor, which is no namespace. One who builds the case meets it.
4. Tree `t5`, file `f1`: `Ops(..Prelude.Some)` printed the help above. By §4.2 no namespace `Some` is there. I did not follow this help in a module without a type `Some`.
5. Fix: give the help only where the name is a prelude type's. It changes the help.

##### Clarity

**C2-9.** `ern_resolve.erl:262-290`, `first_refused/4`. `Module` names the tuple `{BySegment, Declared, SessionUses}`, and `SessionUses` is the session's and not a module's. `Place` names `{OwnNamespace, Uses}`. Elsewhere `Module` is a module's namespace. A maintainer meets it. Fix: name them for what they hold, or pass a map. No user sees it.

**C2-10.** `reaching` names three things: the form that reaches a namespace (`ern_resolve:reaching/2`), the targets that may reach a type (`ern_build.erl:2141`), and the text `` `compare` `` (`ern_typecheck.erl:11249`). A maintainer meets it. Fix: rename the last two. No user sees it.

**C2-11.** `ern_resolve:first_segment/3` is given a segment and answers a namespace, so its name says its argument and not its answer. A maintainer meets it. Fix: `named_by_segment`, or the like. No user sees it.

**C2-12.** `ern_namespace:is_name/1` (line 33) answers `true` for `[]`, which is neither "a namespace or a qualified name", as its comment says. By reading alone; I made no `.erc` that shows harm. Fix: refuse `[]`, or say it in the comment.

##### Where the language made the work harder

Nothing. My programs were small.

##### Left standing by a removed reason

I found none. I searched the sources and the design notes for the outward search, its recorded resolutions and its "nearer" module. `is_resolved_as`, the "too long" errors and the old table are gone from the code and the comments.

##### What passed

- **Kinds of name:** value, type, constructor, record, alias, foreign type, foreign function, `let`, operator member, requirement and fill. I tried each by its last segment, through a longer `use` and whole. All gave the same values.
- **A module's own namespace** under its own `use`, and in a fill.
- **A `use` of each wrong kind:** every text agrees with §11.5 but for the helps above.
- **Library names:** refused as a first segment alone, and taken below one. `Prelude` is refused anywhere. A program whose `use`s hide `Int`, `List`, `Io`, `Float`, `Map` and `Option` still ran its holes, its `derives compare` and its requirements rightly.
- **Packages:** a package's module, a linked checkout's, and a source beside `src`.
- **Doc examples:** names resolve as §11.2 says.
- **Incremental against fresh builds:** a directory's last module gone, a directory turned into a module, a module turned into its parent's type, a cycle by `use`s alone, and a load path's module hidden, gone and back. All agreed but one, which `known_issues.md` line 19 holds (`Unit` under `use Game.Unit`). I saw both of its halves, and its words are still right. No other defect here stands in the known issues or in `otp_bugs.md`.

##### Tests

By reading, `names_resolved_through_the_uses_test`, `shortest_form_test` and the changed `own_qualified_undeclared_test` would fail with the old lookup. So would `own_names_qualified_test` in the command line's tests. The regression tests for an alias written whole, a recursive group through an alias and `derives` under an ambiguous name each hold their case. I took no change out to prove this, and I ran no test module.

No test holds:
- a name written whole, or through a shorter `use`, that is unknown under a target (C2-3);
- a library's namespace hidden by a `use`, in a help that writes code (C2-2);
- the two-`use`s help and the target help beside another `use` (C2-4, C2-5);
- an alias reached by a session's `use` across a reload (C2-1);
- the session's `:forget` help. I found it in no test file by the words "reaches the root", but I did not read every shell test.

##### What I read

- **Whole:** `ern_resolve.erl`, `ern_interface.erl`, `ern_namespace.erl`, `ern_error_code.erl`, the two headers, `c2_names.diff`, `code_style.md`, report §4.2, §5.6, §9, §11.1, §11.5 and Appendix I, and the 1.0.0 section of `CHANGES.md`.
- **In part:** `ern_canonical.erl`, `ern_types.erl`, `ern_typecheck.erl`, `ern_build.erl` and `ern_shell.erl` (the parts on names), §3.12, §4.9, §11.2 and §11.9, `architecture.md` and the design notes by search, the glossary by search, and the command line's and the shell's tests about `use`.
- **Known issues and OTP bugs:** `known_issues.md` by the first words of each line and by search, `otp_bugs.md` by search alone.
- **Not read:** `ern_prelude.erl` beyond its one changed doc block, `ern_namespace_tests`, `ern_error_code_tests`, `development.md`, Appendix H against the code line by line, and the 0.17.2 and 0.17.1 sections of `CHANGES.md` beyond their lines on helps. I did not try an attached shell or `ern doc`'s links between types.
- **A slip:** early on I changed directory into the clone for two read-only commands, `wc` and `grep`, and again later for one search of its tests. Nothing was written there.

### C3: the runtime

#### Reader C3: the runtime, its helper and its C library, `94427241..d457b45e`

I found no race in the changed code and nothing left behind. There is one defect that a program can show, older than this range. There is one text that may write a password. Two findings are tests that do not hold what they should. The rest is clarity.

##### Defects

**C3-1. A program under a terminal that closes its terminal is killed or not, by whether a read waits.**
1. Place: `src/runtime/c_src/ern_exec.c`, the read of `program_out` near the end of the main loop; `report/library.md` E.23, line 1098 or near it.
2. Quote: "a terminal no process holds open any longer takes no input", then `close(program_out)`. E.23 says: "A program ends by its own exit, by a signal `signal` sends that it does not handle, or by `kill`, and has no `close`."
3. Wrong: when a read waits, the helper reads the terminal's end and closes its own side. The host then sends the program a hangup. With no read waiting, nothing happens. So a script that redirects itself to a log, `exec >log 2>&1 </dev/null`, lives or dies by the reader's timing. A user of `Os.startTerminal` can meet it, though few will. `Os.start` is not affected.
4. Shown by `P/scratch/C3/w/term2.ern`. It runs `sh -c 'exec <&- >&- 2>&-; sleep 0.5; echo lived > FILE'` under `Os.startTerminal`:
   - read at once: `Right(Os.Exited(129))`, and the file was not written (`Left(Io.NotFound)`)
   - read after a second: `Right(Os.Exited(0))`, and the file holds `lived`

   0.17.2 also answers 129 to the read at once. I did not run the late read there.
5. Fix: keep the terminal's side open until the program exits, and only stop watching it. That changes what a user sees. Or give E.23 a sentence that says the terminal is hung up then. Neither `known_issues.md` nor `otp_bugs.md` has it.

**C3-2. `Io.Invalid` writes a host whole, and with it a password in a URL given as the host.**
1. Place: `src/stdlib/tcp.ern:359`, `refusedHost`.
2. Quote: `Left(Io.Invalid("the host \{Io.show(host)} \{flaw}"))`
3. Wrong: a first user who gives `Tcp.connect` a URL gets its password in the error's text, and so in a log. E.1 leaves out only a program's argument and a variable's value. The other texts hold paths, names, ports, limits, modes, times and places, and no value.
4. Shown by `P/scratch/C3/z/zero.ern`: `Tcp.connect("https://user:password@example.org", 443, 1000)` answers `Left(Io.Invalid("the host \"https://user:password@example.org\" holds : and is not an IPv6 address, as ::1 is"))`.
5. Fix: leave the text out where the host holds `@` or `/`, and say "the host is a URL, not a name". This changes a text a user sees.

**C3-3. `tls_keeps_no_key_test` does not hold the collection after a handshake that succeeds.**
1. Place: `src/runtime/test/ern_tcp_tests.erl:4817`; `src/runtime/ern_tcp.erl:1320`.
2. Quote: "once a handshake has ended, done or failed, no process of the runtime's ... holds the key".
3. Wrong: the test writes to the socket before it looks. The writer collects itself after each write (line 1359), and that collection frees the key. A server that only reads is the case line 1320 exists for, and it is untested. The code is right. A maintainer alone meets this.
4. Shown:
   - With line 1320 removed, the test passes, and so do all 189 tests of the module.
   - With the test changed to read and not write, it passes on the clone's code. With line 1320 removed it never ends, and EUnit cancels it.
   - With line 1324 removed (the failed handshake), the test as it stands does catch it.
5. Fix: let the server read and not write in the first case. No user sees a change.

**C3-4. Three changed or extended mechanisms have no test that fails without them.** A maintainer alone meets this. I took each out and ran the tests:
- `ern_tcp.erl`, `pair_apart/1`, the two files read in a process of their own so that a kill leaves no file open. With the pair read in the writer, `ern_tcp_tests` gave the same result as without the change.
- `ern_tcp.erl:1271`, `_:_ -> {failed, 'Closed'}`, for a host's process that ends with a raise whose reason holds the key. All 189 passed without it.
- `ern_rt.erl`, `fresh_run/2`, the new run's start "taken before the old run's resources and processes are read". `fd5b177c` extends that reason to owned processes; the line itself is older. With the moment taken last, `ern_owned_tests`, `ern_tcp_tests`, `ern_restart_ends_tests`, `ern_restart_tests`, `ern_open_file_tests` and `ern_supervisor_tests` all pass. I did not run `ern_rt_tests` so.

Fix: a test for each, or a sentence in the comment that no test holds it, as `ern_tls_transport:shutdown/2` has. No user sees a change.

##### Clarity

A maintainer alone meets each of these. Only C3-9 changes what a user sees.

**C3-5.** `ern_rt.erl:7026`: "a listener, a socket, a running program, an open file or a proxy's". What keeps an evaluator alive is now any process started with `Process.spawnOwned`, as `is_owner/0` above it and E.28 say. Fix: write that.

**C3-6.** `test/ern_rt_tests.erl:1123, 1508, 1514`: `evaluator_owns_its_proxy_test`, `kept_proxy`, `ended_proxy`, with the site `Proxy.start:1`. The comment speaks of any owned process, and the names keep the one case it was written for. `docs/design/runtime.md:181`, "a proxy's among them", is the same leftover. Fix: `evaluator_owns_its_process_test`, `kept_process`, `ended_process`.

**C3-7.** `ern_os.erl:197` has `holds_nul/1`, a test that answers true or false. `ern_io:holds_nul/1` makes the `Invalid` error. Both stand on one line: `[ern_io:holds_nul(["the program ", Program]) || holds_nul(Program)]`. The same `binary:match(_, <<0>>)` is written again in `ern_fs.erl`'s `work/2` and `ern_tcp.erl`'s `file_named/1`. Fix: name the error's maker `nul_held`, or the like, and keep one exported `is_holding_nul/1`.

**C3-8.** `ern_tcp.erl:387` has `refused_files/1`, why `listenTls` refuses its two files. `ern_tcp.erl:2275` has `refused_file/2`, the words for a CA file the host refused at a connect. One letter parts two different works. `regular_file/1`, `file_name/1` and `unread/2` also serve the CA file alone now, and their names do not say so. The comment on `refused_file/2` still says "which is what `listenTls` answers for such a file", but `listenTls` takes no CA file. Fix: name them for the authorities' file.

**C3-9.** U+0000 is written two ways in `Io.Invalid`: `the path a\x00b holds U+0000` and `the host "exa\u{0}mple" holds U+0000`. Only the second is quoted and in Ernest's own escape. Fix: write paths and program names as `Io.show` writes a string. This changes texts.

**C3-10.** `ern_peer.erl:845`: the comment on `not_loaded/4` stops in mid-sentence, "(ern_code:is_lacked/1), and else", then an empty line and a new citation. Fix: join the two.

**C3-11.** `ern_code.erl`, above `linkable/1`: a new paragraph, "A build's unit exports the functions its module exports", starts with no empty `%%` line before it. Fix: add one.

**C3-12.** Comments whose lines were not filled again after an edit. Fix: fill them.
- `ern_rt.erl`: `is_owner/0`, "(Appendix D):" alone on its line
- `ern_rt.erl`: `fresh_run/2`, "(restarted/1)," alone on its line
- `ern_os.erl`: the comment on the command, "of them named (refusals/5). Report §12.5,"
- `ern_code.erl`: `holder/1`, "names the binding reads it there first (absent_read/1); none where"
- `ern_tcp.erl`: `authorities/1`

**C3-13.** `test/ern_laws_tests.erl:32-66` and `394-438` are the largest clone the listing gives in my part, 361 tokens. Both are tables of laws, and I would leave them.

##### The language
Two things made the small programs harder. Each has a clear help text.
- `use` names no function, so `Io.println` stands written out at each call.
- A list has no spread, `[x, ..xs]`; it is `x :: xs`.

##### Left standing for an earlier reason
C3-5, C3-6 and C3-8 are what I found. `refused_file/2` and `unread/2` themselves are still needed, for a CA file rewritten during a connect.

##### What I ran and found right
- **`Process.spawnOwned`**: 50 rounds of a chain of ten killed at its root, 200 owners killed in the midst of 100 spawns, and 100 restarts by a fault. No owned process was left. With parts of the mechanism taken out one at a time, `ern_owned_tests` caught five of six; the sixth is in C3-4.
- **`Os` exits**, by pipes and under a terminal: a background job, a job in its own session, a late reader, 300,000 unread bytes, two reads after the exit, and a write, a signal and `closeInput` after it. The answers were as E.23 says. There were 17 open files before and after, and no process left.
- **TLS**, 1.2 and 1.3: 300 connects read after a `close_notify`, 100 cuts and alerts told apart, and 500 handshakes while the files were rewritten or gone. Every answer was one that E.18 allows. There were 18 open files before and after.
- **Versions and peers**: four changes to `answering/1`, `is_lacked/1` and `linkable/1` were each caught by `ern_code_tests`. I ran no reload that faults between two live nodes; that rests on the reading and on those tests.
- **`df551d22`** changes the report, the guide and two tests, and no runtime code.
- **A time of 0** beside a bad argument answers `Left(Timeout)`, as E.0 says. `Fs.stat("/dev/null")` answers `Device`.
- **The clone's own tests**, run from my directory: `ern_owned_tests` 22, `ern_code_tests` 26 and `ern_os_tests` 132, all passed. `ern_tcp_tests` passed 188 of 189 on the clone's code. The one failure was `accept_at_the_file_limit`, whose child host did not find the code from my directory. Once I had set the paths right, all 189 passed, in a run with the third change of C3-4 in place.

Three new tests would pass without their change, and their comments say so: `tls_end_with_its_alert_test`, `tls_shakes_hands_after_its_listener_has_closed_test` and `hung_up_program_lets_its_helper_go_test_`.

I found no line of `known_issues.md` or `otp_bugs.md` about my part whose words are now wrong. I searched both by word and read the lines on processes, nodes, TLS, `Fs` and `Os`.

##### What I read
- **Whole**: both briefs, `c3_runtime.diff`, `code_style.md`, `docs/design/runtime.md`, `docs/design/code.md`, `ern_os.erl`, `ern_fs.erl`, `ern_tls_transport.erl`, and §6.9, §12.7, E.0, E.21 and E.23.
- **In part**: `ern_tcp.erl` (all but its first 100 lines), `ern_exec.c` (the main paths), `ern_code.erl`, `ern_peer.erl`, `ern_boundary.erl`, `ern_exchange.erl`, `ern_rt.erl` (the changed functions and those around them), `tcp.ern`, §8.7, E.1, E.17, E.18 and E.28, the glossary's runtime group (by search), and the four listings (my part's lines).
- **Not at all**: `ern_arrival.erl`, §7.4, §8.4, §12.5, E.9 and E.27. I did not change the C helper to test its tests, and I ran nothing on macOS.

I edited nothing in the clone, and its `git status` is clean. No process of mine runs.

### C4: the shell's Erlang

#### C4, the shell's Erlang, the installation and `ern unpack`

Every program below was run with the clone's `bin/ern` in `scratch/C4`. C4-1, C4-2 and C4-3 are in 0.17.2 too, by the same programs. I found no crash, and no hole that someone could use against a release. None of the defects stands in `docs/known_issues.md` or `docs/otp_bugs.md`.

##### Defects

**C4-1. `:reload` leaves a declaration that names a changed alias through a `use`.**
1. `src/shell/ern_shell.erl:5899`, `named_types/1`; its comment at 5884.
2. `false -> [maps:get(Name, Types, [Name]) | Acc]`
3. Under `use Shop.Order`, a plain `Order` names the alias `Shop.Order` (§4.2). `named_types/1` looks an unqualified name up among the session's own types alone, so it answers `['Order']` and never `['Shop','Order']`. The input is then not compiled again. §11.2 *Loading and reloading* says a declaration "that names an alias whose body the reload changes" is compiled again. A first user meets it who has an alias and a module of one name and reloads. The session goes on silently with two meanings of `Order`.
4. `shop.ern` holds `export type alias Order = Int`, and `shop/order.ern` any function.
   ```
   :load Shop
   :load Shop.Order
   use Shop.Order
   type alias Orders = List(Order)
   type alias WholeOrders = List(Shop.Order)
   fn viaUse(order : Order) : List(Order) = [order]
   ```
   After `shop.ern` changes to `= String`, `:reload` compiles only the input of `WholeOrders` again. Then `:type viaUse` prints `viaUse : (Int) -> List(Int)`, and the same line typed anew prints `(String) -> List(String)`. A loaded module `App` that writes the same is compiled again correctly. `fn i(o : Order) : Int = o`, which no longer types, also stays.
5. Fix: `maps:get(Name, Types, maps:get(Name, Uses, [Name]))`, with `Uses` the input's scope's `uses`. An input's own `use`s need the same. I tried the one-line form in a copy: all four inputs were compiled again, and 23 tests of `use` and reload passed. It changes what a user sees.

**C4-2. The help for a module's name in lowercase writes a name that the session's `use` hides.**
1. `src/shell/ern_shell.erl:3965`, `lowercase_hinted/2`.
2. `ern_build:lowercase_hinted(Diagnostic, #{}, Took, Beginnings)`
3. The shell passes no `use`s, where the build passes the module's. The help is then found at the root, past the `use`. §11.5 has the help only where the name written would name something there. A first user can meet it who has a `Box` at the root and a `use Lib.Box`.
4. `:load Lib.Box`, `:load Box`, `use Lib.Box`, `box.open(1)`, where only the root's `Box` exports `open`. It prints ``help: a module's name begins with an uppercase letter, `Box.open` ``. `Box.open(1)` is then refused, `unknown name Lib.Box.open`. `ern build` of the same module gives no help. An attached shell does the same.
5. Fix: pass the `#lookup.uses` that `session_hinted/4` already holds. Tried in the copy, with the 23 tests passing. It changes a help.

**C4-3. "drop the `use` to reach the root's Shape" does not reach it where the session has a `use` of that segment.**
1. `src/shell/ern_shell.erl:1302`, `use_hinted/3`; report `shell.md` §11.2 *Scope*, line 126, whose sentence the code follows.
2. `case lists:member(Target, maps:values(OwnUses)) of true -> input;`
3. An input's own `use` stands over the session's `use` of the same last segment. Dropping it falls back to the session's, not to the root. One who builds the case meets it, or one who pastes a module's head into a session.
4. After `use Top.Shape` in the session, `use Lib.Shape fn f() : Int = Shape.area(1)` prints ``Shape here is Lib.Shape, which this input's `use` names; drop the `use` to reach the root's Shape``. The input without its `use` is refused too, `unknown name Top.Shape.area`. The same happens where both are `use Lib.Shape`.
5. Fix: where the session's `use`s hold the segment too, the help names both, "drop the `use`, and :forget Shape". The report's sentence needs the case. It changes a help.

**C4-4. `Tab` and `Shift-Tab` do not see the `use`s of the input being typed.**
1. `src/shell/ern_shell.erl:2281`, `used_names/2`, and 3368, `call_signature/3`; report §11.2.10, "A name completes in every form that resolves to it".
2. `case maps:get(uses, Scope, #{}) of`
3. An input may begin with its own `use` (§11.2). In it, `Tab` offers names the input will refuse and does not offer those it takes. *Scope* names the session's `use`s alone, so the report's two sentences pull apart, and `CHANGES.md` line 53 says "in every form an input takes". A first user meets it at the first input of a `use` and a declaration.
4. With `Lib.Box` and `Box` loaded and no `use` in the session, `use Lib.Box fn f() : Int = Box.o` and `Tab` gives `Box.open`, whose signature `Shift-Tab` shows. Enter refuses it, `unknown name Lib.Box.open`. `Box.s` and `Tab` gives nothing, though `Box.seal` is what the input takes.
5. Fix: read the `use`s at the head of the unfinished input over the session's, or one sentence in §11.2.10 saying that they are not read. The first changes what a user sees.

**C4-5. `:doc` and `:browse` write a type past the session's names.**
1. `src/shell/ern_shell.erl:3770` to 3786, `module_doc/2` and `module_signature/3`, and 2716, `browsed_name/2`.
2. "and a type's its own"
3. `shell.md` line 102 has `:doc`'s heading and declaration and `:browse`'s lines in the shortest resolving form. Line 276 has a declaration shown "in the session's names". A type's section keeps the module's own names, and a type that a `use` reaches is headed whole. A first user meets it. It is older than this release.
4. Under `use Lib.Box`, `:doc Box.Pair` prints `type Pair = Pair(#(Key, Key))`, where `Key` names nothing at the prompt, and `:doc Box.pair` prints `Box.pair(k : Box.Key) : Box.Pair`. Under `use Shop.Order`, `:doc Order` is headed `Shop.Order` and `:browse Shop` prints `type Shop.Order = …` over `Shop.open(order : Order) : Int`.
5. Fix: either the code writes a type's declaration as the session does, or line 276 says that a type's stands as its page has it, as line 74 says for `:browse`. The heading is the code's to change.

**C4-6. A comment tells the rule that was removed.**
1. `src/shell/ern_shell.erl:5057`, above `reload/2`.
2. "or one of whose qualified names would now resolve elsewhere (§11.1)"
3. Names now resolve by the file alone. `reload_finds/3` asks only whether a `use`'s target is gone. A maintainer alone meets it.
4. By reading; the test `load_reads_names_from_the_root` shows that no name resolves elsewhere.
5. Fix: "or one of whose `use`s' targets is gone (is_target_gone/2)". No user sees it.

**C4-7. A comment stands over the wrong function.**
1. `src/shell/test/ern_unpack_tests.erl:1381`.
2. "%% A pax record, its length counting its own digits. / %% The pax record of a comment that is Size bytes in all."
3. `pax_comment/1` was put between `pax_record/2` and its comment, so one function has two comments and the other none. A maintainer alone.
4. By reading.
5. Fix: move the first line down above `pax_record/2`. No user sees it.

##### Matters of clarity

**C4-8.** `ern_shell.erl:3077` and 3093, `refusal_suffix(Session, Whole, Name)` and `name_help/3`. `Name` holds `module` or `any`, which is a kind, and the real name is `Whole`. The diagnostic beside it calls the same thing `unknown_kind`. Name it `Kind`, in `undocumented/2` too.

**C4-9.** `ern_shell.erl:1273` and 3985 write out `[atom_to_list(Segment) || Segment <- Namespace]`, which is `segment_texts/1` (3926). Call it.

**C4-10.** `Whole` means three things in one module: a name read from the root (3077), the list of names offered whole (2290), and the ending of a refusal (4360, in `found_nowhere_text/2`). The last is best renamed, `Ending`.

**C4-11.** `ern_shell.erl:2834`, `not_in_scope/2` answers the text of a refusal and reads as a test. `not_in_scope_text/2` says it, as `found_nowhere_text/2` beside it does.

##### Places where Ernest made the work harder

I wrote only small programs. Three things cost a retry each.
- `Process.sleep` is refused with no help. The waiting function is `Clock.sleep`, which only the help for a `receive` with `after` alone names.
- A constructor with one named field refuses `Get(r)` as a pattern and `Key(1)` as a value. The help names the form each time.
- `r ! n` is refused with a good help, `send(address, message)`.

##### What stands for a reason since removed

Only C4-6's comment. I looked for a helper, a table or a check left by the older resolution in the three modules and found none. Every `name/arity` that the comments of the three modules and of `ern_resolve.erl` cite is there, in the repository or in the host's `erl_tar`.

##### The tests

I ran 113 tests chosen by name, among them the 16 new ones of `ern_shell_tests`, in a copy of the clone in my scratch directory, with one clause of `ern_shell.erl` changed at a time.

**New tests that would fail with their change taken out**, by reading, each naming a text or a listing the older code did not give:
- the `use` tests, the two of commands' refusals, the two of completion, `reload_refuses_a_use_whose_target_is_gone` and `previous_type_compared`;
- in `ern_unpack_tests`: `long_names_and_records`, `name_length`, `records_as_header` and `header_checksum`;
- in `ern_installation_tests`: `replaced_files`, `not_under_lib`, `opening_quoted` and `installed_application`.

`slot_in_a_hole` I checked against 0.17.2's code: `fn(x : ` in a hole answered `Expression` there and answers `TypeName` now.

**New assertions that would pass without their change.** The eight of `needs_more` on an open hole ("no further line finishes a hole") answer `false` in 0.17.2 too. They guard the rule and do not show the change.

**Behaviors no test holds:**
- `:load` takes no compiled form whose `use`'s target is gone (§11.2, `current_form/4`). With `ern_build:is_standing` replaced by `true` there, all 113 tests passed, and `:load App` took `app.erc` and ran, where the clone refuses `no module Acme.Price`. The code is right, and only the test is missing.
- An input that names a changed alias through a `use`, qualified or not. With the `use`s taken out of `named_types/1`, the 22 tests of `use`, reload and helps passed. C4-1 stands in that gap.
- The helps of an input compiled again under a `use`: with no `use`s in its lookup, or without `refused_once/1`, the 22 passed.
- A `use` in a help without `:load` before it, where the module's `:load` was refused (`load_hinted/2`): with the test taken out, the 22 passed. I did not run the other shell tests against it.
- C4-2, C4-3's case of two `use`s, and C4-4.

##### What I tried and found right

- `use`, `:forget`, shadowing and `:reload` in several orders; a session type beside a loaded module and a `use` of its name; `:load` of a name under a `use`.
- A hole open at the line's end, inputs refused in their second line, both quotes, `$ ` at an input's end, CRLF, combining characters and an emoji before a hole.
- `Tab` in holes, nested holes, on a second line, after a dot, after `use`, in `:type`, `:doc`, `:browse`, `:forget` and `:load`, and in a string; `Shift-Tab` in a hole.
- Most of this again at a shell attached to a node of my own, with a reload whose `use`'s target was gone and came back.
- A peer asking for a function after two faulted reloads: it had its answer from the first version each time.
- An installation of my own: another package at the same version, `-dev`, files left out, the `chmod` line for a path with a space, a quote and a leading `-`, no write access, and an application held twice.
- Archives by GNU `tar` in five formats, sparse ones among them.

##### What I read

- **Whole:** both briefs, my diff, `ern_installation.erl`, `ern_unpack.erl`, `ern_resolve.erl`, `shell.md`, §11.9, `code_style.md`, and `CHANGES.md`'s three sections.
- **In part:**
  - `ern_shell.erl`: every changed function whole with its callers, about two thirds of the file.
  - `ern_build.erl`: the helps and the readers they use.
  - `language.md` §2.5 and §4.2, and §11.1 and §11.5.
  - The two design notes: their changes, not the rest.
  - The glossary: the lines that name the shell or a session, cut short.
  - The changed tests: by their changes.
- **Searched, not read:** `known_issues.md`, `otp_bugs.md`, `development.md`.
- **Not done:** I did not judge the slow tests of `slowest.txt`, and I ran no test of the installation or of `ern unpack`.

My node and shells are stopped. The copy of the clone and the installation are removed. What is left in `scratch/C4` is under 1 MB.

### C5: the builder and the shared code

#### C5: the builder and the shared code

Paths are under `CLONE` (CLONE) unless they are written whole. `ern_build.erl` is `src/toolchain/builder/ern_build.erl`. Everything shown was run with `CLONE/bin/ern`, or with a private installation made from the clone's `build/release` where item 3 says so.

I found no build that writes a wrong file, and none that takes a stale file for current with status 0. The defects are in what a refusal tells the user to do next, and in one path that is written unescaped.

##### Defects

**C5-1. The help gives the command that was just run.**
- **Place:** `ern_build.erl`, `package_hinted/4` (about 2822) and `is_package_module/2` (about 2845).
- **Quote:** `IsPackages = is_package_module([First], Dir)` and `ern_job:is_source(Path ++ ".ern") orelse filelib:is_dir(Path)`.
- **Wrong:** Only the first segment of the unknown name is tested. A mistyped `Chart.Axes` counts as the package's own because `src/chart` exists. The help then sends the user round in a circle and never says the name is wrong. §11.5 gives this help to a module of the root package's own, which `Chart.Axes` is not.
- **Who:** a first user who mistypes a module in an example.
- **Shown:** a package with `src/chart.ern` and `src/chart/axis.ern`, and `examples/typo.ern` holding `use Chart.Axes`. After `ern build src`:
```
$ ern build --source-root examples --build-root examples/build --load-path build examples/typo.ern
examples/typo.ern:1:5: [unknown-module] no module Chart.Axes under the source root or on the load path
  | = help: `ern build src && ern build --source-root examples --build-root examples/build --load-path build examples/typo.ern` builds it against the package's modules
```
- **Same cause:** a directory `src/empty` that holds no module also gets the help, though §4.2 says such a directory provides no namespace. `source_root_hinted/4`, just above, uses `holds_module/4` and gets this right.
- **Age:** 0.17.2 does the same. No test holds the case.
- **Fix:** ask `holds_module/4` for the whole namespace named. Changes what a user sees.

**C5-2. The advice `ern build compiles src/k.ern` builds the wrong module where `--source-root` was given and there is no package.**
- **Place:** `ern_build.erl:3505`, `compile_advice/6`.
- **Quote:** `["; ern build compiles " ++ ern_job:shown(Source) || ern_job:is_source(Source)]`.
- **Wrong:** The advice leaves out the source root the job was given. Followed as written, it compiles `src/k.ern` as `Src.K`.
- **Who:** a first user with a `src/` and no `package.conf` who follows each line.
- **Shown:** `src/k.ern`, and `src/a.ern` naming `K.k()`:
```
$ ern build src/a.ern
  | = help: build with --source-root src, K's source root
$ ern build --source-root src src/a.ern
ern build: no module K, which A names: src/k.erc: no such file or directory; ern build compiles src/k.ern
$ ern build src/k.ern                       (status 0; writes Src.K)
$ ern build --source-root src src/a.ern
ern build: src/k.erc holds Src.K, not K; remove it, and build K from its source root
```
- **With `--build-root build`:** the "no module K" refusal comes back unchanged each time the advice is followed.
- **Age:** 0.17.2 does the same. In a package the sentence is right.
- **Fix:** where the source root was given, write the command with it, `ern build --source-root src src/k.ern`. Changes the text, and §11.1's sentence.

**C5-3. A package's author who has also installed the package is given the wrong way out.**
- **Place:** `ern_build.erl`, `installed_ending/2` and `unnamed_installed/2` (about 1024 to 1060); `src/toolchain/cli/ern_cli.erl`, `nowhere_ending/4` (about 3635).
- **Wrong:** The installed ending comes before `--load-path build finds Leaf` and replaces it. It points at naming `leaf` in leaf's own manifest.
- **Who:** the author of any package that has examples and is installed.
- **Shown:** in `leaf/`'s own directory, example built, `ern run examples/build/show.erc`:
```
not installed: ern run: no module Leaf, which Show names, on the load path; --load-path build finds Leaf
installed:     ern run: no module Leaf, which Show names, on the load path; leaf 1.2.0 is installed, and a package reads only what package.conf names
```
- `ern build examples/show.ern` writes the same ending in its message, above a help that is right.
- **Report:** the code does what §11.9 says. The two rules meet badly.
- **Fix:** no installed ending where the root package's own `src` or `build` holds the namespace. Changes what a user sees, and §11.9 gains the exception.

**C5-4. Another project's compiled forms, copied in beside `src`, are taken for stale, and can be deleted.**
- **Place:** §11.1, *A `.erc` is stale when the path it records, taken from the root it lies under, names a source under the source root that is not there*; `ern_build.erl`, `gone/3` (about 3757).
- **Wrong:** `geolib/build/geo.erc` records `../src/geo.ern`. Copied to `app/vendor/`, that path means `app/src/geo.ern`, so the form is judged stale. The refusal names a source the user never had and gives no way on. `ern run` takes the same file.
- **Who:** a user who copies a library's `build` into the project. It happens only where the copy lies as deep as the original `build` did. `vendor2/geolib/build` works.
- **Shown:**
```
$ cp -r ../geolib/build vendor && ern build --load-path vendor src
src/main.ern:1:51: [unknown-module] no module Geo under the source root or on the load path; vendor/geo.erc was compiled from src/geo.ern, which is not there
$ ern build --load-path vendor --load-path ../geolib/build src
removed vendor/geo.erc
```
- **Known issues:** `docs/known_issues.md:108` names the removal, but its words are wrong. It says the `--load-path` directory "lies under its source root". Here `vendor` lies beside `src`, and it is the recorded path that lands under the source root. The refusal is not named there at all.
- **Age:** 0.17.2 gives the same refusal. I did not run the removal on it.
- **Fix:** at least correct that line. Better, count a form as stale only under the build root, or never remove a file from a root a `--load-path` alone gives. The second changes §11.1 and what a user sees. I did not work out what either would cost.

**C5-5.** Outside the repository until its fix is made.

**C5-6. Small: a failing named package hides a second failure until it is mended.**
- **Wrong:** where a module's source is gone from a named package and another module of that package fails, the second build reports that package alone. It takes the packages that use the gone module as current. A fresh build also refuses `lib/mid/src/mid.ern`.
- **Status:** 1 in both. It agrees with §11.1, whose staleness is by the job's own source root.
- **Who:** one who builds the case. A line in the known issues is enough.

##### Clarity

**C5-7. `src/shared/include/ern_diagnostic.hrl:86`:** "found nowhere with no namespace near and no other help" no longer holds. `source_root_hinted/4` and `package_hinted/4` set `found_nowhere` beside a help. The comment of `refused_once/1` (`ern_build.erl`, about 2638, "with none near") is wrong the same way. Fix: "a module found nowhere that is refused once". No user sees it.

**C5-8. `ern_build.erl`, `is_package_module/2`:** the comment says "holds a module at Namespace or under it". The code accepts any directory. It goes with C5-1.

**C5-9. Two ways to say nothing.** `ern_build.erl:1167` and `src/shell/ern_installation.erl:358` pass `fun(_) -> ok end`, where `unsaid/1` exists for this. `is_saying/1` answers true for the first form. Its only callers today are in `ern_cli.erl`, so nothing goes wrong yet. Fix: `fun ern_build:unsaid/1` at both. No user sees it.

**C5-10. `src/shared/ern_literal.erl`, `control_free/1`:** the comment says "on standard output or standard error". The glossary's ControlFree adds "or in a file it writes", and `ern_page` does write files with it. Fix: the glossary's words.

**C5-11. `src/toolchain/builder/ern_page.erl`, `appeared/2`:** its comment cites `since_line/2` where the code calls `since_text/2`.

**C5-12. A constructor's doc block that holds its own `###` heading** has its fields listed under that heading on the page. The fix that puts items before a heading was made for the type's block alone. The report is silent, and it is rare. Fix: the same order for both. Changes a page.

I found nothing else kept for a reason a later rule removed.

##### Where writing Ernest was harder

Nothing to report. My programs were small sources for builds.

##### What was checked and holds

- **Second build against a fresh one, byte for byte.** Equal for:
  - a module added, removed, renamed or moved to a directory;
  - a `use` added, removed, unused or retargeted;
  - a constant changed, also through a chain;
  - a type, field, member, body, parameter name or alias changed;
  - a hole and a nested hole that name a new module;
  - a source that hides a load-path module, and its removal;
  - named packages.
- **Third build:** it compiles nothing.
- **Where both builds fail:** files differ only by older `.erc`s left in place, and messages only by the stale file's ending.
- **Where a job is started:** from the package's directory, above it and in `src`, `ern build` and `ern doc` give §11.1's refusals. The commands they name work, but for C5-1 and C5-2.
- **Deliberate setups:** a linked checkout, a copied tree, `--package-dir`, a package without `src`, and an installation with packages behave as the report says, but for C5-3 and C5-4.
- **Also right:** cycle lines, the release line of a failed build, and `Src.Leaf`'s advice.

##### Tests

- I ran eight test modules alone in scratch: the five of `src/shared/test`, and `ern_page_tests`, `ern_package_tests` and `ern_build_tests`. All passed.
- By reading, each new test in my part would fail without its change. I did not take any change out to try it.
- The refusal and help texts of my part are held in `ern_cli_tests.erl`, not in the builder's own tests.
- No test I found holds C5-1 to C5-5, or the bound of 16 tries in `ern_job.erl:563`.

##### What was read

- **Whole:** both briefs; the diff; `code_style.md`; the three sections of `CHANGES.md` up to their *Tests*; toolchain §11 to §11.9; language §4.1 and §4.2; the seven sources of `src/shared` and its tests; `ern_build.erl`, `ern_job.erl`, `ern_package.erl` and `ern_page.erl`; `ern_build_tests.erl` and `ern_package_tests.erl`; `ern_interface.erl`; `tools/install.sh`.
- **In part:** `ern_page_tests.erl` (its changed tests); `ern_resolve.erl` (to line 420 of 462); `ern_cli.erl` and `ern_cli_tests.erl` (the callers and the tests near my part); `development.md`; the glossary (my groups); `known_issues.md` (long lines cut, then searched); `otp_bugs.md` (searched only); the listings (my part's lines).
- **Not read:** `ern_conf.erl` and `ern_release.erl`, both unchanged, and the design notes.

##### Outside the brief

- While looking for the briefs I also displayed `checklist.md`, `step1_status.txt` and the head of `diffs.sh` in the review directory, which my brief does not name.
- One command of mine was refused by the tool's safety check, a removal inside my scratch directory. I did not repeat it and used a new directory instead.
- I wrote nothing outside `P/scratch/C5`, which holds 15 MB and can go. No process of mine is running.

### C6: the nodes

#### C6, the nodes: report

Commit `d457b45e`. CLONE is `CLONE`, and S is `P/scratch/C6`. "Shown" means I ran it. Two nodes on 127.0.0.1 were used unless said otherwise. None of the findings stands in `known_issues.md` or `otp_bugs.md`.

##### Defects

**C6-1. A bare node refuses a lambda that needs nothing, where the function around it also compares a type whose `compare` reads a binding.**
1. `CLONE/src/nodes/ern_arrival.erl:279-288` (`binding_references/1`), and `with_place/3` beside it.
2. "which the node holds with its value, so its atoms are here", and `error:badarg -> reason(["it names a binding this node does not hold"])`.
3. The comment is false: a group can cross that the spawned function never reaches.
   - The type, its `compare` and the binding cross as one group. Where the node has no atom of the binding's name, the whole arrival is refused.
   - §12.7 says a binding the peer holds in no unit is linked "to a fault that names each". §8.7 asks values only of the bindings in the function's own reach.
   - A first user meets it. It depends on luck: with the binding named `each`, an atom my node had, the program printed `Right(41)`.
   - The deployment guide's row for this line (`guide/deployment.md:438`) says to restart the node. That should not help, since the name is still missing; I did not run a restart.
   - 0.17.2 does the same, so it is no regression. No test holds it.
4. `S/n2/g/ranked.ern`, sent to a node without the module:
   ```
   type Rank = Rank(Int)
   let least : Rank = Rank(List.size([0]))
   fn Rank.compare(a : Rank, b : Rank) : Ordering =
       if a == least then Less else if b == least then Greater else Equal
   export fn main() : Unit = {
       Io.println("here: \{Io.show(compare(Rank(1), Rank(2)))}");
       Io.println(Io.show(Peer.compute("b", fn() = 40 + 1, 5000)))
   }
   ```
   It printed `Left(Io.Other("this node could not take the code it received: it names a binding this node does not hold"))`. With `Rank.compare` renamed to a plain function `order`, it printed `Right(41)`.
5. Fix: use the module's own `held/1` (the atom, or the text where there is none) in both places. I tried this on a copy loaded into my own node. The program printed `Right(41)`, and my other cases still ran or were refused as they should be. A user sees the change.

**C6-2. A lambda refused for a host module stays refused after the module is installed. This is the case beside item 447.**
1. `CLONE/src/runtime/ern_peer.erl:1153-1161` (`linked_to_fault/2`), and `CLONE/src/runtime/ern_code.erl:595-603` (`is_lacked/1`), which asks about bindings alone.
2. `{arrived_without, Named, Module}`: "was not here when its code arrived".
3. If a sibling lambda of the same function ran first, the unit is linked to a fault for the node's life.
   - §8.7 says the function runs where the module "is on the peer with the function in it". It is there, and the function is refused.
   - Appendix E.1 lists four texts of `NotLoaded`, and this is a fifth.
   - `guide/deployment.md:436` tells the operator to "Install the module there", which then does not work. `guide/deployment.md:298` says the report names every such line, and it does not name this one.
   - A first user who sends two lambdas from one function meets it. 0.17.2 does the same. No test holds it.
4. `S/n1/src/ask.ern`: `both(false)` computes `fn() = 41`, and `both(true)` computes `fn() = seven() + 1`, with `seven` bound to `tpkhelp:seven/0`.
   - First: `Right(41)`.
   - Second: `Left(Io.NotLoaded("the module tpkhelp, which Ask.seven calls, is not on the peer b"))`.
   - After copying `tpkhelp.beam` onto b's load path: `Left(Io.NotLoaded("the module tpkhelp, which Ask.seven calls, was not on the peer b when its code arrived"))`.
   - Without the first call, the same steps end in `Right(8)`.
5. Fix: count such a function lacked again once the module is there, as 447 does for a binding. The narrow fix is a sentence in §8.7 and the text in E.1. A user sees the change.

**C6-3. Appendix E.28 gives as `ern run`'s words a text `ern run` does not say.**
1. `CLONE/report/library.md:1337`, and `CLONE/CHANGES.md:79`.
2. "`text` is in the words of `ern run` where it refuses the file (§11.2), `m.ern is not a compiled module`".
3. For a file ending in `.ern`, §11.2 and `ern run` say something else. A reader who compares the two meets it.
4. `ern run t/plain.ern` printed `t/plain.ern does not end in .erc; build it first: ern build t/plain.ern`. `Code.load` of it answered `Io.Invalid("t/plain.ern is not a compiled module")`. The other refusals I compared agree: a cut file, an empty one, a directory, a file out of place and a bad path component.
5. Fix: write `x.erc is not a compiled module` in both places. It changes the documents alone.

**C6-4. `CHANGES.md` says a case was "always refused" that 0.17.2 ran.**
1. `CLONE/CHANGES.md:43`.
2. "A peer's lambda that calls a type's `compare`, where that function reads a binding of the type, running. It was always refused, `NotLoaded`".
3. It was refused only where the node held the module's `compare` unexported and did not hold the lambda's own function, as with another version of the module. A user of 0.17.2 who reads the line is misled.
4. On 0.17.2, once b had loaded the module:
   - an exported `compare`: `Right("Less")`;
   - the same module on both nodes: `Right(Less)`;
   - another version on b: `Left(Io.NotLoaded("the binding Own.least has no value on the peer b"))`, where 1.0.0 gives `Right(Equal)`.
5. Fix: name that case in place of "always". It changes the document alone.

**C6-5. A reload can make the node say a line of its own dial.**
1. `CLONE/src/nodes/ern_gateway.erl`, `listed/1` and then `opened/2` with `refused/3`.
2. §12.5: "of a dial of its own it says nothing".
3. The reload ends the dial while the host's `nodeup` is on its way. That `nodeup` then finds no peer listed, and the node says the line meant for a peer's dial. The window is very small, so only one who builds the case meets it. Known issues 45 and 46 are near it and do not cover it.
4. Shown with stand-ins for the host's processes, as the gateway's own tests do, and not between real nodes (`S/n3/race.erl`). It printed `a node with the key 2061e530… was refused: no peer has its key`.
5. Fix: remember the dials a reload ended and refuse their `nodeup` in silence, or give it a line in the known issues. An operator would see one line fewer.

##### Clarity

All of these are for a maintainer alone, and none changes what a user sees.

**C6-6. The design note says a node holds each definition once.** `CLONE/docs/design/code.md:189`: "A node sent code without end holds each definition once, in the unit of the exchange that brought it." This is false since 447. After a refusal and a `Code.load`, my node held `Ask.ask` and `Ask.shout` in both `ern$1` and `ern$2`. Fix: say that a definition linked anew is held in a second unit.

**C6-7. The reason in `linkable/1`'s comment does not hold.** `CLONE/src/runtime/ern_code.erl:626-629`: "they are linked for the node's life, and no later load gives them the value". Where the arrival was linked to a unit the node held and had not evaluated, a later `Code.load` of that module gave it the value. The refused lambda then ran from `ern$1` with no new unit. Fix: say that a later load may not give them the value.

**C6-8. A dead argument, under a name that does not say its value.** `CLONE/src/nodes/ern_arrival.erl:173-183`, `linked/5` and `external/4`. The reach's `Bindings` go through `made/5` and `linked/5` to `external/4`, and no clause reads them. The parameter `Reach` is in fact `{Bindings, Lacking}`. Of what I read, this is the one thing left standing without a use; it was already dead at `d44f8d42`. Fix: pass the map alone.

**C6-9. One map has two names, and one word has several values.** Same module. The map of absent foreign functions is `Lacking` where it is made and `Lacked` in `external/4`. `lacking` is also a list of `#lacked{}` in `#linking{}`, and `Lacked` is also the unit's faulting functions. Fix: name the map for what it holds, such as `AbsentForeign`.

**C6-10. The code table's key is written out four times.** `{hash, _} | {lambda, _, _} | {foreign, _}` stands in the specs of `ern_arrival:received/6`, `ern_peer:key/1`, `ern_code:spawnable/1` and `ern_code:is_lacked/1`. Fix: one exported type in `ern_code`.

**C6-11. `gateway/5` is one receive of about 180 lines.** `CLONE/src/nodes/ern_gateway.erl:171-353`. It calls itself 28 times with five arguments, 11 of them unchanged. The style guide wants a function on one screen. Fix: a state record, as `ern_exchange` has, and a function for each group of clauses.

**C6-12. A test does not hold what its comment says.** `ern_exchange_tests:group_that_holds_a_binding_test`: "the group's `compare` names it in its reach as the node does". I took out `with_place/3`'s turning of the name into atoms, and all 22 tests of the module passed. Fix: assert the reach that `ern_code:linkable/1` gives, and add C6-1's program.

##### Where the language made the work harder

Nowhere worth an entry. The checker's helps gave each correction I needed.

##### The tests

**By running.** I took a clause out in a scratch copy and ran the modules in an Erlang of their own.

| Taken out | Tests that failed |
|---|---|
| `is_lacked/1`'s answer, or `linkable/1`'s new clause | `refused_lambda_linked_anew_after_a_load_test`, `helpers_of_a_refused_lambda_test`, `arrival_without_the_value_is_lacked_test`, `arrival_beside_a_build_test` |
| `answering/1`'s search for the values | `lambda_of_two_versions_reads_the_one_with_the_value_test`, `version_with_the_values_answers_test`, `reach_read_where_the_code_reads_test` |
| the check before an arrival is loaded | `refused_lambda_linked_anew_after_a_load_test` |
| a failed dial said once | `failed_dials_test`, `dialed_test` |
| a reload's end of handshakes, or the watch past `nodeup` | `reloaded_handshakes_test` (timed out) |
| an unlisted node refused at `nodeup`, its frames dropped, its loss unsaid | `unlisted_connected_test` |

Unmutated, `ern_code_load_tests` (55), `ern_node_tests` (33), `ern_carrier_tests` (17), `ern_gateway_tests` (8), `ern_exchange_tests` (22) and `ern_code_tests` (26) all pass.

**By reading alone.**
- The new and changed tests of `Code.load`, `hashes` and `docBlocks`, and `not_ed25519_key_test`, compare whole texts and would fail without their changes.
- So would `reload_lines_test`, `looked_up_test_`, both `reload_shaking` tests, `shell_node_faulted_reload_test_` and the lambda in `shell_node_reach_test_`.
- `failed_spawn_test_`, `call_through_a_lost_node_test_`, `load_within_faulted_test` and `owned_on_arrival_test_` hold behavior that was there before.

**Behavior no test holds.**
- C6-1, C6-2 and C6-5.
- The atoms in `with_place/3` (C6-12).
- A dial that has ended before the gateway watches it (`ern_gateway`'s `is_process_alive` test). Taken out, all 8 gateway tests pass.
- `ern_exchange:started/1`'s clause for a binding that lost its value since the link. Taken out, all 22 pass. By reading I found no way to reach it but the program's end.

**Tried and found as the report says.**
- `CHANGES.md` lines 41 and 79.
- Work sent on from b to a third node.
- The lines of failed dials, and of a reload that renames and adds a peer.
- `--listen` with an IPv4-mapped address.
- A load that gives values while code is held: by reading I found no value that is lost once seen, so no race between the lacks and the link.

##### What I read

- **Whole:** `ern_arrival`, `ern_code_load`, `ern_code_file`, `ern_carrier`, `ern_exchange`, `ern_gateway`, `ern_epmd`, `ern_tls_dist`, `ern_peer`, the diffs of all these and of `ern_node`, and the diffs of all six test files of the part and of `ern_code_tests`. Also E.27 but for its last lines, E.28 and `docs/design/code.md`.
- **In part:** `ern_code` (to about line 1420 of 1592), `ern_node` (its diff and lines 560-700), `ern_rt` (loads and binding values), `ern_canonical`, `ern_emitter`, `docs/design/nodes.md`, §8, §11.2, §11.3, §12.5 to §12.9, the deployment guide's rows, and `known_issues.md` by search.
- **Not at all:** the bodies of tests that did not change, `ern_host_resolver`, and `ern_build`'s texts at their source. I did not run `ern_nodes_tests`, nor lines 42 and 60 of `CHANGES.md` as programs; tests hold those two.

##### Three things to know

- A search of `docs` showed me part of one log entry, `docs/log/2026-12-21.md` lines 205-220, which my brief says not to read. It says that no setup reaches C6-2's text. I had found the case by then, and took nothing from the entry.
- My first runs used port 18655, which reader C7's node then took. Three of my programs dialed it, so C7 may see three refusals of an unknown key at about 23:23 UTC on 2026-12-30. I did not touch that node, and moved to port 26655.
- The safety check refused one `rm` of a compiled file in my scratch directory. I left the file and used a new directory.

Every process I started has ended, the clone is clean, and `S` holds 15 MB with no large file.

### C7: the tests, the tools, the site

C7: test/, tools/, site/, the Makefiles and bin/ern, since d44f8d42. Paths are in CLONE unless said. "Shown" means that I ran it. I searched docs/known_issues.md for each defect, and none stands there.

##### Defects

**C7-1. The README of the 1.0.0 archive says "Until 1.0".**
1. `release/README.md:11`.
2. "Until 1.0 a release may refuse a program the previous release accepted; this release's notes … say where to read what changed."
3. This README is installed as `share/doc/ernest/README.md`, under the heading "Ernest 1.0.0". `CHANGES.md:7` says that from 1.0.0 on such a release steps the major number. A first user meets it.
4. `git grep -i "until 1\.0"` gives this line and CHANGES.md's old release notes, and no other outside the log and the plan, which I left out.
5. Fix: say 1.0.0's promise, as CHANGES.md does. A user sees the change.

**C7-2. A checkout's `make` with no Erlang on the path blames a missing header.**
1. `Makefile:128`.
2. "make: this Erlang/OTP has no erl_nif.h, which Debian and Ubuntu keep in the package erlang-dev".
3. `HOST_HEADERS` is empty where there is no `erl`, so the recipe tests `/erl_nif.h`. The advice is wrong on Debian 13, whose OTP is older than 29. `release/Makefile:31` tests for `erl` first; the checkout's does not. A first user who builds from source without OTP meets it.
4. Shown in two parts. `env PATH=/usr/bin:/bin make -n -C CLONE FS_OPEN=build/none.so build/none.so` prints `make: erl: No such file or directory` twice, then `test -f "/erl_nif.h" || …`. That test line, run by `sh`, prints the sentence above, status 1.
5. Fix: copy the archive's `command -v erl` line. A user sees the change.

**C7-3. "make builds it for this machine", and make does nothing.**
1. `src/toolchain/cli/ern_cli.erl:2558`, with `Makefile:126` and `release/Makefile:29`.
2. "ern_fs_open.so does not load; make builds it for this machine and its Erlang/OTP".
3. The library depends on its C source alone, so a library that is there but does not load counts as current. The archive's Makefile has no `clean`. Someone who copies a built tree to another machine, or changes the host under one, meets it. `library_not_loaded_test_` holds the message and not that its advice works.
4. Shown on a copy of the unpacked archive, its library replaced by text. `ern run` gives the message, `make -n` says "Nothing to be done for 'all'", and `ern run` gives the message again.
5. Fix: say to remove the file and run make, or have make rebuild a library that does not load. A user sees the change.

**C7-4. The rule on numbered names still reads the old literals.**
1. `test/ern_style_tests.erl:112`, `numbered_names/1`.
2. `"'(?:[^'\\\\]|\\\\.)'|\"(?:…)*\"|`[^`]*`|//[^\n]*"`, under the comment "A character, a string, a raw string and a comment are no code (report §2.5)".
3. It strips the old `'x'`. It takes `$"` for a string's start, so the code up to the next `"` is not read, and the text of strings after it is. It does not strip a string between single quotes. A maintainer alone meets it.
4. Shown, with the function copied into an escript:
   - `json.ern`: the lexer finds 1321 names, the regex 1009, and 30 distinct names are never read.
   - `loneInString` renamed `loneInString2` in a copy of `json.ern`, on six lines: not reported.
   - A program with `$"` before `fn next2`: `next2` is missed, and `wave9`, a word in a string, is reported.
   - `Io.println('spoken over http2')`: `http2` is reported.
5. Fix: read the `ident` tokens through `with_holes/1`, as `private_functions/1` in the same file does. A user sees nothing.

**C7-5. `make contents` and `make format` fail where the tests are not compiled.**
1. `test/Makefile:263` and `:273`.
2. "contents: $(EBIN)/ern_docs_tests.beam", "format: $(EBIN)/ern_style_tests.beam".
3. Both call `ern_repository`, which neither names. `diagnostics` gained `$(HELPERS)` for the same reason, and these two were left. A maintainer meets it after `make clean` or in a fresh clone.
4. Shown. With `EBIN` set to an empty directory, `make -n` compiles only the one module. Each function, run with only its own beam, ends with `{undef,[{ern_repository,read,…` (for `format`, the toolchain and the runtime's tests were on the path too).
5. Fix: add `$(EBIN)/ern_repository.beam` to both. A user sees nothing.

**C7-6. A Restart that is turned away makes the next Start clear the screen.**
1. `site/root/assets/js/site.js:431`, in `ended`.
2. `if (next === "restart") { session.clear = true;`
3. Only `attached` takes `clear` down. If the new session ends as `unavailable` before it is attached, `clear` stays. The next Start then wipes the ended screen. `docs/design/site.md:281` says "A Start after an end begins below the ended screen". A visitor who restarts past the hourly limit meets it.
4. Shown by running the file's own functions in gjs with stubs: "first session's output, unavailable, -- a Start, CLEARED". With a Stop in the Restart's place nothing is cleared. I did not run it in a browser.
5. Fix: set `session.clear = next === "restart"` at each end. A visitor sees the change.

**C7-7. The visitor's shell says "foo did not start" and never why.**
1. `site/deploy/shell-start.sh:33`; runbook `site/deploy/README.md:240`.
2. "foo's lines are read to its end, and dropped".
3. Where `foo` ends before it listens, its own line with the reason is dropped too. The operator meets it.
4. Partly shown. I ran the script in scratch, its paths and port changed, 14 times. The first run said `foo did not start` and the other 13 worked. I do not know the cause of the first, since the script hides it. It may be my setup or the shared machine.
5. Fix: keep the lines until foo listens, and print them where it ended first. A visitor or the operator sees the change.

**C7-8. A test's comment claims a check that it does not make.**
1. `test/ern_install_tests.erl:318`, `link_left_behind_test`.
2. "and refuses a `bin/ern` that is no link of its own."
3. The body has no such assertion. `own/1` holds the refusal for a plain file over a standing installation. Nothing holds it where the tree is gone and `bin/ern` is another's link. A maintainer alone meets it.
4. The code is right. Shown with `tools/install.sh`: "…/bin/ern is there already and is not Ernest's", status 1.
5. Fix: add the assertion. A user sees nothing.

**C7-9. The runbook gives the wrong first line for a machine without OTP.**
1. `site/deploy/README.md:104`.
2. "`ern` without OTP says `ern: erl, of Erlang/OTP 29, is not on the path`".
3. `make` comes before `ern` in that step, and now stops first with a line of its own, `make: erl, of Erlang/OTP 29, is not on the path`. The stop on a missing `erl_nif.h` is not in the runbook either. The operator meets it.
4. The recipe is shown by `make -n` in the unpacked archive without `erl`. The stop itself is by reading.
5. Fix: name make's two lines. No user sees it.

##### Clarity

**C7-10.** `test/ern_style_tests.erl:213`, `uncommented/2`: "A line cut at a comment's `//`, one outside a string literal". It toggles at every `"`, so `$"` and a string between single quotes are misread. Nothing is wrong today, since `examples/interpreter.ern` holds no `$"`. Fix: compare the lexer's tokens.

**C7-11.** `Makefile:724` and `:734`: "The helper in C under Clang's static analyzer … over its source", and "the helper's analysis". The loop now analyzes `ern_fs_open.c` too, and only the helper runs under the sanitizers. `docs/development.md:397` says it right.

**C7-12.** `site/templates/README.md:10`, the row of `page.html`: it lists "Releases" and "the page at `/projects/`". The releases' list is now `toc.html`'s, each release has a page, and `/projects/<project>/` pages exist.

**C7-13.** `site/deploy/README.md:263`: "turned away by shell.most-at-once, 6 running". The cap is 20, so the line would say 20.

**C7-14.** `test/ern_guide_tests.erl:26`: "its `$ ern build` line names the file". It may now be `.` too, as `build_target/1` says.

**C7-15.** `test/ern_integration_tests.erl:1607`, `closed_working_directory_test_`: as root, who may enter a directory of mode 600, it would fail. `unwritable_package_test` and `closed/1` say that they were not tried as root, and pass. By reading.

##### Kept for a reason that is gone

- `test/Makefile:259`: `diagnostics` names `$(EBIN)/ern_pty.beam`. `ern_guide_tests` calls nothing of `ern_pty`, and did not at v0.17.2.
- The `'x'` part of C7-4's pattern.

I wrote only small trial programs of Ernest, so nothing stands under the third heading.

##### The new tests

By reading; I ran no test module. But for C7-8's sentence, each new or changed test I read would fail with its change taken out:
- the `tracked` tests and `cited_names_test_`;
- `launcher_through_links`, `library_not_loaded` and `closed_working_directory`;
- `every_name_an_entry_test`;
- the browser checks and the site's `additions`.

The bench's new `?REFUSED` pattern matches what the shell prints for a refused input and for a fault, shown.

Changed behaviors that no test holds:
- make's lines for a missing `erl` or `erl_nif.h`, in both Makefiles;
- the rebuilding of a library that does not load (C7-3);
- a Start after a Restart that was turned away (C7-6);
- the start of a visitor's shell whose `foo` fails (C7-7).

##### Tried and right

- These lines of the runbook, word for word: the `ern config` refusals of step 5, the attach refusals of step 12, and the form of the version refusal of step 4.
- The four inputs of steps 7 and 11, through the start script. The configuration texts of the Containerfile are taken by `ern config --peer-dir`.
- `tools/tracked.sh` passes each tag I tried from v0.12.0 to v0.17.2, so `make site` still takes them.
- The launcher's list of options agrees with `ern run --help`.
- `ern_lexemes` colors the new tokens.

##### What I read

- **Whole**: the diff of my part; `code_style.md`, `install.md` and `site.md` of docs; `site.js`, `bin/ern`, `Makefile`, `release/Makefile`, `test/run.mk`, the shell scripts of `tools/`, `ern_lexemes.erl`, `ern_style_tests`, `ern_install_tests`, and all of `site/deploy/`.
- **In part**: `ern_guide_tests` (two thirds), `ern_docs_tests` and `ern_integration_tests` (the changed functions), `test/Makefile` (nearly all), the bench's three changed files. Also `site.css`, the glossary (the groups for tests, tools and the site), `development.md`, `CHANGES.md` (1.0.0 whole, most of 0.17.2, none of 0.17.1), and the report's §2.5, §2.6 and §4.2.
- **As a diff only**: the browser, site, deployment and measure tests, and the site's fragments.
- **Not read**: `c7_fixtures.diff`; the report's §11, §12.5 and Appendix E, which the comments cite, so I did not hold those comments to the report.
- **Not tried**: podman, systemd, certbot, the smoke test, the image's build, and whether that image holds `erl_nif.h`.

##### Left behind

- Every node I started is stopped, by its number. The clone is unchanged.
- My scratch directory, `P/scratch/C7`, holds 732 KB.
- A permission check refused my removal of its `dep/`, so I left it. It holds small test configurations with throwaway node keys, and may be deleted.

### C8: the command line

#### Reader C8: the command line, with a doc example's compiling and running

I read and ran commit `d457b45e` in the clone. Every program below was run by me with `CLONE/bin/ern`. The programs are kept in `P/scratch/C8`, called `S` below.

The new work holds up well. `--case` did what §11.2 says in every trial of the brief's list. The worst find is an old one: a doc example can go unrun with nothing said.

##### Defects

**C8-1. An example in some lists or in a quote is not run, and nothing says so.**
1. `src/toolchain/parser/ern_parser.erl:305`, `fenced/1`, which `fences/1` at `src/toolchain/cli/ern_examples.erl:370` calls.
2. Its comment says "a CommonMark text's lines as its fenced code blocks part them". §11.2 (`toolchain.md:268`) says "The examples run are the fenced `ernest` blocks of the module's doc blocks (§2.2)", and §2.2 says a doc block's text is CommonMark 0.31.
3. The function knows no list and no quote. It takes a fence after at most three spaces from the margin.
   - It misses a fence under `10. ` or in a nested list, where four spaces are the item's own indentation.
   - It misses a fence in a `> ` quote.
   - It misses a fence that opens on the item's own line, ``- ```ernest``. There the item's closing fence is then read as an opening one, so the next example in the block is lost too, even an ordinary one at the margin.
   - An example under a plain `- ` item, on its own lines, is found.
   - A first user who writes numbered steps or lists in docs can meet this. The standard library, the libraries, the tools, the examples and the tour hold no such block.
4. `S/l/u.ern` holds three examples with the wrong values 98, 99 and 97. The one with 99 stands at the margin after a ``- ```ernest`` item.
   ```
   $ ern test u.erc
   no tests          (status 0)
   ```
   The repository's own `Markdown.parse` finds all three as `Markdown.Code(info = "ernest", ...)`, and `ern doc` writes all three on the page. 0.17.2 does the same.
5. Fix: have `fenced/1` read list items and quotes. The smaller fix is a sentence in §2.2 and §11.2 that says which fences are examples, and an `ern test` that fails on an `ernest` fence it does not take. Either changes what a user sees. `known_issues.md` does not hold it.

**C8-2. An expected value that is indented, or that a blank line follows, is not compared.**
1. `ern_examples.erl:784` and `802`, `split_result/1` and `value/2`.
2. `string:trim(Line, trailing, " \t")`, then a match on `<<"// => ", ...>>`. §11.2 (l.252) says "An example that ends in `// => v`, on a line of its own, runs".
3. `  // => 99` stands on a line of its own, but the leading spaces hide it. A blank last line in the fence hides the value too. The example is then `compiled` and passes with a wrong value. An indented `// refused: c` is missed the same way, but that fails visibly. A first user meets it until the first `ern format`.
4. `S/a/shapes.ern`, where `Shapes.one()` is 1:
   ```
   Shapes.one example 1: compiled      (last line "  // => 99")
   Shapes.two example 1: compiled      ("// => 99", then a blank line)
   ```
   After `ern format shapes.ern` and a build, both say `failed: expected 99, got 1`. So a job that only changes the layout changes what the test says.
   - Four near forms are `compiled` too: `Shapes.one() // => 99`, `//=> 99`, `// =>99` and `// =>` followed by a tab. The report's words allow that.
   - Appendix E.0 rule 6 says an example that is only compiled "has no `// =>` line", so none of the six is a form the report wants.
5. Fix: trim both ends of a line and drop blank last lines. Better, fail an example that holds a comment with `=>` first and yet has no value. Either changes what a user sees.

**C8-3. An example's refusal lacks the ending that `ern run` gives.**
1. `src/toolchain/cli/ern_cli.erl:1880`, `examples/6`.
2. `Reading = #reading{reader = program, say = Say}`. `program/4` (l.2476) gives `package` as well.
3. §11.2 l.228 says such a refusal "ends with what finds it". L.258 says an example "fails with `ern run`'s refusal". Without `package` the ending is never written. It is met by one who keeps documented modules in a package beside its `src`.
4. In `S/w`:
   ```
   $ ern run --load-path midb toolsb/u.erc
   ern run: no module Leaf, which Mid names, on the load path; --load-path build finds Leaf
   $ ern test --load-path midb toolsb/t.erc
   T.f example 1: failed: no module Leaf, which Mid names, on the load path
   ```
5. Fix: give `examples/6` the root package and set `package` from it. It changes the text a user sees. I found no test that holds this.

**C8-4. Under `--case`, a directory's refusal of two tests of one name does not say which module.**
1. `ern_cli.erl:3107`, `tests_entry/5`.
2. "ern test: two tests are named \"", then the name alone.
3. Without the option the module's heading stands above the refusal. Under `--case` the heading waits for the first case picked, so it is never written. A user with many modules must search for it.
4. `S/tw`:
   ```
   $ ern test b                 $ ern test --case same b
   Dup                          ern test: two tests are named "same"
   ern test: two tests are named "same"
   ```
   `case_text_refused_module_test` holds this output, and its comment says the refusal is "as without the option".
5. Fix: name the module in the refusal, `two tests of Dup are named "same"`. It changes a line the user sees, and two tests.

**C8-5. The help in a private declaration's example gives advice that the next run refuses.**
1. `ern_examples.erl:502`, `example_help/2`.
2. ``write `use Shop.Order`, and `Order` then names it``.
3. An example of a private declaration may write no `use`. This comes from the new names meeting the older rule for private examples. One who documents a private function in a module under a directory meets it.
4. `S/t/shop/cart.ern`, examples 1 and 3 of the private `p`:
   ```
   Shop.Cart.p example 1: failed: 4:1: [unknown-module] no module Order under the source root or on the load path; write `use Shop.Order`, and `Order` then names it
   Shop.Cart.p example 3: failed: 12:1: [unexpected-token] a `use` stands in no example of a private declaration; an example of a private declaration has its module's `use`s
   ```
5. Fix: for an example inside its module, say that the `use` goes at the module's head, or write the whole name. It changes the help a user sees.

**C8-6. §11.8's sentence on the status does not hold under `--case`.**
1. `report/toolchain.md:792`.
2. "`ern test` exits with status 1 unless every case passed and no process faulted during the run, and with status 0 for a module with neither tests nor examples."
3. The code is right and the sentence is old.
   - A case passed over did not pass, and the status is 0.
   - A module with no case exits with 1 under `--case`, as §11.2 l.264 says.
   - A module with no case whose initializers start a process that faults prints `no tests` and exits with 1.
   Only a reader of the report meets it.
4. `ern test --case prints src/k.erc` says `1 case, 0 failed, 9 passed over`, status 0. `ern test --case zz build/e.erc` is refused, status 1. `ern test n/n.erc` says `no tests`, status 1.
5. Fix: "unless every case that ran passed", and except `--case` and a fault from the last clause. No program changes.

**C8-7. The report does not say that the last `// => ` line is the value.**
1. `report/toolchain.md:254`, against `value/2` at `ern_examples.erl:802`.
2. "The value `v` goes on over the `//` lines that follow to the example's end".
3. By that sentence, `// => 99` followed by `// => 1` has the value `99 => 1`. The code takes the last line and leaves the first as a comment, so a wrong first value passes. `doc_example_value_goes_on_test` holds the code's choice. It takes a built case to meet.
4. `Shapes.eleven example 1: passed`, with `// => 99` above `// => 1`.
5. Fix: one sentence, "the value begins at the last `// => `". Nothing changes for a user.

##### Clarity

**C8-8.** `ern_cli.erl:28`. The comment on `#holding{}` cites `examples/5`. The function is `examples/6` since `--case`. A script over every cited name and arity in `ern_cli.erl`, `ern_examples.erl` and the tests found no other stale one.

**C8-9.** `ern_examples.erl:673`. "against the one its last line promises" no longer holds, since a value may take several lines. The comment above `example/6` (about l.388) also gives only the one-line form.

**C8-10.** `ern_examples.erl:718-722`, `checked/4`. `Module` is an `#example_module{}` and `Module1` a `#build_module{}`. `code_style.md` keeps a number for a changed value of the same name. `Laid` is an example's text in `example/6`, the parsed declarations here and the resolved ones in `toolchain_named/1`. `Read` here is resolved declarations. `Parsed` and `Resolved` would say it.

**C8-11.** `ern_cli.erl:62`, `#tally.is_named`. It means that the names of all the cases were read. The name reads as if the tally had a name.

I found nothing in this part that an earlier milestone needed and a later rule made idle.

##### The tests

- **All 47 new tests of the diff pass**, run as my own Erlang host in my scratch directory.
- **Nine changes taken out of the `--case` and example code**, one at a time. Eight were caught by the new tests: the escaped name, the heading's two places, the initializer's fault, the count of examples passed over, the names compared before the picking, the example's own `Io.show` and the lone `// =>`.
- **Eleven changes in the package and load code.** I ran 55 tests on each. Nine were caught, one of them (`read once`) by `directory_reads_each_module_alike_test`.
- **Behaviors no test I found holds:**
  - A `///` or `//!` line among a value's lines ends the value (`is_comment/1`, l.821).
  - The walk of `ern build` and `ern test` passes over a package in a sticky directory that every user may write (`package_met/3`, l.631). `ern build .` then builds `Open.Src.M` from it. L.158 and l.284 of the report do not state the exception. L.226 states it for a path above.
  - A package under the installed package's `lib` counts as read (l.646). The tests that start the installed `ern` could not see my change, so this one is less sure.
  - The three shapes of C8-1, the two of C8-2, and C8-3.

##### What I tried that held

- **`--case`:**
  - Texts: one no case holds, one most cases hold, a quote, a line break, a tab, characters past one byte (also under `LC_ALL=C`), a byte that is not UTF-8, an empty text, `--`, `--verbose`, and the option given twice.
  - Places: one module, a directory, a root package, a named package, `--package-dir` and a load path.
  - Beside: cases that fail, fault, deadlock or print, a faulting initializer, a faulting started process, a junk `.erc`, a stale source, a closed output and `/dev/full`.
- **Examples:**
  - Strings that hold `// =>` or `//`, values over several lines, `//!`, CRLF, tildes, a spaced info string, an unclosed fence, an indented block, blocks side by side, and one that never ends, which `--verbose` names.
  - Fifteen kinds of place, each run: the module, a type, a constructor's fields, an alias, a foreign function, a private name and a member among them.
- **§8.5's order**, under `ern run`, `ern test` and an example.
- **Package and path refusals** for `build`, `run`, `test` and `doc`, with a space in the name, no `src`, a wrong path, a pipe, a dead link and no permission. Each command I followed worked.

##### Where the language made the work harder

- `receive { 1 => Test.Passed }` is refused with ``expected `->` instead of `=` `` and no help. `=>` is the arm of several other languages.
- A doc example whose body begins with `let _ = ...` is refused until the `let` ends in `;`. The message says so.

##### What was read

- **Whole:** both briefs, my diff, `ern_examples.erl`, `code_style.md`, and §11 to §11.2.17, §11.3, §11.4, §11.7 and §11.8 of the report. `ern_cli.erl` in ranges, all but about l.2490-2820 and a few short stretches.
- **In part:** `ern_parser.erl` (fences and examples), `ern_cli_tests.erl` (the new tests of `--case` and of examples in the file, the rest in the diff alone), §11.5, §11.9, §2.2, §8.5, Appendix E.0, `development.md`, the glossary (searched) and `CHANGES.md` (nearly whole).
- **Searched only:** `known_issues.md` and `otp_bugs.md`. None of C8-1 to C8-7 stands there.
- **Not read:** the `ern_build` functions the command line calls, Appendix E.24, and `ern_out.erl` and `ern_signals.erl`, whose size did not change.
- **Tests judged from the diff alone:** those of name resolution, of `use` and of stale `.erc` files. They pass, but I did not take their changes out.
- I also opened `checklist.md` and `clone_test_full.log`, which my brief does not name. I used nothing from them.

Every process I started has ended. I removed the mutated copies and the test runs' directories, and I changed nothing in the clone.

### C9: the checker

#### C9, the checker: types, mailboxes, coverage and the helps of a type error

I found no accepted program that goes wrong at run time, and no mailbox that takes a value of another type. The worst find is a new help that sends a first user the wrong way. Three inputs crash the compiler. Every program below was built with `CLONE/bin/ern`, and with 0.17.2 where I say so. None of the finds stands in `known_issues.md` or `otp_bugs.md`.

`F` is `src/toolchain/checker/ern_typecheck.erl`, and `T` is `src/toolchain/checker/test/ern_typecheck_tests.erl`.

##### Defects

**C9-1. The literal help takes the place of an `Int.toFloat` that mended the program, and leads to a dead end.**
1. `F` 12463–12472 `causes_named/4`, 12357–12360 `int_against_float/2`; §11.5, `toolchain.md` line 548.
2. "A literal is one of them only where the types leave it no `Int`." and "no `Float` then stands where the definition needs an `Int`".
3. A first user meets it: the mean of a list of `Int`s. It is worse than 0.17.2.
   - The second trial rejects a literal only where some error left is marked `float_found`.
   - A function's parameters are unified the other way round (`ern_types:unify_resolved/3`). So the `Int` that the new `0.0` meets inside `fn(s, k) = s + k` is marked `true`, and the trial does not see it.
4. `fn average(ns : List(Int)) : Float = { let sum = List.foldLeft(ns, 0, fn(s, k) = s + k); sum / Int.toFloat(List.size(ns)) }`
   - 1.0.0 prints ``help: `0` fixes the type as Int: write `0.0` ``.
   - Written so, the next refusal is `the argument does not fit List.foldLeft: expected (Float, Int) -> Float, found (a, a) -> b`, with no help.
   - 0.17.2 prints ``help: write `Int.toFloat(sum)` ``, and that program builds and prints `2.3333333333333335` for `[1, 2, 4]`.
   - The same wrong turn, where 0.17.2 wrote the right `Int.toFloat(...)`: `List.foldLeft(ns, 0, fn(s, k) = s + k) / List.size(ns)` as a `Float`. Or `fn(m, k) = if k > m then k else m` and then `best * 1.5`. Or `match o { None -> 0 | Some(k) -> k }` and then `n * 1.5`.
5. Fix: where the refused `Int` already has a conversion's help, name the literal only if the second trial leaves no `Int` against a `Float` before the refused place. An error after it, as in `sum / List.size(xs)`, must still be allowed, since `literal_named_beside_a_conversion_test` holds that. It changes what a user sees. No test sums `Int`s.

**C9-2. A `receive` guard that names a function crashes the compiler where that function's own head is refused.**
1. `F` 8827–8833 `guard_operand/3`.
2. "the guard was checked as a Bool before this walk, which refused a name of a function".
3. A first user can meet it with two mistakes at once: a function named in a guard, and a misspelled type in that function's head. The failed function's type is unknown, so the guard passes as a Bool. The crash hides the real error. 0.17.2 crashes too.
4. A guard that names a function whose head is refused:
   `fn g() : Int receiving Int = receive { k when ready -> 1 | _ -> 2 }`. It stands over `fn ready(n : Intt) : Bool = n > 1`:
   `ern: internal error: exception error: {checker_defect,{1,47,{1,52}}, "ready is a function, and a `receive` guard calls nothing"}`.
   `k == limit` over `fn limit() : Intt = 1`, and a `foreign fn` with such a head, crash alike.
5. Fix: let the operand pass where its definition is in `failed`. A user then sees `unknown type Intt`.

**C9-3. A negated string or Bool literal in a bitstring crashes the compiler.**
1. `F` 10900–10901 `bit_segment/3`.
2. `#e_negation{expr = #e_literal{kind = Kind, value = Value}} -> literal_fits(SegmentValue, Kind, -Value, Spec)`.
3. Only one who builds the case on purpose meets it. In 0.17.2 `-"ab"` and `-true` crashed, and `-'a'` was refused cleanly. `'a'` is a string now, so it crashes too.
4. `fn f() : Bytes = <<-'a':utf8>>`: `ern: internal error: … an error occurred when evaluating an arithmetic expression, called as - <<"a">>`. `<<-true>>` crashes alike.
5. Fix: a guard on that clause, `when Kind =:= int; Kind =:= float`. The user then sees `negation is not defined on String`.

**C9-4. A type whose name is 248 to 255 characters long crashes the compiler, though it derives nothing.**
1. `F` 1056–1062 `host_names/1`; `ern_canonical.erl` 338 and 409.
2. "Every other name the module compiles to is a name of §2.3's length or the emitter's own".
3. Only on purpose. The canonical form makes the atom `T.compare` for every type, to look for an order. `host_names/1` checks only types that derive one. 0.17.2 crashes too.
4. `type T<250 letters a> = A(Int)`: `internal error: … a system limit has been reached … list_to_atom("Taaa….compare")`. With `derives compare` it is refused properly, `host-name-too-long`. A name of 247 characters builds. I tried 247 and 251 characters; 248 as the first to fail is by the arithmetic.
5. Fix: ask for `T.compare` only where the type has or derives one. The program then builds.

**C9-5. An unrelated error in the same statement hides that an `Int` is needed, and a wrong literal is named.**
1. `F` 12463–12472 `causes_named/4`.
2. "where no Float stands where an Int is expected once the literals of each are Floats".
3. One with two errors in one definition. The trial stops at the statement's first error.
4. `fn f(total : Float) = { let k = 10; let mean = total / k; #(Bool.not(3), List.range(1, k)) }` says ``help: `10` fixes the type as Int: write `10.0` ``. `List.range(1, k)` needs the `Int`. Without `Bool.not(3)` the help is ``write `Int.toFloat(k)` ``.
5. Fix: name no literal where the trial leaves an error of another kind that the first inference did not get past. It changes the help.

**C9-6. An integer literal in a pattern is never named as the cause.**
1. `F` `open_literal/2`, reached from `#e_literal{}` alone (7407); §11.5.
2. "an integer literal elsewhere in the definition may be the cause".
3. A first user, seldom.
4. `fn f(x) : Float = match x { 0 -> 1.0 | _ -> x * 2.5 }` says ``help: write `Int.toFloat(x)` ``. `0.0 -> 1.0` is the mend. `{ let g = fn(x) = match x { 0 -> 0 | _ -> 1 }; List.map(xs, g) }` over `List(Float)` says only `the types differ at Float and Int`.
5. Fix: the report says "in an expression", or the trial opens a pattern's literal too. Only the second changes what a user sees.

**C9-7. A one-character string in a named field of a type's parameter has no `$a` help.**
1. `F` 8095–8102 `parts/3`; §11.5.
2. "A string literal of one character where a `Char` is expected, an expression or a pattern, has the help".
3. A first user, seldom. A tuple, a list, `Some('a')` and a field declared `Char` have the help.
4. `type P(a) = P(key : a, tag : String)`, `fn f() : P(Char) = P(tag = 'b', key = 'a')`: `help: the types differ at Char and String`. The pattern `P(tag = 'b', key = 'a')` says the same.
5. Fix: `parts/3` gives a constructor's named fields too. It changes the help.

**C9-8. The trial's time grows with the errors times the literals of a definition.**
1. `F` 12488–12512 `repeated/3`, `float_literals/1`.
2. `Literal <- literals(Holder), ern_types:resolve(node_type(Literal), TypeState) =:= ?FLOAT`, over every literal noted, at every error.
3. Only on purpose.
4. One definition with a table of 4,000 `#(k, k)` rows and N statements `List.foldLeft(xs, 0, fn(s, x) = s + x)` over Floats: 0.15 s for 1, 1.1 s for 100, 3.8 s for 400. 0.17.2 takes 0.02 s for 400. With one error and 8,000 rows it is 0.17 s.
5. Fix: look for a cause for the first few errors of a definition only. A user would lose a help past them.

**C9-9. A test says it checks a spawn's mailbox in a hole, and does not.**
1. `T` 7751, `hole_is_checked_as_its_expression_test`.
2. `"{ let s = spawn(Local, fn() = receive { x -> Unit }); 1 }"`.
3. A maintainer alone. `spawn` takes one argument, so both sides are refused for the count, and the mailbox rule is never reached. `Local` looks left from an older `spawn`.
4. As a hole: `[argument-count] spawn takes 1 argument, not 2`. With `Local, ` taken out it is `[cannot-receive] a spawned function runs with mailbox Never`, in a hole and outside one.
5. Fix: take `Local, ` out. No user sees it.

##### Clarity

**C9-10. A comment gives a false reason.** `F` 12354–12356: "`float_found`, which no conversion mends, since two operands have the help that writes one". The mark `true` also goes to a mismatch inside a function's parameters, which has no such help. That is the hole in C9-1. A maintainer alone. Fix: say it with C9-1's fix.

**C9-11. A field with a yes-or-no name holds four things.** `ern_diagnostic.hrl` 14 and 114: `int_against_float` is `false`, `true`, `float_found` or a `#cause{}`. A maintainer alone. Fix: a field for the cause, or a name such as `number_mismatch`.

**C9-12. Three tables list what starts a process.** `is_spawn_name/2` (`F` 3651), `spawned_position/1` (`F` 4695) and `ern_emitter:caller_sited/1` (656). `Process.spawnOwned` stands in all three, so the next such function must too. They answer different questions, so this is a risk and no error. Fix: a line in each that names the others.

**C9-13. The trial catches everything.** `F` `literals_named/3`, `catch _:_ -> Diagnostics`. A defect of the checker inside a trial would be silent. I traced 33,304 calls of `tried/3` and `causes_named/4` over 81,619 programs, and none raised. Fix: catch nothing, or only what `tried/3` throws.

##### Where the language made the work harder

- A string inside a hole takes the other quote. I wrote `"\{f("x")}"` three times out of habit. The help named the fix each time.
- `fn(c) = c == ' '` given to `List.filter` over `List(Char)` is refused at the lambda, with `the types differ at Char and String`. §11.5 promises no more. A program carried over from 0.17 will meet it, and nothing says `$ `.

##### Tests and changed behavior

- I ran the 27 tests new since 0.17.2 over 0.17.2's checker, with the new parser. 24 fail there, so they hold their change. For the hole tests, part of that may be the parser.
- `names_resolved_through_the_uses_test` and `shortest_form_test` pass there. They are the resolver's, another reader's part.
- `rows_without_a_square_test_` could not run there (`undef`). It passes in the clone.
- Changed behavior that no test holds: the literal help over a sum of `Int`s (C9-1), a negated string in a segment (C9-3), the `$a` help in a named field of a type's parameter (C9-7), and a spawn's mailbox in a hole (C9-9).

##### What else I ran

- About 690,000 programs mutated from the tests' own, through the checker, and the 47,525 accepted ones through the compiler, not run. The crashes were C9-2, C9-3 and C9-4. All runs but the last (185,000 programs) grouped the checker's own defects by place, so another `checker_defect` could have hidden behind C9-2 in them.
- The same mutated programs on 0.17.2 and 1.0.0. The 6,970 that both accepted in the second run have the same types. In both runs, no program without a `'`, a `utf` segment or `spawnOwned` was refused for another reason. Newly accepted programs I looked at only in the first run, and those used `utf` literals or `spawnOwned`.
- Holes in groups, members, guards, constants and doc examples; string literals in segments, built, matched and received; the owned process's mailbox in groups and through a name; the `List.head` and `Test.Result` helps. All as the report says.
- Time against size, for holes, `utf` literals, rows and lists: it grows with the size. Tuples nested 1,000 deep take seconds when refused, as in 0.17.2.

##### What I read

- Whole: my diff, `code_style.md`, the compiler's group of the glossary, my lines of the four listings, and `CHANGES.md` for 1.0.0, 0.17.2 and 0.17.1.
- In place in `ern_typecheck.erl`: about 2560–2740, 3283–3307, 3480–3655, 4420–4620, 4860–5070, 5420–5570, 7395–8135, 8690–8935, 10005–10480, 10780–11085 and 12270–12690. In `ern_types.erl`: 200–480.
- In part: `soundness.md`, its changes since `d44f8d42` alone, where I found nothing wrong; the report's sections, at the rules named above; `known_issues.md` and `otp_bugs.md`, by search.
- Only through the diff: the rest of `ern_typecheck.erl` and `ern_types.erl`, `ern_exhaust.erl`, `ern_scope.erl`, `ern_bound.erl`, `ern_bitspec.erl`, and most of the tests. So I did not read every changed function with all its callers.
- Not read: the log and the plan.

Nothing in the clone was changed, no process of mine is left, and the large files are removed.

### E1: the libraries

#### E1: the Ernest of the libraries

I found no wrong answer in the changed behavior of `Markdown`, `Json`, `Proxy` or `Uri`. The findings are one primitive the rules do not allow, pages that say something else than the code does, two edges of `render`, and clarity. *What I compared* at the end says what that rests on.

`CLONE` is `CLONE`. My programs are in `P/scratch/E1/new/`. Paths below are under `CLONE/src/libs/` unless they say otherwise.

##### Defects

**E1-1. `Json` has a second primitive whose work Ernest can do, and G.6 names one.**
- Place: `json/json.ern:270`, `json/ern_json.erl:86-114`, `report/library.md:1521`.
- Quote: `foreign fn repeatedObject(text : Bytes) : Int = "ern_json:repeated_object/1"`. G.6: "`parse` is Ernest around **a primitive** that answers the host's value and the text after it".
- Wrong: Appendix E.0 rule 1 says "Where no host function does the work, the operation is Ernest over the module's primitives". No host function numbers a text's objects. The shim runs the decoder again with decoders written for this, only to hand Ernest a number. Ernest then counts `{`s to that number (`objectStart`, `objectStartFrom`) and reads the object's names (`secondName`, `secondNameFrom`).
- Who: a maintainer, and a reader of G.6.
- Shown: `twice.ern` finds the repeat in one scan, a stack of open objects each with the names read, in 28 lines. Over 12,000 random texts with 680 repeats it gave `354 repeats, 354 found alike` and `326 repeats, 326 found alike`. On a text of 2.8 MB (`cost.ern`) the scan took 106 and 114 ms. Today's extra work took about 111 and 122 ms, `parse` of the repeat (216, 217) less `parse` of the text without it (105, 95).
- Fix: replace `repeated_object/1`, `numbering/0`, `numbered/2` and the four Ernest functions by one scan. The answers stay as they are. The page's sentence "reads the text up to that object twice more" becomes "once more". If the primitive stays, G.6 must name it.

**E1-2. The page of `Markdown.render` says plain output keeps `**` in a heading. It does not.**
- Place: `markdown/markdown.ern:2502-2504`, and `Plain`'s own line at `:229-230`.
- Quote: "Without styles a code span is between single backticks, emphasis between `*`s and strong emphasis between `**`s."
- Wrong: G.2 has the exception, "strong emphasis within a heading as the text around it", and the code follows G.2. The page leaves it out.
- Who: a first user who renders a heading.
- Shown (`hd.ern`): `# a **b** *c*` rendered `Plain` prints `["a b *c*"]`. A table's heading loses its `**` too, and a cell keeps them: `["a b", "─────", "**c**"]`.
- Fix: add "and strong emphasis within a heading is as the text around it" to the page. No behavior changes.

**E1-3. `render` drops a no-break space or an ideographic space that ends a table's row.**
- Place: `markdown/markdown.ern:2636`, `String.trimEnd(String.join(cells, " │ "))`.
- Wrong: G.2 says "The white space this section trims ... is spaces and tabs alone", and "`render` and `roff` write the text's characters as they stand". `String.trimEnd` trims all white space.
- Who: one who builds the case on purpose. 0.17.2 does the same.
- Shown (`lab.ern`): in the row `| c\u{A0} | d\u{A0} |` the first cell keeps its U+00A0, the last loses it, and a paragraph `p\u{A0}` keeps it. U+3000 is lost too. `roff` uses the same function; I read that and did not run it.
- Fix: leave the last cell unpadded and trim nothing. The row then holds the character.

**E1-4. In a very narrow width an item's first row is twice the width, and G.2 does not say so.**
- Place: `markdown/markdown.ern:2655-2685`, `report/library.md` G.2.
- Quote, G.2: "rows at most `width` columns wide where a word allows", and the margin "is left out where it would leave them no column".
- Wrong: with no margin the item is still laid out at the full width, and the number is then put before its first row. The page says the number is still written. The report does not.
- Who: one who builds the case on purpose.
- Shown (`lab.ern`): `100. ab cd ef` at width 5 prints `["100. ab cd", "ef"]`, a first row of 10 columns. `100. ab` would do.
- Fix: one sentence in G.2, that the bullet or number stands before the first row all the same. Nothing changes for a user.

**E1-5. `Json`'s page and G.6 say the error is the one the host finds. For two kinds it is not.**
- Place: `json/json.ern:116`, `report/library.md:1525`.
- Quote: "Why a text holds no JSON value, as the host's `json` finds it, and where"; "An error says what the host found and where".
- Wrong: G.6's first paragraph says the opposite, "an error this section names where the host names another [is] Ernest's".
- Who: a reader who compares the two.
- Shown (`host.ern`): for `[t]` the host answers the text's end, and `Json.parse` answers `UnexpectedCharacter(char = $], ... column = 3)`. For `["\u12"]` the host names `\u12"]`, and the library names `\u12`.
- Fix: "Why a text holds no JSON value, and where", and "An error says what is wrong and where". Words only.

##### Clarity

**E1-6. `Markdown.Located`'s first sentence reads wrong.** `markdown/markdown.ern:183`, "A block of a text that holds no block, as `located` answers it." It can be read as a text that holds no block. This is a new type, and a first user meets the line first. Fix: "A block that holds no other block, with its line and what it stands in, as `located` answers it."

**E1-7. The list of closed blocks never holds two.** `markdown/markdown.ern:328`, `:851`, `:1290`. `leafBlocks : List(#(Int, Block))` answers exactly one in each of its five clauses. `Taken`'s `closed` holds none or one, and `Passed` one. `leavesClosed` folds over that. Fix: `leafBlock : #(Int, Block)`, `Taken(closed : Option(#(Int, Block)), ...)`, and no fold.

**E1-8. `tableTaking` builds again the table it was given.** `markdown/markdown.ern:1511-1522`, "The open table is given by its fields". `taking` holds `leaf`, takes it apart into four arguments, and `tableTaking` begins with `let table = TableOpen(=number, =columns, =rows, =gained)`. Fix: hand it the leaf too.

**E1-9. `roffItemsInto` holds what the rewriting to holes left.** `markdown/markdown.ern:3186-3194`.
- `let width = Int.toString(columns + 1)` is read only in holes, where an `Int` stands bare (`guide/style.md`).
- `(".IP \{label} \{width}") :: acc` and `(".RS \{width}") :: lines` keep parentheses the old chains needed. `par.ern` shows both spellings are one value, and `ern format` leaves the parentheses.
- Fix: `let width = columns + 1`, and drop both pairs.

**E1-10. The two clauses for emphasis are one text written twice.** `markdown/markdown.ern:2767-2797`. `Emphasis` and `Strong` differ in the style and the mark alone, and each holds `if output == Styled then unstyled(...) else inner`. Fix: one helper that takes the style and the mark.

**E1-11. Whether something is a space or a tab is asked in four forms.** `markdown/markdown.ern:1312` (`Char`), `:1631` (`Option(Int)`), `:1426` (a lambda on `Int`), `:584` (inline). A line is read as characters in some functions and as bytes in others. `fenceOf` calls `String.toList(line)` twice (`:1330`, `:1332`). `bytesPassed` and `isByteAt`, new since the base, do what `textBegins`, `digitsFrom`, `runEnd`, `gapEnd` and `isSpaces` still do by hand. Fix: one test on a byte, and the older loops through `bytesPassed`, given an end.

**E1-12. `Json` writes one kind of byte two ways, in one function too.** `json/json.ern:446-465` matches `<<$":utf8, ...>>` and `<<$::utf8, ...>>`, and then `byte == 0x7B || byte == 0x5B`. Lines 238, 336, 359-367 have `0x5C`, `0x2D`, `0x2E`, `0x65`, `0x45`, `0x2B` with no name and no comment. `Markdown` names each such byte. Fix: `$`-patterns where a clause tests one byte, and names for the rest.

**E1-13. The byte-order mark has two spellings.** `markdown/markdown.ern:487`, `Bytes.startsWith(bytes, <<0xEF, 0xBB, 0xBF>>)`, beside `json/json.ern:277`, `<<$\u{FEFF}:utf8, rest:bytes>>`. Fix: `<<$\u{FEFF}:utf8>>` in both.

**E1-14. Names in `Markdown` that do not say what they hold.**
- `Rested`, `rested` (`:318-323`): where the last line was blank. It stands beside `restRead`, the rest of a line. `BlankAt`, `lastBlank`.
- `Taking`, `Taken`, `Passed` (`:328`): what a block does with a line. `Taken` also stands for a line that closes the block.
- `closing : Bool` in `isTagAlone` (`:1360`), whether the tag is a closing one, beside `closing : Option(String)` in `RawOpen`, the mark that closes. `isClosing`.
- `last` in `isTagAlone` (`:1363`): the index where the `>` must stand.

**E1-15. Three comments were cut and not refilled.** `markdown/markdown.ern:309-312`, `:2125-2127`, `json/json.ern:568-570`. Fix: refill them.

**E1-16. Small ones.**
- `json/json.ern:583-585`: `String.toUtf8("true")` and its two fellows can be `<<"true":utf8>>`, as the file writes `"\\u":utf8`.
- `json/json.ern:734`: `let kept` is read once, in a hole that has room for it.
- `uri/uri.ern:343-344`: "those that `parse` does not read, as one with a port above 99999" wants "such as". `Crypto`'s page got that mend in this diff.

Things kept for a reason that is gone: the numbering of objects (E1-1), the lists of closed blocks (E1-7), the parentheses (E1-9). I found no user left of the old `ends_with_caller` of `Proxy`.

The exports the diff adds are `Markdown.Located` and `Markdown.Container`. Both doc blocks end with `since 1.0.0`. `Markdown.located` keeps `since 0.13.0`.

##### What the language made harder

Counts are over `src/libs`, and over all 51 Ernest sources of `src` where I say so. In `src/libs`, 126 private functions name only the library's own types, 71 of them in `Markdown`, 23 in `Json`, 16 in `Uri`.

**E1-17. A byte cannot be written by its character.** `Markdown` declares 27 constants, `let tab = 0x09` to `let tilde = 0x7E`. The libraries compare with a hexadecimal byte on 46 lines. A pattern cannot name a constant, so 38 guards read `when byte ==`. The byte classes are written anew in `Markdown`, `Json`, `Uri` and `Base64`, about 10 functions, since `Char.isAsciiDigit` takes a `Char`. `uri/uri.ern:259-262` says why `Char` is not used there: it would cost more than the host's parse.

**E1-18. `Bytes` has no search by a test.** 17 private loops walk an index until a byte fails a test, 12 in `Markdown` and 5 in `Json`. `List` has `findIndex` and `splitWhile`; `Bytes` has neither.

**E1-19. A field of a constructor with fellows cannot be updated.** `..` is for a type with one constructor (§5.6). `Markdown` rebuilds an open block or container field by field at 11 sites to change one or two fields, `FenceOpen` with six. A record for the shared `number` and `lines` around the kind would avoid most of them.

**E1-20. The space literal `$ ` is hard to see and does not survive trimming.** 6 sites in the libraries, 16 in `src`: `char == $  || char == $\t`, `List.contains(chars, $ )`, `char = $ , =at`. Where `$ ` ends a line, an editor that trims line ends breaks the program: `sp.ern` built and printed `$ `, and after `sed 's/ *$//'` it was refused, ``[empty-character] `$` needs a character after it``. There is no escape for a space but `$\u{20}`.

**E1-21. The style rule forbids the quote that would free the others.** 108 strings in `src` escape a `"` and hold no `'` and no hole, 80 of them in `json.ern`. The first example a user of `Json` reads is `Json.parse("{\"name\": \"desk\", \"port\": 4001}")`. §2.5 allows `'{"name": "desk", "port": 4001}'`, and `guide/style.md` allows single quotes in a hole alone. The rule could except a string that holds a `"`.

**E1-22. Text cut at a byte must be proved text again.** Three functions match `String.fromUtf8` and fault on `None`, which cannot happen (`markdown/markdown.ern:1923`, `:2469`, `uri/uri.ern:290`). `Json` calls `String.fromUtf8Lossy` at 5 sites, on bytes cut at characters.

**E1-23. `String.trim` trims all white space, and no function trims a chosen set.** `Markdown` has `stripped` and `strippedText` for it, and an end is trimmed by `List.splitWhile(List.reverse(...))` at 3 sites in `src`. E1-3 is the slip this invites.

##### What I compared

- `Markdown`, 1.0.0 beside 0.17.2: `parse`, `located`'s lines, `render` plain at six widths and styled, and `roff`, over 16,000 random texts. Then `parse`, `render` and `roff` over the repository's own Markdown without `docs/log`, 3 MB. No difference.
- `located`'s `within` beside a walk of `parse`'s tree, over the same 16,000 texts: equal everywhere.
- `Markdown`'s block structure and line numbers beside a block reader I wrote after cmark's algorithm, from memory, over 19,000 random texts. They differed on 24. I read the first 8. In each, a line of spaces follows an empty list marker, where CommonMark's "at most one blank line" is on the library's side. A pattern for that form passed the other 16, which I did not read one by one. Tags alone on a line agreed over 16,000 more texts.
- `Json` over 12,000 random texts: the two releases differ only in the quote of an unexpected character, as `CHANGES.md` says. What is accepted agrees with Python's `json`, each such error's position names its character, and every value written reads back. I used no JSON files of the repository.
- `Uri` over 15,000 random texts: equal in both releases.
- `Proxy`: its process ends with `Killed` at its starter's restart and at its end. I used no real service on another node.

##### What I read

- Whole: both briefs, the diff `e1_libs.diff`, `markdown.ern`, `proxy.ern`, `json.ern`, `ern_json.erl`, `ern_json_tests.erl`, `guide/style.md`, `docs/code_style.md`, `docs/known_issues.md`, `CHANGES.md` for 1.0.0, Appendix D, E.0 and G, the listings' lines on the libraries, and the pages of `Markdown`, `Json`, `Proxy`, `Uri` and `Crypto`.
- In part: `uri.ern` to line 709 and the rest by the diff; `ern_markdown_tests.erl` to about line 155 and the rest by the diff; `language.md` §0 to §3.1, §2.5, §5.6 and what I searched for.
- By the diff alone: `ansi.ern`, `crypto.ern`, `regex.ern` but its cases near line 440-520, `ern_regex.erl`.
- Not read: the pages of `Ansi` and `Regex`, which I wrote out and did not open.

I changed nothing in the clone. No process of mine is left running, and my large files are removed.

### E2: the standard library

#### Reader E2: the Ernest of the standard library, the examples and the tour

Commit `d457b45e`, run with `CLONE/bin/ern`, 2026-12-30/31. My programs are under `P/scratch/E2`.

I found no wrong value in any function added in 1.0.0. The defects are sentences and error texts. None of them stands in `docs/known_issues.md`.

##### Defects

**E2-1. `Code.load`'s page names a proxy where the rule is `Process.spawnOwned`**
1. `src/stdlib/code.ern:101-103`.
2. "The evaluator lives on while it owns what a binding opened: a listener, a socket, a running program, an open file, a table or a proxy."
3. Report E.28 now says "a table or a process started with `Process.spawnOwned`". The page names one library's use of the rule and leaves the rule out. Met by a user who loads a module whose binding starts a helper.
4. `scratch/E2/code/loader.ern` loads `held.ern`, whose binding is `Process.spawnOwned(fn() = { Clock.sleep(300); Io.println(...) })`. It printed `Right(Unit)`, then `the owned helper runs 300 ms after the load answered`. So the code follows the report.
5. Write "a table or a process started with `Process.spawnOwned`". Only the page changes.

**E2-2. `Io.errorText`'s page leaves out `Invalid(text)`**
1. `src/stdlib/io.ern:370-373`.
2. "`BadFile(text)`, `NotLoaded(text)`, `AtLimit(text)` and `Other(text)` are their `text`."
3. `Invalid` has held a text since 1.0.0, and report E.1 lists five constructors. A first user meets it, since a bad port or host is the commonest `Invalid`.
4. `Io.errorText(Io.Invalid("the port 70000 is not from 0 to 65535"))` answers that text. `:doc Io.errorText` in the shell shows the four.
5. Add `Invalid(text)` to the sentence. Only the page changes.

**E2-3. A host with a sign is told that it is not four numbers**
1. `src/stdlib/tcp.ern:378-396`, `hostFlaw`.
2. `"is not an address written in four numbers"`.
3. `+1.2.3.4` is four numbers, and its fault is the `+`. Met by whoever writes a sign, which is rare. The test `tcp_host_read_as_ip_address_test` in `ern_system_module_tests.erl` holds the text for `+127.0.0.1` and `127.0.0.+1`.
4. `Tcp.listen("+1.2.3.4", 0)` said `the host "+1.2.3.4" is not an address written in four numbers`. `1.2.3.+4` said the same.
5. Add a branch before `isLaxAddress`: a host that holds `+` "holds +". The text a user sees changes.

**E2-4. A hexadecimal host is told that it has a leading zero**
1. `src/stdlib/tcp.ern`, `hostFlaw`, and the example of `connectTls` at about line 672.
2. The example's own line says "An IPv4 address in hexadecimal", and its value says "has a number with a leading zero".
3. The report and `listen`'s page keep the two apart: octal "which a leading zero marks", or hexadecimal. An operator who removes the zero gets `x7f.0.0.1`, which is looked up as a name.
4. `Tcp.listen("0x7f.0.0.1", 0)` said `the host "0x7f.0.0.1" has a number with a leading zero`. `0x7f000001` said `is not an address written in four numbers`.
5. Say "has a number in hexadecimal" where a part begins `0x`. The text a user sees changes.

**E2-5. `Tcp.remote`'s page gives one of the two forms with dots**
1. `src/stdlib/tcp.ern:966-970`. `ipAddressText`'s page points to `remote` for the form.
2. "with its longest run of zero groups as `::`, an IPv4-mapped address with its last 32 bits dotted".
3. Report E.18 also dots an address whose first 96 bits are zero, but for `::` and `::1`. It also says that a run is two groups or more, and that the first of two equal runs is taken. Neither page says so. Met by a program that compares or stores such texts, which is rare.
4. `::102:304` read and written again gave `::1.2.3.4`, and `::2` gave `::0.0.0.2`.
5. Put the report's three sentences on `ipAddressText`'s page, and point `remote` there. Only the page changes.

**E2-6. `Process.subscribeFaults`' page leaves out `Test.faultsWith`**
1. `src/stdlib/process.ern:371-375`.
2. "the processes `Test.faults` started are left out".
3. Report E.21 says "`Test.faults` and `Test.faultsWith`". It has been out of date since 0.17.0. A test's author meets it.
4. Shown by reading: `faults` is written over `faultsWith`, which marks the process. I ran no program for it.
5. Name both. Only the page changes.

**E2-7. `Test.equal` can print two texts that look the same, with no hint**
1. `src/stdlib/test.ern:161-219`.
2. "the failure says at which character", but only where the texts begin with two characters or more alike.
3. For `é` in its two Unicode forms the failure is `expected "é", got "é"`. The page promises a word only where the texts are the same, so page and code agree, and the user is still stuck. Met by a test over file names or typed text.
4. `Test.equal("e\u{301}", "\u{e9}")` gave `Failed("expected \"é\", got \"é\"")`. `"café"` in the two forms does say `differing at character 5`. 0.17.2 answers the same.
5. Say the place at the first character too where the two graphemes that part are canonically equal. The text a user sees changes. It can also become a line in the known issues.

##### Clarity

**E2-8. `Process.run` and `Process.runEach` keep a mechanism that `spawnOwned` can replace**
1. `src/stdlib/process.ern:444-545` and `:598`: `CallerEnded`, `EachCallerEnded`, their three branches, two `monitorRestarts(caller, …)` and the primitive `spawnMonitoredAt`.
2. `monitorRestarts(caller, CallerEnded)` in the kept process.
3. This was built when no process could be owned. It has the window that `docs/known_issues.md` line 30 tells of, a restart between the spawn and the monitor. A maintainer meets it, and rarely a user.
4. `scratch/E2/judge/judge.ern` writes `run` with two `spawnOwned`. The runner first makes a call to the kept process, so it is monitored before `f` runs. It answered `Right(42)`, `Left(Killed)` and `Left(Fault("no"))`, and the runner ended with its killed caller. 20,000 runs took 442 ms, against 415 ms for `Process.run`.
5. Write both over `spawnOwnedAt`. Two things a user can see change: `Process.owned` of a waiting caller lists the kept process, and report E.21 changes with it. By reading, the window closes. I did not provoke the restart itself, and I did not write `runEach` this way.

**E2-9. `wc.ern` joins numbers that one string now holds**
1. `examples/wc.ern:86-91`.
2. `String.join([Int.toString(counts.lines), Int.toString(counts.words), …], " ")`.
3. The style guide says that an `Int` stands bare in its hole. This is the second program a newcomer reads.
4. `"\{counts.lines} \{counts.words} \{counts.bytes} \{name}"` in `scratch/E2/alt/wc.ern` prints the same and passes `ern format --check`.
5. Write that line. Nothing a user sees changes.

**E2-10. A `let` left over from before the holes**
1. `examples/word_frequency.ern:74`, and `examples/snake.ern:298` (`grid`).
2. `let mostSeen = String.join(List.map(mostFrequent(inOrder, 2), wordOf), ", ")`.
3. It is read once, in a hole, and `mostSeen` is a second word for `mostFrequent`. The style guide writes such a value in the hole.
4. With the join in the hole the line is 97 columns, prints the same and passes `ern format --check` (`scratch/E2/alt/word_frequency.ern`). I did not run `snake.ern` changed.
5. Write both in their holes. Nothing a user sees changes. The other lets my search found are right: too long for the line, or with a name that says more.

**E2-11. `toStringDecimals` hides its lower limit in a default**
1. `src/stdlib/float.ern:183-197`.
2. `let exactCount = Int.min(count, 1074); let scale = Option.withDefault(Int.pow(10, exactCount), 1);`
3. For a negative `count`, `exactCount` is negative, `Int.pow` answers `None`, and the default 1 is what makes "one below 0 is as 0" true. No comment says so. A maintainer meets it.
4. By reading. The values are right: see *What I ran*.
5. `let exactCount = Int.max(Int.min(count, 1074), 0)`. Nothing a user sees changes.

**E2-12. `halved` does not halve**
1. `src/stdlib/float.ern:215`.
2. "`int` divided by two `count` times", `fn halved(int : Int, count : Int)`.
3. The name says once. A maintainer meets it.
4. By reading.
5. Name it for the shift, such as `shiftedToNearest`. Nothing a user sees changes.

**E2-13. Two names in `tcp.ern` say the wrong thing**
1. `src/stdlib/tcp.ern:372` and `:398`.
2. `fn isVisible(char)` is `0x21` to `0x7E`, and `fn invisible(char) : String` answers the words of a refusal.
3. `ä` is "not visible" here. `invisible` reads as the opposite of `isVisible`, and is a text. A maintainer meets it.
4. By reading.
5. `isVisibleAscii` and `characterFlaw`. Nothing a user sees changes.

**E2-14. `listen`'s page says its refusals in three paragraphs that overlap**
1. `src/stdlib/tcp.ern:274-302`. `restated.txt` lists line 287 as 50 words of the report's.
2. "Any other text that `ipAddress` does not read answers `Left(Invalid(text))` too where …", twice in one paragraph.
3. A first user must read about 30 lines to learn: give an address in its ordinary form, or a name. `listenTls`' page also says "names one of them" twice (lines 575 and 596).
4. By reading the page.
5. One sentence for the rule, then a list of the refused forms with an example each. Only the page changes.

**E2-15. `Io.Invalid`'s texts write what the program gave in two notations**
1. `src/stdlib/tcp.ern:356` (`Io.show`), against `src/runtime/ern_io.erl:20-41` (the job's escape).
2. `the host "a\u{7F}" holds U+007F`, against `the path d\x00x holds U+0000`.
3. A reader of the one cannot predict the other. `\x00` is no escape of Ernest's, and a path that ends in a space does not show it. A comment and a test hold the path's form, so it is a choice.
4. `Fs.stat(Path("d\u{0}x"), 1000)` and `Tcp.listen("a\u{7F}", 0)` printed the two.
5. Write the path as `Io.show` writes a string. The text a user sees changes.

**E2-16. `Code.load` answers `Invalid` for a directory**
1. `src/stdlib/code.ern`, the pages of `load`, `hashes` and `docBlocks`; report E.28.
2. "A path that names a named pipe, a device or a socket answers `Left(NotAFile)` … A directory answers `Left(Invalid(text))`".
3. `Fs.read` of a directory is `NotAFile`, and E.1 gives that very case as `NotAFile`'s meaning. Report and code agree, so it is no defect. The text also has a colon the others do not.
4. `Code.load(Path("dir.erc"))` gave `dir.erc: is no regular file`; `/dev/null` gave `the wrong kind of file`.
5. Answer `NotAFile` for a directory too. A user sees the change.

**E2-17. Two small leftovers**
1. `src/stdlib/fs.ern:725` and `src/stdlib/os.ern:811-814`.
2. "`Tcp`'s `callLimited` (tcp.ern), where its comment stands"; and "one of those `start` answers." followed at once by "Where the milliseconds pass first".
3. `os.ern`'s comments on the same helpers were rewritten to stand alone, and `fs.ern`'s was not. The second is a paragraph broken in its middle. A maintainer meets both.
4. By reading.
5. Write the comment out, and join the paragraph. Nothing a user sees changes.

##### What the language made harder

"Mine" is `src/stdlib`, `examples` and `tour/8`. "Rest" is the Ernest of `src/libs` and `src/shell`. The counts are of code lines, by search.

**The private functions.** By signature, 326 of 937 private `fn` in `src` and `examples` name no type of their program's own. I read the list for mine alone. Most are loops with an accumulator, or belong to their module. The library gaps I would name are items E2-21 and E2-23.

**The repeated forms:**

**E2-18. A module cannot share a private helper.** 17 of the standard library's 198 foreign bindings are a second copy. `system` stands in 6 modules, `callLimited` in 3, and `callUnlimited`, `takeLimited` and `takeUnlimited` in 2 each. `closed` and `closedOrTimedOut` stand in `Tcp` and `Os` word for word. `type alias IoReply` stands in 3 modules and in the shell. The only way to share is to export, which puts the helper on a public page.

**E2-19. No short form for "refuse where this holds".** `let _ <- if ms > 0 then checked(host, port) else Right(Unit);` stands at 9 sites, 3 of mine and 6 of the rest.

**E2-20. A match that cannot fail needs a clause that faults.** A last clause `_`, `None`, `[]` or `Left(_)` that goes to `fault("…")` stands at 41 sites, 7 of mine and 34 of the rest. The count is by form, so a few are real failures, as `Os.getEnv`'s is. The plainest is `float.ern:211`, `fault("a Float has 64 bits")`, after a pattern of 1, 11 and 52 bits.

**E2-21. A draw from a list has no function.** `examples/snake.ern:279-283` draws an index below the list's size, and must then answer for `None`. `examples/sharded_store.ern:215` has the same clause after a modulo. 2 sites. A `Random` function that picks an element would remove the first.

**E2-22. The space character cannot be seen.** `$ ` stands at 7 lines, 3 of mine: `| $  :: rest` in `interpreter.ern:192`, `Some($ )` in `tcp.ern:381` and `$ )` in an example of `char.ern:193`. The other 4 are in `uri`, `markdown` and `json`. In `$  ::` one of the two spaces is the value. `docs/known_issues.md` line 129 is one effect of it.

**E2-23. Copying a part is written as repeating it once.** The pages of `Bytes` and `String` tell a program to keep `Bytes.repeat(part, 1)`, so that a part does not hold the whole. No reader would predict that, and no source uses it. 2 pages, 0 sites. A function named for the copy would say it.

**E2-24. A value is thrown away in two lines.** `{ let _ = spawn(…); Unit }`, where a `Unit` is wanted, stands at 11 sites, 2 of mine (`mandelbrot.ern:94`, `file_sync.ern:118`) and 9 of the rest.

**E2-25. An expression moved into a hole must change its quotes.** 13 sites hold a string between single quotes in a hole. I met it myself: a line with `Path("d")` was refused once I put it in a hole. The help said exactly what to write.

##### The names added in 1.0.0

- **`Float.toStringDecimals`**: predictable, beside `Int.toStringBase` and `Float.toString`.
- **`Process.spawnOwned`**: a good word beside `Process.owned`. A reader who knows `spawn` and `spawnMonitored` will look for it in the prelude first.
- **`Tcp.ipAddressText`**: predictable beside `Tcp.ipAddress`, and it follows `Io.errorText`.
- **`Fs.Device`**: predictable beside `File`, `Directory` and `Link`.
- **`Io.Truncated`**: says what it is, and its page explains it beside `Closed`.
- **`Io.Invalid(text)`**: an old name that now says why.

The three added functions end their doc blocks with `since 1.0.0`. The two added constructors show no `since`, which E.0's shape rule 6 allows.

I found no `foreign fn` in the diff whose work Ernest should do under E.0 rule 1.

##### What I ran

- **`toStringDecimals`**: 6,124 values against Python's exact rounding, with counts from -5 to 1200, ties, both zeros, and the largest and smallest `Float`. No difference.
- **`ipAddressText`**: about 7,000 addresses against a reference I wrote from E.18's sentences, `fe80` and `ff02` among them, each read back. No difference.
- **`spawnOwned`**: its site, its use as a value, and the owner's return, kill and restart. As the page says.
- **`Tcp`**: 47 hosts, bad ports, line limits of 0 and -1, a time of 0, and a TLS connection cut, closed and reset. A certificate written over its file was served at the next handshake.
- **`Fs`, `Os`, `Code`, `Test`**: each kind of file, modes and times at their ends, refused arguments, and a job that holds a program's output.
- **Every example as its head says.** `mandelbrot`, `remote_counter`, `upgrade` and `sharded_store` ran as nodes too, on ports of my own. Each printed what its head shows. The README's line counts are right.
- **The tour's eight programs** build. Chapter 5's test fails as the tour plans it.

##### What I read

- **Whole**: the diff; the changed modules but those named next; every changed example but `snake.ern`; the tour's changed programs; the style guide.
- **In part**: `float.ern` (to line 330), `string.ern`, `bytes.ern`, `clock.ern`, `terminal.ern`, `snake.ern` and `philosophers.ern`; the changed tests of `ern_stdlib_tests.erl`; the tour's README by its diff; the known issues, by search. Of the report I read the appendix sections the modules implement, §6.9 in part, and §0, §2 and §3.1.
- **Not read**: most of the report sections the examples cite, the tests of `Tcp`, `Os` and `Peer`, and the `ern doc` pages whole. I made all 17 pages without an error and read parts of five.
- **Not tried**: a full process table, the limit of open files, the shell attachment in `upgrade`, and the tour's session as typed.

All my nodes and programs have ended, and the clone is unchanged.

### E3: the shell's and the tools' Ernest

#### Reader E3: the shell's and the tools' Ernest, 1.0.0 at d457b45e

`CLONE` is CLONE. Paths below are under it. Every program was run by me in my scratch directory, with the clone's own installation (`make install PREFIX=<scratch>`) or `CLONE/bin/ern`. I compared with 0.17.2 where I say so.

**In short.** I found no defect that the diff brought in. The four defects below stand in 0.17.2 too. The character migration is exact in every module: I compared the tokens of both revisions, and only intended changes remain. No rewritten text differs from the old one.

##### Defects

**E3-1. `Shift-Tab` shows nothing while a string argument is being typed.**
1. `src/shell/ern_shell.erl:3357`, `signature/1`, reached from `src/shell/ernest/shell.ern:2715`. Section §11.2, Signatures.
2. "Inside a call, where no name at the cursor is documented, `Shift-Tab` shows the callee's signature with its parameters as declared".
3. The lexer refuses the open string, so no call is found. A first user meets it: a string argument is where the signature is wanted. A string open inside a hole gives nothing either: `"\{String.join(['a'], 'x`.
4. At the prompt:
   - `String.split("a,b", ` then `Shift-Tab`: `String.split(text : String, *separator : String*) : List(String)`
   - `String.split("a,b", "` then `Shift-Tab`: nothing
   - `String.split("a,b", ","` then `Shift-Tab`: the signature again
5. Fix: read the call from the text before the quote that is still open, as `unfinished_text/1` does for a hole. A user sees the change.

**E3-2. `:type` completes no field along a record update's path.**
1. `src/shell/ernest/shell/complete.ern:174-176`, `argument`. Section §11.2, Completion.
2. `Some(Command.Expressions) -> completeIn(slot(before), typedWord)`
3. `completion` (lines 76-87) splits the typed word at its last `.` where the slot is `Fields`. `argument` does not. The report says a path's last segment "reaches the fields of the type the path has reached", and `:type` takes an expression. One who updates a nested record under `:type` meets it.
4. With `type Inner = Inner(alpha : Int, beta : Int)`, `type Outer = Outer(inner : Inner, other : Int)` and a `p : Outer`:
   - `Outer(..p, inner.al` + `Tab`: `Outer(..p, inner.alpha`
   - `"\{Outer(..p, inner.al` + `Tab`: completes too
   - `:type Outer(..p, inner.al` + `Tab`, twice: nothing
5. Fix: give the split at the last `.` to one function that both call. A user sees the change.

**E3-3. `Tab` completes names where no name may stand: in a string's text, a raw string, a comment and after `$`.**
1. `src/shell/ern_shell.erl:2108-2119`, `slot/1`, which answers `'Expression'` where no reading of the text says anything. Section §11.2, Completion.
2. "The names come from what may stand there".
3. A first user who presses `Tab` in a text gets a name put into it. The harm is small.
4. With `let count = 3`, one `Tab` each:
   - `"the coun` becomes `"the count`
   - `// the coun` becomes `// the count`
   - `[$coun` becomes `[$count`
   - `$` alone lists `module Tcp ... and 15 more`
5. Fix: a slot for "nothing", answered where the lexer stops in a string, a character or a comment. Or a sentence in §11.2 that says names complete there. A user sees the change.

**E3-4. An escape sequence split between two writes is shown as text after a carriage return.**
1. `src/shell/ernest/shell/region.ern:540-555`, `shown`, with `wrote` at 85-95. Section §11.2, Printing.
2. `if isText then Shown(text = style <> part, isReturned = false) else Shown(text = before.text <> part, isReturned = true)`
3. The unfinished `\e[3` counts as a sequence alone, so it is joined to the old text. The next write then begins with `1m`, read as text. The report says "Escape sequences alone replace nothing", and that a sequence of the line still holds. A program that passes on a child's colored progress line in pieces can meet it. Otherwise it is built on purpose.
4. With colors on, `{ Io.print("text\r\u{1b}[3"); Io.print("1mnew\n") }` writes `1mnew`. Without `text\r` the same two writes give `new` in red.
5. Fix: keep an unfinished sequence at the end of a write in `writing` as it came, and judge it with the next write. A user sees the change.

`docs/known_issues.md` holds none of the four.

##### Clarity

**E3-5. A hole open over two lines gets a help that names another mistake.**
1. `report/toolchain.md:587`, and the shell and `ern build` alike.
2. ``a string in a hole takes the other quote, `'...'` in `"..."`; a raw string takes `\{` as written``
3. §2.5 makes a line break in a hole an error, and no message says so. The shell offers `M-Enter adds a line`, so a first user who breaks a long hole meets it. The code follows the report, so this is the report's sentence to change.
4. Typed with `M-Enter`, or pasted, `"a \{1 +` and `1}"`: ``input 8:1:4: [malformed-hole] `\{` needs an expression followed by `}` ``, with the help above.
5. Fix: where the line ends before the hole does, the help is `a hole stands on one line; bind the value first`. A user sees the change.

The ten below are for a maintainer alone, were found by reading, and change nothing a user sees.

**E3-6.** `src/shell/ernest/shell/refusal.ern:73`: `None -> fault("a byte of UTF-8 is no octet")`. The cause says the opposite of why the case cannot come. Fix: `"a byte of UTF-8 is an octet"`.

**E3-7.** `src/shell/ernest/shell/history.ern:14`, `export let kept = 1000`, beside `Editing.kept : Map(Int, String)` in `editor.ern:29`. `Editor.next` reads both. The first is a limit and does not say so. Fix: `limit` or `mostKept`.

**E3-8.** `src/shell/ernest/install.ern:567` and `588`, `copiedAtTop` and `copied`, copy nothing. They judge the entries and list them; their own comment says "No file is read here". `Rules.copied` (`unpack/rules.ern:381`) does the copying. Fix: `judgedAtTop` and `judged`.

**E3-9.** `isSameFile` has two meanings: "the same bytes" at `install.ern:863`, "one inode on one device" at `shell.ern:2740`. Fix: `holdsSameBytes` in `install.ern`.

**E3-10.** `src/shell/ernest/shell/style.ern:11`, `export fn fault(...)`, takes the prelude's name, so line 75 must write `Prelude.fault`. `guide/style.md` binds no prelude name to anything else. Fix: `faultLine`.

**E3-11. What the migration left: a `let` read once, or one that only names a path that stands bare.**
- `install.ern:373`, `let package = named(place, name)`
- `unpack.ern:135`, `let named = Path.toString(path)`, where line 126 writes `"\{path} is no directory"`
- `tools/site/document.ern:310`, `let joined = String.join(fields, ", "); "{\{joined}}"`
- `tools/documents.ern:438-439`, `let proseParts = written.prose; let codeParts = written.code;`

`editor.ern:1560` also escapes a `'` between double quotes, `` two\': ``, where line 1580 writes it bare. Fix: write each in place.

**E3-12.** `named` is a path's text at `shell.ern:559`, `624` and `650`, and at `unpack.ern:135`. It is a list of entries at `unpack.ern:47`, a sorted list at `install.ern:465`, and "epx 0.3.0" as a function at `install.ern:379`. Fix: `pathText` for the first, `entries`, `sorted` and `labelOf` for the others.

**E3-13.** `shell.ern:1461-1472` tells again what the head of `region.ern` tells. It names `erase`, which now lives in `region.ern`. It is left from when the region was drawn in `shell.ern`. Fix: one line that points to `Ernest.Shell.Region`.

**E3-14. Three module docs no longer fit their module.**
- `tools/site/run.ern:5-7` lists the page modules and leaves out the new `Site.Notes`.
- `shell/job.ern:1-4` says the module holds the wait and the lines, and leaves out `commandWord`.
- `shell/history.ern:8` and `tools/documents.ern:2` send the page's reader to the log, by a title that the page does not link.

Fix: a phrase in each.

**E3-15. Written out where a helper stands, or should.**
- `region.ern:711`, `732-733`, `767`, `776` and `823` write out `said(new(Terminal.Size(...)), "> ")`. `promptedOn(rows, columns)` at line 1179 is that.
- `Fs.list joins each entry's name to its directory's path` is a fault at four sites: `tools/site.ern:402` and `452`, `tools/site/check.ern:200`, `tools/site/examples.ern:47`.
- `tools/site/check.ern:140` and `tools/site/links.ern:762` each walk `.` and `..` over a path's text.

Fix: use the helper, and put the two others in `Repository` and `Links`.

**E3-16.** `tools/site/run.ern:264`: `"\{source}: a page has a paragraph, whose first sentence describes it"`. `Site.Notes` passes `CHANGES.md` for every release, so a note that holds only a list is refused with no release named. I called it with such a note: `Left("CHANGES.md: a page has a paragraph, whose first sentence describes it")`. Fix: pass `CHANGES.md, 1.0.0`. It changes what `make site` prints.

##### The places the language made the work harder

Counts are over the `.ern` files of `src/`, `tools/`, `examples/` and `tour/`.

**E3-17. A pattern known when the program is written has no form.** 27 sites are `match Regex.compile(...) { Right(pattern) -> pattern | Left(error) -> fault(error.message) }` or close to it: 17 in five modules of `tools/`, 10 in `src/libs`. A compile that faults for a constant pattern would make each one line.

**E3-18. A check in a chain of `<-` has no form.** 17 sites are `let _ <- if cond then Right(Unit) else Left(...)`: 9 in `src/`, 8 in `tools/`. The `_` and the `Right(Unit)` say nothing. A function of `Either` that takes a `Bool` and the error would do.

**E3-19. The space character is invisible.** 19 literals: 16 in `src/`, 2 in `tools/`, 1 in `examples/`. `char == $ )` in `tools/site/template.ern:140` reads as a stray space. Beside brackets, `$)` in a call's arguments is as hard to read. `$\u{20}` is the only visible way. An escape such as `$\s` would be one.

**E3-20. A list of lists is joined by `List.flatMap(lists, fn(each) = each)`.** 18 sites, 14 of them in `tools/`. `List.flatMap`'s own doc shows it, so the lack is chosen. The name after `fn` differs from site to site.

**E3-21. Counting and grouping in a `Map`.** 10 sites are `Option.withDefault(found, 0) + n` or `value :: Option.withDefault(found, [])` in a `Map.update`: 6 in `tools/`, 4 in the tour. A `Map.update` that takes the value to start from would remove the `Option`.

**E3-22. A host's error given its context.** 14 sites are `Either.mapLeft(Fs.x(...), fn(error) = "cannot ... \{path}: \{Io.errorText(error)}")`: 12 in `tools/`, 1 in the shell, 1 in the examples. Each tool words it itself.

**E3-23. "Is it this constructor" is a `match` each time.** 18 sites are `match x { C(_) -> true | _ -> false }` or its inverse: 9 in `src/`, 9 in `tools/`.

**E3-24. Private functions whose types name no type of the program's.** I found 13:
- in the shell and the installer: `sentenceList`, `choice`, `asList`, `refusalsOf`, `sharedPrefix`, `isDotNamed`, `nameOf`, `lineStart`, `lineEnd`
- in the tools: `Repository.before`, `Check.doubled`, `Clones.added`, and `column` in both `documents.ern` and `sizes.ern`, which I count once

Beside them `String.join(List.map(String.toList(text), f), "")` stands at 4 sites, a `String.map` that the library lacks.

##### The brief's other questions

**`foreign fn`.** The shell and the installer have 82, the tools 6. Ernest could do the work of `Complete.segment`, `Complete.component`, `Job.commandWord`, and `isName`, `isVersion`, `namespaceOf` and `versionOf` of the installer. Each asks the toolchain for a rule that it owns, and most of their comments say so. I would keep them. `shell.ern:2839`, `write`, is the one of them that surprises, and it has no comment.

**`since`.** No module of the shell or the tools has a `since` line; only the standard library's and the libraries' do. So none of the diff's new exports ends with one:
- `Command.trimmed`
- `Editor.displayed` and `displayedCursor`
- `Job.fileMs`, `say`, `sayAs`, `sayVerbose` and `commandWord`
- `Complete.Slot`'s `UseTarget`
- `Rules.foldsTo`
- `Repository`'s `bytesOrQuit`, `decodedOrQuit`, `gitOutputOrQuit`, `gitTextOrQuit` and `textOrQuit`
- `Site.Document.sidebar` and `Site.Notes.written`

**Tried at a terminal, and as the report says:**
- strings and quotes in holes, holes in holes, and `$"`, `$'`, `${`, `$}`, `$ ` in lists and in a `let`
- pastes that hold all of these, and pastes with `\r\n`
- `Tab` and `Shift-Tab` in a hole, but for E3-1
- completion after `use`, and after a `use` in every form of the name
- the helps of `:doc` and `:browse` for a name that needs a `use`
- the bracket shown for a typed `)`, `]` or `}`
- a startup file and line mode with characters and holes
- history lines with holes and with `$ `, recalled, searched and run in the next session
- `ern install`, `ern uninstall` and `ern unpack` over about 30 cases of §11.9, each line as the report writes it

**0.17.2's history.** An input kept there with `'a'` is recalled and runs. It is now a string, as `CHANGES.md` says: `let c = 'a'` answers `c : String`. `String.toList("ab") == ['a', 'b']` is refused with the help ``a character is written `$a` ``.

##### What I read

**Whole:** both briefs; every `.ern` under `src/shell/ernest/`, `tools/` and `tools/site/`, with its tests; `tools/ern_lexemes.erl`; `guide/style.md`; `docs/code_style.md`; `report/toolchain.md` §11.4 and §11.9; `language.md` §0, §2.1 to §2.6, §4.1 and §4.2; the pages of the shell's, the installer's and the unpacker's modules.

**In part:** `report/shell.md`, nearly all of §11.2; `toolchain.md` §11 and §11.5, the paragraphs on names, `use` and holes. Also `library.md` Appendix E.0, rules 1 and 2 and the head of rule 3, not rule 4; `src/shell/ern_shell.erl`, only the functions that completion, signatures and brackets call. Also `CHANGES.md`, the first part of its section on 1.0.0; `docs/known_issues.md`, searched and not read through.

**Not at all:** the pages of the tools' modules (I read their doc blocks in the source); `docs/design/`; `toolchain.md` §11.1 and §11.6 to §11.8, but for lines a search gave; the log and the plan, as the brief says. I did not run `make site`, an attached shell, or any tool but `Site.Run.described`.

Every shell I started has ended, and the scratch installation is removed. The clone's git status is clean.

### W: the costs

#### Reader W, the costs: 1.0.0-dev at d457b45e against 0.17.2

**In short.** There are six findings, and one limit of the host's that stands apart. This release made one of them, W2: its new help for a missing `use` is slow in a very large tree. The other five are older. W1 is the one worth taking first: building a module of many functions over many top-level bindings. A prototype that changes one function halves its time and cuts its peak by half to two thirds. Every other change measured holds its cost, and several jobs are faster than in 0.17.2.

Figures are wall time / peak. E is the review's clone, O is 0.17.2. All runs were on cores 0-3, one after another, except that the second node of a pair ran on cores 4-7. Resting:
- `ern build` of a tiny module: 0.23 s / 90 MB
- `ern run`: 0.2 s / 86-88 MB
- shell at the prompt: 97-121 MB

The report states no time or memory for any job in W1 to W6. The measure there is CLAUDE.md's "a slow tool is a defect".

##### Findings

###### W1. A module of many functions over many bindings is slow and large to build, and so is a long string literal
- **Place:** `src/toolchain/emitter/ern_emitter.erl:1096-1098`, `code_function/1`, which writes `'$code'/0` with `erl_syntax:abstract/1`.
- **Cause:** that function writes every binary as one form per byte. The table holds a name and a 32-byte hash for each binding that each function reaches, so it grows as functions times bindings. A string literal goes the same way.
- **Since:** before 1.0.0. The log's entry of 2026-10-26 (line 47) left this form as it was, "which there is no program to make" worth changing. It measured only one hash a function.

K functions, each reading five of K bindings and calling two others in its block of 30:

| K | E | O | prototype |
|---|---|---|---|
| 100 | 1.33 s / 433 MB | 1.26 / 483 | 0.64 / 204 |
| 300 | 4.02 / 1,212 | 4.07 / 1,399 | 1.80 / 509 |
| 1,000 | 11.21 / 5,173 | 11.69 / 4,841 | 5.47 / 1,380 |

One chain of functions, a binding each:

| N | E | O | prototype |
|---|---|---|---|
| 100 | 1.10 / 409 | 1.12 / 401 | 0.56 / 185 |
| 300 | 6.02 / 2,810-3,021 | 6.07 / 2,801 | 2.62 / 724 |
| 600 | 20.9 / 9,870 | 21.4 / 9,716 | not run in the final form |

For comparison, 1,000 chained functions with no bindings take 0.88 s / 258 MB.

One string literal:

| size | E | O | prototype |
|---|---|---|---|
| 0.1 MB | 0.63 / 338 | 0.62 / 365 | 0.31 / 136 |
| 1 MB | 3.69 / 3,448 | 3.66 / 3,436 | 1.27 / 663 |
| 10 MB | 31.8 / 34,494 | killed at 17 GB | not run |

The host alone compiles the 1 MB literal, written as a string, in 0.39 s / 242 MB.

- **On a peer:** an arrival is compiled by the same function (`ern_arrival.erl:151`). A bare node's first exchange for the chain with bindings:
  - 100: 1.4 s, node peak 480 MB
  - 300: 7.1 s, 3,052 MB (O 3,408)
  - 1,000: no answer within the 60 s asked, node at 25.5 GB (one run)
- **First user:** at a hundred functions and a hundred bindings it costs about 0.7 s a build, and grows from there. Small modules gain almost nothing: `json.ern` goes from 0.54 to 0.50 s, and `examples/services.ern` does not change. `markdown.ern` (136 bindings, 229 functions) takes 1.9 s / 295 MB. The prototype could not build it, since its `Ansi` is from another build.
- **Fix:** write a binary of `'$code'` as one `{string, ...}` element. The prototype is `w_form/1` in `scratch/W/patch/ern_emitter.erl`. A small program it built runs right. The growth itself stays, since the table still holds each function's whole reach.

###### W2. The help for a missing `use` grows with the square of the same-named modules
- **Place:** `src/toolchain/builder/ern_build.erl:3009-3012`, `ending_in/3`, asked by `last_segment_help/3` (3153).
- **Cause:** each refused name asks the file system about every module that ends in its segment, sorts them all, and shows three.
- **Since:** this release, item 441.
- **Input:** N directories, each with `types.ern` and an `order.ern` that writes `Types.T` with no `use`. 0.17.2 builds this tree, so it is the migration case.

| N | E, refused | O, builds | E, with the `use`s |
|---|---|---|---|
| 100 | 0.65 s / 100 MB | 0.53 | |
| 300 | 1.47 / 111 | 1.07 | |
| 500 | 2.89-3.14 / 127 | | |
| 1,000 | 8.78 / 158 | 2.99 / 136 | 2.93 / 124 |
| 2,000 | 31.50 / 191 | 5.87 / 167 | 5.25 / 159 |

- **First user:** no. At 300 directories it adds 0.4 s.
- **Fix:** keep `ending_in`'s answer by `read_once/2` for the build. A prototype (`scratch/W/patch2/`) takes 1.33 s at 500 and 2.45 s at 1,000, and its error text is identical.

###### W3. Each name refused under a namespace lists that directory again
- **Place:** `ern_build.erl:1816`, `holds_in/3`, from `namespace_test/2` (1777).
- **Since:** before 1.0.0.
- **Input:** N modules of `src/app`:

| N | each names `App.typoo(x)`, E / O | each writes `use App.Typez`, a module not there, E / O |
|---|---|---|
| 500 | 3.1-3.3 / 4.8 s | 2.97 / 3.67 s |
| 1,000 | 12.1 / 12.2 | 6.89 / 13.39 |
| 2,000 | 48.75 / 48.77 | 25.62 / 50.12 |

Peak is 203 MB at most.

- **First user:** no. It takes one wrong name repeated in hundreds of modules of one directory.
- **Fix:** `read_once/2` here too. The prototype takes 0.52 s at 500 and 0.99 s at 1,000, with identical error text. A build writes compiled forms as it goes, so a kept answer for the `compiled` kind must be dropped as `read_anew/1` drops one. The prototype does not do that.

###### W4. `ern test` lists the whole load path again for each doc example that names no module
- **Place:** `src/toolchain/cli/ern_examples.erl`. It never enters `ern_build:reading_once/1`, which mended the same cost for a build.
- **Since:** before 1.0.0.
- **Input:** one module of N examples that each call `Nowhere.f(1)`:
  - 100: 1.03 s (O 1.09)
  - 300: 3.41 s
  - 1,000: 17.30 s (O 19.93)
  - 2,000: 57.55 s
  - 1,000 valid examples: 4.40 s (O 4.53)
  - 100 failing examples beside 1,000 other modules: 5.41 s (O 5.23), against 0.68 s when valid
- **First user:** no. It takes hundreds of failing examples of this one kind.
- **Fix:** run a job's examples inside `reading_once/1`. Not prototyped.

###### W5. `Tab` grows with the square of the modules in scope
- **Place:** `src/shell/ernest/shell/complete.ern:466`, `withNamespaces`, which searches a list of every module for each prefix. This cause is from reading, not from a profile.
- **Since:** before 1.0.0.
- **Input:** `Lis` and `Tab` after `:load` of a module that reaches N others:

| N | E | O | E with 100 `use`s |
|---|---|---|---|
| 300 | 36 ms | 37 | 76 |
| 1,000 | 193 | 198 | 325 |
| 3,000 | 1,874 | 1,854 | 2,334 |

- **Report:** §11.2.10 promises no time.
- **First user:** no. It shows at a thousand loaded modules.
- **Fix:** a `Set` of the known names.

###### W6. Outside the repository until its fix is made

##### The host's, standing apart
**A string of more than 1,025 expression holes ends `ern build` in an internal error, status 70.** The host's `beam_validator` refuses the code (`{y,1098}`, `limit`). The same count joined with `<>` fails at the same point in both releases.
- Time below the limit: 250 holes 0.46 s, 500 0.75, 1,000 2.02 s / 281 MB.
- With OTP alone, a binary of 1,000 such segments compiles in 1.8 s, and one of 1,100 is refused with the same error.
- Holes that are plain names do not meet it: 100,000 build in 6.39 s.
- The host's way is a list that is joined. `String.join` of 4,000 parts builds in 5.23 s.
- No first user meets it. It is not in the known issues, where line 24, the 255 parameters, is its sibling. I propose a line beside it.

##### Small, older, and at shapes no first user writes
- N top-level bindings that are not constants: 1,000 in 1.7-2.6 s, 2,000 in 4.97, 5,000 in 48.0 s / 1,566 MB (O 59.1 s). The time is in the host's `beam_ssa_type`.
- N functions that each pass one wrong literal: 1,000 in 0.27 s, 5,000 in 1.41 (O 0.91), 20,000 in 15.3 (O 8.43). This release's literal trials add the difference.
- Known issue line 122 understates its form: a list of 1,000 `Test.Case`s with lambdas takes 9.4 s in both, and 3,000 passed 170 s.

##### Checked and sound
**Language and build**
- Strings with holes, ten a function: 10,000 in 2.58 s / 406 MB (O 2.57 / 428), 100,000 in 27.3 / 3,313 (O 27.5 / 3,462).
- Expression holes: 100,000 in 54.9 s, against 55.4 joined by hand with `<>`.
- Holes nested 10,000 deep in parentheses, blocks or calls: 0.33 s or less.
- An unclosed string or hole over 10 MB: 2.5-2.7 s (O 2.1-2.3).
- `ern format`: 100,000 expression holes in 3.25 s; 1,000 nested blocks with `let`s in 0.45 s / 174 MB (O 4.99 s / 11,335 MB).
- Checker: list rows that leave a type open, 10,000 in 0.99 s (O 9.05), 100,000 in 7.97 s. A definition of 3,000 lines takes 2.24 s (O 2.23). 100,000 rows with the last one wrong take 3.77 s (O 2.00), linear.
- Healthy trees, fresh / again / one module changed: 5,000 modules in 6.94 / 2.07 / 2.32 s (O 9.20 / 2.98 / 2.95).
- Trees refused for a missing library: 2,000 modules in 4.16 s (O 4.32).
- `ern doc src`: 2,000 modules in 2.25 s / 139 MB (O 2.60 / 135).
- `ern test`: 5,000 cases in 0.46 s (O 0.50); `--case` for one of 5,000 in 0.40 s.
- `Code.docBlocks` and `Code.hashes` over 5,000 functions: 101 and 177 ms, linear (O 87 and 126).

**Runtime**
- `Process.spawnOwned`: 10,000 in 67 ms (plain `spawn` 65). An owner of 100,000 ends in 260 ms. A chain of 100,000 owners ends in 1.1 s.
- `Os`: 1 GB streamed in 270 ms at 91 MB (O 265); 1,000 programs run in 570 ms (O 574-588). A program left running that writes on held neither the job's exit nor memory.
- `Fs.read`: 1 GB in 100 ms / 1,043 MB, and the same for a file that grows. 100 bytes take 19 µs (O 20).
- TLS: 1,000 connections at once in 0.59 s / 310 MB (O 0.60 / 279, host's own 0.63 / 272); 1,000 held at 149 MB (O 166); descriptors back to 18 after each round.
- TLS reads: 100 MB in 100-byte pieces takes 3,978 ms (O 4,577, host 5,901). In 1 MB pieces it takes 161 ms (O 168, host 74).
- TCP: 1 GB read in 518 ms (O 510).
- Two nodes: a reach of 1,000 functions crosses in 1,125 ms (O 1,123), of 3,000 in 2,660 ms / 575 MB (O 2,700 / 574). One function that calls 1,000 others crosses in 2,686 ms (O 2,979).
- Spawns whose reach holds 300 bindings: 1,000 in 83 ms (O 194-262).

**Libraries**
- `Json.parse`: 100 MB in 3.28 s / 4,653 MB, the same in O. Deep JSON of 8 MB in 841 ms / 1,267 MB (O 1,190 / 2,469). The worst shape held 170 bytes a byte, where its page allows about 190.
- `Markdown.located`: 100 MB in 19.8 s / 4,102 MB (O 20.4 / 4,104). Deep quotes and items cost more than in O (200-deep items at 4 MB: 710 MB against 119), and stay linear.
- `Float.toStringDecimals`: a million at 2 decimals in 639 ms, and 100,000 of the largest `Float` in 284 ms. The host's `float_to_binary` is faster (100 ms), but it rounds differently and refuses the largest `Float`.

**Shell**
- 100 `use`s taken in 8 ms. An input after them takes 8 ms at 300 modules in scope and 11 ms at 3,000.
- `:reload` of 1,000 unchanged modules in 81 ms (O 280), and in 121 ms where each has a `use`. `:load` of them in 2.51 s (O 3.17).
- An unknown name's help: `Nowhere.f(1)` over 3,000 modules in 421 ms (O 1,209). `List.typoo` now looks through the load path: 35, 139 and 445 ms at 300, 1,000 and 3,000 modules, linear (O 3-14 ms).
- A paste of 1,000 lines with expression holes: 192 ms to show, 1.34 s to run. With plain names it is level with O.
- 800 inputs in one session: 3.04 s (O 2.95). A history file of 100,000 lines: 149 MB (O 168), cut to 1,001 lines.
- A progress line that starts with `\r\e[K`, 1,600 prints: 72 ms (O 68).

##### Not read or not run
- The site builder's texts, rewritten with holes: outside `src`, and not run.
- The end of `ern_tcp.erl`'s diff (its reads and closer, from about line 1420), and `shell.ern`'s and `ern_rt.erl`'s in full: the jobs above cover them, not a reading.
- W2 and W3 through a load path or in a package: by reading they take the same functions.
- W1's prototype on a node: by reading an arrival takes the same function.
- The look-up after hundreds of reloads: the growth of a node with reloads is already a known issue.

Only my scratch directory, `P/scratch/W/`, was written and kept. It holds the generators, the logs and the two prototypes. `/tmp/ernest_w_100/` is removed, no process of mine is left, and the clone shows no change.
