# The findings of the release review before 0.17.0

Found on 2026-12-27 over commit `d44f8d42`, by the release review of [`reviews/release.md`](reviews/release.md), with item 384 inside it: K read the whole report cold and G its register. The lines sorted from the readers' lists come first, and the lists stand whole below, but for G's. A finding is named by its list's letter and its number, as its list writes it.

Six lines stood outside the repository until each fix was made, as [`reviews/full.md`](reviews/full.md)'s *The findings* says. They are E1 3, E2 1, C4-2, C4-3, C6-1 and W1.

The readers' briefs, their scratch directories and the checklist are kept outside the repository, in the session's probes directory, `release_0170/`. The lists of G1 to G3 stand there too, since they are item 384's working paper: 402 sentences of the report, each quoted beside its rewrite.

## The readers

Twenty-two readers, each an agent of its own with a brief of its letter. P, K, G, N, F and U ran on the stronger model, the others on the coding model at the stronger effort, and W ran alone after them. Each counted from its own last reading: P, N, F, U and `soundness.md`'s paragraphs from `4c0a1070`, W from `19118709`, C and E from `45f23c36`.

L and M did not run, on the user's word, and their next reading still counts from `4c0a1070`. S was stopped by a safety classifier before it read the changes, and handed in nothing. The user decided that the release needs no security reading.

| Reader | What it read | Its findings |
|---|---|---|
| P | the report's diff against §0's five principles, and the counts | 5 defects, 11 of clarity |
| K1 | `language.md` and `soundness.md`, whole and cold | 6 defects, 4 of clarity; no soundness hole |
| K2 | `toolchain.md` and `shell.md`, whole and cold | 8 defects, 14 of clarity |
| K3 | `library.md` and `runtime.md`, whole and cold | 8 defects, 9 of clarity |
| G1 to G3 | the register of the same three parts | 126, 113 and 163 marks |
| N | a newcomer: the README, the guide, *Why Ernest* and the FAQ, and a program, a single-track railway, 516 lines in five modules | 7 defects, 11 of clarity, 8 of the language |
| F | the first reader of each changed paragraph | 82 of clarity |
| U | the guides against the report and the code | 7 defects, 8 of clarity |
| KI | each of the 113 lines of `known_issues.md` against the code | 3 fixed, 2 changed, 108 hold; 12 findings |
| C1 | the lexer, the parser, the formatter, the Emacs mode, the emitter | 9 defects, 12 of clarity |
| C2 | the checker | 9 defects, 9 of clarity |
| C3 | the runtime and its helper | 11 defects, 10 of clarity |
| C4 | the shell's Erlang and the installation's | 5 defects, 8 of clarity |
| C5 | the command line, the builder and the shared code | 10 defects, 13 of clarity |
| C6 | the nodes | 8 defects, 11 of clarity |
| C7 | the tests, the tools, the site, the Makefiles | 9 defects, 6 of clarity |
| E1 | the libraries | 9 defects, 12 of clarity, 8 of the language |
| E2 | the standard library, the examples, the tour | 9 defects, 11 of clarity, 4 of the language |
| E3 | the shell's and the tools' Ernest | 6 defects, 14 of clarity, 8 of the language |
| W | the peak and the time against the input, 0.16.1 beside it | 5 costs, two of them made by 0.17.0 |

## The checks

On nike, OTP 29.1.3, in a fresh clone at `d44f8d42`. `make` passed, and `make test-full` passed in 507 seconds with no test run again. The listings were made there and handed to the readers.

Step 6: no OTP release came after 29.2.1, which 0.16.0's review read, and no followed issue changed since 0.16.1's.

Step 2 ran in the clone after W, one check after another. `make sanitize` passed in 417 seconds and `make load` in 61. `make service` and `make test-browser` passed, and `make sections` named no section without a test.

`make bench` ran three times, about 500 seconds each. Of 279 rows, 26 medians stand more than a fifth above 0.16.0's release run. None is slower:

- **`<>` with `String.size`, and `compare` at `String`.** The bench now makes the two texts as it runs, since the host's compiler folded them before (`c58336d4`). One fixture run on 0.16.1's code and on this commit, alternated, gave 1,039 and 1,057 ms against 962 and 1,061 for the first, and 104 ms each time for the second.
- **A computed `let`'s read.** Alternated three times, 1,747 to 1,968 ms on 0.16.1's code and 1,744 to 1,977 on this.
- **A spawn through the reaper, and bursts of processes.** W measured 100,000 processes spawned and ended at 337 to 358 ms, against 339 to 341 on 0.16.1.
- **The rest are times and no ratios.** The host's own call took 10.5 ns in two runs and 6.4 in the third, against 6.7 in the release run, and the other rows moved with it.

`Path.extension`, `String.lines` and `String.stripPrefix` stand past the library's line, as item 383 left them. They are read and left. `extension` is slow on a name longer than a file's may be, `lines` takes about 1 ns a byte, and `stripPrefix` takes 0.7 µs at any length.

The projects' tests, over the same commit: ernest-template, ernest-http, ernest-epx, ernest-matrix and ernest-libsodium pass. ernest-httpd fails one case of 219, *answers a path that leads nowhere*. It matches `Left(Io.Other("file name too long"))` at two places of `static.ern`, and a name too long now answers `Left(NameTooLong)`. That break was decided on 2026-12-25 (*A Name Too Long Matched by Its Type*) and `CHANGES.md` names it, so the release stands and httpd takes the constructor with it. Until then its server on 0.17.0 answers such a path with 500 where it answered 404.

The panel ran against a real shell on 2026-12-27, once the site's lines below were fixed, on ernest-httpd 0.7.0 and this checkout's `ern`. Every step passed, and three were new: the page's top, a Stop after a Restart, and a Paste while a session stops.

## The lines

A line to fix is made at once: a sentence or prose by the session, code and tests by agents, one build at a time. A line marked *new* is a regression or a hole that 0.17.0 itself made, and is fixed before the tag whatever else waits.

### Decided with the user, 2026-12-27

- **D1. A directory above packages** (C5-5 b). Decided 2026-12-27: `ern build`, `ern doc` and `ern test` refuse it (the log's *A Directory That Holds a Package the Job Did Not Read, Decided*), and the report says so. The command line's build makes it. In a directory that holds packages and is none itself, `ern build .` compiles `chart/src/chart.ern` as `Chart.Src.Chart` into `chart/src/`, status 0, and `ern doc .` writes its pages there. *A Path in a Package the Job Did Not Read* refused the same slip where the command line names the path, and says nothing of a package found below it.
- **D2. Language feedback 382 to 385** (E1 23, E1 24 with E1 25, E2 24, E3's fifth). Each is dropped (the log's *Entries of the Language Feedback from the Review*). The guide shows a constructor's own record for 382, and `Markdown`'s `allBytes` goes for 383.

### Settled by the log, the code or a run, and to fix

These were questions until they were read against what stands. Each is reported to the user.

- **K2-1**: a setext heading is a heading (§2.2, CommonMark), and §11.4 refuses one shallower than its level allows. The check read `#` alone and is mended, and §11.4 now says which lines it reads.
- **E2 3, K3-4**: `Fs.rename` of a directory onto one that holds an entry answers `Left(NotEmpty)`, by *`Io.Error` Gains `NotEmpty`*, which took `Exists` from `Fs.remove` for the same cause. E.17 and the page say so.
- **C3.5**: `Os.start` at the host's limit of processes answers `Left(AtLimit(text))`, by *A Host's Limit Is `AtLimit`*.
- **C6-6**: a dialing node's refusal of the node that answered is said once for a reason until the peer has connected, by *Why a Dial Failed*: a line for each dial floods. §12.5, the design note and the deployment guide say so.
- **C5-5 a**: §11.9 refuses a path that stands in a package the job did not read. §11.1 and §11.2 follow it: the nearest package above the path is the root package, stands under its `lib`, or the path is refused.
- **C2 4**: §6.2 says that definitions that name one another end together (§3.9). The code follows it: each step of the inference's end runs over all members before the next step. That mends the finding's second pair. The first and the third hold no spawn, go by the order still, and are a line of [`known_issues.md`](known_issues.md).
- **C1-2**: a block comment that shares its line with what follows stays beside it (§11.6), after a comma, a brace or `then` alike. `CHANGES.md`'s line and `comment_after_brace_test` follow the report.
- **K1-7**: a spawn through a helper, `start(fn() = receive { _ -> … })` with `fn start(f) = spawn(f)` and the address unused, stays accepted, and the process waits for ever. Decided with the user 2026-12-27 (the log's *A Spawned Function's Mailbox a Helper Leaves Open, Decided*). §6.2 gains a sentence: a variable that a call instantiates and nothing in the calling definition fixes stays open.
- **C5-1, P1** (*new*): a build of one file removes each stale `.erc` it passed over for a later root's module, and says `removed`, as a directory's build does and as §11.9 has it at a named package's namespace.
- **K2-2**: in line mode the interrupt ends the shell, as §11.8 has the host's interrupt end a job, and §11.2.1 says so.

### To fix in the report

Each with the sentence its list gives, and with item 384's marks of the same file, in one edit of the file.

- **`language.md`**: K1-1 and K1-7 with `soundness.md`'s paragraph; K1-3; K1-5, K2-22, K3-2; K1-6; K1-8; K1-9, P11, U14; E1 9; K3-12. Done 2026-12-27.
- **`soundness.md`**: K1-1, K1-5, K1-10. Done 2026-12-27.
- **`toolchain.md`**: K2-3; K2-4, U1; K2-5; K2-6; K2-9 to K2-22; C7-10; C7-2 with its code; C4-4 with its code. Done 2026-12-27.
- **`shell.md`**: K2-2, K2-11, K2-20; E3 4, the sentence narrowed to what `:output` writes. Done 2026-12-27.
- **`library.md`**: K3-1; K3-3, E2 5, C3.9; K3-5; K3-7; K3-8, E2 12; K3-9; K3-14; K3-15; E2 4; E2 7; C3.4; P10 with E2 11; P12; K3-16, a clause in E.0 that points at E.21; E1 4, G.2's delimiter row; E1 2's sentence with its code. Done 2026-12-27.
- **`runtime.md`**: P5, C3.3; K3-6; K3-10; K3-11; K3-13; K3-15. Done 2026-12-27.
- **Known issues that want a sentence** (KI 7): lines 31, 54, 80, 91, 100, 105, 106 and 116 of `known_issues.md` as it stood at `d44f8d42`, each then deleted. Line 18 stays: the sentence was weighed and left on 2026-12-27. Done 2026-12-27.
- **Item 384's marks** (G1 to G3): sorted a file at a time, each rewrite read against its sentence before it goes in. Seventeen have no rewrite, and the code or the log settles each. Done 2026-12-27.

### To fix in the guides, the tour and the pages

- **The guide**: N1, U8, F14 to F16, one paragraph; N2; N7; N10 to N13; N18; U3; U5; U7; U10 to U12; F's marks. Done 2026-12-27.
- **The deployment guide**: U9; F51 to F59. Done 2026-12-27.
- **The tour**: U2; F72 to F75. Done 2026-12-27.
- **The questions and *Why Ernest***: U4; N14, N15; F62 to F71. Done 2026-12-27.
- **The README**: N8's two bullets opened on what Ernest does; N9, a clause that says how a reader makes sure; F60, F61. Done 2026-12-27.
- **`CHANGES.md`**: C3.10, U6; U13. Done 2026-12-27. The lines of C1-2 and C2 4 go with the builds that move them.
- **The examples**: E2 19; F5, F76 to F82. Done 2026-12-27.
- **The pages of the library**: E2 4, E2 6 to E2 8, E2 10 to E2 15, E2 17; E1 7, E1 19 to E1 21; K3-1, K3-7 to K3-9. Done 2026-12-27.
- **F's guesses**, F1 to F6 and parts of F21, F22, F39 and F51, are checked against the fact first. Done 2026-12-27.

### To fix in the code

Each build is one agent's, from a brief that names its lines and what is decided.

- **The libraries**: E1 1 and E1 2 (*new*); E1 5; E1 6, CommonMark keeps the spaces; E1 10 to E1 18; E1 4's test. `allBytes` and `allFrom` of `markdown.ern` become `List.all(Bytes.toList(bytes), test)` at their three sites. E1 3 and W1 go with it. Done 2026-12-27.
- **The front end, the formatter, the emitter and the Emacs mode**: C1-1; C1-2; W2 (*new*); C1-3; C1-4; C1-5; C1-7 to C1-9; K2-1. N6, `the name Io cannot follow an expression`; KI 12, one help for a type alias written wrongly; the help for `\(n)`; C1-10 to C1-21. Done 2026-12-27.
- **The checker**: C2 1 to C2 3 (*new*); C2 4; C2 5; C2 6; C2 7; C2 8; C2 9; K1-2 (*new*); K1-3; K3-17. N4, a help for a type that a named module exports; N17, a help that names `Int.toFloat`; KI 8's helps of lines 15, 19, 20, 21, 87 and 92. P4; C2 10 to C2 18. Done 2026-12-27.
- **The command line, the builder and the launcher**: C5-1 (*new*); C5-2 and C5-3 (*new*); C5-4; C5-5 a; C5-6 to C5-9; W3 (*new*); C7-2; K2-8. N16, the cycle's line with a place for each module; P13, the command that compiles the module; KI 8's help of line 107; C5-11 to C5-23. Done 2026-12-27.
- **The runtime**: C3.1 (*new*); C3.2; C3.5; E2 3; C3.7; C3.8; E2 9; E2 16; E2 20; C3.12 to C3.21. E2 1 goes with it. Done 2026-12-27.
- **The nodes**: C6-1 to C6-19. Done 2026-12-27.
- **The shell and the installation**: C4-1; C4-4; E3 1 to E3 3; KI 2 where E3 1's mend reaches it; C4-6 to C4-13; E3 7 to E3 20. C4-2 and C4-3 go with it. Done 2026-12-27.
- **The site, the tests and the tools**: C7-1 (*new*); C7-3 to C7-9; C7-11 to C7-15; E3 6. Done 2026-12-27.
- **The known issues' file**: KI 3's head, KI 4 to KI 6, KI 9 to KI 11, E1 8. Done 2026-12-27.

### Known

Each has its line in [`known_issues.md`](known_issues.md), done 2026-12-27.

- **P2**: line 18.
- **P3**: a `package.conf` of another tool above a `.erc` stops `ern run`, `ern test` and `ern shell`, and the option the refusal names then fails on the file. The job reads nothing there by decision (*A Path in a Package the Job Did Not Read*).
- **C1-6, W's last**: a function that needs more than 255 parameters ends the build in an internal error.
- **C3.6**: `Fs.copy` of a private file within 22 bytes of the host's longest path.
- **C4-5**: a pax sparse file refused by a name its packer does not have.
- **C5-10**: a build whose `--load-path` lies under the source root removes a `.erc` there whose source is gone, as §11.1 says.
- **C6-8**: a peer's key written by hand in another DER than a node writes.
- **E3 5**: the site's check of links reads one form of an attribute, and refuses a sound value that holds ` n = 1`.
- **W4, E2 18**: `String.lastIndexOf` of a long part that overlaps itself.
- **W5**: the shell holds about 500 times a long line that a program prints.

### Felt

Entries 382 to 385 of [`language_feedback.md`](language_feedback.md), each dropped 2026-12-27.

- **E1 23**: `..` is refused on a value whose constructor was just matched, so an arm writes every field again.
- **E1 24, E1 25**: `Bytes` has no function that takes a test of a byte, and the ASCII tests take a `Char`.
- **E2 24**: styled text is measured in columns and cannot be cut to a number of them.
- **E3's fifth**: an `Io.Error` does not name its path, which 40 sites add.

### Dropped

- **KI 1**: decided twice, *The Field Taken Out* of 2026-12-02 and its line kept on 2026-12-09.
- **K1-4**: §0 names no exception, and a rule holds as its section states it (*§0 Cut to Its Measure*, 2026-12-09). §4.5 and §3.11 name the functions that are no values.
- **N3**: §11.5 reads a recursive group as one definition, which has one error. A second member's error may follow from the first's.
- **N5**: L14 of 0.16.0's review, *`faulted, restarted`* is true as E.22 reads it.
- **P6, P7, P8**: weighed with item 363, *The `use`'s Sentences Read Against the Principles* and *How Far a Whole Name Is Accepted*.
- **P9**: E.5 states each case, as *A Line Feed Is Found After a Carriage Return* decided it.
- **P14**: *A Manifest Earlier Than a Package It Names, Decided*.
- **P15**: the line names the module and the file it now comes from, and `no source has changed` is true where no form has either.
- **P16**: a package's example stands under its namespace.
- **K2-7**: §11 promises `ern --help` and `ern --version` there, and no job's help. The `sh:` line is the host shell's, written before the launcher's first.
- **C3.11**: a runtime process ended by foreign code, and a window of microseconds.
- **N19**: *A `Down` Keeps No Order with the Dead Process's Messages*.
- **N20, N21, E2 21, E3's second**: feedback 376 and 377, dropped on 2026-12-27.
- **N22, E3's first**: an `Either` guard, dropped on 2026-12-05 (*The Review's Filed Lines*).
- **N23**: feedback 212.
- **N24**: item 363's rule, and a type qualified by its module.
- **N25**: feedback 375.
- **N26, E1 27**: a `match` says each, and a second spelling that only shortens stays out (principle 2, E.0 rule 4).
- **E1 22**: feedback 372, and *Constant Patterns Stay Out*.
- **E1 26**: feedback 241 and 368.
- **E1 28, E1 29, E2 22, E3's seventh**: counts, which are no reason for a rule (principle 5).
- **E2 23**: feedback 373.
- **E3's third**: *A Regex Literal Weighed* and *`Option.expect` Stays Out*.
- **E3's fourth**: feedback 379. **E3's sixth**: feedback 381. **E3's eighth**: a rule of the toolchain's own shell, which no user's module meets.
- **C1-22**: a `receive` guard takes no arithmetic. §6.3 gives its operands, and *Receive Guards Are Guard Expressions* (2026-09-19) and the principles' reading of 2026-10-01 kept them.
- **C5-24**, `Map.insert`: names guessed, which `:browse` lists.
- **N's table of names**: names decided in their items, none of which means two things.

## The lists

### P: the principles

#### Reader P, the principles: report on 0.17.0 at `d44f8d42`

`CLONE` is `clone`. My programs stand under `release_0170/scratch/P`, one directory per finding (`t1` to `t16`). Every program below was built and run by me with `CLONE/bin/ern` (`ern 0.17.0-dev`), `HOME` under the scratch directory. Nothing of mine still runs.

The verdict in short: the report's changed rules hold up against the five principles, with five defects, none a first user meets on the first day. The most serious is in the toolchain: after a source is removed, a one-file build and the run that follows disagree on which module a name means.

##### Defects

**P1. A one-file build passes over a stale `.erc`, and `ern run` then loads it.**

1. Place: `report/toolchain.md:122` (§11.1), against `toolchain.md:172` (§11.2) and §11.1's **Cleanup** (`:164`).
2. Quote: "A stale `.erc` is not read, and is no module where a name is looked up (§4.2): the roots after it are looked in." Against: "`ern run` runs a compiled form as it stands and reads no source", and "Single-file mode does not sweep."
3. Wrong: the build takes the name from a later root, and the run takes it from the stale file. The program that runs is not the one the build resolved. Before this release the build refused here. A reader predicts that what was built is what runs (principle 1), and the build says nothing without `--verbose` (principle 3). Who meets it: one who removes a source that hid another root's module (their own `json.ern` over the library's, say) and builds one file.
4. Shown in `t11`. `src/util.ern` answers 1, `lp/util.erc` answers 2, `src/main.ern` prints `Util.x()`. After `rm src/util.ern`:
   ```
   $ ern build --source-root src --build-root build --load-path lp --verbose src/main.ern
   read Util from lp/util.erc
   compiled Main from src/main.ern to build/main.erc
   $ ern run --load-path lp --verbose build/main.erc
   read Main from build/main.erc
   read Util from build/util.erc
   1
   ```
   A directory build then says `removed build/util.erc`, and the run prints `2`.
   In `t12` the load path's `Util` has another interface. The advice then loops: `ern run: Main was compiled against another Util; ern build compiles Main again`, the one-file build passes with status 0 and changes nothing, and the run refuses again, round after round.
5. Fix: a one-file build removes (and says) a stale `.erc` of its build root that it passed over for a later root's module, or refuses it by name. It changes what a user sees: one `removed` line or one refusal.

**P2. An incremental build keeps a module that a clean build refuses, after the reach's prelude rule starts or stops applying.**

1. Place: `toolchain.md:101-110` (§11.1's list of when a module is recompiled) and `:81` (what a module depends on), against `language.md:530` (§4.2).
2. Quote: "A module is recompiled in these cases, and otherwise found current". No case names a `use`'s last segment in a type.
3. Wrong: where the parent module gains or loses a type named as a prelude type, a dependent that wrote `Unit` or `Prelude.Unit` is found current, though compiled fresh it is refused. Who meets it: one who builds the case on purpose. Only seven prelude names can meet it (`Unit`, `Never`, `Ordering`, `Down`, `Reason`, `RestartLimit`, `Reply`), since the others are taken namespaces.
4. Shown in `t4`. `m.ern` holds `use Game.Unit` and `export fn main() : Unit`; `game/unit.ern` exists. Then `game.ern` gains `export type Unit = Unit(hp : Int)`:
   ```
   incremental:  compiled Game from src/game.ern to build/game.erc     (status 0, M runs)
   clean:        src/m.ern:3:20: [ambiguous-type] Unit is the prelude's type and Game.Unit, which this module's `use` reaches
   ```
   `t5` shows the other direction: `game.ern` loses the type, the incremental build passes, and the clean one says `[overqualified-name] Prelude.Unit is written only where the module hides the prelude's Unit`.
5. Fix: one more case in §11.1's list (a `use`'s last segment written in a type, or `Prelude.` before one, would now be refused), or a dependency on the module that would export a type of the target's name. A user sees only that the stale module is recompiled and refused.

**P3. Any file named `package.conf` above a `.erc` stops `ern run`, `ern test` and `ern shell`, and the advice leads nowhere.**

1. Place: `toolchain.md:200` (§11.2), `:138` (§11.1), `:743` (§11.9).
2. Quote: "The package is the nearest directory above the path ... that holds `package.conf`. ... The job reads nothing there, and the refusal comes before those of the file."
3. Wrong: the test goes by the name alone. Beneath another tool's `package.conf` every `.erc` is refused, and `--package-dir`, which the refusal names, then fails on the file. `ern build` has `--source-root` as a way out; the three runners have none. The toolchain's own rule is that a refusal names what to write. Who meets it: one who works beneath such a file. Rare, and then stuck.
4. Shown in `t9` (`tree/package.conf` holds `name = other-tool`, the program is in `tree/work`):
   ```
   $ ern run main.erc
   ern run: main.erc stands in the package S/t9/tree, which ern run did not read; --package-dir S/t9/tree reads it
   $ ern run --package-dir .. main.erc
   ern run: S/t9/tree/package.conf:1:2: is not JSON
   ```
   `ern test .` and `ern shell main.erc` refuse the same way. `ern build --source-root . main.ern` builds.
5. Fix: pass over a `package.conf` that is not JSON, as the sticky directory is passed over; or state the limit in §11.2. The first changes what a user sees there.

**P4. At the prompt, `use` of a namespace whose type is loaded and whose module is not gets a help that says no `use` is needed.**

1. Place: `shell.md:156` (§11.2.8) and `toolchain.md:433` (§11.5).
2. Quote: "A qualified name an input writes that names nothing in scope, a `use`'s target among them, ... is answered with the `:load` that would put it in scope".
3. Wrong: the target names a type in scope, so the `:load` answer is not given, and the help says the opposite of what to write. This is the idiom the new reach serves: a type in the parent beside a module of its name. Loading the parent never loads that module, since the module depends on the parent. Who meets it: a shell user of such a package who loads the parent first.
4. Shown in `t2` (`game.ern` exports `type Board`, `game/board.ern` exports `size`):
   ```
   > :load Game
   Game, from game.erc
   > use Game.Board
   input 2:1:5: [use-of-declaration] Game.Board is a type, which no `use` names
     | = help: `Game.Board` names it without a `use`
   > Game.Board.size(Game.Board(2))
     | = help: :load Game.Board puts it in scope
   ```
   In a fresh session the same `use` is answered rightly: `no module Game.Board is in scope`, `help: :load Game.Board puts it in scope`.
5. Fix: at the prompt, where a `use`'s target names a type and a module the session has not loaded stands at that namespace, answer the `:load`. It changes the help line.

**P5. §12.1 now says a terminal whose mode cannot be set answers `AtLimit`.** Not shown: I could not make a terminal refuse its mode.
1. Place: `runtime.md:91`.
2. Quote: "A subscription the table of ports or of processes leaves no room to serve answers `Left(AtLimit(text))` as any request does (§12.5), and so does one whose mode the terminal cannot be put in, `text` the reason."
3. Wrong: E.1 defines `AtLimit` as "a request that one of the host's limits leaves no room for, and that may succeed once something is given back". A mode the terminal refuses is no limit. The sentence read `Other(text)` before, and the second clause was carried along when the first changed. Either the report misstates the runtime or the runtime misnames the error. Who meets it: one whose terminal refuses raw mode.
5. Fix: "and one whose mode the terminal cannot be put in answers `Left(Other(text))`", if that is what the runtime does. A change of the report alone in that case.

##### Matters of clarity

**P6. Under a `use`, a type and its constructor of one whole name take different spellings, and one spelling is an error for the one and required for the other.**

1. Place: `language.md:526-528` (§4.2).
2. Quote: "the type is written `Order` or whole, `Foo.Shop.Order`, and `Shop.Order` is an error. Outside a type the segment written alone names nothing through the `use`".
3. A reader who knows `type Order = Order(total : Int)` and writes `use Shop.Order` predicts one spelling for both. The report states the departure, so this is a cost to weigh and no defect. It also means that adding a `use` to a module breaks the type annotations already there. Who meets it: anyone who adds a `use` in a module below the root.
4. Shown in `t3`. `app/before.ern` compiles with `fn total(order : Shop.Order)`. `app/after.ern` is the same with `use Shop.Order` added:
   ```
   app/after.ern:3:18: [overqualified-name] Shop.Order is written longer than its shortest resolving form
     | = help: write `Order`
   ```
   Line 7 of the same file, `Shop.Order(total = 2)`, is right as it stands, and `Order(total = 2)` there is `unknown constructor` (`t2/b.ern`: `help: write Game.Board`). A reached sum type's constructors are `Shop.Red`, and `Color.Red` gets `unknown constructor Shop.Color.Red` with no help (`t14/b.ern`).
5. Fix: none needed in the rule. A help for `Color.Red` would name `Shop.Red`. It changes one help line.

**P7. A `use`'s target is the one qualified name that may not be written whole.**

1. Place: `language.md:518`.
2. Quote: "It is written in its shortest resolving form alone, and a longer form of it is an error, the namespace's every segment from the root among them."
3. Every other qualified name is now "shortest or whole". A reader predicts the same of a target. The rule reads as kept from the release in which every longer form was an error. I see nothing it buys a program. Who meets it: one who copies a whole name into a `use` in a nested module.
4. Shown in `t3/app/usewhole.ern`: line 1 `use App.Shop.Order` is refused (`App.Shop.Order is written longer than its shortest resolving form`, `help: write Shop.Order`), while line 4 `App.Shop.Order.double(...)` in the same file is accepted.
5. Fix: let a target be written whole, or say why not. The first changes what compiles.

**P8. The refusal of a prelude type's name costs a module that never uses the reach.**

1. Place: `language.md:530`, `toolchain.md:427`, Appendix I's new `ambiguous-type`.
2. Quote: "Where the prelude declares a type named as the segment, the `use` reaches a type or an alias, and the module declares neither by that name, the segment unqualified in a type is an error."
3. §0, principle 5: "A feature costs a program that does not use it nothing: no argument, no word, and no name of it is written there." A module that writes `use Game.Unit` only to call `Unit.heal` must now write `Prelude.Unit` for every `Unit`. The rule exists only for the reach, for seven names. It brings an error code, a clause in `Prelude.`'s rule, a paragraph of §11.5, a printing exception, and P2's hole. It buys that no reader's `Unit` silently means the other one, which is principle 1's ground. Who meets it: one whose package has a module named `unit`, `reason`, `ordering`, `down`, `reply`, `never` or `restart_limit` beside a type of that name.
4. Shown in `t2/c.ern`: `use Game.Unit` and `export fn main() : Unit` give `[ambiguous-type] Unit is the prelude's type and Game.Unit, which this module's use reaches`, `help: write Prelude.Unit or Game.Unit`. `d.ern`, with `: Prelude.Unit` and the value `Unit` unchanged, runs.
5. Fix: none proposed. The narrower promise (the prelude's type stays the one named, as the paragraph before already says the segment names no reach there) would drop the code, the clause and one direction of P2, at the price of principle 1's doubt. The user's to weigh.

**P9. E.5's new exception makes `indexOf` and `splitOnce` disagree.**

1. Place: `library.md:416`.
2. Quote: "The line feed of a carriage return and line feed, which are one grapheme, is the exception: a match may begin at it, as the host's may, and the search answers the grapheme's index."
3. A reader who knows that indexes count graphemes predicts that the text before `indexOf`'s index is `splitOnce`'s first part. Here it is not. The line feed is found in the pair and the carriage return is not. The report states each case, and it is the host's rule taken and stated. Who meets it: one who reads CR LF text with `split` or `replace` and not `lines`.
4. Shown in `t16`, on `"a\r\nb"`:
   ```
   indexOf \n   Some(1)          slice(text, 0, 1)   "a"
   splitOnce \n Some(#("a\r", "b"))
   contains \n  true             contains \r         false
   replace \r   "a\r\nb"         replace \n          "a\r|b"
   ```
5. Fix: a sentence in E.5 that `splitOnce`'s parts and `indexOf`'s index differ there. No change of behavior.

**P10. `Code.DocBlock`'s `name` cannot say what a block documents.**

1. Place: `library.md:1322`.
2. Quote: "The name is the module's namespace for its `//!` lines, the qualified name of a declaration or a constructor, `Leaf.one`, and for a named field its constructor's name and its own, `Leaf.Circle.radius`."
3. A type and its constructor have one name, and a field's name is also a function's in another module. A program must go by order. Who meets it: one who writes a tool over `docBlocks`.
4. Shown in `t6`:
   ```
   Code.DocBlock(name = "Leaf.Circle", lines = [#(1, "The type.")])
   Code.DocBlock(name = "Leaf.Circle", lines = [#(3, "The constructor.")])
   Code.DocBlock(name = "Leaf.Circle.radius", lines = [#(5, "The field.")])      (a field, from leaf.erc)
   Code.DocBlock(name = "Leaf.Circle.radius", lines = [#(1, "A function.")])     (a function, from leaf/circle.erc)
   ```
5. Fix: say in E.28 that a type's block comes before its constructors' and that a name alone does not tell the kind; or give `DocBlock` the kind. The second changes the type.

**P11. The glossary did not follow the diff.**

1. Place: `language.md`, Appendix F; `:1800`, `:1802`.
2. Quote: "Every technical term this report introduces"; and "**qualified name** — ... and written in its shortest resolving form."
3. The diff introduces six terms in italics and adds no entry: *format character* (§2.1), *whole name*, *shortest resolving form*, a `use` that *reaches* (§4.2), *alternatives* (§5.9), *waiting frame* (E.21). The count stays 207. The gloss of *qualified name* still says shortest alone, where §4.2 now says shortest or whole. *reach* is glossed for §8.7 only and now has a second meaning in §4.2; *target* gained its second in its gloss. Who meets it: a reader of the report.
5. Fix: six entries and one gloss. No change for a user.

**P12. Three sentences of E.1 stand in the wrong place.**

1. Place: `library.md:247`, `:254`, `:267`.
2. Quotes: "`text` names the peer as this node's configuration does, a compute's by `Peer.computeAnywhere` too: `Code.load` answers `NotLoaded(text)` too, for a module that depends on one whose bindings are being evaluated"; and, in `AtLimit`'s paragraph, "On a peer, `Other(text)` says how a compute's process ended".
3. The colon joins two unrelated sentences, and the list after it is the peer's alone. E.28 says `NotLoaded` also for the module whose bindings are being evaluated, which E.1 leaves out. `:247` still calls `NotLoaded` "a find's, a spawn's, a compute's and a utilization's on a peer". The `Other` sentence belongs to `Other`'s paragraph. Who meets it: a reader.
5. Fix: move the two sentences and add the case. No change for a user.

**P13. "compile Util first" names no command, where its neighbors now do.**

1. Place: `toolchain.md:118`.
2. Quote: "`no module Util, which Main names: build/util.erc: no such file or directory; compile Util first`".
3. The diff changed the sibling refusals to `; ern build compiles Util again` and left this one. It is the first refusal a two-file program meets when one file is built. Who meets it: a first user.
4. Shown in `t2`: `ern build a.ern` beside `game.ern` says `ern build: no module Game, which A names: game.erc: no such file or directory; compile Game first`.
5. Fix: end it with the command, `; ern build game.ern compiles it`. It changes the line.

**P14. The new rule on the root package's `ernest` refuses a build that would pass, for the sake of the field.**

1. Place: `toolchain.md:803`.
2. Quote: "The root package's `ernest` names the latest release that a named package's `ernest` names, or a later one."
3. Each named package's own floor is already tested against the running `ern`. The rule adds no safety; it keeps the manifest truthful. It names what to write, so it meets principle 3. Who meets it: anyone who takes a newer release of a named package.
4. Shown in `t13`, on `ern 0.17.0-dev`: root `"ernest": "0.16.0"`, `lib/leaf` `"0.17.0"`: `ern build: package.conf: written for ern from 0.16.0, and leaf 0.3.0 from 0.17.0; write "ernest": "0.17.0"`, status 1.
5. Fix: none proposed. I report it as a rule whose answer is little.

**P15. `:reload`'s lines for a compiled form do not say a reload.**

1. Place: `shell.md:170-172`.
2. Quote: "says so in `:load`'s words, `Leaf, from lib/leaf/build/leaf.erc`"; and "in place of `no source has changed`".
3. A new version of a compiled form prints the line a first load prints, where a source prints `compiled again`. With nothing to bring in, the answer is `no source has changed`, though forms are looked at too. Who meets it: a shell user over a package.
4. Shown in `t10`: `:load Leaf` and, after the file is written over, `:reload` both answer `Leaf, from .../lp/leaf.erc`; `Leaf.one()` goes from 1 to 2; a second `:reload` says `no source has changed`.
5. Fix: `Leaf, loaded again from ...` and `nothing has changed`. It changes two lines.

**P16. From a directory inside a package, the refusal's command builds another namespace than the one asked for.**

1. Place: `toolchain.md:138`.
2. Quote: "start it in chart: `ern build src`".
3. In `chart/examples/demo`, `ern build hello.ern` asks for `Hello`. The advice, followed, compiles `Examples.Demo.Hello`. `--source-root .` builds `Hello` and is not named. Who meets it: one who keeps examples in a package.
4. Shown in `t8`: the refusal ends `start it in .../chart: ern build examples/demo/hello.ern`; followed, `--verbose` says `compiled Examples.Demo.Hello from examples/demo/hello.ern to examples/demo/hello.erc`.
5. Fix: none needed if a package's examples are meant to stand under its namespace; else name `--source-root`. Low.

##### Where the language made the work harder

- A hole takes a name and no call. Every probe line became `Io.println(Int.toString(f(x)))` or a `let` first. §2.5 states it; I met it at every print.
- A one-file build does not build the module beside it, and its refusal names no command (P13). I moved to directory builds.
- Nothing else. The probes were small.

##### Principle 4, the grammar

No production changed: 56 before and after. Appendix A gained three bullets (`export`, `abstract`, `foreign`) and one sentence ("A `Use` of one `typename` parses, and §4.2 refuses it"). The bullets close a gap in the list and add no lookahead. The reach is a matter of lookup and not of parsing. At the prompt `use` the name and `use` the word are told apart by the next token, and §11.2.2 names that. I found no backtracking and no unnamed or unbounded lookahead in what the diff changed.

##### The counts

Method: scripts over `git -C CLONE show <commit>:report/...`, checked on `4c0a1070`, where they give every figure the brief states.

| Count | `4c0a1070` | `d44f8d42` | Moved by |
|---|---|---|---|
| Reserved words, and read by position | 17 + 5 = 22 | 17 + 5 = 22 | nothing |
| Names with a meaning at a place; bitstring specifiers | 4; 11 | 4; 11 | nothing |
| Productions of Appendix A | 56 | 56 | nothing |
| Glossary terms | 207 | 207 | nothing, though six terms were introduced (P11); seven glosses changed |
| Lexical rules of §2 | 24 | 24 | nothing |
| Prelude functions; members | 16; 23 | 16; 23 | §9 is byte for byte the same |
| Prelude types | 9 in §9.1, 3 in §9.2, 9 declared | the same | nothing. The brief's "9 built-in" is §9.1's; `List`, `Map` and `Set` of §9.2 stand beside them |
| Taken top-level namespaces | 27 + 3 = 30 | 30 | nothing |
| Standard library declarations | 390 | 393 | +3: `Char.isFormat`, `Test.faultsWith`, `Code.docBlocks` |
| Standard library types | 31 | 32 | +1: `Code.DocBlock` |
| `Io.Error`'s constructors (not in the brief's list) | 16 | 20 | +4: `NotEmpty`, `NameTooLong`, `BadFile`, `AtLimit` |
| Declarations of the libraries (G) | 57 | 57 | nothing; `Json.Error`'s field `character` became `char` |
| Jobs; options; shell commands; frames | 12; 17; 14; 17 | 12; 17; 14; 17 | nothing. The setting `:set rows` went: three settings, from four |
| The form's version | 5 | 6 | Appendix H's text is otherwise unchanged, so the checker or the elaboration moved it. The report does not say which rule; §5.9's guard is the likely one. It is part of the floor, so a 0.16 node and a 0.17 node do not connect |
| Error codes | 159 | 160 | +1: `ambiguous-type` (§4.2) |

The language's own count did not move. The library grew by three functions, one type and four constructors, and the toolchain by one error code.

##### The rules weighed

The rules the brief names:

- **A `use` reaches the type of its target's name (§4.2).** Buys: the type is written as its functions' namespace is, `Window` beside `Window.open`. A reader who knows that a type and a module of one name share a namespace predicts it, so it enters by principle 2's second case. Without it: `Epx.Window` in each signature, and nothing else. Costs: a step in a type's lookup, a dependency on the parent module, P4, P6, P8 and P2. Fair, not little.
- **A prelude type's name then refused.** Exists only for the reach. Little (P8).
- **Shortest or whole, none between.** The whole form buys something real: what `Io.show` writes and what a trace prints is code, in the declaration's own module too (I ran `App.Shop.Order.double(...)` inside `app/shop/order.ern`). "None between" buys a program nothing; it exists for principle 2 alone, and costs a rewrite when a `use` or a nearer module comes (P6). Its leftover is P7.
- **A false guard tries the next alternative (§5.9).** Buys the or-pattern's own job, one body where the guard reads a variable. Without it `A or B when g` skips `B` once `A` matched. It departs from OCaml, and the report states the rule with an example. The guard may run once for each alternative: `t1/guard.ern` prints `guard asked with 1`, `guard asked with 5`, then `5`. `Some(x) or Some(x) when g` compiles and asks twice; the report's redundancy rule says so. A clause of this shape changes meaning silently from 0.16. Good rule.
- **`Io.Error`'s constructors (E.1).** `AtLimit` buys a retry without reading text. `NotEmpty` buys a true word where `Exists` stood. `BadFile` tells a server's own bad file from a far end's failed handshake on a read; its text holds what `Fs` answered, which a program cannot match. `NameTooLong` buys the right words and little else. All four ran as stated (`t15`).
- **`Test.faultsWith` (E.24).** Promises what `Process.run` cannot: no fault line and the trace under the case (`t7`: the hand-written form passes and writes `the process <process.178> of F.e:13 faulted`). `faults` is now `faultsWith` at one argument, which E.0 admits.
- **`Code.docBlocks` (E.28).** Exists for a tool: the report names no program that calls it, and `ern doc file.erc` already writes a module's documentation. Its answer is ambiguous (P10). Little for a program.
- **A package's `-dev` version (§11.9).** Buys an honest name for an unreleased package in lines and footers. It costs a clause in six places. Ran as stated (`t13`). Little for a program, fair for the toolchain.
- **A path in a package the job did not read (§11.1, §11.2).** One refusal replaces three paragraphs of endings, and gives a user in the wrong directory the command. It refuses runs that would run, which the report states. Its hole is P3.
- **A stale compiled form (§11.1).** Buys: a removed source no longer blocks the name, and the refusal names the stale file. Its hole is P1.
- **`:reload` takes a newer compiled form (§11.2.8).** Buys a session over a package the output of `ern build` without a restart. Ran as stated (P15 for its words).

Others whose answer is little, or that exist only for another:

- The root's `ernest` at or above its named packages' (P14): for the field's truth.
- A target not written whole (P7): for the earlier one-spelling rule.
- §8.4's arity, "a leading zero changing nothing": a second spelling accepted for nothing.
- §11.5's new helps for other languages' words (`pub`, `opaque`, `Nil`, `panic`, a comprehension's `<-`, an index's `[`): each buys a newcomer one line and costs a sentence and a test. §0's reader knows none of those languages. Little each, and the toolchain's own rule asks for them.
- §12.5's three counted lines: exist for the limit of 128 handshakes beside them.

##### Kept for a reason a later rule removed

- The `use` target's "shortest resolving form alone" (P7), from when every longer form was an error.
- "`Prelude.x` where the plain `x` is the prelude's" stays an error. Every other declaration now has a long form that is right everywhere; the prelude's has none. It is half of P2.
- The gloss of *qualified name*, "written in its shortest resolving form" (P11).
- "compile Util first" (P13) and "no source has changed" (P15).
- The `Other` sentence in `AtLimit`'s paragraph (P12).
- §4.2 states the own-module rule twice, at `language.md:462` and `:514`.
- §11.2's surviving hint, `; --load-path http-0.2.0/build finds Http` (`toolchain.md:202`), is what is left of the removed endings. I did not run it.

##### What I read

- Whole: both briefs; `report.diff`, all 1844 lines; `report_sections.txt`, `terms.txt`, `citations.txt`; §0; §2; §4 to §4.2; §5 to §5.11; §6.3; §6.6; §9; Appendix A; Appendix E's opening and E.0; E.1; E.24; E.28; §11.1; §11.2 from its start to `ern test`'s first paragraph.
- In part, by the diff's changed sentences with their neighbors and not the section whole: §8.4, §8.7, Appendix F, E.3 to E.23, E.27, Appendix G, §12, Appendix H, all of `shell.md`, the rest of §11.2, §11.3 to §11.9, Appendix I. Of §11's opening, three long paragraphs were cut at 700 characters.
- Not at all: the sections that cite the changed ones, beyond those above; the log, the plan, the code, the guide, `CHANGES.md`, `docs/soundness.md`, and every other reader's files.

So "what moved the form's version" and "who calls `Code.docBlocks`" are stated from the report alone. P5 is unshown. Every other finding was run.

### K1: language.md and soundness.md, cold

#### Reader K1: `report/language.md` whole, then `docs/soundness.md`

Commit `d44f8d42`, read and run in the clone. I found no soundness hole: every attack I built was refused by `CLONE/bin/ern`. The findings are two places where the toolchain and the text decide differently, one unchanged rule that this release's `use` rule left open, and small disagreements between sections.

My programs are in `release_0170/scratch/K1/p/<name>/main.ern`. Each finding gives the name.

##### Defects

**K1-1. A spawned function's mailbox type that the result annotation names is kept, where §6.2 makes it `Never`. The soundness argument does not cover it.**

1. Place: `report/language.md:935-937` (§6.2) and `docs/soundness.md:304-309` (6.2).
2. Quote: "Where nothing has fixed `n` by the end of the definition the spawn is written in … `n` is *unfixed*, and is `Never`". The variables that keep are "a parameter's type" and "the definition's own mailbox type". Soundness: "No use of the address at another type can come later, since the inference of every definition that holds the variable has ended and the type is fixed in it."
3. What is wrong: a variable that only the result annotation names is in neither list, so by the text it is `Never`. The toolchain keeps it and generalizes over it. It also accepts a `receive` in the spawned lambda, which it refuses without the annotation. The soundness sentence is false for this program: each call uses the address at another type. The program is still sound, since each call spawns a new process, but 6.2's two bullets do not say so. One who builds a generic spawn helper meets it.
4. Programs `s3` and `s4`:
   ```
   fn mk() : Address(n) = spawn(fn() = receive { _ -> Io.println("got one") })
   export fn main() : Unit = {
       let a : Address(Int) = mk();
       let b : Address(String) = mk();
       send(a, 1); send(b, "x"); Clock.sleep(30)
   }
   ```
   builds and prints `got one` twice. Without `: Address(n)`:
   `[cannot-receive] a spawned function runs with mailbox Never and cannot receive`. Without the `receive`, the unannotated `mk` has type `() -> Address(Never)` (program `s2`).
5. Fix: §6.2 adds "or that the definition's result annotation names" to the variables a call fixes, and soundness 6.2 gains a bullet (a fresh process for each call, as for a parameter's variable). No change for a user. The other fix, refusing the annotation, changes what a user sees.

**K1-2. `Test.faultsWith` accepts a `receive` at a mailbox nothing fixed. `Test.faults`, `Process.run`, `Process.runEach`, `spawn` and `Peer.compute` refuse the same lambda.**

1. Place: `report/library.md:1124` (E.24), `report/library.md:952` (E.21), `report/language.md:1028` (§6.8).
2. Quote: "`faultsWith(run, check)` runs `run` as `faults` does"; "its mailbox type is `f`'s, `Never` where nothing fixed it"; "a `receive` written in a body receiving one is a type error".
3. What is wrong: the checker's refusal misses `Test.faultsWith`. One who writes the test on purpose gets a deadlock when it runs, in place of the refusal.
4. Programs `dl1` and `dl2`:
   ```
   export fn main() : Unit = {
       let r = Test.faultsWith(fn() = receive { _ -> Unit }, fn(c) = true);
       Unit
   }
   ```
   builds, and runs to `Main.main faulted: deadlock`. With `Test.faults(fn() = receive { _ -> Unit }, "x")`:
   `[cannot-receive] the function given to Test.faults runs with mailbox Never and cannot receive`. `dl3`, `dl4`, `dl5` and `tc2` show the same refusal for `spawn`, `Process.run`, `Process.runEach` and `Peer.compute`.
5. Fix: the checker reads `Test.faultsWith`'s function as it reads `Test.faults`'s. A user sees a refusal where the program built.

**K1-3. §3.1's refusal of a constructor "named as a type or an alias in scope" does not reach a type that a `use` reaches.**

1. Place: `report/language.md:242` (§3.1), beside the new rule at `:526` (§4.2).
2. Quote: "A type whose one constructor is named as a type or an alias in scope other than its own is an error: `type Word = String` declares a constructor `String`, and is refused".
3. What is wrong: §3.1 did not change. §4.2 now lets `Window` written in a type name `Epx.Window` under `use Epx.Window`. "In scope" can be read with or without what a `use` reaches. A builder who reads it by §4.2's lookup of a type's name (`:498`) refuses `type Handle = Window`. The toolchain accepts it and declares a new type. A first user of `use` who meant an alias meets a mismatch far from the cause.
4. Program `u1`: `epx.ern` exports `type Window = Window(Int)`, `epx/window.ern` exports `open`, and `main.ern` is
   ```
   use Epx.Window
   type Handle = Window
   export fn main() : Unit = { let h : Handle = Window.open(3); Io.println(Io.show(h)) }
   ```
   The declaration builds. The error is at the use: `[type-mismatch] … expected Handle, found Epx.Window`. `type Handle = String` in the same module gets `[constructor-named-as-type]` with the alias help.
5. Fix: §3.1 says "or that a `use` reaches", and the checker refuses with the same help. A user sees a refusal with the alias written out.

**K1-4. §0 says every function the prelude or a library names is a value. §3.11 and §4.5 name functions that are not.**

1. Place: `report/language.md:66` (§0, principle 5) against `:412` (§3.11) and `:583` (§4.5), with §9.6 at `:1473`.
2. Quote: "Every function the prelude or a library names is a value, taken, passed and stored as any function is." Against: "`Peer.spawn` … are called where they are named, and are not taken as values", and "its name, `T.f` … stands in … no expression".
3. What is wrong: five library primitives and every member §9.6 lists (`Int.compare`, `Int.+`) are functions the prelude or a library names and are no values. §0 states no exception. A reader of §0 predicts `let start = Peer.spawn` and `Int.compare` as an argument.
4. Programs `val1` and `val2`: `let start = Peer.spawn` gives `[uncalled-primitive] Peer.spawn is called where it is named…`. `let c = Int.compare` gives ``[named-member] `Int.compare` names a member, which an expression reaches through `compare` ``.
5. Fix: the sentence of §0 ends "but a member (§4.5) and the five primitives of §3.11". No change for a user.

**K1-5. §8.6's list of waits without a limit lacks `Test.faultsWith`. E.0 shape rule 8 has it.**

1. Place: `report/language.md:1252` (§8.6) against `report/library.md:230`. The same name is missing at `docs/soundness.md:236` and `:329`.
2. Quote: "in `Process.run`, `Process.runEach`, `Test.faults` or `Code.load`, which wait as it does (Appendix E.0 shape rule 8)". Rule 8: "`Process.run`, `Process.runEach`, `Test.faults`, `Test.faultsWith` and `Code.load`".
3. What is wrong: the two lists grew apart. A builder who reads §8.6 alone counts a process waiting in `Test.faultsWith` as progress and finds no deadlock. A maintainer alone meets it here.
4. Program `dl1` above: the toolchain does find the deadlock, `Test.faultsWith:260 on Process.run:405`.
5. Fix: §8.6 and the two soundness sentences name `Test.faultsWith`. No change for a user.

**K1-6. The glossary's *qualified name* still says "written in its shortest resolving form".**

1. Place: `report/language.md:1800` against `:512` (§4.2).
2. Quote: gloss "and written in its shortest resolving form"; section "written in its shortest resolving form, or whole where the lookup resolves the whole name to the declaration".
3. What is wrong: the rule changed this release and the gloss did not. The section holds by line 11, so a maintainer alone meets it.
4. Nothing to run.
5. Fix: the gloss ends "or whole". No change for a user.

##### Matters of clarity

**K1-7. §6.2 does not say what a spawned process's mailbox type is when the spawn is reached through a wrapper and nothing at the call fixes it.**

1. Place: `report/language.md:935-937` (§6.2) and `:1030` (§6.8).
2. Quote: "`fn start(f) = spawn(f)` has type `(() -> Unit receiving n) -> Address(n)`", and "`Never` is the mailbox type … of a spawned function's process where nothing fixed it".
3. What is open: at `start(fn() = receive { … })` in a definition that never fixes the variable, §6.2 speaks only of "the definition the spawn is written in", which is `start`. A builder who reads §6.8 as a rule of the process makes it `Never` and refuses the `receive`. The toolchain leaves the variable free and accepts. A user who wraps `spawn` gets a process that waits for ever, where the direct `spawn` is refused.
4. Program `dl7`:
   ```
   fn start(f) = spawn(f)
   export fn main() : Unit = {
       let p = start(fn() = receive { _ -> Io.println("got") });
       Clock.sleep(10); Io.println("done")
   }
   ```
   builds and prints `done`. `dl3`, the direct `spawn`, is refused with `[cannot-receive]`.
5. Fix: one sentence in §6.2 on a variable that a call instantiates and nothing in the calling definition fixes. Whether a user sees a change depends on which reading is chosen.

**K1-8. §3.9 gives no scope to a type variable that a top-level `let`'s annotation names.**

1. Place: `report/language.md:312` (§3.9), with §4.6's example at `:593`.
2. Quote: "Type variables in a `fn` signature scope over the whole definition…"; "Only a generalized lambda or binding may name such a variable: a lambda that is a `let`'s whole value, at top level or in a block."
3. What is open: §4.6 writes `let empty : Stack(a) = Stack([])`, so the annotation may name one. No sentence says it scopes over the initializer. A builder who gives it no scope refuses `let y : a = x` in a block inside the initializer, as a block `let` naming a new variable. A user who annotates a top-level lambda meets it.
4. Program `c3`: `let pairUp : (a) -> #(a, a) = fn(x) = { let y : a = x; #(y, y) }` builds and `pairUp(2)` is `#(2, 2)`. The toolchain scopes it as a `fn` signature's.
5. Fix: §3.9's sentence reads "in a `fn` signature or a top-level `let`'s annotation". No change for a user.

**K1-9. Six terms the report introduces in italics have no gloss, and two glosses are narrower than their sections.**

1. Place: Appendix F, `report/language.md:1666`.
2. Quote: "Every technical term this report introduces, with a gloss".
3. What is wrong: no entry for *alternatives* (§5.9), *format character* (§2.1), *shortest resolving form* and *whole name* (§4.2), *reaches* (§4.2, only inside the gloss of `use`) and *stops* (§8.7). *value position* (`:1868`) leaves out §3.9's type argument of a built-in or foreign type and the parameter no field holds. *`after`* (`:1673`) says "when no message arrives", where §6.3 says "without a matching message". A maintainer alone meets it.
4. The command: the italic terms of the five files matched against the glossary's entries, in my scratch `italics.txt` and `gloss.txt`.
5. Fix: six entries and two glosses. No change for a user.

**K1-10. `docs/soundness.md` keeps `let p <- e` in its calculus and gives it no rule, no step and no argument. The same holds for an or-pattern.**

1. Place: `docs/soundness.md:87` (the statement form), `:62-68` (the conveniences), `:200` (the functional steps).
2. Quote: "`s ::= let p = e | let p <- e | fn f(p, …) = e | e`"; "The calculus is the language without its conveniences, and none of them adds a rule".
3. What is missing: `<-` is not among the conveniences and has no typing rule. Section 5 says only that its sum type is resolved before generalization (`:210`). That the early `Left(err)` has the block's type rests on §5.5's "All `<-` bindings in one block resolve to the same sum type", which the argument never cites. For an or-pattern, the step names "the first alternative" (`:159`), but the (match) rule has one pattern a clause, and §5.9's "every alternative binds the same variables at the same types" is not cited. A maintainer alone meets it.
4. Programs `p8`, `p8b` and `p8c`: the toolchain refuses an `Option` and an `Either(Int, Int)` under a block of `Either(String, Int)`: `[type-mismatch] the value of '<-' must have the block's sum type`. So I found no program that goes wrong.
5. Fix: a sentence each in section 5's functional steps. No change for a user.

##### Where the language made the work harder

- To see the type the checker gave a function, I forced a mismatch, `let x : Int = f`, and read the error. That worked every time, but it is a trick.
- A hole takes a name only, so every probe line was `Io.println(Io.show(…))`. That is §2.5's rule as written, and I am not arguing with it.

##### Kept for a reason a later rule removed

- §6.7 *Remote computation* (`:1022`) is three lines that point at §6.2, §8.7 and E.27. The glossary's *remote computation* cites it. It holds no rule.
- §3.6 *Abstract types* (`:294`) is one sentence that points at §4.4.
- Both stand because section numbers never change. Neither is headed *Unused*, as §9.7 is.
- The grammar blocks in §3, §4 and §5 are copies of Appendix A. I diffed them and they are the same, token for token.

##### What I checked and found right

- **Grammar against prose.** Leading `|`, `abstract` on an alias, `None()`, `- -1`, `1 + if …`, a `receive` of an `after` alone, a nested `or`, the words read by position and the specifier names as identifiers all decide as the text says.
- **The inline examples.** I compiled about 60 of §3 to §6's: the ones that should build do, and each refused one is refused with the text quoted.
- **The three unchecked fragments** (`language.md:481`, `:808`, `:986`) build and run once given bodies.
- **Soundness.** Twelve attempts to pass a receiving function where none is expected were refused. So were the value-restriction attacks at a top-level `let` and at a block's lambda over a captured cell, and `Code.running` at a polymorphic mailbox type. The (none) rule's examples print the types the report gives. Two of the document's own examples (`:214`, `:216`) are refused as it says.
- **References and figures.** Every `§` and Appendix that `language.md` and `soundness.md` cite exists. I checked the ones I list below against their targets and found none wrong. "Seventeen frames" matches §12.6's list.

##### What I read

- **Whole:** `report/language.md`, lines 1 to 1874; `docs/soundness.md`, lines 1 to 496; `runtime.md` §10, the head of §12 and §12.6; `library.md` E.0, E.1 and E.28; the two listings' lines for my file.
- **In part:**
  - `soundness.diff`: a per-hunk count of changed words for all 91 hunks, and seven hunks in full (the calculus, the (none) rule and the lemma). Most hunks split sentences and change no claim; I did not read each one line by line.
  - `library.md`: E.12's first paragraphs, E.24's paragraphs on `faults` and `faultsWith`, three sentences and the signatures of E.21, the signatures only of E.15 and E.27.
  - `toolchain.md` §11.5: the list of refusals, the table of refused tokens and the lines on marks and printed names.
- **Not at all, though `language.md` cites them:** §11.1, §11.2 (and `shell.md`), §11.3, §11.4, §11.6 to §11.9, §12.1 to §12.5, §12.7 to §12.9, Appendices C, D, G, H and I, and E.2 to E.11, E.13, E.14, E.16 to E.20, E.22, E.23, E.25, E.26.
- **Consequence:** §6.5, §6.9, §8.4, §8.6 and §8.7 I read with care but checked only against each other, §10 and §12.6, not against the sections of the runtime and the library they lean on. I ran no node, so nothing of §8.7 was shown by a program.

I started no node and no shell. Every run ended on its own, no process of mine is left, and the scratch directory holds 1.8 MB.

### K2: toolchain.md and shell.md, cold

#### K2: toolchain.md and shell.md read whole, commit d44f8d42

Everything was run with `CLONE/bin/ern` (`ern 0.17.0-dev`), with `HOME` under my scratch directory `release_0170/scratch/K2`. The directories `t1` to `t22`, `p1`, `p2` and `c1` named below are under it.

The toolchain follows the two files closely. All 12 usage lines, the 14 shell commands, `:keys`, about 90 rows and items of §11.5, the packages' refusals, `ern config`, `reload`, `stop` and the signals' statuses came out as written. No bracketed code in the five files is missing from Appendix I, and its order holds. The findings are mostly sentences that decide otherwise than a neighbor or than the toolchain.

##### Defects

**K2-1. A setext heading passes the shallow-heading check.**

1. `toolchain.md:354`, §11.4.
2. "A heading shallower than that, outside fenced code, is an error at its `///` or `//!` line, which every job that parses the module reports".
3. Only `#` headings are caught. A doc block is CommonMark (§2.2), where `===` under a line is a level-1 heading and `---` under a line is level 2. A first user meets it by writing `---` under a text line as a rule.
4. `t16/h4.ern` holds `/// Doc.`, `///`, `/// Setext`, `/// ======` above `export fn f() = 1`. `ern build h4.ern` exits 0. `ern doc h4.ern` writes `Setext` / `======` inside the declaration's section. `ern doc --man h4.ern` writes `.SH` / `Setext`, a top section beside NAME and DESCRIPTION. `t16/h5.ern` with `/// Some text` / `/// ---` builds too, and its page gets `.SS` / `Some text`. The same heading written `/// ## Too shallow` is refused with `[shallow-heading]`.
5. Fix: the check reads setext headings too. A user sees a new refusal.

**K2-2. In line mode the interrupt ends the shell, and §11.2.1 says it reaches the shell as a key.**

1. `shell.md:30` (§11.2.1), `shell.md:65`, `toolchain.md:699` (§11.8).
2. "The terminal is the shell's, at a terminal and in line mode alike: … and the terminal's interrupt reaches the shell as a key rather than ending the program"; "the interrupt ends the running input alone".
3. At a terminal that holds. In line mode `C-c` ends the whole shell by SIGINT and the session is lost. §11.8's "A job the host's interrupt ends, at once" describes what happens, and §11.2.1 says the opposite for line mode. A builder following §11.2.1 keeps the session. A user running `ern shell | tee log` or `ern shell < file` who presses `C-c` on a stuck input meets the difference.
4. Python driver, stdin a pty, stdout a pipe: input `Clock.sleep(60000)`, then `\x03`. Result: `alive after C-c: False returncode -2`. The same with both ends on a pty of 24x80: `alive after C-c: True`, then `3 + 3` answers `6 : Int`, returncode 0.
5. Fix: §11.2.1 says the interrupt is a key at a terminal, and in line mode ends the shell as §11.8 says. No change for a user.

**K2-3. `ern doc file.erc` reads the manifest, and §11.4 says it reads no other file.**

1. `toolchain.md:334` (§11.4) against `toolchain.md:739` and `:753` (§11.9).
2. "Given a `.erc`, the job reads that file and, for a manual page's footer, a `VERSION`, and no other."
3. §11.9 has `ern doc` read the manifest of its directory, and the toolchain does. A builder following §11.4 documents the file. A user in a package whose manifest is refused gets no document of a compiled module.
4. In `p2`, with `package.conf` as `{ "ernest": "0.99.0", "packages": [] }`: `ern doc build/m.erc` prints `ern doc: package.conf: written for ern from 0.99.0, and this is ern 0.17.0-dev`. With `not json`: `ern doc: package.conf:1:2: is not JSON`.
5. Fix: §11.4 says "and, started in a package, its manifest". No change for a user.

**K2-4. §11 says the shell and three jobs write a format character as it stands, and they escape it.**

1. `toolchain.md:39` (§11), against `:37`, `:263` and `shell.md:69`.
2. "The shell's own lines at the prompt, a fault's cause among them, write a format character that is no bidirectional control as it stands. So do `ern unpack`, `ern install` and `ern uninstall`, in a path or a word of the command line."
3. The paragraph before says each notation escapes a format character, and the toolchain does so everywhere I tried. A builder following line 39 writes U+200B raw. Only one who builds the case on purpose meets it.
4. At a 24x80 pty: `fault("a\u{200B}b\u{AD}c")` answers `fault: a\u{200B}b\u{AD}c`; `:nosuch<U+200B>x` answers `no command :nosuch\u{200B}x; :help lists them`. `ern uninstall 'a<U+200B>b'` prints `ern uninstall: no a\xE2\x80\x8Bb is installed`. `ern install` with a path could not be shown: this build refuses the job.
5. Fix: drop the two sentences, or build them. Dropping changes nothing for a user.

**K2-5. §11's rule of one text for one cause disagrees with the report's own examples.**

1. `toolchain.md:21` (§11) against `:352` (§11.4), `:679` (§11.7), `:33`, and `library.md:271` (E.1).
2. "One cause has one text in every job, the words of `Io.errorText` where it has them (Appendix E.1) and otherwise the host's".
3. `Io.errorText` has words for two causes that the jobs and the examples say in the host's words. A builder following line 21 writes `out: already exists`. A user who matches a job's text against a program's sees two texts for one cause.
4. In `t17`, where `out` is a regular file: the shell answers `Io.errorText(Io.Exists)` with `"already exists"` and `Io.errorText(Io.NotAFile)` with `"the wrong kind of file"`; `Fs.makeDir(Path("out"), 1000)` answers `Left(Io.Exists)` and `Fs.list(Path("out"), 1000)` answers `Left(Io.NotAFile)`. The jobs: `ern build --source-root src --build-root out src` prints `ern build: out: file already exists`, and `ern build --load-path out src` prints `ern build: out: not a directory, which --load-path names`.
5. Fix: line 21 names the causes where the host's words stand. No change for a user.

**K2-6. One entry with a refused namespace stops `ern unpack` whole.**

1. `toolchain.md:830` against `:789` and `:761` (§11.9).
2. "An entry the job refuses stops no other."
3. An entry whose namespace is taken ends the job before any entry is unpacked, though `ern build` goes on to the next group. A builder following line 830 unpacks the others. A user with one such entry among good ones meets it, which takes building on purpose.
4. In `p2`, with entries `leaf` (archive and sha256 right) and `json`: `ern unpack --verbose` prints only `ern unpack: package.conf: the entry for json names Json, which a library of the toolchain's own provides`, and `lib/leaf` is not made. With `gone` (no archive) in place of `json`: `unpacked lib/leaf-1.2.0.tar.gz as lib/leaf`, then the refusal of `gone`.
5. Fix: a sentence that a namespace refusal ends `ern unpack` before it unpacks. No change for a user.

**K2-7. A job's `--help` is refused in a working directory `ern` will not start in, and the launcher's shell writes a line of its own.**

1. `toolchain.md:41` (§11) and `:687` (§11.8).
2. "`ern --help` and `ern --version` run in any working directory."; "`--help` and `--version` exit with status 0."
3. `ern --help` runs there, and `ern build --help` does not, with status 1. In a removed directory every `ern` also prints the launcher's own line first. Only one who builds the case on purpose meets it.
4. In a removed directory: `ern --help` exits 0; `ern build --help` prints `sh: 0: getcwd() failed: No such file or directory` and `ern: the working directory cannot be read`, status 1; `ern --version` prints the `sh:` line and `ern 0.17.0-dev`. In a directory named `n\xffdir`: `ern build --help` prints `ern: the working directory's name is not UTF-8`, status 1.
5. Fix: let a job's `--help` run anywhere, or say that it does not. The `sh:` line wants silencing or a sentence. The first changes what a user sees.

**K2-8. The IPv4-mapped `--listen` refusal does not name the help.**

1. `toolchain.md:21` (§11) and `:308` (§11.3).
2. "A refusal of the form of a command line, … the form of an option's value … ends by naming the help".
3. Two refusals of `--listen`'s value, both shown by the command line alone, end differently. A builder cannot tell from the examples, since an example may leave the ending out. One who builds the case on purpose meets it.
4. `ern config --config-dir c --listen localhost:8655` prints `ern config: --listen names no address: localhost:8655; ern config --help describes the job`. `ern config --config-dir c --listen '[::ffff:127.0.0.1]:0'` prints `ern config: --listen names an IPv4-mapped address, [::ffff:127.0.0.1]:0, which no listener takes`.
5. Fix: add the ending, or say which refusals of a value are of its form. The first changes a line.

##### Matters of clarity

**K2-9. §11.6 does not say when an operator's expression breaks, and its blank-line rule is wider than what is built.**

1. `toolchain.md:624` and `:637`.
2. "A blank line inside a construct is kept, one where there were several, except after an opening bracket or brace and before a closing one."
3. A builder following it keeps a blank line inside a list or an operator's expression, and has no rule for where a long operator chain breaks. A user of that formatter fails `ern format --check` under this one.
4. In `t12`: `fn l() = [1,` / blank / `2]` becomes `[1, 2]`. `a` / `+ b` / blank / `+ 1` becomes `a + b + 1`. A 130-column chain breaks before every operator of its loosest level. Blank lines between statements and clauses are kept.
5. Fix: two sentences. An operator's expression stays on one line where it fits and otherwise breaks before each operator of its loosest level. A blank line is kept between statements, clauses and declarations only. No change for a user.

**K2-10. Two refusals of the working directory, one text quoted.**

1. `toolchain.md:41`. 2. "refuses to start in a working directory whose name is not UTF-8, and in one that the host cannot name, as one that is removed: `ern: the working directory cannot be read`".
3. A builder writes the one text for both. The toolchain has `ern: the working directory's name is not UTF-8` for the first (shown in K2-7). One who builds the case on purpose meets it.
5. Fix: quote both. No change.

**K2-11. A terminal with no rows or columns puts the shell in line mode, and the report does not say so.**

1. `shell.md:226`. 2. "When input or output is not a terminal, the shell is in *line mode*".
3. A builder edits lines on any terminal. One who starts the shell under a pty that has no size yet meets it.
4. Python pty without `TIOCSWINSZ`: the typed input was echoed by the terminal, `C-c` showed as `^C`, and the shell ended by SIGINT. With 24x80 it edited lines.
5. Fix: one clause, as Appendix E.16 has it for `Terminal.size`. No change.

**K2-12. "a shell reports its status as 130" reads as `ern shell`.**

1. `toolchain.md:699` and `:701` (§11.8). 2. "ends by that signal too: a shell reports its status as 130".
3. Everywhere else "the shell" is `ern shell`. Here it is the user's command shell. A maintainer or a builder pauses.
5. Fix: "the command shell that started it". No change.

**K2-13. §11.8's line of a shell that ends is shorter than what is written.**

1. `toolchain.md:693`. 2. "`the shell ends: its standard input is not UTF-8`".
3. The line carries the bytes after it, as §12.1's cause does. A builder writes the short one.
4. `printf '1\n\xff\xfe\n2\n' | ern shell` prints `the shell ends: its standard input is not UTF-8: \xFF\xFE`, status 1.
5. Fix: quote the whole line. No change.

**K2-14. "any number of paths" is one or more.**

1. `toolchain.md:25`. 2. "`ern format` takes any number of paths".
4. `ern format` prints `ern format: a file, a directory or - is required; ern format --help describes the job`.
5. Fix: "one or more". No change.

**K2-15. "Only a `-path` option is given more than once" names no refusal.**

1. `toolchain.md:17`. 3. A builder may let the last value stand. The toolchain refuses.
4. `ern build --verbose --verbose main.ern` prints `ern build: --verbose is given more than once; ern build --help describes the job`.
5. Fix: say it is refused, with the text. No change.

**K2-16. An application's directory need not be `name` or `name-version`.**

1. `toolchain.md:180`. 2. "is named `name` or `name-version`, the version digits separated by dots".
3. The same paragraph gives `foo-bar` as one. A builder who filters on the form passes it over.
4. `ern run --verbose --libs-dir l2 main.erc` with `l2/foo-bar/ebin` runs. With `foo-1.0` beside it: `l1 holds more than one directory of the application foo, foo-1.0 and foo-bar`.
5. Fix: "any directory that holds `ebin`, named as the host names one". No change.

**K2-17. §11.3's example does not say which path was given.**

1. `toolchain.md:308`. 2. "It fails where the parent does not exist, `no/such: no such file or directory`".
4. `ern config --config-dir no/such` prints `ern config: no: no such file or directory`: the path named is the parent.
5. Fix: write the command, `--config-dir no/such/n`. No change.

**K2-18. "longer" has lost what it compares with.**

1. `toolchain.md:162`. 2. "A member whose name so joined is longer is an error".
3. The 255 characters it means stand twelve lines above, with the library rule and the taken segments between.
5. Fix: "longer than 255 characters". No change.

**K2-19. "at each use" against "the first error of each definition".**

1. `toolchain.md:409` and `:445`.
3. A builder may report two uses in one definition.
4. `fn f() = Adress.call(1) + Adress.call(2)` gives one error, at 1:10.
5. Fix: "at its first use in each definition". No change.

**K2-20. Three terms are used before they are defined.**
"line mode" is used at `shell.md:30` and defined at `:226`. "the live region" is used at `:81` and defined at `:98`. "case" is used at `toolchain.md:184` and introduced at `:214`. Fix: a pointer at each first use.

**K2-21. The document does not end with one line alone.**

1. `toolchain.md:350`. 2. "The document ends with a line that names the toolchain's version text".
4. `ern doc` writes `---`, a blank line, then `Generated by ern 0.17.0-dev from src/geo/shape.ern.`
5. Fix: name the rule. No change.

**K2-22. Two pointers.**
- §11.7's `--listen` cites "(§8.7, §11.3)" (`toolchain.md:667`); `listen` is §12.5's, as §11.3 itself says.
- §8.6's list of waits a deadlock counts (`language.md:1252`), which §11.2 cites for `ern test`, names `Test.faults` and not `Test.faultsWith`. E.0 shape rule 8 names both, and both are found: in `t10` each case reads `faulted: deadlock`.

##### Where writing Ernest was harder

Nothing got in the way of the test programs. Two small things:
- A shell input cannot hold a declaration and then an expression (`fn c() = 1; c()` is refused at the `;`), though a doc example can. I wrote two inputs.
- In single-file mode `ern build main.ern` says `no module Util, which Main names: util.erc: no such file or directory; compile Util first`. It does not give the command. `ern build .` was what I wanted.

##### Kept for a reason a later rule removed

- **The two sentences of K2-4** (`toolchain.md:39`). Nothing in the toolchain does what they say.
- **`Os.exit` from "a process of the shell's own"** (`toolchain.md:284`, `:693`, `library.md:1032`). No program reaches it. In `t8` an input, a process an input spawned, a loaded module's initializer and the file's entry point each fault with `exited with status n`, and the shell exits 0. The rule describes the shell's own code only.
- I found no other copy, table or check kept for nothing.

##### What I read

- **Whole:** `report/toolchain.md`, lines 1 to 1092, and `report/shell.md`, lines 1 to 318.
- **Whole, as cited sections:** `language.md` §2.1 to §2.5, §4's grammar box, §4.1, §4.2, §4.6, §3.11, §5.1 to §5.4, §6.9, §8.1 to §8.7 and Appendix B. `runtime.md` §10, §12's opening and §12.1 to §12.5; `library.md` Appendix E's opening, E.0, E.1, E.23, E.24, E.28 and Appendix G's opening.
- **In part:** `language.md` §3.1, by search only.
- **Not at all:** `language.md` §0, §1, §2.6, §3.2 to §3.10, §3.12, §4.3 to §4.5, §4.7 to §4.9, §5.5 to §5.11, §6.1 to §6.8, §6.10, §7, §9, Appendices A and F. `runtime.md` §12.6 to §12.9 and Appendices C and H; `library.md` Appendix D, E.2 to E.22, E.25 to E.27 and G.1 to G.13. Pointers from my two files into these were checked by their subject only, not against their text.
- **Not run:**
  - `ern install` and `ern uninstall` past their first refusals, and the installation's package: this build refuses the job.
  - Two connected nodes, and an attached shell past its refusals.
  - The rules of the host's logs and limits.
  - `:reload`'s versions, completion, signatures, and the editing keys other than `C-c`.
  - The manual page's layout beyond its header, NAME line and headings.
- I started no agent, wrote nothing outside my scratch directory, and left the clone as it was. No process of mine is running.

### K3: library.md and runtime.md, cold

#### Reader K3: `report/library.md` and `report/runtime.md`, read whole at d44f8d42

Every run below used `CLONE/bin/ern` with `HOME` under my scratch directory. Line numbers are those of the clone's files.

##### Defects

**K3-1. `Fs.stat` gives a mode that `Fs.setMode` refuses.**

1. `library.md:728` and `:749`, Appendix E.17.
2. "mode the permission bits, as setMode takes them" and "a mode outside 0 to 0o7777, or with the bit 0o1000, which the host does not write, is Left(Invalid)".
3. An entry's `mode` holds the sticky bit, so it is not always a mode `setMode` takes. Met by one who copies a directory's mode onto another, on purpose.
4. `Fs.stat(Path("/tmp"), 1000)` printed mode `1023` (0o1777). `Fs.setMode(Path("work"), 1023, 1000)` printed `Left(Io.Invalid)`.
5. Entry's comment says "the bits 0 to 0o7777 as the host holds them, of which setMode takes all but 0o1000". No change for a user.

**K3-2. §8.6's list of waits that count for a deadlock leaves out `Test.faultsWith`.**

1. `language.md:1252`, against `library.md:230` (E.0 shape rule 8).
2. "in `Process.run`, `Process.runEach`, `Test.faults` or `Code.load`, which wait as it does (Appendix E.0 shape rule 8)". Shape rule 8 names "`Test.faults`, `Test.faultsWith`".
3. A builder who builds §8.6's list leaves a program that waits in `Test.faultsWith` hanging. Met by one who tests a function that never returns.
4. `Test.faultsWith(fn() = receive { x -> ... }, fn(cause) = true)` in `main` printed `Dl.main faulted: deadlock`, then `Test.faultsWith:260 on Process.run:405`, and exited 1.
5. Add `Test.faultsWith` to §8.6's list. No change for a user.

**K3-3. E.27's order of a spawn's errors leaves out `AtLimit`, which the same section answers.**

1. `library.md:1232`, against `:1246` and `:273`.
2. "a spawn `NotListed`, `Unreachable`, `Timeout`, `NotLoaded` and `Other`, a compute the same", then "answers `Left(AtLimit("error:system_limit"))`".
3. The list reads as whole and is not. Met by one who matches a spawn's errors from that sentence.
4. Not shown: it needs a peer with a full process table.
5. Add `AtLimit` to the spawn's list in its place. No change for a user.

**K3-4. E.17 does not say what `rename` answers for a directory onto a directory that is not empty.**

1. `library.md:690`, with E.1's glosses at `:241`.
2. "A `rename` of a directory onto anything else, or of anything else onto a directory, answers `Left(NotAFile)`."
3. `Exists` and `NotEmpty` both fit their glosses. A builder who passes on Linux's own error answers `NotEmpty`. Met by a first user who replaces a directory by a rename.
4. `Fs.rename(Path("work/d"), Path("work/d2"), 1000)`, `d2` holding a directory, printed `Left(Io.Exists)`.
5. One sentence in E.17: "onto a directory that is not empty it answers `Left(Exists)`". No change for a user.

**K3-5. A peer request given 0 answers `Timeout` with no dial, where E.27 orders `Unreachable` first.**

1. `library.md:1232` and `:1238`, against shape rule 8 at `:232`.
2. "in the order a request meets them: ... a utilization `NotListed`, `Unreachable` and `Timeout`" and "the runtime's own step of making the attempt, a dial's first steps among them, comes beside it".
3. A builder who makes the attempt beside the time answers `Unreachable` for a refused dial at 0. Met by one who polls a peer with 0, on purpose.
4. On a node listing `store` at a refused port: `Peer.utilization("store", 0)` printed `Left(Io.Timeout)` after 0 ms and no line. `Peer.utilization("store", 1000)` printed `the peer store was not reached: connection refused` and `Left(Io.Unreachable)`. `Peer.spawn("nobody", f, 0)` printed `Left(Io.NotListed)`.
5. One sentence in E.27: "given 0, a request answers `Timeout` after `NotListed`, and dials nothing". No change for a user.

**K3-6. Appendix H does not say where a derived `compare` stands in its group's source order.**

1. `runtime.md:387` and `:414`.
2. "its members' forms in source order" and "A derived `compare` (§3.5) is hashed as a written one".
3. A derived `compare` has no place in the source. A builder who puts the compares after the types gets other hashes. Met by a maintainer of a second toolchain alone.
4. I rebuilt the hashes in Erlang from the text. For `type T1 = T1(List(T2)) derives compare` and `type T2 = T2(List(T1)) derives compare`, the order `[T1, T1.compare, T2, T2.compare]` gave the four hashes `Code.hashes` printed (`0def615d…`, `8e2c4fb1…`, `c837e411…`, `037ce8d3…`). The order `[T1, T2, T1.compare, T2.compare]` gave four others.
5. One clause: "a derived `compare` standing directly after its type". No change for a user.

**K3-7. `Path.withExtension` and `withoutExtension` are silent on `Path("")`.**

1. `library.md:634`.
2. "replaced or added ...; the root, "." and ".." are left as they are".
3. By the text an extension is added to the empty path, giving `Path(".md")`. Met by one who passes an empty path, on purpose.
4. `Path.withExtension(Path(""), "md")` printed `Path("")`.
5. Add `Path("")` to those left as they are, in both comments. No change for a user.

**K3-8. `Code.hashes` and `Code.docBlocks` are silent on a directory.**

1. `library.md:1293` and `:1320`.
2. "answer `Left(NotAFile)` for a path that names a named pipe, a device or a socket, as `Fs.read` does".
3. `Fs.read` answers `NotAFile` for a directory too, and only `load`'s list names a directory. A builder who follows "as `Fs.read` does" answers `NotAFile`. Met by one who writes a tool over `Code.hashes`.
4. `Code.hashes(Path("/tmp"))`, `Code.docBlocks(Path("/tmp"))` and `Code.load(Path("/tmp"))` each printed `Left(Io.Invalid)`. `Code.load(Path("/dev/null"))` printed `Left(Io.NotAFile)`.
5. Say in `hashes`'s sentence that a directory is `Left(Invalid)`. No change for a user.

##### Clarity

**K3-9. `Io.readLine`'s listing leaves out the carriage return §12.1 drops.**

1. `library.md:284`, against `runtime.md:75`.
2. "the next line without its line feed" and "without one carriage return before the line feed".
3. A reader of E.1 alone expects `"a\r"`. Met by a first user with input from Windows.
4. `printf 'a\r\nb\r\r\nlast\r'` piped in printed `"a"`, `"b\r"`, `"last\r"`.
5. Add "and without a carriage return before it" to the comment. No change.

**K3-10. Appendix H's order of quantified variables reads two ways.**

1. `runtime.md:452`.
2. "lists its quantified variables in the order they first stand in its type".
3. In the type as printed, `((a) -> b receiving e, a) -> b receiving e`, the order is a, b, e. In the term an arrow's effect stands before its result, so it is a, e, b. A maintainer alone.
4. For `fn apply(f, x) = f(x)` the term's order gave the hash `Code.hashes` printed (`3c245bf1…`), the printed order another.
5. Say "in the order the walk meets them in its type's term, an arrow's effect before its result". No change.

**K3-11. Appendix H says "of a program" where a library of Appendix G counts too.**

1. `runtime.md:433` and `:435`.
2. "A function or a type of a program is its hash" and "A foreign function a program declares".
3. A builder must take from Appendix G that a library's definitions go by hash. A maintainer alone.
4. `fn txt(e : Json.Error) : String = Json.errorText(e)` hashed as printed with `{hash, H}` for both, and not with `{named, ...}`. `Json.encode` hashed as `{foreign, ['Json', encode], Scheme}`.
5. Say "of a program or of a library (Appendix G)". No change.

**K3-12. §4.9 says a requirement is no part of a type scheme, and Appendix H's `Scheme` holds it.**

1. `language.md:683`, against `runtime.md:420`.
2. "It is no part of a type scheme (§3.9)" and "A `Scheme` is `{scheme, Quantified, Type, Requirement}`".
3. One word for two things. A maintainer alone.
4. No run needed.
5. A clause in Appendix H: "the term holds the requirement beside the scheme of §3.9". No change.

**K3-13. Appendix C calls the certificate's name a constant, and §12.5 has it name a host its key gives.**

1. `runtime.md:377`, against `:267`.
2. "`certificate.pem`, whose name is a constant" and "its certificate names that name's host".
3. The reader cannot tell that one is the subject and the other the alternative name. Met by one who looks into a refused certificate.
4. `openssl x509` on two made certificates printed `subject=CN=ernest` for both, and a different `DNS:` name of two 32-digit labels for each.
5. Appendix C says "whose subject is a constant". No change.

**K3-14. `Tcp.close`'s wait is called not limited, and a bound ends it.**

1. `library.md:757`, against `:812` and `:934`.
2. "`close` or `closeListener` takes no time, and its wait is not limited", then "the bound below ends its wait, at most 3 minutes", and in E.21 "`limited` is `true` where a time ends the wait".
3. A reader cannot tell what `Process.status` shows of a process in `Tcp.close`. Met by one who reads statuses, on purpose.
4. Not shown.
5. Say in E.18 that `close`'s wait reads as not limited though the runtime bounds it. No change.

**K3-15. Two names are used before they are defined.**

1. `library.md:1044`, defined at `:1078`; `runtime.md:35`, defined at `:48`.
2. "the first two without asking the helper"; "as units of the host's beside its build's".
3. A reader meets "the helper" 34 lines before `ern_exec`, and "units" before the code table's bullet. A reader alone.
4. No run.
5. Write "the runtime's helper (below)", and move the code table's bullet above line 35. No change.

**K3-16. E.0 calls `Process.current()` a composition, and E.21 says where it differs.**

1. `library.md:170`, against `:921` and `:928`.
2. "Two names answer what a composition of others answers and are kept" and "but in an adapted address's function that a check applies ... `current()` is the check's process".
3. E.21 also lists `current` among the primitives. A reader alone.
4. Not shown.
5. E.0 says "answers, but for the case E.21 states, what". No change.

**K3-17. A diagnostic outside my files reads as cut short.**

1. The tool's text for `crossing-type-variable`. The report does not state it.
2. "Peer.service names a service at a message type known whole, and here it is a".
3. The last word is the type variable `a`. Met by one who writes `let make = Peer.service`.
4. `ern build` of that one line printed it.
5. Quote the type, "here it is `a`". Changes the error's text.

##### Where the language made the work harder

- I wrote a hole as `"n=\(n)!"`. The `unknown-escape` help lists the escapes and not the hole, `\{n}`.
- `Process.run` is the one way to see a fault as a value, and each fault is also reported on standard error. Forty probes of a faulting edge wrote forty reports I had to filter out.
- Nothing else. A module I named `ets.ern` hid the library, and the error said so and what to do.

##### Things kept for an earlier reason

- `library.md:273`: `NotAFile` among `Os`'s constructors. E.23 states no case, and I found none. A directory as the program gave `Denied`, a path through a file `NotFound`, and a bad working directory `BadFile`.
- `runtime.md:45`: "`Down` carries a reason distinguishable from every other." `Reason` is a declared type now (§9.3), and §6.9 gives a host's kill `Fault(text)` as a fault has. The bullet says nothing the type does not, or says what §6.9 denies.
- `library.md:184`, `:135`, `:175`: `Io.debug`, `OrderedSet`, `OrderedMap`, `Random`, E.13's generator, E.27's draw and E.1's words are each kept "by name", with no reason in the report. I could not judge them without the log.
- The headings E.19, G.5 and G.11 are empty and kept by the rule that numbers never change. No finding.

##### What held

- Appendix H. I built the terms from the text in Erlang and hashed them. About sixty definitions matched `Code.hashes` at the first form I wrote: bindings, functions, types, a recursive group, derived compares, a path update, a pipe, `<-`, `receive`, a bitstring, patterns, `Address.call`, `Io.show`'s supply and a tuple's `compare`. The guesses are K3-6, K3-10 and K3-11.
- About 330 edge calls of Appendix E and G answered as the text says, the prose examples among them.
- §12.3's causes: nine foreign functions gave the texts as written.
- Appendix C's example fields started a bare node, which `ern stop` stopped.
- Every "E.0 shape rule N" and section reference I followed points at the right place.

##### What I read

- Whole: `library.md` and `runtime.md`.
- Whole in `language.md`: §2.5, §3, §4.5 to §4.9, §5, §6, §7, §8, §9 and Appendix A.
- In `toolchain.md`: §11.8 whole, and nine lines by search. In `shell.md`: one line by search.
- Not read: `language.md` §0 to §2.4, §2.6, §4.1 to §4.4, Appendices B and F; `toolchain.md` §11.1 to §11.7, §11.9 and Appendix I; the rest of `shell.md`. My part cites §11.2, §11.4, §11.5 and §4.2 often, and I did not follow those. A disagreement with them is not found here.
- Not run: TLS, two connected nodes, the terminal and its keys, signals, the limits of files, processes and ports, and a load's evaluator.

My scratch directory holds small files only. The one node I started was stopped by `ern stop`, and no process of mine runs.

### N: the newcomer

#### Reader N, the newcomer: report on d44f8d42

All paths below are under `CLONE` = `clone` unless they begin with my scratch directory, `S` = `release_0170/scratch/N`.

In short: the guide taught me enough to write a 516-line program of five modules that built, passed its 14 cases and ran. I made six mistakes on the way, and every message but one told me the fix. The most serious finding is the guide's paragraph on the release's new `use` rule, which is refused when followed as written.

##### Defects

**N1. The guide's paragraph on the new `use` rule is refused when followed.**
- Place: `guide/language.md:2133`, §7.1, *A `use` reaches the type of its name*.
- Quote: "Where `shop.ern` exports a type `Order`, `use Shop.Order` reaches that type too: `Order` alone in a type, `let order : Order`, names `Shop.Order`".
- What is wrong: the sentence leaves out that a module `Shop.Order` (`shop/order.ern`) must stand beside the type. Only the word "too" hints at it. The section's own running example has `shop/order.ern` exporting `Order`, so the reader tries that first. A first user who reads the new rule meets it.
- Shown, in `S/ex/use1`, `use2`, `use3`:
  - `shop.ern` exports `type Order`, no `shop/order.ern`, `main.ern` has `use Shop.Order`: `main.ern:1:5: [use-of-declaration] Shop.Order is a type, which no `use` names` with help `` `Shop.Order` names it without a `use` ``.
  - `shop/order.ern` exports `type Order` (the section's example), `use Shop.Order`, `fn show(order : Order)`: `main.ern:3:17: [unknown-name] unknown type Order`, help ``write `Order.Order`; Order here is the namespace Shop.Order``.
  - Both `shop.ern` (type `Order`) and `shop/order.ern` (module): builds, prints `3 apples`. `Some(Order(=item, =count))` is then refused with help ``write `Shop.Order` ``, as the guide says.
- Fix: open the paragraph with "Where a module `Shop.Order` stands beside a type `Order` that `shop.ern` exports", and say that the `Order` of `shop/order.ern` itself is still `Order.Order`. Changes the guide only.

**N2. The guide says `Test.reaches` gives `check` one status; it gives a list.**
- Place: `guide/language.md:2203`, §7.1.
- Quote: "`Test.reaches([worker], check, 1000)` gives `check` the status of `worker`, as `Process.status` reads it".
- What is wrong: `check` is `(List(Process.Status)) -> Bool`. A first user who writes a test from this sentence is refused. I was.
- Shown: `fn(status) = status.queued == 0` got `rail/block.ern:83:81: [unknown-field] List(Process.Status) has no field queued`, with no help. `:doc Test.reaches` put me right.
- Fix: "gives `check` the statuses of the processes listed, one for each, as a list". Changes the guide only.

**N3. A group of mutually recursive functions reports one error; the next shows only after the first is fixed.**
- Place: `ern build`.
- What is wrong: a server's state functions call each other, so a first user's process module gives its errors one build at a time. Errors in other declarations are all reported in one build.
- Shown, `S/ex/group2.ern`: `first` adds `"a"` to an `Int` and `second` adds `1.5`, each calling the other. `ern build` prints the error in `first` alone and exits 1. In `S/ex/group.ern`, `Leave(_)` in `first`, `second` (mutually recursive) and `third` (apart): lines 5 and 17 are reported, line 11 is not. I met it in `rail/block.ern` (`free`, `grant`, `held`).
- Fix: report the first error of each function of a group. Changes what a user sees.

**N4. An unknown type that a named module exports gets no help; an unknown constructor does.**
- Place: `ern build`, `[unknown-name]`.
- What is wrong: forgetting the module's name before a type is the slip I would make most. A first user meets it.
- Shown, `S/ex/slips2`: `export fn three(shape : Shape)` where `Shapes` exports `Shape` gives `other.ern:7:25: [unknown-name] unknown type Shape`, no help. `Shapes.area(Circle(1))` gives `unknown constructor Circle` with help ``write `Shapes.Circle` ``.
- Fix: where a module the file names exports a type of that name, add the help ``write `Shapes.Shape` ``. Changes what a user sees.

**N5. The fault that ends a supervisor's group is printed `faulted, restarted`, and the child never runs again.**
- Place: `ern run`'s fault line; the guide says so at `guide/language.md:2036`, §6.6.
- Quote: "The fault that made the supervisor give up is reported `faulted, restarted` as the others are. Yet the child that faulted runs nothing more".
- What is wrong: the line says what did not happen. A first user whose child faults in a loop reads `restarted` on the last line before the service is dead. The guide states the cost; the line is still false.
- Shown, `S/ex/sup.ern`, limit of 1: the second fault prints `the process <process.156> of Sup.visits:8 faulted, restarted: a negative amount`, then `the process <process.155> of Sup.group:6 faulted: supervisor restart limit reached`, and the next call answers `None`.
- Fix: print that fault as `faulted` alone. Changes what a user sees.

**N6. A missing `;` calls a module or a constructor "the type name".**
- Place: `ern build`, `[unexpected-token]`.
- Quote: "the type name `Io` cannot follow an expression".
- What is wrong: `Io` is a module and `Some` a constructor. The guide's §2.2 says an uppercase name is a type or a constructor, and §10 adds a module. A first user meets it at the first forgotten `;`.
- Shown, `S/ex/slips/nosemi.ern` and `nosemi2.ern`: `let x = 1` then `Io.println(...)` gives the quote; then `Some(x)` gives "the type name `Some` cannot follow an expression". A lowercase name gives "the name `send`".
- Fix: say "the name" for both cases. Changes a message's text.

**N7. The guide says `Option` and `Either` have four functions and "a `match` does the rest"; they have more.**
- Place: `guide/language.md:588`, §2.9.
- Quote: "each has `map`, `andThen`, `withDefault` and `forEach`, and a `match` does the rest".
- What is wrong: `:browse Option` lists `isSome` and `isNone`; `:browse Either` lists `isLeft`, `isRight`, `mapLeft`, `toOption` and `fromOption`. I wrote a `match` where `Option.isSome` would do, on the guide's word. A first user meets it.
- Shown: `:browse Option` and `:browse Either` in `ern shell`.
- Fix: name the others, or say "among others". Changes the guide only.

##### Matters of clarity

**N8. The README's first screen is written for an Erlang reader and opens on what Erlang lacks.**
- Place: `README.md:13-16`.
- Quote: "It exists for two things Erlang does not quite give" and "A module is not limited to two versions".
- What is wrong: I know another language, not Erlang. "node", "bare node", "port mapper", "mesh" and "kills the processes still running the oldest version" tell me nothing yet. The second bullet opens on Erlang's limit before Ernest's act. A first reader meets it.
- Fix: open each bullet on what Ernest does ("Every version of a module stays loaded beside the others"), and say in a clause that a node is a running program. Changes the README only.

**N9. The README's first session is followed by a sentence that makes its output doubtful.**
- Place: `README.md:51`.
- Quote: "Each input runs in a process of its own, so nothing promises that the `Inc` reaches the counter before the `Get`."
- What is wrong: the session prints `Some(5)`, and the text then says it might not. It gives no remedy. I ran the session against a bare `foo` on this machine and got `Some(5)`. A first reader is left uneasy at the first example.
- Fix: say what a reader does to be sure (ask again, or send both from one input in a block). Changes the README only.

**N10. "Build" means two things, and the two sentences read as a contradiction.**
- Place: `README.md:145` and `guide/language.md:2572`, `:3042`.
- Quote: "A clone is a development build, which connects only to nodes of the same build" against "Nodes of different builds connect".
- What is wrong: the first is a build of `ern`, the second a build of the program. The guide's §8 never names the development build. A reader working from a clone meets both.
- Fix: in the guide's §8, "builds of the program"; one clause for the development build. Changes the guide only.

**N11. The README and the guide disagree on what to read first.**
- Place: `README.md:82` and `guide/language.md:11`.
- Quote: "Read the tour first, then the guide." against "Nothing needs reading first."
- Fix: the guide says "The tour is the shorter start; this guide needs nothing read first". Changes the guide only.

**N12. Words of Ernest's relied on before the text says what they are.**
All in `guide/language.md`; a first reader meets each.
- `frame` and `trace`: used at `:151` (§1.2, "the trace of the fault") and `:1456-1462` (§5.4, "names each process's frame"). §6.3 at `:1823` is the first to explain a trace, and nowhere is a frame said to be a call in progress.
- `:processes`: exercise §4.8(c) at `:1283` asks what it shows. §5.4 at `:1456` is the first to say what it is.
- "top-level binding": used at `:149` and `:157`, defined at `:281`.
- `monitor`: `:851`, "as `monitor` does", with no pointer to §5.2.
- `Process.current()`: `:1575` points to §5.2, which never names it.
- `fault(...)`: in the code at `:1042`, explained 56 lines later.
- The `+` mark: `:855` speaks of "the `+` of §4.4" before the reader has seen one.
- `:711`, §3.3: "function, foreign value, address, reply or abstract type of another module", three chapters before any of them, with an example that needs §7.2's `Stack`.
- `.erc`: `README.md:117-118` uses it without a word.
- Fix: a clause at each first use, or a pointer. Changes the guide only.

**N13. Places where I was lost.**
All in `guide/language.md`.
- `:501`, §2.6: "The alternatives are tried in order, and the guard for each that matches until it holds, with that alternative's variables." I read it three times.
- `:707-713`, §3.3 *What is polymorphic*: the third and fifth bullets.
- `:769-771`, §3.4: the settling of an open effect variable, and `fn later() : () -> Unit receiving e` against `(() -> Unit) receiving e`. It needs §4 to mean anything.
- `:897-899`, §4.2: the three things that fix `n`; the `standIn` bullet.
- `:1564-1579`, §5.5 *Where the function runs*: the list of which process `self()` belongs to. In the second item, "just as they belong to the recipient in a wrap" has a "they" I could not place.
- `:2648`, §8.1: which `.erc` a node refuses. The message itself is clear: `ern run: build/main.erc holds Main, not Build.Main; remove it, or keep a build root outside the program's root` (`S/ex/railcopy`).
- Fix: an example at each, or move §3.3's bullets 3 and 5 and §3.4's last two paragraphs behind §4. Changes the guide only.

**N14. Claims in *Why Ernest* that open on another system before Ernest.**
- `guide/why.md:317`: the section *A restart keeps the address* opens "In OTP, a supervisor starts a new process in place of one that crashed, with a new pid."
- `guide/why.md:73`: "Erlang keeps two versions of a module. A third loads only once the oldest is purged".
- `guide/why.md:191`: "As Erlang sets the distribution up, it assumes a trusted network" stands before what a node of Ernest's does with its `ernest.conf`.
- Fix: turn each paragraph round. Changes the document only.

**N15. "Three forms" names two different triples.**
- Place: `guide/why.md:364-366` and `guide/language.md:2293-2299`.
- What is wrong: *Why Ernest* counts a requirement, an operations record and an abstract type. The guide's §7.3 counts a requirement, an operations record and a record of closures. A reader who comes from one to the other counts again.
- Fix: *Why Ernest* says "a requirement and an operations record, and beside them an abstract type". Changes the document only.

**N16. `module cycle` names the modules and no place.**
- Shown, `S/ex/slips2`: `ern build: module cycle: Other, Shapes`. No file, no line, no help. One who writes two modules that name each other meets it; that is an easy slip for a first user.
- Fix: name one reference of each module to the next, `shapes.ern:4 names Other`. Changes what a user sees.

**N17. An `Int` against a `Float` gets no help.**
- Shown, `S/ex/slips/intfloat.ern`: `n / 2.0` gives `[type-mismatch] both operands of `/` must have the same type: expected Int, found Float`. The guide's §2.1 names `Int.toFloat`; the message does not. A first user meets it.
- Fix: help ``convert with `Int.toFloat` ``. Changes what a user sees.

**N18. What I wanted and could not find in the guide.**
- How to make a list of numbers. `List.range` exists (`:browse List`); the guide never shows it.
- The line width `ern format` lays out to. It wrapped my lines at 100; §9.1 gives no figure.
- That `:doc` of a function prints worked examples. `:doc Test.reaches` was the best page I read, and §2.9 mentions only "the function's documentation".
- Every count I checked says what it counts (seventeen reserved words, six operators, four forms of `ern`, three limits, and the rest). No finding there.

##### Where the language made the program harder

**N19. A `Down` has no order with the dead process's own messages, so an event had to become a call.**
The board records where a train was last seen. A plain `send` of `Entered` could arrive after the train's `Down`. I made `Entered` carry a `Reply` and the train wait for it (`S/rail/rail/train.ern:35`, `board.ern` `follow`). The guide's §10 says Erlang's `'DOWN'` comes after the last message. This is a promise narrower than the host's, and it cost a field and a call for each move.

**N20. A callback or a statement that must be `Unit` takes three lines to drop a value.**
`Option.forEach(limit, fn(ms) = { let _ = Clock.alarm(ms, fn(_) = Overdue); Unit })` (`board.ern:25`). The guide's own `ask.ern` has the same three lines around a `spawn`. A form repeated at site after site.

**N21. A hole takes a name only.**
`"..." <> Io.show(reason) <> "..."` (`block.ern:70`) and `"\{file}: " <> Io.errorText(error)` (`main.ern:26`). The guide binds `let reasonText = Io.show(reason)` first, in several programs. I expected `\{Io.show(reason)}`; the message for it is good.

**N22. A check in an `Either` chain has no helper.**
`let _ <- if pace > 0 then Right(Unit) else Left("...")` (`timetable.ern:42`, and a `match` of the same kind at `:44`). I wanted `Either.require(condition, cause)` or the like. A helper that belongs in the library.

**N23. No `if` without `else`, for an effect.**
`if train.breaksIn == Some(block) then fault(...) else Unit;` (`train.ern`). The guide's pacing program has the same `else Unit`.

**N24. A type of another module is written with its module at every site.**
`Timetable.Train`, `Block.Msg`, `Board.Outcome` and `Train.Event` stand 14 times in four files. `use` shortens a module, never a type, but for the one case of N1. A module's main type stutters, `Order.Order` and `Stack.Stack`. I ended with `Timetable.Train` (a type) and `Train.run` (a module) side by side in `board.ern`.

**N25. `Leave(_)` is refused for a constructor with named fields.**
"Any" is `_` for a positional field and `()` for named ones: two ways to say one thing. The help told me the fix.

**N26. Asking "is it this constructor" of a constructor with fields takes a `match`.**
`match status.activity { Process.Calling() -> true | _ -> false }` (`block.ern:87`), where `== Process.Receiving` served for the nullary one.

##### Names I could not have predicted

- `Left` / `Right`: expected `Error` / `Ok`. The word does not say which side is the failure.
- `adapted`: expected `Address.adapt` or `Address.map`, a verb under `Address`, as `Address.call` is.
- `restarting`: expected `restart` or `Process.restarting`.
- `Io.errorText`: expected `Io.toString(error)`. §2.9's own rule says a conversion is a `toX` in the module of its argument.
- `Reason`'s `Unknown`: expected `AlreadyEnded`. My log line reads "ghost ended in it, Unknown".
- `Reason`'s `Returned`: expected `Finished`.
- `Down`: expected `Ended`. The word is Erlang's.
- `demonitor`: expected `unmonitor`.
- `List.size`: expected `List.length`. The rule of §2.9 explains it once read.
- `Test.ends`: expected `Test.waitForEnd`. It reads as a question.
- `Test.reaches`: expected `Test.waitUntil`. "Reaches" has no object.
- `Clock.alarm`: expected `Clock.after` or `Clock.timer`.
- `Tcp.give`: expected `Tcp.handOver`.
- `Process.live()`: expected `Process.all()`.
- `Supervisor.group`: expected `Supervisor.start`; it is the function the supervisor runs.
- `Fs`: expected `File`.
- `String.padEnd(text, width, pad)`: the name I guessed; I expected two arguments.

Guessed right without looking, more than twenty: `String.isEmpty`, `trim`, `startsWith`, `drop`, `split`, `lines`, `words`, `join`; `List.contains`, `unique`, `flatMap`, `filterMap`, `any`, `all`, `zip`, `drop`, `sortBy`; `Map.fromList`, `get`, `put`, `toList`, `size`; `Either.map`, `Either.fromOption`, `Option.forEach`. The rules of §2.9 work.

##### The mistakes I made as I wrote

1. A wrong expectation in my own test. `ern test`: `two trains head on: failed: expected Right([#("up", "down")]), got Right([#("up", "down"), #("down", "side")]), differing at character 23`. The code was right and the test wrong. The message told me.
2. `Asked(Leave(_))`: `[named-fields] Leave has named fields`, help ``write `Leave()` to match any Leave``. Told the fix. The second site was hidden (N3).
3. `Test.reaches` with one status: `[unknown-field] List(Process.Status) has no field queued`. No help; the type told me, and `:doc` the rest (N2).
4. `List.sort` over pairs holding my `Outcome`: `[missing-member] List.sort needs #(String, Outcome).compare, and Outcome has no compare`, help ``give Outcome a compare, `derives compare` on its declaration or `fn Outcome.compare` ``. Told a fix; I took `List.sortBy`.
5. `String.padEnd(train, 8)`: `[argument-count] String.padEnd takes 3 arguments, not 2`, help ``this one lacks `pad : String` ``. Told the fix.
6. `Option.forEach(limit, fn(ms) = Clock.alarm(...))`: `[type-mismatch] the argument does not fit Option.forEach: expected (Int) -> Unit, found (Int) -> Clock.Alarm receiving Own`, help `` `{ let _ = ...; Unit }` discards the value on purpose``. Told the fix.

`timetable.ern`, `train.ern` and `main.ern` but for `padEnd` built at the first try.

Slips of other languages, tried on purpose in `S/ex/slips`: braces for a body, `=>`, a missing `;`, a trailing `;`, a call in a hole, `+` on strings, `(1, 2)`. Also `fn(x) -> ...`, `x -> ...`, `return`, a `receive` without `receiving`, a missing case, `==` on addresses, an `if` without `else`, an `after` alone. Each message named the fix, but for N6's wording, N17, and the missing case, which names `Amber` and needs no more.

##### Things kept for a reason that has gone

- `guide/language.md:233`, §2.1: `Io.show` is explained twice in one paragraph ("Any other value is first bound as text" and "`Io.show` makes the text of any value"), and once before at `:124`. One is a copy.
- `guide/language.md:3801-3803`, §11 *The design*: two sentences that point to report §0 and to *Why Ernest*. It reads as a section kept for its number.
- `guide/why.md:364-366`: the triple of N15 reads as the list from before the guide's §7.3 had its table.
- `guide/language.md:1581`, §5.5 *Whatever arrives later is delivered through a wrap too*: it says again what §5.2 says of a wrap.

##### The program

- Path: `S/rail`. Run with `ern build --build-root build .` and `ern run build/main.erc`.
- 516 lines in five modules: `Main` (86), `Rail.Block` (139), `Rail.Board` (128), `Rail.Timetable` (115), `Rail.Train` (48). Laid out by `ern format`; `ern format --check .` exits 0.
- What it does: a single-track railway. `Timetable` parses a text of trains and routes and finds pairs that meet head on. A `Block` is a process that holds one train, keeps the replies of the trains waiting, and monitors its holder. A `Train` is a process that takes the next block before it gives up the one behind. The `Board` starts blocks and trains, follows each train, and answers how the day went.
- The fault on purpose: the freight train faults in `junction`. The block's monitor clears the block, the board's `Down` records the train lost, and the trains behind pass. A second: `--main headOn` runs two facing trains unchecked and ends in `Main.headOn faulted: deadlock` with five lines of waiting processes, exit 1. A third: `--main overdue` kills both at a `Clock.alarm`.
- Built: yes. Tests: `ern test build` printed `14 cases, 0 failed`, exit 0 (13 cases and one doc example). Ran: `ern run build/main.erc` printed `express arrived`, `freight lost in junction: freight broke down in junction`, `local   arrived`, exit 0.

##### What I read and ran

- Read whole: both briefs, `lengths.txt`, `terms.txt`, `README.md`, `guide/language.md` (all 3849 lines), `guide/why.md`, `guide/faq.md`.
- Read nothing of: the report, the tour, `guide/deployment.md`, `guide/style.md`, the log, the plan, any source, any other reader's work.
- Used of `ern`: `build`, `run`, `test`, `format`, `doc`, `config`, `stop`, and `shell` with `:help`, `:browse`, `:doc`, `:type`, `:processes`, on piped input.
- Exercises: ran §1.5, §2.11, §3.6 (the type), §4.8(c), §5.7(b), §6.7 and §8.10, and each agreed with §12. Did §4.8(a), (b), §5.7(a) and §7.4 by thought alone.
- Two nodes: ran §8.1's compute and the README's session against a bare `foo` on 127.0.0.1:28711, both as printed. Both nodes were stopped with `ern stop` and waited for by process number.
- Not tried: the terminal's keys (`Tab`, `Shift-Tab`, `C-c`, the history), §8.2's services, §8.4's move, §9.6's packages, sockets, foreign code.
- N5 I showed with a program built on purpose; N8 to N15 are readings, shown by the quotes alone.
- The clone is untouched (`git status` empty at `d44f8d42`). No process of mine remains.

### F: the first reader

#### Reader F: the changed paragraphs of the first reader's pages, 0.17.0

Every mark below is met by a first user who reads the page. Every fix changes the words of a page and nothing a program does. A matter of clarity has no program to show it, and I ran none. `CLONE` is `clone`, and every path is under it. The rules named are those of `docs/writing.md`.

Where I could not settle what a sentence means, the rewrite is my best guess and says so. The author must check such a rewrite against the fact.

##### Matters of clarity

###### Sentences whose meaning I could not settle

**F1.** `guide/language.md:3523`. "A module with no source under the source root, one of a package or of `--load-path`, is its compiled form's."
- Stopped me: the possessive has no noun, so I cannot tell what the module is. Two sentences on, "Where its source has changed" follows "A module with no source".
- Rule: keep the verb a verb; name the thing again.
- Rewrite (guess): "A module of a package or of `--load-path` has no source under the source root, and the shell takes it from its compiled form."

**F2.** `guide/language.md:3593`. "A user who may not write the installation gets the same line where each package is built, and nothing is built then."
- Stopped me: "where each package is built" and "nothing is built" read as a contradiction. The first "built" seems to mean "already built".
- Rule: name the thing by exactly what was meant.
- Rewrite (guess): "Where every package is already built, a user who may not write the installation gets the same line, and `ern install` builds nothing."

**F3.** `guide/language.md:3713`. "`ern unpack` run meanwhile takes the link away, since `lib` still holds the entry's archive, and unpacks 1.2.0 in its place."
- Stopped me: "meanwhile" has no two events to stand between. I also cannot see how the `since` clause explains that the link is taken away.
- Rule: old information first; one idea to a sentence.
- Rewrite (guess): "Where `ern unpack` is run before 1.3.0 is released, it takes the link away and unpacks 1.2.0 where the link stood, since `lib` still holds the entry's archive."

**F4.** `guide/language.md:3788`. "The runtime sends the `Down` itself, which serves across restarts in place and across nodes alike (§5.2)."
- Stopped me: I cannot tell what "which" is, the `Down` or the fact that the runtime sends it, nor what it serves.
- Rule: name the thing again.
- Rewrite (guess): "The runtime itself sends the `Down`, and that one way serves across restarts in place and across nodes alike (§5.2)."

**F5.** `examples/mandelbrot.ern:21`. "Each binding is a constant, which crosses with its form, so it has its value on the peer (report §8.7)."
- Stopped me: I do not know what a constant's "form" is, and "it has its value" points twice.
- Rule: name the thing again; no word that only sounds good.
- Rewrite (guess): "Each binding is a constant. A constant crosses as it is written, so the binding has its value on the peer (report §8.7)."

**F6.** `guide/language.md:588`. "With the identity, `List.flatMap(lists, fn(list) = list)`, it joins a list of lists, after a `tryMap` as after a `map`; no type has a `flatten`."
- Stopped me: "it" is two clauses from `flatMap`, and I could not place "after a `tryMap` as after a `map`".
- Rule: name the thing again; one idea to a sentence.
- Rewrite (guess): "`List.flatMap(lists, fn(list) = list)`, a `flatMap` with the identity function, joins a list of lists, whether a `tryMap` or a `map` made them. No type has a `flatten`."

###### Sentences read twice, the language guide

**F7.** `guide/language.md:501`. "The alternatives are tried in order, and the guard for each that matches until it holds, with that alternative's variables."
- Stopped me: the second clause has no verb.
- Rule: the action is the verb; normal word order.
- Rewrite: "The alternatives are tried in order. The guard is evaluated for each alternative that matches, with that alternative's variables, until the guard holds."

**F8.** `guide/language.md:501`. "A guard that is `false` for every alternative that matches passes to the next clause, and a guard that faults makes the process fault."
- Stopped me: "matches passes" puts two verbs together, and the guard is not what passes.
- Rule: the actor is the subject.
- Rewrite: "Where the guard is `false` for every alternative that matches, the next clause is tried, and a guard that faults makes the process fault."

**F9.** `guide/language.md:1420`. "A caller that must know which watches the callee from its spawn, and on `None` kills it and reads its one `Down`."
- Stopped me: "know which watches" reads as one phrase. "From its spawn" hides a verb, and "it" and "its" follow.
- Rule: keep the verb a verb; name the thing again.
- Rewrite: "A caller that must know which of the two happened monitors the callee from the moment the callee is spawned. On `None` the caller kills the callee and reads the callee's one `Down`."

**F10.** `guide/language.md:1452`. "The form ends the callee, which is right where no answer forfeits it, as a referee forfeits a player too slow to move."
- Stopped me: "the form" names nothing I had met. "No answer" is the actor of "forfeits", and "it" could be the callee or the form.
- Rule: the actor is the subject; name the thing again.
- Rewrite: "The code above kills a callee that does not answer in time. That is right where such a callee has forfeited, as a referee forfeits a player too slow to move."

**F11.** `guide/language.md:1427`, the doc comment in the same example. "The move, or why none came: a bot spawned by `spawnMonitored(bot, BotEnded)` is killed when no answer comes in time, which does nothing to one that has ended, and its one `Down` says which."
- Stopped me: 38 words. The first "which" is the kill and the last "which" is a choice never named.
- Rule: one idea to a sentence.
- Rewrite: "The move, or why none came. A bot spawned by `spawnMonitored(bot, BotEnded)` is killed when no answer comes in time. A kill does nothing to a bot that has ended, so the bot's one `Down` says whether it was too slow or had ended."

**F12.** `guide/language.md:1368`. "So a look with `after 0` can miss an end that has happened."
- Stopped me: "So" follows from the sentence two back, the one on a `Down` having no order, and not from the sentence before it. "A look" is not a term I had met.
- Rule: old information first; name the thing.
- Rewrite: "A `receive` with `after 0` can therefore miss an end that has happened." It reads best straight after the sentence that ends "(report §6.9)".

**F13.** `guide/language.md:1368`. "Whether a process still stands is asked by a call to it, and whether a supervisor's group stands by a call to the child that faulted (§6.6)."
- Stopped me: no actor. The second clause drops its verb and reads "stands by a call".
- Rule: the actor is the subject and the action is the verb.
- Rewrite: "A program asks whether a process still stands by calling it. It asks whether a supervisor's group still stands by calling the child that faulted (§6.6)."

**F14.** `guide/language.md:2133`. "**A `use` reaches the type of its name.**"
- Stopped me: "its name" could be the name of the `use`, of the module or of the type.
- Rule: a heading says what its section holds.
- Rewrite: "**A `use` also reaches the type that its target names.**"

**F15.** `guide/language.md:2133`. "Where `shop.ern` exports a type `Order`, `use Shop.Order` reaches that type too: `Order` alone in a type, `let order : Order`, names `Shop.Order`, unless the module declares an `Order` of its own."
- Stopped me: "a type" is first a declared type and then a place where a type is written. "The module" could be `shop.ern` or the module with the `use`.
- Rule: one idea to a sentence; name the thing by exactly what was meant.
- Rewrite: "Where `shop.ern` exports a type `Order`, `use Shop.Order` reaches that type too. `Order` alone where a type is written, as in `let order : Order`, then names `Shop.Order`, unless the module with the `use` declares an `Order` of its own."

**F16.** `guide/language.md:2133`. "Where the prelude has a type of the name too, `Unit` alone is an error. Under `use Game.Unit`, where `game.ern` exports `type Unit`, the two are written `Prelude.Unit` and `Game.Unit` (report §4.2)."
- Stopped me: `Unit` arrives a sentence before the example that sets it up. "The name" and "the two" point back.
- Rule: old information first; name the thing again.
- Rewrite: "The prelude may have a type of the same name. Under `use Game.Unit`, where `game.ern` exports `type Unit`, `Unit` alone is an error, and the two types are written `Prelude.Unit` and `Game.Unit` (report §4.2)."

**F17.** `guide/language.md:2131`. "Under `use Shop.Order`, an `Order` that is the first segment of a qualified name names `Shop.Order`, throughout the module. A `use` names the module and none of its names, so `parse` alone names nothing of `Shop.Order`."
- Stopped me: "name" is noun and verb six times in two sentences, with "name names" and "names ... none of its names".
- Rule: keep the verb a verb; normal word order.
- Rewrite: "Under `use Shop.Order`, `Order` as the first segment of a qualified name means `Shop.Order`, throughout the module. A `use` brings in the module and nothing that the module declares, so `parse` alone means nothing of `Shop.Order`."

**F18.** `guide/language.md:2129`. "The whole name is what Ernest prints: `Io.show` writes a constructor whole, and so do a trace and a site (report §4.2, Appendix E.1)."
- Stopped me: "so do" says that a trace and a site write a constructor.
- Rule: name the thing again.
- Rewrite: "The whole name is what Ernest prints: `Io.show` writes a constructor's name whole, and a trace and a site write their names whole too (report §4.2, Appendix E.1)."

**F19.** `guide/language.md:2129`. "A form between the two is an error whose help writes the shortest: `Store.Order.name` in `shop/store/cart.ern`, where `Order.name` names the same function."
- Stopped me: "the two" and "the shortest" both point back.
- Rule: name the thing again.
- Rewrite: "A form between the shortest and the whole is an error, and its help writes the shortest form: `Store.Order.name` in `shop/store/cart.ern`, where `Order.name` names the same function."

**F20.** `guide/language.md:2127`. "The farther namespace is reached only by a longer name, whose first segment stands above the nearer one."
- Stopped me: "one" could be a namespace or a segment.
- Rule: name the thing again.
- Rewrite: "... whose first segment stands above the nearer namespace."

**F21.** `guide/language.md:2648`. "Such an `.erc` was built from another source root (the deployment guide's §1.3), so `square.ern` is built in a new directory."
- Stopped me: "so" skips a step. The reader must work out that the directory used so far holds such `.erc` files.
- Rule: old information first.
- Rewrite: "Such an `.erc` was built from another source root (the deployment guide's §1.3). The directory of §7.1 holds such files, so `square.ern` is built in a new directory." The middle clause is the step I had to supply, and the author must check it.

**F22.** `guide/language.md:2648`. "A node run from an `.erc` built beside its source, with a build root beneath it, is refused."
- Stopped me: "it" could be the `.erc`, the source or the node.
- Rule: name the thing again.
- Rewrite (guess): "A node is refused where it runs from an `.erc` built beside its source and a build root stands beneath that source's directory."

**F23.** `guide/language.md:3475`. "A module is compiled again only where report §11.1 says, as when its source changed, or an *interface* it uses, what a module exports with its types."
- Stopped me: the second example has lost its verb, and a gloss hangs on it.
- Rule: one idea to a sentence; a gloss alone is a definition.
- Rewrite: "A module is compiled again only where report §11.1 says, as when its source changed or an *interface* it uses changed. An interface is what a module exports, with its types."

**F24.** `guide/language.md:3335`. "Bytes known as the program is written, a test's vector or a key printed in hexadecimal, are one `int` segment, four bits to a digit: `<<0xa546e36b_f0527c9d:size(64)>>` is those eight bytes."
- Stopped me: "known as" reads as "called". The two examples stand with no "such as" and read as the whole list. Bytes "are" a segment.
- Rule: a gloss alone is a definition; the action is the verb.
- Rewrite: "Bytes that are known when the program is written, such as a test's vector or a key printed in hexadecimal, are written as one `int` segment, four bits to a digit: `<<0xa546e36b_f0527c9d:size(64)>>` is those eight bytes."

**F25.** `guide/language.md:3335`. "A size too large puts zero bytes in front, so the digits are counted."
- Stopped me: no actor. It reads as something the compiler does.
- Rule: the actor is the subject.
- Rewrite: "A size too large puts zero bytes in front, so count the digits."

**F26.** `guide/language.md:1575`. "A function that only makes the message, as `halves`'s does, meets none of what follows."
- Stopped me: a possessive with no noun, and "what follows" is vague.
- Rule: one possessive to a phrase; name the thing.
- Rewrite: "A function that only makes the message, as the function in `halves` does, meets none of the rules below."

**F27.** `guide/language.md:1575`. "In the function, `self()`, `Process.current()`, the calling process as a `Process` (§5.2), and `monitor` belong to one process, which also owns what the function opens (report §6.5):"
- Stopped me: the gloss of `Process.current()` reads as a third item of the list.
- Rule: a gloss alone is a definition.
- Rewrite: "`Process.current()` answers the calling process as a `Process` (§5.2). In the function, `self()`, `Process.current()` and `monitor` belong to one process, which also owns what the function opens (report §6.5):"

**F28.** `guide/language.md:3705`. "The build compares the numbers alone, so it refuses the link until the entry names them, and the entry never holds `-dev`:"
- Stopped me: three ideas, and "them" points back.
- Rule: one idea to a sentence.
- Rewrite: "The build compares the numbers alone. It therefore refuses the link until the entry names the numbers in the checkout's `VERSION`. The entry never holds `-dev`:"

**F29.** `guide/language.md:3703`. "A shell's session takes it from there at its next `:reload` (§9.3)."
- Stopped me: "it", "there" and "its" all point back.
- Rule: name the thing again.
- Rewrite: "A shell's session takes the edit from the checkout's `build` at the session's next `:reload` (§9.3)."

**F30.** `guide/language.md:3731`. "An archive is a release's, and `ern unpack` and `ern install` refuse one whose `VERSION` holds `-dev`."
- Stopped me: a possessive with no noun.
- Rule: one possessive to a phrase.
- Rewrite: "An archive belongs to a release, and `ern unpack` and `ern install` refuse an archive whose `VERSION` holds `-dev`."

**F31.** `guide/language.md:3679`. "Started elsewhere, or below the package's own directory, in its `examples` or its `src`, a job refuses a path that stands in the package:"
- Stopped me: the participle opens the sentence before its subject, and four commas follow. "Elsewhere" has no "here" before it.
- Rule: the actor is the subject; normal word order.
- Rewrite: "A job started in another directory refuses a path that stands in the package. So does a job started below the package's own directory, in its `examples` or its `src`:"

**F32.** `guide/language.md:595`. "It does find the line feed of a carriage return and line feed, so `String.split(text, "\n")` cuts a text from Windows into lines that each keep their `\r`, which `String.lines` drops."
- Stopped me: 31 words and three ideas. "Does" answers a point the page has not made, that the pair is one letter.
- Rule: one idea to a sentence.
- Rewrite: "A search does find the line feed of a carriage return and line feed. So `String.split(text, "\n")` cuts a text from Windows into lines that each keep their `\r`. `String.lines` drops that `\r`."

**F33.** `guide/language.md:1464`. "An input that ran, as a loop that never ends does, is named by the frame it ran in, `Killed, in Loops.collatz:4`."
- Stopped me: every input ran. The contrast with "left waiting" is left unsaid.
- Rule: name the thing by exactly what was meant.
- Rewrite: "An input that was running and not waiting, such as a loop that never ends, is named by the frame it ran in, `Killed, in Loops.collatz:4`."

**F34.** `guide/language.md:1462`, the paragraph. "[`examples/philosophers.ern`] writes this line for its five philosophers, each waiting on a fork: ..."
- Stopped me: the paragraph grew. "This line" now follows the new sentence on `, 3 messages queued`, and the line shown has none queued. The paragraph also has two counts, "the count of its group" and "their count".
- Rule: rereading.
- Rewrite: "[`examples/philosophers.ern`] writes such a line of waiting processes for its five philosophers, each waiting on a fork: ..."

**F35.** `guide/language.md:1825`. "Where the stack is deeper than the host keeps, the trace is its twelve innermost lines and the count (report Appendix E.21)."
- Stopped me: "deeper than the host keeps" lacks its object, and "the count" is three clauses back.
- Rule: name the thing again.
- Rewrite: "Where the stack holds more frames than the host keeps, the trace is the twelve innermost lines and the line that counts the frames left out (report Appendix E.21)."

**F36.** `guide/language.md:3205`. "A node makes one load at a time, and a load that a binding asks for is part of the load that evaluates the binding, undone with it where that load fails (report Appendix E.28)."
- Stopped me: 35 words, "load" four times, then "it" and "that load".
- Rule: one idea to a sentence.
- Rewrite: "A node makes one load at a time. A load that a binding asks for is part of the load that evaluates the binding. Where the outer load fails, the inner load is undone with it (report Appendix E.28)."

**F37.** `guide/language.md:2199`. "Where the cause holds what the test cannot know, such as the host's own words in a foreign function's fault, `Test.faultsWith(run, check)` passes the cause to `check` in its place: ..."
- Stopped me: "in its place" has nothing to stand in place of.
- Rule: name the thing again.
- Rewrite: "... `Test.faultsWith(run, check)` takes a function `check` where `Test.faults` takes `cause`, and passes the cause to `check`: ..."

**F38.** `guide/language.md:3507`. "...and the peer writes the reason on its standard error too, with `here` for the peer."
- Stopped me: the tail is too short to read once.
- Rule: one idea to a sentence.
- Rewrite: "The peer writes the reason on its standard error too, and its line says `here` where the answer says `on the peer foo`."

**F39.** `guide/language.md:565`, the paragraph. "An `Option` step is made an `Either` step first, by `Either.fromOption`."
- Stopped me: the sentence was added after the one on `List.tryMap`, and "first" has nothing to come before.
- Rule: rereading.
- Rewrite (guess): put it second in the paragraph, as "An `Option` step in an `Either` chain is first made an `Either` step, by `Either.fromOption`."

**F40.** `guide/language.md:893`. "So does a hangup signal, for a program run without `--config-dir`, a node's configuration directory (§8.1)."
- Stopped me: the gloss calls an option a directory, and it reads as a second thing the program runs without.
- Rule: a gloss alone is a definition.
- Rewrite: "So does a hangup signal, for a program run without `--config-dir`, the option that names a node's configuration directory (§8.1)."

**F41.** `guide/language.md:855`. "The `Address(m)` shows that `m` is never none, and a printed type puts no other mark on `m`, such as the `+` of §4.4."
- Stopped me: "no other mark, such as" gives an example of what is absent, and `+` is three sections ahead.
- Rule: old information first.
- Rewrite: "The `Address(m)` shows that `m` is never none. A printed type puts no other mark on `m`. §4.4 shows such a mark, `+`."

**F42.** `guide/language.md:157`. "The words on the `ern shell` line belong to the shell, and in the shell `Os.arguments` is the empty list, but in a shell attached to a running node (§9.2) it is the node's."
- Stopped me: three clauses and a closing possessive with no noun.
- Rule: one idea to a sentence; avoid "that of".
- Rewrite: "The words on the `ern shell` line belong to the shell, and in the shell `Os.arguments` is the empty list. In a shell attached to a running node (§9.2), `Os.arguments` holds the node's arguments."

**F43.** `guide/language.md:275`. "Other words are reserved only where they stand, and are names everywhere else: `alias`, `use`, `derives`, `needs` and `receiving`."
- Stopped me: every word stands somewhere, so "where they stand" limits nothing.
- Rule: no word that only sounds good.
- Rewrite: "Other words are reserved only in the one place where the grammar reads each, and are names everywhere else: ..."

**F44.** `guide/language.md:2740`. "A program that picks a peer as soon as it starts begins by asking each peer that its configuration lists."
- Stopped me: "starts begins".
- Rule: normal word order.
- Rewrite: "A program that picks a peer as soon as the program starts first asks each peer that its configuration lists."

**F45.** `guide/language.md:2840`. "Without it the desk prints `no store: not listed` as it did with no `--config-dir`, since a find of a service that `services` does not list answers `Io.NotListed`."
- Stopped me: two different "it", and "a find" hides a verb.
- Rule: keep the verb a verb; name the thing again.
- Rewrite: "Without that line the desk prints `no store: not listed`, as it did with no `--config-dir`, since `Peer.find` answers `Io.NotListed` for a service that `services` does not list."

**F46.** `guide/language.md:1613`. "A process that must go on taking messages while input may come has a process of its own read the input."
- Stopped me: "has a process of its own" reads as possession until "read" arrives.
- Rule: normal word order.
- Rewrite: "Where a process must go on taking messages while input may come, a second process reads the input for it."

**F47.** `guide/language.md:1650`. "Input that comes faster than `talk` takes it would then all wait in the mailbox, and every `Said` would wait behind that input."
- Stopped me: "takes it would then all wait".
- Rule: normal word order.
- Rewrite: "Where input comes faster than `talk` takes it, all that input would wait in the mailbox, and every `Said` would wait behind it."

**F48.** `guide/language.md:2232`. "`ern doc` and `:doc` write a parameter taken apart, `Stack(items)`, as `_`, and `Stack(items) as stack` names it `stack` there."
- Stopped me: "it" and "there".
- Rule: name the thing again.
- Rewrite: "`ern doc` and `:doc` write a parameter taken apart, `Stack(items)`, as `_`. Where the parameter is `Stack(items) as stack`, they write `stack`."

**F49.** `guide/language.md:3823`. "`:processes` shows the `Reset` still waiting: the counter's line ends `receiving in $Session1.count:1, 1 message queued` and its bytes, for a counter declared at the prompt."
- Stopped me: the condition comes last, after "and its bytes".
- Rule: old information first.
- Rewrite: "`:processes` shows the `Reset` still waiting. For a counter declared at the prompt, the counter's line ends `receiving in $Session1.count:1, 1 message queued`, and then its bytes."

**F50.** Smaller marks in the language guide, each a pointer or a possessive.
- `:713`. "`fn(n : Int)` states that type." "That type" is now two sentences from its noun. Rewrite: "Writing the lambda as `fn(n : Int)` states the type."
- `:1283`. "What does the shell's `:processes` show of the counter after it?" Rewrite: "... after the `Reset` is sent?"
- `:1456`. "...the callee of each call and how long it has waited..." "It" is the call or the process. Rewrite: "... and how long that call has waited".
- `:1815`. "A fault's line names the process as `Io.show` writes it, then its spawn site, as a `Down`'s `site` gives it, and then the cause." Two "it" with two referents. Rewrite: "A fault's line names the process as `Io.show` writes a process, then the spawn site as a `Down`'s `site` gives it, and then the cause."
- `:2125`. "...and the code inside by its plain name or that whole name." Rewrite: "... and the code inside as `parse` or as `Shop.Order.parse`."
- `:2646`. "`foo`'s terminal then says `Terminated`, the word a command shell uses for a job that the termination signal ended, with status 143 ..." The status hangs. Rewrite: "`foo` ends with status 143, and its terminal says `Terminated`, the word a command shell uses for a job that the termination signal ended ..."
- `:3509`. "A `use` at the prompt is the session's." Rewrite: "A `use` at the prompt belongs to the session."
- `:3513`. "`Tab` completes a word by its prefix or by the first letters of its words ..." A word has words. Rewrite: "... or by the first letters of the words in a name ..."
- `:3829`. "...and job 2's wait takes it for its own worker's." Rewrite: "... takes that `Down` for the `Down` of its own worker."

###### The deployment guide

**F51.** `guide/deployment.md:186`, the whole new paragraph. Each of its four sentences took two readings.
- "That line, the refusal for a key no peer has and the refusal of a certificate that names another host are said the first time at once." A subject of 22 words, then "the first time at once". Rule: the actor is the subject; normal word order. Rewrite: "A node writes three lines at once the first time each happens: that line, the refusal for a key no peer has, and the refusal of a certificate that names another host."
- "Of those that come in the 60 seconds after, the node says only how many, in one line as they end, such as `41 more nodes were refused: no peer has their key`." "Those" and "they" point back, and I cannot tell what ends. Rule: name the thing again. Rewrite (guess): "For the same event in the next 60 seconds, the node writes only the count, in one line when the 60 seconds end, such as `41 more nodes were refused: no peer has their key`."
- "The first after that is said at once again, and each of the three has its own count (report §12.5)." Rewrite: "The first one after those 60 seconds is written at once again. Each of the three lines has its own count (report §12.5)."
- "A node that dialed says its own refusal of the node that answered at each dial." "At each dial" hangs on "answered". Rule: normal word order. Rewrite: "At every dial, a node that dialed writes its refusal of the node that answered."

**F52.** `guide/deployment.md:184`. "One that comes while it holds 128 is taken, and the one that has waited longest is closed. The node says the first it closes, `a connection from 10.0.0.7:53114 was closed: 128 connections wait to shake hands` (report §12.5)."
- Stopped me: "one", "it" and "the one", then "says the first it closes".
- Rule: name the thing again; the actor is the subject.
- Rewrite: "A connection that comes while the node holds 128 is taken, and the node closes the connection that has waited longest. For the first connection it closes, the node writes `a connection from 10.0.0.7:53114 was closed: 128 connections wait to shake hands` (report §12.5)."

**F53.** `guide/deployment.md:174`. "Two nodes that list each other are open to each other, so a shell that attaches to a service's node is open to that node (section 5). It therefore runs as the service's user, from a directory of that user's own, and holds nothing the service cannot reach already."
- Stopped me: "open to" is used as a term and never said to mean "may run anything on". "It" follows a sentence whose subject is two nodes and whose last noun is a node.
- Rule: a gloss alone is a definition; name the thing again.
- Rewrite: "Two nodes that list each other may each run anything on the other, so the node of a service may run anything in a shell that attaches to it (section 5). The shell therefore runs as the service's user, from a directory of that user's own, and holds nothing the service cannot reach already." Line 286 uses "open to its node" the same way.

**F54.** `guide/deployment.md:286`. "Where `b` runs as a service's user, the shell runs as that user, from a directory of that user's own, as section 2.1 says, and no password or key of another account is typed at its prompt."
- Stopped me: 37 words and two ideas, the second a passive with no actor.
- Rule: one idea to a sentence.
- Rewrite: "Where `b` runs as a service's user, the shell runs as that user, from a directory of that user's own, as section 2.1 says. Type no password or key of another account at the shell's prompt."

**F55.** `guide/deployment.md:148`. "A program started from another directory is given the directory of its manifest with `--package-dir /srv/counter`, and `ern run` refuses it without (the language guide's §9.6, report §11.2)."
- Stopped me: "without" has no object.
- Rule: name the thing again.
- Rewrite: "... with `--package-dir /srv/counter`, and `ern run` refuses the program where the option is missing (the language guide's §9.6, report §11.2)."

**F56.** `guide/deployment.md:377`. "For a peer lost before its process told, the tool waits five seconds and writes `c: no word of the move`."
- Stopped me: "told" has no object.
- Rule: keep the verb a verb, whole.
- Rewrite: "For a peer that is lost before its process has told the tool how many it moved, the tool waits five seconds and writes `c: no word of the move`."

**F57.** `guide/deployment.md:278`. "In `Io.NotLoaded(text)`, `text` holds the words after `was not loaded:`, with the peer named where its line says `here`: `the binding Q has no value on the peer b`."
- Stopped me: "its line" has no owner in the sentence.
- Rule: name the thing again.
- Rewrite: "In `Io.NotLoaded(text)`, `text` holds the words after `was not loaded:`. Where the peer's line says `here`, `text` names the peer: `the binding Q has no value on the peer b`."

**F58.** `guide/deployment.md:325`. "...where no connection opens or it is lost before the session starts;"
- Stopped me: "it" points to "no connection".
- Rule: name the thing again.
- Rewrite: "where no connection opens, or the connection is lost before the session starts;"

**F59.** The new rows of section 7's table.
- `:396`. "A line comes once, and again for another reason or after `b` has connected since." "Since" hangs. Rewrite: "The node writes the line once. It writes the line again for another reason, or once `b` has connected in between."
- `:397`. "`b` ended the connection before it stood, as `b` does where it does not list this node's key, and `b`'s standard error says why." "It" is first the connection and then `b`, and a connection that "stood" is new to me. Rewrite: "`b` ended the connection before the connection was up. `b` does so where `b` does not list this node's key, and `b`'s standard error says why."
- `:402`. "...and the node there holds a key this node's `peers` does not list, as where `b`'s directory was made again." Rewrite: "..., as happens after `b`'s directory was made again."
- `:412`. "In the 60 seconds after the line above, the node closed 41 more waiting connections for later ones." Rewrite: "... closed 41 more waiting connections to take later connections."

###### The README, the questions, *Why Ernest* and the tour

**F60.** `README.md:51`. "`Peer.spawn` waits up to `5000` milliseconds for `foo` and returns the address in a `Right`, or the reason it could not in a `Left`, and `let far <-` binds the address."
- Stopped me: "it could not" lacks its verb, and the sentence holds three ideas.
- Rule: one idea to a sentence.
- Rewrite: "`Peer.spawn` waits up to `5000` milliseconds for `foo`. It returns the address in a `Right`, or the reason it could not spawn in a `Left`, and `let far <-` binds the address."

**F61.** `README.md:51`. "`Address.call` makes a `Reply`, gives it to `Counter.Get`, sends the request and waits up to `1000` milliseconds for the answer, a `Some`, or `None` where none comes."
- Stopped me: four verbs, then two appositions, then "`None` where none".
- Rule: one idea to a sentence.
- Rewrite: "`Address.call` makes a `Reply`, gives it to `Counter.Get`, sends the request and waits up to `1000` milliseconds for the answer. It returns the answer in a `Some`, or `None` where no answer comes."

**F62.** `guide/faq.md:49`. "A process may wait in a `receive` for one message, a credit say, while others fill its mailbox. If a full mailbox held back a sender, it would hold back the sender of the credit too, and both would wait for good."
- Stopped me: "others" could be messages or processes, and "both" names no two.
- Rule: name the thing again.
- Rewrite: "A process may wait in a `receive` for one message, a credit say, while other messages fill its mailbox. If a full mailbox held back a sender, that mailbox would hold back the sender of the credit too, and the process and the sender of the credit would both wait for good."

**F63.** `guide/faq.md:125`. "- It names each at the version the program is built with."
- Stopped me: a list item that points twice into the item above.
- Rule: parallel items are a list; name the thing again.
- Rewrite: "- The manifest names each package at the version the program is built with."

**F64.** `guide/faq.md:19`. "Ernest's `use` is Gleam's `import`: `use Shop.Order` lets `Order.parse` name `Shop.Order.parse`, and brings no name in unqualified."
- Stopped me: "brings no name in unqualified".
- Rule: normal word order.
- Rewrite: "... and brings in no unqualified name."

**F65.** `guide/why.md:311`. "A send and its receive took 98 nanoseconds where the host's took 88, and an `Address.call` 1.5 microseconds where a call made as `gen_server:call` makes one took 0.9."
- Stopped me: the second clause has no verb until "makes one took".
- Rule: one idea to a sentence; normal word order.
- Rewrite: "A send and its receive took 98 nanoseconds where the host's took 88. An `Address.call` took 1.5 microseconds, and a call made the way `gen_server:call` makes one took 0.9."

**F66.** `guide/why.md:311`. "A `foreign fn` took 6.4 to 34 nanoseconds by the type of the result it checks, `Int` to `Option(Int)`, where the host's call took 6.3."
- Stopped me: two ranges, which the reader must pair.
- Rule: one idea to a sentence.
- Rewrite: "A `foreign fn` took from 6.4 nanoseconds where the result it checks is an `Int` to 34 where it is an `Option(Int)`, and the host's call took 6.3."

**F67.** `guide/why.md:311`, the paragraph. It stands under *A deadlock of the whole program is found* and opens on the counted spawn and monitor, the cost of that claim. Its last two sentences measure a send, a call and a `foreign fn`, and nothing says what they have to do with a deadlock. Rule: rereading. A fix is the author's, since I may not recut. At the least, a sentence should open the three with what they measure.

**F68.** `guide/why.md:358`. "A process that must know asks with `monitorRestarts`, which is told of each restart."
- Stopped me: after the split, the sentence before is about a `None`, so "must know" reads as "must know whether the `None` was a timeout".
- Rule: name the thing again.
- Rewrite: "A process that must know of a restart asks with `monitorRestarts`, which is told of each restart."

**F69.** `guide/why.md:358`. "And a restart waits for each peer whose process monitors or calls the process, so a silent peer holds the restart until the peer is lost (the deployment guide's §2.3)."
- Stopped me: "whose process monitors or calls the process".
- Rule: name the thing again.
- Rewrite: "And a restart waits for each peer that has a process monitoring or calling the restarted process, so a silent peer holds the restart until that peer is lost (the deployment guide's §2.3)."

**F70.** `guide/why.md:366`. "The second form follows it here, an *operations record*, a record of functions as Gleam writes one. Last comes an *abstract type*, which keeps a type's representation to its module as Gleam's opaque type does; another module compares its values only where the type's declaration ends in `derives equality` or `derives compare`."
- Stopped me: "follows it here" has two pointers. The second sentence is 35 words with two ideas across a semicolon.
- Rule: name the thing again; one idea to a sentence.
- Rewrite: "The second form shown here is an *operations record*, a record of functions as Gleam writes one. The last is an *abstract type*, which keeps a type's representation to its module as Gleam's opaque type does. Another module compares an abstract type's values only where the type's declaration ends in `derives equality` or `derives compare`."

**F71.** `guide/why.md:191`. "As Erlang sets the distribution up, it assumes a trusted network: ..."
- Stopped me: "As" reads as "while", and "it" could be Erlang.
- Rule: the actor is the subject.
- Rewrite: "The distribution as Erlang sets it up assumes a trusted network: ..."

**F72.** `tour/README.md:337`. "That is the requirement of *Why Ernest*'s claim *Little else*."
- Stopped me: it reads as "what the claim requires".
- Rule: name the thing by exactly what was meant.
- Rewrite: "That is a *requirement*, which *Why Ernest* shows under its claim *Little else*."

**F73.** `tour/README.md:527`. "That is *Why Ernest*'s claim *The mailbox in the function's type*, whose check holds for what the host answers too."
- Stopped me: a claim has no check.
- Rule: name the thing again.
- Rewrite: "That is *Why Ernest*'s claim *The mailbox in the function's type*. The check behind that claim holds for what the host answers too."

**F74.** `tour/README.md:664`. "Its send dials `foo`, which no longer listens, and the shell says so once (the deployment guide's §7)."
- Stopped me: "its" could be `Counter.apply` or `inc`, and "says so" names no line.
- Rule: name the thing again.
- Rewrite: "The send of that message dials `foo`, which no longer listens, and the shell writes `the peer foo was not reached: connection refused` once (the deployment guide's §7)."

**F75.** `tour/README.md:235`. "The fault is reported as the counter meets it, with the process, the input that spawned it and the place it faulted."
- Stopped me: three "it" with two referents.
- Rule: name the thing again.
- Rewrite: "The fault is reported as the counter meets it. The report names the process, the input that spawned the process and the place where the process faulted."

###### The examples

**F76.** `examples/README.md:40`. "It refuses one that holds a module its path does not name, as `upgrade/v1/counter.erc` holds `Counter` and not `Upgrade.V1.Counter` (report §8.7, §11.2)."
- Stopped me: "it", "one" and "its" have three owners.
- Rule: name the thing again.
- Rewrite: "A node refuses a compiled file whose module is not the one the file's path names: `upgrade/v1/counter.erc` holds `Counter` and not `Upgrade.V1.Counter` (report §8.7, §11.2)."
- The paragraph: three doc blocks say "the README says why". The README gives the instruction, "The other three build into `build/`", and then the mechanism, with no word that joins them. Rule: a reason and its result are one idea. The join is the author's to write.

**F77.** `examples/services.ern:32` and `examples/sharded_store.ern:25`. "A process of its own reads the lines."
- Stopped me: "its own" has no owner, and "the lines" are new to the bullet.
- Rule: old information first; name the thing.
- Rewrite: "A separate process reads the lines of input."

**F78.** `examples/services.ern:57`. "The line of the restart may come after the line below it, since `main` reads the restart only once it waits for a line."
- Stopped me: a line that comes after the line below it.
- Rule: name the thing again.
- Rewrite: "The line `the store restarted, and holds apples 0` may come after `apples: 0`, the line shown below it, since `main` reads the restart only once it waits for a line."

**F79.** `examples/mandelbrot.ern:25`. "Where the node lists no peer, as without `--config-dir`, the compute answers `Left(NotListed)`, and where no peer has told the node how busy it is, `Left(Unreachable)`."
- Stopped me: "it" sits next to "the node" and means the peer, and the second clause has no verb.
- Rule: name the thing again.
- Rewrite: "Where the node lists no peer, as without `--config-dir`, the compute answers `Left(NotListed)`. Where no peer has told the node how busy that peer is, the compute answers `Left(Unreachable)`."

**F80.** `examples/philosophers.ern:9`. "A neighbor holds each right fork as a left fork, every philosopher waits, and nothing can go on."
- Stopped me: one neighbor seems to hold every right fork.
- Rule: name the thing by exactly what was meant.
- Rewrite: "Each philosopher's right fork is the left fork that a neighbor holds, every philosopher waits, and nothing can go on."

**F81.** `examples/snake.ern:19` and `:27`.
- "The first seed is the clock's time, or the number the command line gives (`Os.arguments`, report Appendix E.23), with which every game places the same apples." "Which" is a parenthesis away from "the number". Rewrite: "... or the number the command line gives (`Os.arguments`, report Appendix E.23). With one number, every game places the same apples."
- "...and this is its frame after 20 ticks with no key pressed, the seed 42:" Rewrite: "... after 20 ticks with the seed 42 and no key pressed:"

**F82.** `examples/upgrade/v2/counter.ern:26`. "Where the tool cannot spawn on a peer, it says the peer and the failure, which is a value, and passes the peer over. It waits five seconds at most for the word of each process it spawned, and says each peer whose word did not come."
- Stopped me: "the word" of a process is new. The bullet above says the process "tells the tool how many it moved".
- Rule: name the thing by exactly what was meant.
- Rewrite of the second sentence: "It waits five seconds at most for each spawned process to tell how many it moved, and names each peer whose process did not tell."

##### Changed sentences that would make an Erlang programmer in a hurry doubt the page

- `README.md:51`, "nothing promises that the `Inc` reaches the counter before the `Get`". The page's first example prints `Some(5)`, and its own gloss says it need not. In an Erlang shell two sends to one pid keep their order.
- `guide/language.md:1420`, the new form in §5.3. To tell a slow callee from a dead one, the caller kills the callee. In Erlang a monitor and a timeout tell the two apart with no kill.
- `guide/language.md:3788`. A `Down` has a weaker order than Erlang's `'DOWN'`, and the reason added does not read as a reason (F4).
- `guide/why.md:358`, "a silent peer holds the restart until the peer is lost". A restart on my node waits on another machine, with no time given, under the claim *A restart keeps the address*.
- `guide/why.md:311`. An `Address.call` at 1.5 microseconds against 0.9, and a spawn at 3.5 against 0.8. The figures are honest, and no sentence beside them says what the time buys.
- `guide/language.md:2648` and `examples/README.md:40`. A node refuses to start over a stray `.erc` under its program's root, and every node example now needs `--build-root build`.
- `guide/language.md:713`. `List.map([1, 2], fn(size) = { let add = fn(n) = n + size; add(1) })` is refused. A reader who knows ML doubts the inference.
- `guide/language.md:3713`. `ern unpack` takes away a link to my checkout.
- `guide/deployment.md:174` and `:286`. An operator's shell is "open to" the service's node, so the service may run code in the operator's shell.

##### Where I wrote Ernest

I wrote none.

##### What exists for a reason that a later rule removed

I found none in the changed paragraphs.

##### What I read

- Whole: my brief, the common brief, `docs/writing.md`, `listings/lengths.txt`, `diffs/guides.diff` and `diffs/site_pages.diff`.
- In `guides.diff` I passed over the hunks of `guide/style.md`, which is not mine.
- In place, in the clone: the changed paragraphs of `README.md`, `guide/deployment.md` §2.1 and §2.2, `guide/faq.md`, `guide/why.md` near line 311, the two changed bullets of `examples/mandelbrot.ern` and `examples/services.ern`, and about a dozen changed paragraphs of `guide/language.md`. I read the other changed paragraphs from the diffs alone, and found each one's line with `/usr/bin/grep`.
- The diffs leave out blank lines. I checked the paragraph breaks in the clone for the README, the deployment guide's §2.1 and §2.2, the FAQ and the passages of the language guide that I read in place, and found none lost. For the rest I did not check them.
- Not read: `guide/README.md`, `site/templates/home.html` and `site/unrunnable.md`. `git diff --stat 4c0a1070 d44f8d42` shows no change in them, so no paragraph of them is mine.
- `site/example.md` and `site/packages.md`: I read their changed lines and marked nothing.
- Of the examples I read the `//!` lines and the README as prose. I saw the code lines in the diff and judged none. F11 is the one `///` comment I marked, since it stands in the guide's own text.
- One block of §4.1, *A process that receives nothing*, moved to §4.2 unchanged. I did not read it.
- I ran no program and started no process. I made three small files in my scratch directory and removed them.

### U: the guide

#### Reader U, the guide: report on d44f8d42

All programs ran with `CLONE/bin/ern` (`ern 0.17.0-dev`) from `release_0170/scratch/U`, with `HOME` under it. For `ern install` I copied the clone's built tree into the scratch directory and wrote its `installed` mark by hand. I ran no make target, and the copy is removed. Nothing of mine is still running, and the clone's `git status` is clean.

##### Defects

**U1. `report/toolchain.md:39`, §11: two sentences are false at this commit.**
- Quote: "The shell's own lines at the prompt, a fault's cause among them, write a format character that is no bidirectional control as it stands. So do `ern unpack`, `ern install` and `ern uninstall`, in a path or a word of the command line."
- Wrong: the code escapes these characters. `CHANGES.md:70` says so, and so does line 37 of the same section ("Each escapes a control character, a format character…"). The two sentences were written for 0.16.1 (commit 8c450545). Commit a821f31a changed the behavior and left them in.
- Who meets it: a reader of the report, and anyone who builds the case on purpose. The report is the normative text.
- Shown, with U+200D typed in each:
  ```
  > :doc a<ZWJ>b            -> no documentation for a\u{200D}b
  > fault("a<ZWJ>b")        -> fault: a\u{200D}b
  $ ern install a<ZWJ>b     -> ern install: a\xE2\x80\x8Db: no such file or directory
  $ ern uninstall a<ZWJ>b   -> ern uninstall: no a\xE2\x80\x8Db is installed
  ```
- Fix: delete the two sentences. No user sees a change.

**U2. `tour/README.md:546`, chapter 7: the `NotLoaded` text is the old one.**
- Quote: "answers `Left(Io.NotLoaded("the binding $Session1.below has no value here"))`, and the peer that the compute fell on says so on its terminal too."
- Wrong: since §8.7 and Appendix E.1 changed, the text names the peer, and only the peer's own line says `here`. The guide's §9.3 and the deployment guide's §6.2 were updated. The tour was not.
- Who meets it: a first user at the tour's chapter 7.
- Shown, on two local nodes `a` and `foo`:
  ```
  > let below = 2000
  > Peer.computeAnywhere(fn() = Counter.primes(below), 5000)
  Left(Io.NotLoaded("the binding $Session1.below has no value on the peer foo")) : Either(Io.Error, Int)
  foo's stderr: the peer a's compute at $Session1.input 7:1 was not loaded: the binding $Session1.below has no value here
  ```
- Fix: write `…has no value on the peer foo`, the peer the compute fell on, whose terminal says `here`. A tour reader sees the change.

**U3. `guide/language.md:3731`, §9.6 *A release*: `ern install` of a checkout does not say that line.**
- Quote: "`ern install` of the checkout then says `leaf 1.4.0-dev is installed`."
- Wrong: `ern install dir` says nothing when it passes. It says a line only where it replaces another version, and that line is longer. The quoted line is what `ern install` with no argument says. The code is `src/shell/ernest/install.ern:748-760` and `changeStands`.
- Who meets it: a first user of packages.
- Shown:
  ```
  $ ern install leaf      (1.2.0 installed, checkout at 1.4.0-dev)
  ern install: leaf 1.4.0-dev is installed in place of 1.2.0
  $ ern uninstall leaf; ern install leaf      -> nothing, status 0
  $ ern install
  ern install: leaf 1.4.0-dev is installed
  ```
- Fix: "`ern install` with no argument then says `ern install: leaf 1.4.0-dev is installed`". Text only.

**U4. `guide/faq.md:19`: "brings no name in unqualified" is no longer true.**
- Quote: "Ernest's `use` is Gleam's `import`: `use Shop.Order` lets `Order.parse` name `Shop.Order.parse`, and brings no name in unqualified."
- Wrong: under 0.17.0's §4.2 a `use` reaches the exported type of its target's whole name, written unqualified in a type. The report now says "…written qualified, except the name of the type or the alias that a `use` reaches". `guide/language.md:2131` is worded with care ("none of its names"). The FAQ sentence was written in this same diff and is not.
- Who meets it: a Gleam reader of the questions.
- Shown: with `shop.ern` exporting `type Order`, `shop/order.ern`, and `use Shop.Order` in `main.ern`, `let order : Order = Shop.Order(item = "apples", count = 3)` builds and prints `Shop.Order(item = "apples", count = 3)`.
- Fix: "and brings in none of the module's names; alone in a type, `Order` names a type `Shop.Order` where `shop.ern` exports one". Text only.

**U5. `guide/language.md:2664`, §8.1: the text of a compute whose process ended.**
- Quote: "the compute returns `Left(Io.Other(text))`, with the process's reason as `text`."
- Wrong: that was 0.16's `"Killed"` and `"ProgramEnd"`. Appendix E.27 now gives words (`CHANGES.md:163`). In the style guide, "reason" means a `Reason`.
- Who meets it: one who builds the case on purpose.
- Shown: `Peer.compute("foo", fn() = { kill(Process.current()); 1 }, 5000)` answers `Left(Io.Other("the process was killed"))`.
- Fix: "with words that say how it ended, `the process was killed` or `the process ended with its program`". Text only.

**U6. `CHANGES.md:179`: the wrong section.**
- Quote: "`Char.isFormat(char)`, … : Appendix E.3."
- Wrong: Appendix E.3 is `map.ern`. `Char` is Appendix E.6, where the report's diff adds `Char.isFormat`.
- Who meets it: a reader of the release note who follows the pointer.
- Fix: `Appendix E.6`. Text only.
- This is the only wrong section I found. I held each line's sections to the report's headings by number, not every line by a run.

**U7. `guide/language.md:2656`, §8.1: "in the words `text` holds".**
- Quote: "the compute answers `Left(Io.NotLoaded(text))`, and the peer says on its standard error what it lacked, in the words `text` holds."
- Wrong: the two texts now differ. `text` says `on the peer foo` and `its host`. The peer's line says `here` and `the host`. The run under U2 shows both.
- Who meets it: one who compares the two lines.
- Fix: "in the same words, with `here` for the peer". Text only.

##### Matters of clarity

**U8. `guide/language.md:2133`, §7.1 *A `use` reaches the type of its name*.**
- Quote: "Where `shop.ern` exports a type `Order`, `use Shop.Order` reaches that type too".
- The whole section's example is `shop/order.ern`, which itself exports `type Order`. The paragraph quietly needs a second file, `shop.ern`, and does not say that the example's own type is not reached. A first user tries `Order` alone under the section's `main.ern`.
- Shown:
  ```
  main.ern:12:18: [unknown-name] unknown type Order
     | = help: write `Order.Order`; Order here is the namespace Shop.Order
  ```
- Fix: add one sentence: "The `Order` that `shop/order.ern` exports is still `Order.Order`." Text only.

**U9. `guide/deployment.md:307`, §5 *The processes*.**
- The transcript above it now shows `Counter.serve receiving in Counter.count:37, 2904 bytes`. The paragraph still explains only the site, the activity and the bytes. It names neither `in` and the waiting frame nor `, 1 message queued`.
- Who meets it: an operator reading the line.
- Fix: one sentence naming the frame and the queued count (report §11.2). Text only.

**U10. `guide/language.md:3487` and `:3505`: two restatements that fell behind their owners in the guide.**
- §9.2 says "Every fault is printed … with its spawn site and cause". §6.3 now says the process, then the site, then the cause.
- §9.3 says that after `C-c` "Where the input was waiting, `Killed` is followed by the frame it waited in". §5.4 now also has `Killed, in Loops.collatz:4` for an input that ran.
- Fix: point each at its owner, or add the missing part. Text only.

**U11. `guide/language.md:3362-3372`, §8.8: one job taught two ways.**
- The guide's accept loop ends in silence on any `Left(_)`, with `main` returning and status 0. `examples/shout.ern:78-86` was changed in this release to wait a second at `Left(Io.AtLimit(text))` and to exit with 1 on any other error. No guide names `Io.AtLimit`.
- Who meets it: a server at its limit of open files, so no first user on the first day.
- Fix: have the guide's `serve` log the error as it does for `Tcp.listen`, and point at `examples/shout.ern` for the limit. This changes the guide's program.

**U12. `guide/language.md:3767`, §10 table.**
- Quote: "`Clock.alarm(1000, Tick)`".
- `Clock.alarm : (Int, (Int) -> m)`. The wrap takes the time, so `Tick` must carry an `Int`, which the row does not say. §5.5 calls the same thing `Ticked`, and the style guide asks the past tense for an event.
- Fix: `Clock.alarm(1000, Ticked)`. Text only.

**U13. `CHANGES.md:61`.**
- The line quotes `ern build: package.conf: written for ern 0.16.0, and this is ern 0.16.1` and then says the line is written only across a minor. The quoted pair is one minor, so it is the case that is no longer written.
- Fix: quote a pair across a minor, or add "where it was written for a patch too". Text only.

**U14. The report's new terms, as the guide uses them.**
- §4.2 defines *whole name* and *shortest resolving form*. §2.1 defines *format character*. E.21 defines *waiting frame*. §5.9 defines *alternatives*. Appendix F has an entry for none of them.
- "reach" now has two meanings. Appendix F's **reach** is a definition with what it references. §4.2 has "a `use` *reaches*" a type. The guide uses both: "A `use` reaches the type of its name" at `guide/language.md:2133` and "every definition it reaches" at `:2650`.
- Who meets it: a maintainer alone.
- Fix: glossary entries, the second sense of reach among them. Text only.

**U15. Facts restated outside their owner in this diff.** Nothing is false today.
- `guide/deployment.md:184-185` and the three rows of §7 at `:400`, `:405` and `:410-411` state the 128 handshakes and the 60 seconds twice in one guide.
- `guide/language.md:1825` restates E.21's cut of a trace by its numbers: nine, three, twelve. My run of an 18-deep fault matches it.
- `guide/language.md:275` writes §2.4's reserved words out, and `guide/why.md` gives their count, seventeen. The count is right.

##### Where the language made the work harder

Nothing that the diagnostics did not settle at once. One note: I guessed `Fs.makeFile(path, ms)`, and the `argument-count` error named only the count. The callee's signature came with the next error, a `type-mismatch`.

##### What holds

I ran each of these, and each printed what the page says.

**The language guide:**
- §2.6: `#(Some(x), _) or #(_, Some(x)) when x > 3 -> x` gives `5`, and a guarded later alternative is accepted.
- §2.7 and §2.9: `Either.fromOption`, the `flatMap` join, `String.split` and `String.lines` on `\r\n`, `String.contains("e\u{301}", "e")`.
- §3.3: the refusal ``the operand type of `+` is not determined``.
- §5.3: the new `moveOf` and `endOf`, with four bots: `moved 4`, `too slow`, `crashed: no move`, `ended: Returned`.
- §5.4: the philosophers' lines, `…seatPhilosopher:98 … dine:110 … layFork:77`.
- §6.3: a trace cut to nine lines, the count and three.
- §7.1: the whole and shortest forms, the refusal of `Store.Order.name`, the type a `use` reaches, `Prelude.Unit` and `Game.Unit`, and the hidden-library refusal for `ansi.ern`, by a build beside `Markdown` and by `:load`.
- §7.1, doc examples: the fragment at `:2188` that no test checks passes as `Checks.add example 2`, and a `use` in a private declaration's example is refused in the report's words.
- §7.2: `ern doc` writes `_` and `stack` for a parameter taken apart.
- §8.7: `Bytes.slice`, and the hexadecimal segment with its refusal at a size too small.
- §9.3: the session's `use`, `:bindings`, `:forget Order`, the `NotLoaded` text with the peer's name, and `:reload` of a linked package's module (`…has changed since; ern build compiles Leaf again`, then `Leaf, from lib/leaf/build/leaf.erc`).
- §9.6: every step in a scratch installation, among them `leaf 1.2.0 is installed`, the same line for a read-only installation, `…in place of…`, the `-dev` refusal, `ern unpack` taking the link away, and the `stands in the package chart` refusals.
- §12, answer 4.7(c): `$Session1.input 12:1 receiving in $Session1.count:1, 1 message queued, 2904 bytes`.

**The other guides and the tour:**
- The deployment guide's and the upgrade example's line numbers, 37, 75 and 124, and `no word of the move` after 5000.
- The tour's `the peer foo was not reached: connection refused`, said once.
- *Why Ernest*'s `does not match String: is …`.

**`CHANGES.md`, section 0.17.0, held by runs:** lines 17, 18, 19, 22, 23, 57, 59, 60, 70, 74, 80, 81, 82, 89, 93, 94, 95, 96, 99. Also 100, 102, 104, 108, 110, 111, 113, 118, 119, 140, 152, 159, 163, 164, 168, 169, 170, 176, 179 (the function), 180. Each is so.

##### Changed rules that no guide teaches

1. §2.1, format character: no first user meets it.
2. §4.2, a `use`'s target is written in its shortest form alone, never whole, though a name may now be whole. A first user with nested modules meets it, and the refusal says what to write (`use-shortens-nothing`, `` `Order` names it already ``).
3. §4.2, outside a type the segment names nothing (`Window(1)`, `fn Window.+`). §7.1 teaches half of it, "its constructor is still written `Shop.Order(...)`". Met by a user of a package such as epx.
4. §5.6, a fill from the module's own namespace, `Ops(..Order)`. Met only by one who writes an operations record for the module's own functions.
5. §5.9, a later alternative of a guarded clause is not redundant. Not met.
6. §5.11, a segment's fault may come after later segments. Not met.
7. §6.6, "callee is the caller" through adapted addresses, and `Tcp.give` and `Os.give` only send. Not met.
8. §8.4, the characters of a `foreign fn`'s module name. Not met.
9. §8.4 and §12.3, a mismatch names the part that fails, for a message and an argument too. Met by a writer of foreign code. The line explains itself.
10. §12 and E.1, `Io.AtLimit`. See U11. Met by a server under load.
11. E.1, `NotEmpty`, `NameTooLong` and `BadFile`. A program that matches every constructor of `Io.Error` meets a refusal. The guide's §2.9 advice, to leave the rest to `Io.errorText`, covers it.
12. §12.1, foreign code's writes to its group leader stand in order. Met only as the absence of a surprise.
13. §12.5, a peer's name holds no format character, and the start that cannot write `ernest.pid`. Not met.
14. §11.2, `ended by the host:` in a fault's, a test's and the shell's line. Met by a writer of foreign code that exits.
15. §11.2, `--verbose`: `began <case>` and `read foo from …`. No guide names `--verbose` at all. A first user whose test never ends would want it.
16. §11.2, `Board (build/board.erc)` for two modules of one name under `ern test dir`. Not met.
17. §11.1 and §11.4, `ern build .` and `ern doc .` refused in a package with a `src`. A first user of a package meets it, and the line says what to type.
18. §11.2, `ern test src` with sources and no `.erc`. A first user meets it, and the line says what to type.
19. §11.2.3 and §11.2.4, the shell prints a name as an input would write it under the session's `use`s. `:browse` alone lists whole names. `:forget` of a name not held is refused. Met, and each explains itself.
20. §11.2.4, a carriage return in a program's output at the prompt. Met by a progress line. Nothing to teach.
21. §11.2.9, `Enter` no longer runs an input that ends in `.`. Met rarely.
22. §11.2.10, `Tab` after `:load` offers modules of the load path. Met, and needs no teaching.
23. §11.2.16, `Counter reloaded by session 3`. Met by two operators on one node.
24. §11.3, `a peer is named "foo" already; edit its entry there, or remove it and list foo again`. Met by one who runs `--peer-dir` twice. The line explains itself.
25. §11.4, a manual page's footer names the package, and the `Generated by` line. Not taught, and nothing to do.
26. §11.5, the new helps: `Nil`, `panic`, `pub`, `opaque`, `import`, comprehensions, `[` after an expression, `Process.fromAddress`. A first user from Gleam or Erlang meets them. They are the teaching.
27. §11.6, the formatter's rules for comments and for a first item that opens a brace. The style guide's list is a summary and still true.
28. §11.9 (0.16.1), the root's `ernest` names at least the latest that a named package's names. A first user who names a newer package meets it. The line says what to write.
29. §11.9 (0.16.1), `ern install dir` refuses a file that not every user may read. Met by one with a key under `priv`.
30. §11.9, sparse files, pax records, `Build` and `EBIN`, modes, the full disk. Not met.
31. E.17, the `Fs.rename`, `Fs.remove` and trailing-separator answers. Met only by a program that matches them.
32. E.18, `Verified(caFile)` takes only a chain to an authority's certificate, and `BadFile`. Met by a TLS client with a private authority. No guide teaches `Verified` at all.
33. E.21, `FaultReport`'s `callee` of an ended callee. Not met.
34. E.23, `Os.read` takes standard error in turn. Not met as a rule.
35. E.27, a time of 0 or less sends the peer nothing. Not met.
36. E.28, `Code.docBlocks`, and `NotLoaded("the bindings of Base are being evaluated")`. Not met.
37. G.2, G.6, G.12 and G.13: Markdown, Json, Uri and Regex. No guide teaches these libraries' rules. A program that parses Markdown meets them.
38. Appendix H, the form's version 6. The deployment guide's floor rule covers what an operator meets.

##### Kept for a reason a later rule removed

- `report/toolchain.md:39`, the two sentences of U1: 0.16.1's exception for the shell and the install jobs, which 0.17.0 removed.
- `tour/README.md:546` and `guide/language.md:2664` and `:2656`: the texts of U2, U5 and U7, from before the peer was named and the reason became words.
- I found no helper, table or check in the guides that a later rule made redundant. §9.1's list of when a module compiles again was already cut down to a pointer at report §11.1 in this diff.

##### Not shown

- The `make bench` figures of `guide/why.md:311`, dated 2026-12-25. No make target was mine to run.
- `Tab`, `Shift-Tab`, the history search and the `C-c` lines `Killed, waiting in …` and `Killed, in …`. I ran the shell from a pipe, with no terminal.
- The 128 handshakes and the counted lines, TLS with `Verified`, the systemd unit, and the attach across users.
- `README.md:106-113` still installs 0.16.1 while its banner reads 0.17.0. I take it to move with the release's own sweep and make it no finding.

##### What I read

**Whole:**
- my brief and the common brief;
- `CHANGES.md` sections 0.17.0 and 0.16.1;
- `diffs/guides.diff`, `diffs/report_sections.txt`, `listings/citations.txt`, `listings/terms.txt` and `listings/unchecked.txt`;
- the report's changes from 4c0a1070 to d44f8d42 in all five files, as a sentence-by-sentence diff I made from git, not `diffs/report.diff` line by line;
- `guide/language.md` §7.1 and §9.1 to §9.6.

**In part:**
- the rest of `guide/language.md`: §5.3, §5.4, §6.3, §8.1, §8.4, §8.5 and §8.8 by range, the rest by search for each changed text;
- `guide/deployment.md`: lines 47-76, 307-317, and the hunks of the diff;
- `guide/why.md`, `guide/faq.md` and `guide/style.md`: the diff's hunks and searches;
- `tour/README.md`: chapters 2 and 7 and the diff's hunks;
- `report/language.md` §0, `report/runtime.md` §12.5, `report/toolchain.md` §11;
- `src/shell/ernest/install.ern`, `tools/install.sh`, `examples/upgrade` and `examples/shout.ern`.

**Not at all:**
- `guide/README.md` beyond its citations;
- `src/stdlib` and `src/libs` beyond searches;
- the log, the plan, and any other reader's files.

### KI: the known issues

#### Reader KI, the known issues: report

`docs/known_issues.md` in the clone at `d44f8d42` has 113 lines.

- **Fixed:** 3 lines (41, 43, 44).
- **Changed, still partly true:** 2 lines (40, 86).
- **Hold:** 108 lines. Two of them need more than a word changed: 42's first figure is old, and 29 can drop "not run".

The machine was loaded while I measured, so my times are upper bounds. "Line n" is the n-th line of the file, and "l.x" is its place in the file. My probes are under `release_0170/scratch/KI`.

##### Defects

###### Lines a first user meets, which the file's head says do not belong in it

**KI 1. l.96 (line 62), packages.**
- Quote: "A library author whose library uses another installed one meets it."
- Wrong: the line itself names an ordinary user, and nothing is built on purpose. The head says each line is a corner "that a program must be built on purpose to meet".
- Who: a first library author with one dependency.
- Shown: `ern build` in the library's directory, zeta installed, printed `ern build: package.conf: zeta 0.3.0 is not under lib; ern unpack puts it there`.
- Fix: the user decides whether it becomes an item of the plan. The message already names the way through, so the other choice is a sentence in the guide's chapter on packages. The first changes what a user sees.

**KI 2. l.83 (line 52), shell.**
- Quote: "a window made narrower while an input that wraps stands can leave one stale row above the input".
- Wrong: it needs only a long input and a resized window.
- Who: any shell user. The harm is one stale row.
- Shown: in tmux, 60 to 40 to 25 columns under a wrapped input left a stale row each time.
- Fix: in `Ernest.Shell.Region`, or a decision that it stays, since the line gives each terminal's own wrapping as the cause. A mend would change what a user sees.

**KI 3. l.46 (line 24), Tcp and TLS.**
- Quote: "answers `Left(Other(text))` with the host's text whole".
- Wrong: any client that meets a self-signed certificate gets the host's state and a line of its source.
- Who: a first user of `Tcp.connectTls`.
- Shown: a self-signed certificate gave exactly that.
- Fix: none needed. It is decided (2026-12-03), and I bring it only because the head's sentence is not true of it. The head could say that a decided line may be met by anyone.

Lines 2, 3 and 9 are near this border. I leave them where they are: 2 and 3 are refusals that show the type to change, and 9 needs a type and a namespace of one name in two modules.

###### Lines that are no longer true

**KI 4. l.69, l.71, l.72 (lines 41, 43, 44): fixed by `fa9fbfda`, which did not touch this file.** Who: a maintainer.

| Line | The line says | Now |
|---|---|---|
| 41 | 4 MB of `*a* b ` takes 5.1 s | 2.1 s |
| 41 | `report/language.md` takes 60 ms | 12 to 15 ms |
| 43 | 100,000 short lines take 1.5 s | 0.14 to 0.16 s |
| 44 | `> a\n\| h \|\n\| - \|` and `> \| h \|\n\| - \|` make tables | both parse as a quote holding a paragraph |

- Fix: delete the three lines. A user sees nothing.

**KI 5. l.68 (line 40): changed by the same commit.**
- Quote: "One line of 4 MB of `a ` peaked at 878 MB".
- Now: about 115 MB in all, some 10 MB above rest. 10 MB of it peaks at 124 MB.
- Still true: 4 MB of `a\n` peaks near 1,030 MB (the line says 1,598), and 10 MB of `*a_ ` at 5,101 MB.
- The sentence "A paragraph with no marks peaks alike before item 298 and after" is stale.
- Fix: keep the two cases that hold, with new figures, and drop that sentence. A user sees nothing.

**KI 6. l.123 (line 86): changed.**
- Quote: "renamed or removed leaves its `.erc` in a checkout's `build/stdlib/` until `make clean`, and every build there then ends with status 70".
- Now: the library's own build removes the file where it has the present interface format. That format is 16 and has been since 0.14.0.
- Shown, in a copy with an added `optional.ern` that I then removed:
  - Same format: `removed build/stdlib/optional.erc`, status 0. A form recording another build's name was removed too.
  - Format set to 15: the library's build ended 0 and kept the file. The next `ern build x.ern` and `ern run x.erc` printed `ern: internal error … broken_standard_library … compiled by another build of ern`.
- Who: a maintainer with a checkout built before 0.14.0, or after the next change of format.
- Fix: say "whose `.erc` is of another interface format". The code is `ern_build:is_sourceless/3`, which keeps what it cannot read.

###### Lines with a way out, not yet taken

**KI 7. Nine lines where the report is silent or promises more than the code does.** Each wants one sentence. No program changes.

| Line | Section | What the code does |
|---|---|---|
| 8 (l.18) | §11.1 | an incremental build does not see a module gaining a type named as a prelude type |
| 18 (l.31) | §12 | a spawn also waits for a wrap's native call. Read, not run |
| 29 (l.54) | E.17 | `Fs.close` of an adapted address ends a listener, a socket or a program too. I ran all three, each `Returned` |
| 49 (l.80) | §11.2 | an interrupt during a startup command goes to the next input. A `dropInterrupts()` after the command in `Ernest.Shell.fromFiles` may mend it instead. Read, not run |
| 60 (l.91) | §11.2 | the name printed for a type whose name a `use` has taken |
| 66 (l.100) | §11.9 | `ern install dir` follows a hard link. §11.9 speaks of hard links only in archives |
| 71 (l.105) | §11.9 | an option's `ebin` holding the root package's application comes first |
| 72 (l.106) | §11.1 | the refusal where the load path has its own module at a library's namespace |
| 79 (l.116) | §11.2 | `:load` takes no interrupt while it waits its turn |

**KI 8. Seven lines where a help or an error's text misleads.** Each is a mend, and each changes what a user sees.

| Line | The text now |
|---|---|
| 5 (l.15), second half | `let x = send(self(), 1)` is told to "give the spawned function its mailbox type", and nothing is spawned |
| 9 (l.19) | `unknown type Order`, `the nearest name is Ordering`, where `:load Shop` is the way |
| 10 (l.20) | `export type Priv …` leads to a second refusal |
| 11 (l.21) | writes a `use` that the prompt then refuses |
| 56 (l.87) | "hold it in a type of your own that declares compare", though the type derives it |
| 61 (l.92) | "`Box` names it already", though it names `Top.Box` |
| 73 (l.107) | names the manifest, and the job that refused, as the remedy |

I ran all seven. The lines of 10, 61 and 73 already say "for the batch item".

**KI 9. Lines that say less than is true.** Who: a maintainer.
- **l.61 (line 33)** leaves out `String.endsWith` and `String.stripSuffix`, which cost the same: 10.9 ms on 100,000 ideographs, in `ern_string:before_grapheme/2`. Add the two names.
- **l.125 (line 88)** says the stale `Process` faults with `undef`. A function added before `Int.compare` can also make it call another function of `Int`. Mine faulted `{case_clause,{'Some',0}}` in `List.isInOrder`. Say "calls another function of `Int`, or none".
- **l.139 (line 99)** lists the tests that read a status after `ern_waits:calling/1`. It misses `ern_tcp_tests:line_reads_limited_or_not_test`, added 2026-12-19 (`ca9ac8af`).
- **l.137 (line 97)** says the forwarder's suspension in `ern_peer_tests` "was not read". I read it: `Proxy`'s loop waits in a `receive` with no time, so the defect cannot meet it. Drop the sentence.

##### Clarity

**KI 10. Lines in the wrong family.** Line 78 (l.115, a node's waiting connections) belongs under *Nodes and peers*. Line 79 (l.116, a session's `:load`) belongs under *The shell*. The family is titled "The toolchain's other jobs and the editor", and no line in it is about the editor. Fix: move the two, and drop "and the editor". A user sees nothing.

**KI 11. Stale words.** They stand in their own list below.

##### Where the language made the work harder

**KI 12. A type alias written wrongly has no help.**
- `alias Callback = (Int) -> Int` gives ``[unexpected-token] expected a `use` or a declaration (`export`, `type`, …) instead of the name `alias` ``.
- `type Callback = (Int) -> Int` gives ``[unexpected-token] expected a type name instead of `(` ``.
- Neither names `type alias`. A first user meets it.
- Fix: one help for both. It changes what a user sees.

##### Each line, in the file's order

Kinds:
- **S**: a sentence of the report
- **H**: a help to mend
- **C**: a defect in the code, with its place
- **O**: OTP's or the host's
- **D**: decided, stays
- **R**: the repository's tests, tools or site

"Run" means I ran it. "Read" means I read the code only. A line meets no first user unless it says so.

**Language and checker**

1. l.11, A page and `:browse` do not show: holds, run. C, `ern_docs` and `ern_shell`'s browse.
2. l.12, A function that receives, given: holds, run. D.
3. l.13, Two functions have no help: holds, run. D.
4. l.14, A string literal split by `<>`: holds, run. D.
5. l.15, A mismatch at a mailbox type: holds, run. D, its second half H.
6. l.16, A `match` of thousands of clauses: holds, run. C, `ern_exhaust:grouped_useful/3`.
7. l.17, 16,000 constructors: holds, run. C, `ern_canonical:constructor/4` and `ern_emitter:constructor_at/2`.
8. l.18, An incremental build, and `:reload`: holds, run both ways. S.
9. l.19, At the prompt a `use` reaches: holds, run. H.
10. l.20, A `use` whose target is private: holds, run. H.
11. l.21, the help for a first segment: holds, run. H.
12. l.22, types double at each line: holds, run (1.27 GB at 17 lines). D.

**Processes, faults and restarts**

13. l.26, `Test.reaches`: holds, read; it needs a flood. O.
14. l.27, `Process.run` misses a restart: holds, read. C, `run` and `runEach` in `process.ern`.
15. l.28, A crowd of faults: holds, run. C, `ern_rt`'s reaper.
16. l.29, children send while it spawns: holds, run (3.6 s where the line has 8.8). O, D.
17. l.30, `Test` has no wait: holds, read. D.
18. l.31, A wrap in a long native call: holds, read. S.

**Foreign code**

19. l.35, A fault's cause: holds, run. D.

**Nodes and peers**

20. l.39, A node reloaded without end: holds, read. D.
21. l.40, A removed peer: holds, read. D.
22. l.41, A held sender: read, not run; it needs load. O.

**Tcp and TLS**

23. l.45, Nothing ends a socket at once: holds, read. D.
24. l.46, A failed handshake: holds, run. D. **A first user meets it.**
25. l.47, `listenTls` takes an undecodable certificate: holds, run. C, `ern_tcp:is_another_key/2`.

**Fs, Os and Io**

26. l.51, no lock on a file: holds, read. D.
27. l.52, `Os` passes no variable unread: holds, run. D.
28. l.53, `erl_child_setup`: read, not run; it is a race. O (report 1).
29. l.54, `Fs.close` of an adapted address: holds, run for all three. S.
30. l.55, `Os.run` has no bound: holds, read. D.
31. l.56, a loop of links: holds, run. D.

**The rest of the library**

32. l.60, `String.trimEnd`: holds, run (166 ms). C, `ern_string:last_grapheme/1`.
33. l.61, the searches: holds, run. C, `ern_string:next_match/3`.
34. l.62, `toLower`, `toUpper`: holds, run. O (44).
35. l.63, `(*LIMIT_HEAP=n)`: holds, run. O (37); G.13 states it.
36. l.64, no quoting function: holds, run. D.
37. l.65, `Crypto` takes bytes whole: holds, read. D.
38. l.66, `Regex.replace`, `split`, `findAll`: holds, run on `split`. O (43).
39. l.67, `Json.parse`: holds, run (about 37 times). O.
40. l.68, a paragraph of megabytes: **changed**, run (KI 5). C, `markdown.ern`'s paragraph and inline readers.
41. l.69, up to 45% slower: **fixed** by `fa9fbfda`.
42. l.70, part of a large binary: holds, run; one figure stale. O.
43. l.71, 100,000 short lines: **fixed** by `fa9fbfda`.
44. l.72, a table begun in two places: **fixed** by `fa9fbfda`.
45. l.73, `- | -`: holds, run. D, by G.2.
46. l.74, `toAsciiLower`: holds, run. D.
47. l.75, `Json.errorText`: holds, run. D.
48. l.76, `String.repeat("", n)`: holds, run. C, `String.repeat` and `Bytes.repeat`.

**The shell**

49. l.80, an interrupt in a startup command: holds, read. S.
50. l.81, an interrupt after the first prompt: holds, read. C, `Ernest.Shell.runInputs`.
51. l.82, `let` makes two units: holds, read. C, `ern_shell`'s holder units.
52. l.83, a window made narrower: holds, run. C, `Ernest.Shell.Region`. **A first user meets it.**
53. l.84, one row or one column: holds, one row run. C, `Ernest.Shell.Region`.
54. l.85, no test of the trim's failure: holds, read. R.
55. l.86, two startup files taken for one: holds, read. O (29), `ern_shell:is_same_file/2`.
56. l.87, a previous version's type: holds, run. H.
57. l.88, `ern shell` from a pipe: holds, run (3.4 s for 2,000 lines). C, `Ernest.Shell.moreLines`.
58. l.89, an input's time grows: holds, run. C, cause not found.
59. l.90, a standing fault: not met in 5 runs. A flake, not hunted. R.
60. l.91, a name a `use` took: holds, run. S.
61. l.92, `use Box` under `use Top.Box`: holds, run. H.

**Packages and the installation**

62. l.96, a package using an installed one: holds, run. D. **A first user meets it.**
63. l.97, `lib` with a name not UTF-8: holds, run. C, `Ernest.Unpack.Rules.leftoversRemoved`.
64. l.98, a helper waiting for the lock: holds, read. C, `hold_job_lock` in `ern_exec.c`.
65. l.99, a link's target copied: holds, read. D.
66. l.100, a hard link copied: holds, run. S.
67. l.101, a file at `share/man`: holds, run. C, `Ernest.Install.nearestThere`.
68. l.102, a directory's times: holds, times run. The setgid half is read, since it needs root. O (42), `ern_installation:may_write/1`.
69. l.103, the kept copy: holds, run. C, `Ernest.Install`.
70. l.104, `priv` one too deep: holds, run. D.
71. l.105, an option's `ebin`: holds, run. S.
72. l.106, a module at a library's namespace: holds, run. S.
73. l.107, a package moved out of `lib`: holds, run. H.
74. l.108, two `VERSION`s: holds, run. C, `ern_unpack`.
75. l.109, many members: holds, run (32,000 files, 49 s). O, `erl_tar`.

**The toolchain's other jobs**

76. l.113, `ern doc` by times: holds, run. D.
77. l.114, `B.C.f`: holds, run. C, `ern_build`'s records.
78. l.115, a count one too high: holds, read. C, `ern_tls_dist:accepting/4`.
79. l.116, `:load` waiting its turn: holds, run. S.
80. l.117, a source edited during a build: holds, read; it is a race. C, `ern_build:build/9`.
81. l.118, a value of the wrong shape: holds, run with a crafted `.erc`. It crashes in `ern_interface:normalized_scheme/3` and `ern_typecheck:honored/3`. C, `ern_interface:read/1`.
82. l.119, a flipped bit: holds by reading. Four flips I made all built with status 0. O, the host's loader.
83. l.120, a unit names no source file: holds, run (no `file` attribute). Dialyzer not run. C, the emitter; the crash is O (32).
84. l.121, a removed module's manual page: holds, run. D, by §11.4.
85. l.122, a moved module's `.beam`: holds, read; no rule sweeps `build/toolchain`. R, the Makefile.
86. l.123, a renamed module's `.erc`: **changed**, run (KI 6). C, `ern_build:is_sourceless/3`.
87. l.124, an interface read with no line: holds, run; `--verbose` names `List`, `Map` and `Option`, not `Int`. C, `ern_build`.
88. l.125, no dependency recorded: holds, run. C, `ern_build`.
89. l.126, a literal with one call: holds, run (8.3 s). O (45).
90. l.127, many `let`s, a long pipe: holds, run (10,000 `let`s, 6.3 s). O (45).
91. l.128, many string literals: holds, run (32,000, 5.2 s). O (46).
92. l.129, `ern format` of a mixed chain: holds, run (8,000 terms, 2.0 s). C, `ern format`'s layout, whose function I did not trace.
93. l.130, `--emit-erl`: holds, run (2,000 pipes with an argument, 10 MB). O.
94. l.131, a private declaration's examples: holds, run (80 take 4.6 s, exported 0.9). D.
95. l.132, a body that begins with `(`: holds, run. D.
96. l.133, `ern format -` on a directory: holds, run, both cases. O (39).

**Tests and tools** (all R)
97. l.137, `suspend_process`: holds, read.
98. l.138, two tests under `make flakes`: read, a flake.
99. l.139, `Running` after `calling/1`: read, needs load.
100. l.140, `foreign_unloadable_said_test`: read, a flake.
101. l.141, `listener_closed_at_each_restart_test_`: read, a flake.
102. l.142, `noproc` of `link/1`: holds, read; it is a race.
103. l.143, `make unchecked`: holds, `Markdown.located` run.
104. l.144, `make edits`: holds, `Markdown.located` run.
105. l.145, `closed_callee_returned_test`: read, a flake.
106. l.146, `pid_test`: read, needs load.
107. l.147, two waits on one function: holds, read.
108. l.148, a clause for a case ruled out: not recounted.
109. l.149, launchd's checks: holds, read. `launchd_stops` and `launchd_restarts` both call `number_ended/1`.
110. l.150, the harness's screen: holds, read in `pty.ern`.

**The site** (all R)
111. l.154, the page scrolls sideways: not settled. I read parts of the stylesheet and used no browser.
112. l.155, a wrapper killed early: holds, read in `shell.sh`.
113. l.156, a container runs on: holds, read in `shell.sh` and the unit's `ExecStopPost`.

##### Lines whose words are stale, each with its fix

- **l.54 (29):** "read from `ern_tcp` and `ern_os` and not run". Now shown for all three.
- **l.61 (33):** add `endsWith` and `stripSuffix`.
- **l.68 (40):** KI 5's figures and sentence.
- **l.70 (42):** "`Markdown.parse` of 10 MB takes 9 s". 10 MB of the report's text takes 1.6 s; 10 MB of `a\n` takes 8.5 s. Name the second text.
- **l.102 (68):** cite `docs/otp_bugs.md`, 42.
- **l.104 (70):** "the program's directory as `dir/.` (§11.2)". It is the program's `ebin`, as `ebin/.`, and I found no such form in §11.2. Name `ern_code:without_application/1` instead.
- **l.119 (82):** `ern_build:is_loadable/2` is now `ern_chunk:is_loadable/2`.
- **l.123 (86):** KI 6.
- **l.137 (97)** and **l.139 (99):** KI 9.

The other functions, tests and OTP report numbers I looked up from the file exist under the names given.

##### What stands for an earlier reason

- l.123 (86) was written when the interface format changed between releases. Its case is now only a change of format.
- The comparisons with "before item 298" and "before item 379" (l.68, l.69, l.71) measure readers that `fa9fbfda` replaced.

##### What was read

- **Whole:** `docs/known_issues.md`.
- **In part:** the sources, tests and report sections each line names, at the places named; the headings of `docs/otp_bugs.md`; the site's stylesheet and deployment files; the Makefile's rules for the libraries, manual pages and tools.
- **Not read:** the log and the plan, as told. I listed commit titles with `git log`.
- **Not run:** any `make` target, Dialyzer, a browser, a Mac, anything as root, any flake hunt or long load.
- **Weakest:** lines 13, 22, 28, 98, 100, 101, 105, 106, 108 and 111. For these I can say only that nothing I read contradicts them.

I changed nothing in the clone or a repository. No process of mine still runs, and I removed the large files I made.

### C1: the front end, the formatter, the Emacs mode and the emitter

#### C1: the front end, the formatter, the Emacs mode and the emitter

Read at `d44f8d42`. `CLONE` is `clone`. My programs are in `release_0170/scratch/C1`, below `S`. Unless a finding says otherwise, I ran each program shown. I searched `known_issues.md` and `otp_bugs.md` for each defect, and none stands there.

**I found no program that runs otherwise than its text says.** The most serious finds are in the formatter: it can crash, and it can disagree with itself.

##### Defects

**C1-1. `ern format` ends in an internal error on a string or comment of several lines before a `match`.**
- Place: `src/toolchain/formatter/ern_pretty.erl:299-307` (`fits/3`), thrown at `:141`.
- Quote: `{false, [First, _]} -> Room - columns(First) >= 0`
- Wrong: a text that holds a line break answers "fits" at its first line. The group around it is then laid flat although line breaks follow. A `match`'s clauses table inside it is printed untried, and `not_whole` is thrown with nobody to catch it.
- Who: a first user, with a usage text in a raw string.
- Shown: `S/f/usage/main.ern`. `ern build` builds it, and `ern format` on it exits with status 70.
  ```
  export fn main() : Unit =
      if Os.arguments == [] then Io.println(`usage: count FILE
    counts the lines of FILE`)
      else match Fs.read(Path("count.txt"), 1000) {
          Right(_) -> Io.println("read")
        | Left(error) -> {
              Io.println("count.txt: " <> Io.errorText(error));
              Os.exit(1)
          }
      }
  ```
  It prints `ern: internal error: exception throw: not_whole in function ern_pretty:print/2 (…ern_pretty.erl:141)`.
- Four other shapes fail alike (`S/f/cr1.ern` to `cr4.ern`): a block comment of two lines in an `if`'s condition, a `|>`, a `<>`, and an `if x == <raw string>`.
- The same cause lays out wrongly without a crash (`S/f/cr5.ern`): an `if` over several lines is not broken at its `then` and `else`, against §11.6.
- It is older than this release: the printer of `45f23c36` throws too.
- Fix: in `fits/3`, a group laid flat does not fit when a text in it holds a line break. A user sees the change.

**C1-2. `ern format` moves a block comment away from the argument it labels, and its own output can fail `--check`.**
- Place: `src/toolchain/formatter/ern_format.erl:1298-1326` (`trailing/3`).
- Quote, §11.6: "One that ends a line in the source ends it in the layout, and one that shares its line with what follows stays beside it."
- Wrong: a comment after `,`, `;`, `=`, `{` or `then` is tied to the token before it. When the layout breaks there, the comment stays on the earlier line and labels the wrong thing.
- Who: a first user who labels arguments.
- Shown (`S/f/fin/lab.ern`):
  ```
  fn start() = Http.get("http://example.com/a/long/address/indeed", /* retries */ 3, /* timeout in ms */ 5000)
  ```
  becomes
  ```
  fn start() =
      Http.get("http://example.com/a/long/address/indeed", /* retries */
               3, /* timeout in ms */
               5000)
  ```
- Formatting again changes the file. The comment now ends its line, so its width is no longer counted. `S/f/fin/idem.ern` is `fn f() = run([a×40, b×35], /* seconds */ limit)`. `ern format idem.ern` exits 0. Then `ern format --check idem.ern` prints `not in the layout; ern format idem.ern lays it out`, status 1. A second format joins the list that the first one broke.
- `{ /* c */ h(x)` is the same case. CHANGES' line on a comment after an opening brace, "ending the brace's line", and `comment_after_brace_test` hold the opposite of the report's sentence there. One of the two must change.
- Fix: where a line break may fall after the token, give such a comment to the next token. A user sees the change.

**C1-3. A fault's trace has a frame without a line where a guard fell through.**
- Place: `src/toolchain/emitter/ern_emitter.erl:3463` (`later_alternative/5`) and `:3486` (`fallthrough/4`).
- Quote: `{erl_syntax:application(erl_syntax:atom(Name), [Scrutinee | Outer]), Context3}`
- Wrong: the call has no `at(Source, …)`, while `shared_body/4`'s call at `:3638` has one. Appendix E.21 gives a frame its line.
- Who: a first user whose `match` calls a function in a guard, is not in tail position, and faults in a later clause.
- Shown (`S/p/c2`): `let s = match n { x when big(x) -> 1 | _ -> fault("later") }; s + 1` prints
  ```
  Main.main faulted: later
      Main.work:8
      Main.work
      Main.main:14
  ```
- The fallthrough's is older. The later alternative's is new, since that function is.
- Fix: wrap both calls in `at(Source, …)`. A user sees the line.

**C1-4. The Emacs mode leaves the whole buffer as typed when a doc example's line count changes.**
- Place: `editors/emacs/ernest-mode.el:1026-1061` (`ernest--format-apply`).
- Quote: `(error "The formatter changed more than white space at %d" (point))`
- Wrong: `ern format` adds or removes `/// ` where it breaks or joins an example's lines, and the mode takes only white space and the pun. This is the case beside the mended pun.
- Who: a first user who formats on save and writes an example.
- Shown (`S/f/em/doc.ern`): the example `/// match f(1) { Some(x) -> x | None -> 0 }` in an `ernest` fence gives `The formatter changed more than white space at 46`. The buffer is saved as typed.
- Fix: accept a doc line's opener with its line break as a difference. A user sees the change.

**C1-5. The Emacs mode puts the line after a block comment in the wrong column.**
- Place: `ernest-mode.el:371` (`ernest--code-line`), and `:495` for a head's `=`.
- Quote: `(or (looking-at-p "//")`
- Wrong: a line of `//` alone is skipped as no code, but a line of `/* … */` alone is not.
- Who: a first user who writes block comments.
- Shown (`S/f/re1.el`): reindenting `fn f() =⏎    /* why */⏎    1` moves `1` to column 0. The same happens after `type T =`, `let x =`, `then`, `else`, a clause's `->`, and before a line that opens with an operator. That is 9 of my 16 cases, and the same 9 at `45f23c36`. With `//` all are right.
- `docs/design/emacs_mode.md` promises "Indentation to the layout `ern format` writes". CHANGES mends one neighbor, the line after a `let`.
- Fix: skip a line that holds only block comments. A user sees the change.

**C1-6. A function that needs more than 255 parameters ends `ern build` in an internal error.**
- Place: `ern_emitter.erl:3493` (`clause_function/6`), local functions' captures, and any plain `fn`.
- Who: generated code, or one who builds it on purpose.
- Shown: a plain `fn` of 256 parameters (`S/p/d5`) prints `ern: internal error: exception error: {emitted_erlang_does_not_compile, [{[],[{{1,1},erl_lint,{too_many_arguments,256}}]}]}`. The same error comes from a local `fn` that reads 256 locals (`d6`), a body shared by alternatives that reads 256 `let`s (`d2`), and the clauses after a guard (`d3`).
- I do not call it a regression. The older emitter shared the body by a fun, and `erlc` refuses such a fun over 300 variables too. I did not build the older emitter to see.
- The report states no limit.
- Fix: refuse it with a diagnostic at its place and state the limit in the report. A user sees the change.

**C1-7. `ern doc` heads a function named `module_info` or `record_info` with an internal name.**
- Place: `src/toolchain/emitter/ern_docs.erl:155` (`entry_name/1`), which `blocks/2` alone uses. `ern_page` and `ern_shell` do not.
- Quote, §11.4: "each under a heading of its name as a caller writes it".
- Who: one who builds it on purpose.
- Shown (`S/p/k1`): the page holds `## Leaf.module_info$` over `Leaf.module_info() : Int`. The shell's `:doc Leaf.module_info` answers `no documentation for Leaf.module_info`.
- Fix: use `entry_name/1` in both readers. A user sees the change.

**C1-8. Two doc blocks for one constructor are refused with no help.**
- Place: `src/toolchain/parser/ern_parser.erl:1082` (`constructors_rest/2`).
- Who: one who builds it on purpose.
- Shown: `type A = B⏎  /// one⏎  |⏎  /// two⏎  C` gives `[unexpected-token] expected a type name instead of a doc block`. §2.2 lets a block stand before the `|` or after it, and is silent on both. Misplaced doc blocks elsewhere in a type now have a help.
- Fix: refuse the second as the other misplaced blocks are, and give §2.2 a sentence. A user sees the change.

**C1-9. A block comment of several lines keeps its carriage returns.**
- Place: `ern_format.erl:262` (`comment_trivium/1`), from `ern_lexer.erl:339-349`.
- Who: a first user with a file of Windows line ends.
- Shown: `/* x\r\ny */` keeps its `\r`, while every other line end is written as LF and a raw string loses its own. The file ends with mixed line ends.
- Fix: drop the `\r` in the comment's text. A user sees the change.

##### Matters of clarity

**C1-10.** `ern_emitter.erl:3445, 3589, 3614`: `Made` is a fun that makes a clause. At `:3331` it is the map of local functions already made, and at `:3040` a third thing. Name the fun for its work, `MakeClause` as it was at `45f23c36`.

**C1-11.** `ern_emitter.erl:3645`: "is taken for none, a constant's with it, but where it was read before the clauses" cannot be read without the code. Say: "A read of a top-level name is a call, so a guard that holds one is no Erlang guard, unless the name was read before the clauses."

**C1-12.** `ern_emitter.erl`, `placed/1` and `placed/2`: two functions of one name do two different things.

**C1-13.** `ern_parser.erl:8-13`: the header's paragraph on trial parses was wrapped by hand. One line is over-long, and its first sentence holds three clauses.

**C1-14.** `ern_parser.erl:963-975` (`doc_lined/2`) and `ern_docs.erl:369-375` (`doc_of/1`): seven clauses alike in each, one for each declaration record. One accessor pair in `ern_ast` would hold both.

**C1-15.** `ern_parser.erl:1083`: `{Documented, []} = doc([Doc])` wraps a token in a list to take it out again. A `documented/1` of the token says it.

**C1-16.** `ern_format.erl:1238-1241` (`closing_break/1`) reads back the five-element list that `lead_trivia/2` builds, by its shape. A change of one breaks the other silently. Let `lead_trivia/2` answer the closing break beside its layout.

**C1-17.** `ern_format.erl:1245, 1255`: `ends_in_comment/2` and `comment_ends_line/2` differ in meaning and not in name. The second is "a comment stands before the next token, after which a line begins".

**C1-18.** `ern_pretty.erl:344-353`: the comment on `accept/3` is one sentence over nine kinds, and the module's header says the kinds again. Keep one, as a list.

**C1-19.** `ern_docs.erl:71-76` (`is_lined/2`): the name does not say that it checks that a doc text and its recorded line numbers agree in count.

**C1-20.** `ern_emitter_tests.erl:1499-1508` and `:1537-1546`: `docs_chunk_shape_test` and `docs_chunk_characters_test` open with the same preamble. One helper holds it.

**C1-21.** `ern_parser.erl:578-584`: the comment on `example_body/1` restates 26 words of §11.2. The citation is enough.

The listing's two clones inside `ern_parser_tests.erl` are tables of cases, and I would leave them.

I found nothing that stands only for a rule a later milestone removed.

##### Where the language made the work harder

**C1-22.** A `receive` guard takes no arithmetic, so `n < limit * 4` needs a `let` before the `receive`. I met it once. Nothing else.

##### What I tried that holds

- **Emitter:**
  - alternatives with and without a call in the guard, in a `match`, a `receive`, a lambda, a member and a top-level `let`
  - 14 alternatives nested
  - local `fn`s of one name in guards, bodies and lambdas, with `needs` and `Io.show`
  - bitstrings with sizes read from a parameter, a `let` and an earlier segment, floats and `utf8`
  - signed segments of 4,194,304 bits and more, and an unsigned `0` at −8 bits
  - 1,500 local `fn`s in one block (1.1 s)
  - 300 more programs of the typed generator under another seed, with no failure
- **Formatter:**
  - 12,896 insertions of a comment, 16 forms at every token of two modules. All parse to the same tokens and comments, and formatting again changes nothing.
  - About 1,900 random insertions over the repository's 144 `.ern` files, and 400 generated programs. These showed only C1-1 and C1-2.
  - Nesting to depth 24 on 17 forms grows linearly.
- **The rest:** the shell's unfinished inputs, misplaced doc blocks, `Code.docBlocks`, and the pun in Emacs.

##### The tests

Each new test I judged in the diff would fail without its change, by my reading. Six hold standing behavior and no change: `match_guard_orders_by_compare_test`, `float_literal_segment_test`, `foreign_term_value_test`, `member_and_function_of_one_group_test`, `requirement_of_a_mailbox_types_variable_test`, `derived_compare_through_an_alias_test`.

No test holds these:
- the line of a frame after a guard's fallthrough or at a later alternative (C1-3)
- a body shared by alternatives outside tail position, in a trace
- a token of several lines in a group that holds a `match` (C1-1)
- a block comment before an item that moves to the next line, and a second format of it (C1-2)
- the Emacs mode on an example whose line count changes (C1-4)
- `ern doc`'s heading of `module_info` (C1-7)
- more than 255 parameters (C1-6)

`ern_typed_programs_tests` generates no bitstring, float, requirement or fault's trace, so it could not meet C1-3 or C1-6.

##### What was read

- **Whole:** both briefs; my diff; `ern_emitter.erl`, `ern_format.erl`, `ern_pretty.erl`, `ern_docs.erl`, `ern_lexer.erl`; `ern_typed_programs_tests.erl`; `editors/emacs/test/format.el`; `docs/design/emacs_mode.md`; CHANGES' 0.17.0. `language.md` §2.1, §2.2, §3.11, §4.9, §5.1 to §5.11, §6.3 and Appendix A; `toolchain.md` §11.4 and §11.6.
- **In part:** `ern_parser.erl` (each changed function whole, the rest not); `ernest-mode.el` (the changed functions and lines 948 to 1202); `ern_compile.erl`; the emitter's, formatter's and parser's test modules (the diff and what stands around it). `code_style.md`; `code_glossary.md`, `docs/design/code.md` and `docs/architecture.md` (the lines on my components, by search); §11.1; E.21 and E.28.
- **Not read:** `ern_descriptor.erl` and `ern_ast.erl` beyond the diff; the other Emacs tests; §11.5 whole; Appendices H and I.
- **Not run:** no test module of the clone's as a suite, so my judgment of the new tests is from reading.

I changed nothing outside my scratch directories, and no process of mine runs.

### C2: the checker

#### Reader C2: the checker, 0.17.0, commit d44f8d42

`F` is `src/toolchain/checker/ern_typecheck.erl`. Every program below was built with the clone's `bin/ern` from my scratch directory. None of these findings stands in `docs/known_issues.md` or `docs/otp_bugs.md`.

##### Defects

**C2 1. A type that §3.9 refuses is accepted through an own alias written whole, and `ern build` may then not end.**
- Place: F:2119, `through_alias`: `when Annotation#t_named.namespace =:= []`.
- What: §3.9 says a type of a recursive group is named in its fields at the declaring type's parameters alone. The check follows an alias only where it is written plain. 0.17.0 also accepts the module's own names written whole, and that path is not followed. `docs/soundness.md` §6.9 rests on this rule ("unfolding a type reaches the group's types at the same arguments only"), so its argument does not hold here.
- Met by: one who builds it on purpose.
- Program:
```
type alias L(a) = Nest(a)
type Nest(a) = Flat(a) | Deeper(Main.L(List(a)))
```
  Build status 0. With `L(List(a))` it gives `2:33: [nonuniform-recursion] Nest is named at List(a) in its own fields...`. With `export fn main() : Unit = Io.println(Io.show(Deeper(Deeper(Flat([[1]])))))` added, `ern build` had not ended after 12 s, when my timeout killed it. I did not find which pass loops. `type Tree(a) = Leaf(a) | Node(Main.Forest(Int))` over `type alias Forest(a) = List(Main.Tree(a))` is accepted too.
- Checked beside it: a type of the group written whole without an alias is refused rightly. I got no wrong value at run time out of the hole; `==` and `derives compare` through it were refused or ended.
- Fix: one helper that gives a `#t_named`'s own plain name, written plain or whole, read here and in C2 2. A user sees the refusal.

**C2 2. An alias that names a later alias of its module by its whole name is refused.**
- Place: F:1994, `declare_alias` (`fun(#t_named{namespace = [], name = Named}, ...)`), and F:1891 and F:1927 in `alias_errors`.
- What: a sound program is refused, and it depends on the order of the declarations. New in 0.17.0, since own whole names are.
- Met by: anyone who writes own names whole in aliases; rare.
- Program: `type alias A = #(Int, Main.B)` before `type alias B = List(Int)` gives `src/main.ern:1:23: [unknown-name] unknown type Main.B`. With the two lines swapped it builds and prints `1`. `type alias Tree = List(Main.Tree)` says `unknown type Main.Tree` where the plain form says `[recursive-alias] the alias Tree names itself`.
- Fix: the helper of C2 1. A user sees it.

**C2 3. `derives compare` is refused under a `use` that reaches a type named `Ordering`.**
- Place: F:5844 `prelude_namespace(types, ...)` and F:5624 `written_namespace([Name], ...)`. Both ask only `own_type_name`. F:10900 `is_prelude_hidden("type", ...)` also asks `ambiguous`.
- What: the newest change (`c186c469`) meets §3.5. The derived member's own `Ordering` is read as ambiguous, and the user is told to change a name they did not write.
- Met by: a user with a type and a module named as a prelude type.
- Program: `use Game.Ordering` / `type T = T(Int) derives compare`, with `game.ern` holding `export type Ordering = Up` and a `game/ordering.ern`:
```
src/main.ern:2:17: [ambiguous-type] Ordering is the prelude's type and Game.Ordering, which this module's `use` reaches
  | = help: write `Prelude.Ordering` or `Game.Ordering`
```
  The same at the prompt, and for a field whose alias, from another module, expands to a type that holds `Ordering`.
- Second effect: `ern doc` under `use Game.Unit` prints `type T = T(#(Unit, Int))` beside `Main.make(m : #(Prelude.Unit, Int))` on one page.
- Fix: both functions ask `is_prelude_hidden("type", Name, Env)`. A user sees it.

**C2 4. The order of declarations still decides whether functions that use one another are accepted.**
- Place: F:2989 `check_group`, which runs F:4354 `end_inference/3` whole for one member before the next.
- What: `CHANGES.md` says "Functions that use one another read alike in whatever order they are written", citing §3.9 and §3.10. The report states no order. Three cases do not hold:
  1. `fn first(x) = { fn same() = x <= x; if same() then 1 else second() }` and `fn second() = first(1)`. With `first` first: `[undetermined-type] the operand type of `<=` is not determined`. With `second` first it builds and prints `1`.
  2. A spawned function's unfixed mailbox type becomes `Never` before a later member fixes it.
```
type Rec = Rec(to : Address(Int))
fn f(n : Int) : Int = { let p = spawn(fn() = Unit); let _ = if n == 0 then g(p, []) else 1; n + 1 }
fn g(p, rs) : Int = match List.last(rs) { Some(r) -> { let _ = [p, r.to]; let _ : Rec = r; f(1) } | None -> 2 }
```
     `[type-mismatch] the field to: expected Address(Never), found Address(Int)`. With `g` first it builds.
  3. `T.compare` whose body sorts a `List(B(a))`, and `B.compare` whose body is `compare(N([]), N([]))` at `T`. With `T.compare` first it builds; with `B.compare` first: `[unnameable-requirement] compare needs a.compare, at the a of T(a)...`.
- Met by: one who leaves such functions unannotated, or builds it on purpose.
- Fix: run each step of `end_inference/3` over all members before the next step, or have §3.9 state source order and correct `CHANGES.md`. The first is reasoned, not tried. A user sees either.

**C2 5. Checking takes twice as long for each further type, in a chain of types whose `compare` and helper use each other.**
- Place: F:2611 `run_group` and F:2644 `demand`. The throw `{one_group, ...}` discards the groups already found and merged, and they are found again.
- Met by: one who builds it on purpose, or a module with a deep syntax tree.
- Shown: `Ti.compare` calls `fi`, and `fi` sorts a `List(Ti+1)` and then a `List(Ti)`. `ern build`: 8 types 0.42 s, 12 types 1.5 to 1.8 s, 14 types 5 s, 15 types 10 s, 16 types 20.7 s. When `fi` sorts its own type first, 14 types take 0.5 s.
- Before: 0.16.1 refused or crashed on circles of this kind, so no earlier time exists to compare.
- Fix: keep merged and finished groups across the throw. No text changes.

**C2 6. An error loses its help, and other errors are not told, where the module's `toString` calls the function that has the error.**
- Place: F:7821 `to_string_call`, which calls `demand` only to write a help. That demand closes a circle and throws `one_group`.
- Met by: a first user.
- Program:
```
type Money = Money(Int)
fn cents(m : Money) : Int = { let _ : String = m; 1 }
fn toString(m : Money) : String = { let _ : Int = "no"; Int.toString(cents(m)) }
```
  One error, `2:48 [type-mismatch]`, with no help. With `"x"` as the last expression in `toString`, the help ``write `toString(m)` `` stands and the error at 3:51 is told too.
- Fix: `to_string_call` takes that throw as "no help from here" and leaves the group as it was. A user sees it.

**C2 7. The mended help for a cyclic `let` still tells a user to start a service at each call.**
- Place: F:3544 `cycle_help` and F:3563 `is_spawning`, which looks for `spawn` in the initializer alone.
- What: `CHANGES.md` says this help was mended for a `let` that starts a process. Where the process is started through a function, the tour's own idiom, the old help stands.
- Met by: a first user.
- Program: `let tally = start()`, `fn start() : Address(Msg) = spawn(fn() = count(0))`, and `count` sends to `tally`:
```
src/main.ern:2:1: [cyclic-initializer] the initializer of tally depends on itself, through start, count
  | = help: count reads tally when it is called; a `fn tally() = ...` builds the value when it is asked for
```
- Beside it: the comment at F:3533 cites §11.5 for this help. I found no sentence on it there or in `language.md`.
- Fix: read the bodies of the functions between, which `cycle_help` already names. The report gains a sentence. A user sees it.

**C2 8. `derives compare` refuses a field whose `compare` needs `show`, with a false text.**
- Place: F:5539 `needed_members` and F:5557 `needed_of_named`. They look `show` up as a type's member.
- What: §4.9 supplies `show` at any type known whole. This fault is older than 0.17.0 and stands beside the release's change to the derived requirement.
- Met by: one who builds it on purpose.
- Program: `type P(a) = P(a)`, `fn P.compare(...) : Ordering needs a.show = ...`, `type T = T(P(Int)) derives compare` gives `[underivable-member] T.compare cannot be derived: Int has no show`. The same `T.compare` written by hand builds and prints `true`.
- Fix: for `show`, need `{Param, show}` of each variable the part holds, and nothing of a type known whole. A user sees it.

**C2 9. A signed segment of no bits gives a range that runs backwards.**
- Place: F:10530, `segment_range(signed, Bits)`.
- Program: `<<0:size(0)-signed>>` gives `the literal does not fit a signed segment of 0 bits, which holds 0 to -1`. The refusal agrees with the run time; only the text is wrong.
- Met by: one who builds it on purpose. Fix: a text of its own for 0 bits.

##### Clarity

**C2 10.** "Is the prelude's type hidden here" is answered in `is_prelude_hidden` (F:10897), `prelude_namespace` (F:5844) and `written_namespace` (F:5624). That is the cause of C2 3. One function should answer it.

**C2 11.** The scope is set twice in the check of a module, at F:634 and F:651, with the same four arguments. No test of `ern_typecheck_tests`, `ern_canonical_tests` or `use_reaches_a_type_test` fails when the second is taken out, and I found nothing between them that changes those fields. It reads as left from before the first was added. `param_state(Env1)` alone would do.

**C2 12.** "Neither the module, the session nor the prelude declares it" is written out in `used_types/3` (F:707), `lookup_type_name/4` (F:1535) and `code_name/4` (F:12658), though `Reached` already holds the answer.

**C2 13.** One thing has many names: `TooLong` (F:393 to 460), `Overlong` (F:619), `longer/2` (F:472), and `too_long` and `is_too_long` in `ern_resolve`. `reached_forms/2` (F:682) returns diagnostics, not forms. `is_use_long/3` is also true of a `use` that shortens nothing.

**C2 14.** `used_type/2` (F:1575) and `used_types/3` (F:707) name what `Reached` and `ern_types:set_reached` call reached. The glossary gives "use" another meaning in the checker.

**C2 15.** The glossary's *Path* entry says a `Route` is "the indexes through a type's arguments to a variable". A route now also goes through a tuple's components and a function's parts (`type_parts/1`, `annotation_parts/1`).

**C2 16.** `type_keyword/1` (F:1688) and the case in `private_type/3` (F:1747) both map a kind of type to its keyword.

**C2 17.** `ern_resolve:is_resolved_as/3` builds its map of `use`s with the last one winning, `uses/1` with the first. A duplicate `use` is refused, so nothing goes wrong, but a reader has to prove that.

**C2 18.** `rows_through/3` in `ern_exhaust.erl` repeats the bindings of `Alternatives` and `IsAlternative` in its two clauses.

##### Where the language made the work harder

Nothing worth an entry. My programs were small. I twice slipped on syntax: two positional fields in a constructor, and an annotation inside a pattern. Both were refused clearly.

##### Kept from an earlier milestone

Only the second `set_scope` of C2 11.

##### The tests

I ran `ern_typecheck_tests` from my scratch directory: all 519 passed. I took 13 small pieces out of a scratch copy of the checker, one at a time, and ran `ern_typecheck_tests` and `ern_canonical_tests`.

**These tests fail when their change is taken out:**
- `circle_through_a_member_test`
- `supplied_member_keeps_its_equality_test`
- `local_fn_compares_an_enclosing_value_test`
- `alias_arity_beside_a_recursive_type_test`
- `derives_through_a_members_type_test` (four of the pieces)

**No test in those two modules fails without these.** I ran the first three against `use_reaches_a_type_test` in `ern_cli_tests` too:
- `ambiguous` in `is_prelude_hidden`, and `reached_forms`: `use_reaches_a_type_test` does fail. The checker's own modules hold nothing of this change.
- `code_name/4`'s condition that the module has no type of its own of the name: `use_reaches_a_type_test` passes without it. By reading, `Epx.Windw` in a module with its own `Window` would then be helped with `Window`, the wrong type. I did not run the rest of `ern_cli_tests`.
- The length guard in `expanded` (F:5604): without it, `fn P.compare(l : Pair(a), r : Pair(a))` over a two-parameter alias `Pair`, under a `derives compare`, crashes the checker in `lists:zip`. With it the program is refused rightly.
- The second `set_scope` (C2 11).

The other new tests I judged by reading only, and they read as failing without their change. The form tests of `ern_canonical` hold unchanged behavior and say so themselves.

**Changed behaviors I found no test for:** own aliases written whole in aliases and recursive types (1, 2), `derives compare` and a page under an ambiguous prelude name (3), the orders in 4. Also the time of a chain (5), the `toString` help in a circle (6), and a service started through a function (7).

##### Checked and right

- **A `use` that reaches a type:** in every position a type is written, over aliases, abstract and private types, own types of the name, the helps, `ern doc`, rebuilds, and at the prompt with `:forget` and `:reload`.
- **Fills** from the module's own namespace, short and whole.
- **The equality constraint** through members, local `fn`s, groups, map keys and derived compares.
- **Type variables in mailbox types**, and peer spawns that use `a.show`.
- **Bitstring literals** at 1, 64 and 65 bits and at huge widths, and guarded alternatives.
- **Canonical hashes** of definitions that differ only in local names.
- **Random tests:** 2,425 texts of the checker's tests in up to 4 other declaration orders; about 6,000 random groups in up to 7 orders; about 430 accepted groups compiled and run. No crash and no wrong value. Acceptance differed by order only as in C2 4; among the test texts, the order also changed which of two errors is told.

##### What I read

- **Whole:** the diff `c2_checker.diff`, `ern_resolve.erl`, `CHANGES.md` 0.17.0, `docs/code_style.md`, the glossary's compiler group, §3.9 to §3.12, §4 to §4.9, §5.6 and §11.5.
- **In part:** `ern_typecheck.erl`, about half of its 12,663 lines, around the changes. Some changed functions I read in the diff only, not in the file with their callers: `infer_local_group`, `let_binding`, `lookup_constructor`, `private_names`, `constructor_help`. `docs/soundness.md`, `docs/known_issues.md` and `docs/design/code.md` by search; §5.9 and §5.11 in part.
- **In the diff only, against the brief's "whole in its file":** `ern_types`, `ern_canonical`, `ern_exhaust`, `ern_bound`, `ern_interface`, `ern_bitspec`.
- **Not at all:** Appendix H's own text, §6 to §9 but for single sentences, and, as the brief says, the log and the plan.

I changed nothing outside my scratch directory. No process of mine is left.

### C3: the runtime

#### C3: the runtime and its helper in C, `45f23c36` to `d44f8d42`

Paths are under the clone, `clone`. My programs are in `release_0170/scratch/C3` (below `S`). I searched `docs/known_issues.md` and `docs/otp_bugs.md` for each defect, and none stands there. I found no hole that someone could use against a release.

##### Defects

**C3.1. A server certificate with a critical extendedKeyUsage is refused under `Tcp.Verified`.**

1. `src/runtime/ern_tcp.erl:783-787`, `is_signed_by/2`, called by `is_under_an_authority/3`.
2. `public_key:pkix_path_validation(Authority, [Der], [])`
3. The host's path validation with no `verify_fun` refuses each critical extension that it leaves to its caller. extendedKeyUsage is one. So a certificate signed directly by the file's authority, its EKU critical, counts as signed by no one. E.18 says a chain that leads to an authority's certificate in the file passes. It is a regression: 0.16.1 has no `is_signed_by`. The error text misleads too, since it speaks of basic constraints. Who meets it: a first user whose own CA marks the EKU critical.
4. In `S/tls`: `openssl s_server` on port 48443 and `Tcp.connectTls("localhost", 48443, Tcp.Verified(Path("ca.pem")), 3000)`.
   - Plain leaf: `connected`.
   - Leaf with `extendedKeyUsage=critical,serverAuth`: `refused: TLS client: In state wait_cert_cr at ssl_handshake.erl:2344 generated CLIENT ALERT: Fatal - Handshake Failure {bad_cert,missing_basic_constraint}`.
   - The host's `ssl:connect` with `verify_peer` and the same file: `ok` for both.
   - `pkix_path_validation` alone: `{bad_cert,unknown_critical_extension}`.
   - Leaves with a critical keyUsage, SAN or policies, and intermediates with critical nameConstraints, all connect.
5. Fix: check the signature alone (`public_key:pkix_verify`), or give a `verify_fun` that passes unknown critical extensions, which `ssl` has judged already. The user sees the connection made. No test covers it.

**C3.2. `Fs.rename` of a file to `archive/`, a directory that stands, answers `NotFound`.**

1. `src/runtime/ern_fs.erl:591`, `not_renamed/2`.
2. `{{ok, #file_info{type = directory}}, {ok, _}} -> {error, not_regular}; _ -> {error, enotdir}`
3. E.17: "A `rename` of a directory onto anything else, or of anything else onto a directory, answers `Left(NotAFile)`." The mending took the first half through the host's `enotdir` and the second through its `eisdir`. With a separator at the end the host says `enotdir` of the second half too, and it falls to `NotFound`. The program is told that nothing is there. Not a regression, by the old code's reading: it is the case beside the one mended. Who meets it: a first user, by the habit of `mv a.txt archive/`.
4. `S/w/mv.ern` printed:
   ```
   rename a.txt to archive: Left(Io.NotAFile)
   rename a.txt to archive/: Left(Io.NotFound)
   rename a.txt to archive/.: Left(Io.Other("file busy"))
   stat archive/: Right(Fs.Directory)
   ```
5. Fix: in `not_renamed/2`, a first path that exists and is no directory, onto a directory, is `not_regular` too. The user sees `NotAFile`. `fs_rename_of_a_directory_onto_a_file_test` holds `{"full", "plain/"}` and not `{"plain", "full/"}`.

**C3.3. §12.1 gives the wrong constructor for a mode the terminal refuses.**

1. `report/runtime.md:91`.
2. "serves answers `Left(AtLimit(text))` as any request does (§12.5), and so does one whose mode the terminal cannot be put in, `text` the reason."
3. The code answers `Left(Other(text))` (`ern_tty.erl`, `mode_unset/1` and its comment), and `no_stty_test` and `unreadable_settings_test` hold `Other`. The sentence said `Other` at `45f23c36`; the change of `Other` to `AtLimit` took the mode along. Who meets it: a reader of the report who matches on it.
4. `S/w/mode.ern` under `script`, with a preloaded `tcsetattr` that fails: `Left(Io.Other("the terminal's mode could not be set: stty: 'standard input': Input/output error"))`.
5. Fix: the report's sentence. The user sees nothing.

**C3.4. E.23's list of what `Os.start` answers is stale.**

1. `report/library.md:1074`.
2. "and `Left(Other(text))`, the host's reason, when it cannot start for another"
3. A program's name too long answers `NameTooLong`, and the limit of open files answers `AtLimit`. E.1's list for `Os` has both, and CHANGES cites E.23 for the first.
4. `S/w/osl.ern`: `/` and 300 letters gives `Io.NameTooLong`; `/bin/true/x` gives `Io.NotFound`; `/tmp` gives `Io.Denied`. The limit of files I read in the code and did not run.
5. Fix: the report's sentence. The user sees nothing.

**C3.5. The host's limit of processes answers `Other` from `Os.start`, where E.1 says `AtLimit`.**

1. `report/library.md:267`; `src/runtime/ern_io.erl`, `host_error/2`.
2. "`AtLimit(text)` is a request that one of the host's limits leaves no room for, and that may succeed once something is given back."
3. A fork refused with `EAGAIN` is that case, and answers `Other`. CHANGES says so on purpose, but E.1's sentence takes it in. A program that waits and tries again on `AtLimit` misses it. Who meets it: one at the user's limit of processes.
4. `S/w/osl.ern` with a preloaded `fork` that fails: `Io.Other("resource temporarily unavailable")`.
5. Fix: `AtLimit` for `eagain`, which the user sees, or a narrower sentence in E.1. I found no test in `src/runtime/test` that holds this answer.

**C3.6. `Fs.copy` of a source others may not read is refused near the host's longest path.**

1. `src/runtime/ern_fs.erl:452`, `made_privately/2`.
2. `New = filename:join(Directory, filename:basename(Place))`
3. The new file is first made in `.ern-` and sixteen digits, a directory beside its place. So a destination within 22 bytes of the longest path answers `NameTooLong`, though the same path is written and copied to otherwise. By the reading, 0.16.1 made the file in its place. Who meets it: only one who builds it.
4. `S/w/longcopy.ern`, at a path of about 4,085 bytes: `public Right(Unit)`, `private Left(Io.NameTooLong)`, `write Right(Unit)`.
5. Fix: a short fixed name inside the private directory saves the base name's length; or one line in the known issues.

**C3.7. `hold_lock` leaves the `ernest.pid` it made on three of its failures.**

1. `src/runtime/c_src/ern_exec.c:1031-1093`.
2. "A file it made and cannot write is removed."
3. Only the last branch unlinks. A failure of `byte_lock`, `node_locked`, `fstat` or `fchmod` after the file is made leaves it empty. §12.5: "A start that cannot write the file removes the one it made." A short `pwrite` also reports a stale `errno`. The next start takes the file over, so the harm is small. Who meets it: one whose node directory is on a file system without locks.
4. In `S/lock`, with a preloaded `fcntl` that answers `ENOLCK`: `ern run: n/ernest.pid: no locks available`, status 1, and an `ernest.pid` of 0 bytes left.
5. Fix: one way out that unlinks where `made`. The user sees no file left.

**C3.8. A race in `own_terminal/1` faults the reader of lines with a `case_clause`.**

1. `src/runtime/ern_rt.erl:5389`.
2. `case ets:lookup(?LAUNCH, reading) of [{reading, Kind}] -> ok; [{reading, Other}] -> ...`
3. The steps: a first subscription claims `keys`. A reader's `insert_new` answers false. The subscription is refused and `disown_terminal/0` deletes the row. The reader's `lookup` answers `[]`, and no clause takes it. The race stood in 0.16.1. In 0.17.0 the claim is made before every refusal, so more paths reach it. Who meets it: only one who builds it.
4. Shown on the function alone, not in an Ernest program. `S/w/claim.erl`, two processes: `keys {{case_clause,[]}, [{ern_rt,own_terminal,1,[...{line,5394}]}...`.
5. Fix: `[] -> own_terminal(Kind)`. The user sees no change but the missing fault.

**C3.9. E.27's order of answers leaves out `AtLimit`.**

1. `report/library.md:1232`.
2. "a spawn `NotListed`, `Unreachable`, `Timeout`, `NotLoaded` and `Other`, a compute the same"
3. The text below it answers `Left(AtLimit("error:system_limit"))` for a full table, and the order does not say where it stands. Who meets it: a reader. By reading alone.
4. No program.
5. Fix: the report's sentence. The user sees nothing.

**C3.10. CHANGES cites the wrong appendix for `Char.isFormat`.**

1. `CHANGES.md:179`.
2. "among them: Appendix E.3."
3. `Char` is Appendix E.6; E.3 is `Map`. Who meets it: a reader of the release's changes.
4. The two headings, `report/library.md:356` and `:469`.
5. Fix: `E.6`. The user sees the right pointer.

**C3.11. Two small ones, argued and not shown.**

1. `ern_rt.erl`, `subscribed_to_faults/2` (about line 4111); `ern_fs.erl`, `made_privately/2`.
2. For the second: `_ = file:del_dir(Directory)`.
3. First, a subscriber's courier for faults, killed by foreign code, leaves its row. A later `Process.subscribeFaults` then updates the dead courier, and nothing is delivered. Second, a program that ends inside `made_privately/2` leaves an empty `.ern-<digits>` directory. The window is microseconds, since the bytes are copied after the rename. Both are met only on purpose.
4. No program shows either.
5. Fix: look whether the courier lives before updating it; nothing, or a known-issues line, for the second.

##### Clarity

**C3.12.** `ern_rt.erl`, above `hold_terminal/1` (about 5333). Two comments run together. The first, "doing both ends the program with a fault, as Deadlock ends it", is `own_terminal/1`'s matter, and no longer holds: §12.1 says the process that makes the second claim faults. Delete it.

**C3.13.** `ern_rt.erl`, `killed/2`'s comment says "Every end the runtime gives from outside ... comes here" and lists the callers. It leaves out the evaluator's (`evaluator_ended/2`, line 6782, and line 6896) and an open file's at a restart (`ending/1`, line 7495). State the rule and drop the list.

**C3.14.** `ern_rt.erl:2062`, `reaper/1`'s comment lists the processes the reaper holds. It leaves out the killer, the turns, the settlers and the fault couriers.

**C3.15.** `ern_exec.c:844`, `byte_lock`'s comment says "over one byte of a node's file". `hold_job_lock` uses it on a job's lock, with a bare `0` at line 1167 where every other caller names the byte (`NUMBER_BYTE`).

**C3.16.** `ern_exec.c`, the comments of `byte_lock` ("as Operation says"), `is_named` ("Whether Path") and `wait_for_let_go` ("exits with Status") name parameters in Erlang's case. They are `operation`, `path` and `status`.

**C3.17.** `ern_tcp.erl`, the comment above `opened` (about 235) cites `ern_rt:evaluate/3` for "what an owner holds is what watches it". That is now `is_owner/0` and `owned/1`.

**C3.18.** `ern_io.erl`, `host_error/2`'s clause for `emfile` and `enfile` takes `{'Other', Text}` from `other/2` apart to build `{'AtLimit', Text}`. A function that answers the text alone would serve both.

**C3.19.** `ern_os.erl:894`, `sizing(Size, _Running)` names a program `_Running`, where the clause above and the callers say `Program`.

**C3.20.** `ern_code.erl:59-68`, the export list has `is_unopened/1,` alone on its line after an edit.

**C3.21.** `ern_peer_tests.erl:301-303` and `ern_show_tests.erl:203`: comments left with one line cut short and one overlong after an edit.

**Kept for an earlier reason:** I found nothing in this diff that a later rule made needless. `ern_code`'s `nearing/1`, `limits_reached/2` and `counts/0` are exported for tests alone, and `nearing/1`'s comment says so.

##### Where the language made the work harder

Nothing stopped a program. One friction: a small TCP program nests four matches deep, for `listen`, `port`, `connect` and the read, where the function's result is no `Either` and `let _ <-` does not serve.

##### The tests

Judged by reading. I took no change out and ran none of the clone's test modules.

**Would fail without their change:**
- Files and the helper: `copy_bits_test_`, `copy_at_the_file_limit_test_`, `helper_reads_the_outputs_in_turn_test`, `unwritten_node_file_test`, `fs_rename_of_a_directory_onto_a_file_test`, `fs_path_a_separator_ends_test`, `fs_remove_a_directory_not_empty_test`, `fs_loop_and_long_name_test`, `fs_path_too_long_test`, `os_command_refusals_test`.
- Loads, reaper, restarts: `load_turns_taken_in_order_test`, `killed_runner_leaves_its_tables_to_its_reaper_test`, `launch_waits_for_a_killed_runners_reaper_test`, `alarm_asked_as_restart_waits_test`, `subscribed_as_restart_is_taken_test` (its faults half), `subscribed_as_its_process_ends_test`, `subscribed_as_restart_waits_test`, `entry_process_at_the_programs_end_not_reported_test`, `exiting_wraps_subscriber_is_not_waited_for_test`, `kill_in_a_native_call_holds_nothing_test`, `kill_together_with_a_native_call_test`, `restart_reaches_every_wait_test`, `callee_ended_without_site_test`, `requests_end_without_a_scan_test_` (not its part on the reads' time).
- Peers: `spawn_by_identity_and_a_quoted_lack_test`, `compute_caller_test`.
- Terminal and input: `stdin_line_not_utf8_test`, `first_input_refused_test`, `fault_before_refusal_test_`.
- TCP: `connect_given_no_time_test`, `connect_bounds_the_look_up_test`, `connect_at_a_full_table_test_`, `accept_at_the_file_limit_test_`, `tls_verified_takes_a_chain_under_an_authority_alone_test`, and the TLS tests that hold `BadFile`.
- Strings, bytes, numbers: `string_searches_find_a_paired_line_feed_test`, `string_searches_read_near_the_match_test`, the string searches at line ends, `segment_range_test`, the new line of `segment_overflow_cause_test`, `variable_type_test`, the `pow` lines of `int_edges_test`, the `isFormat` lines of `char_test`.

**Would pass before their change too:** `open_behind_the_look_test_`, `write_of_no_bytes_test`, `requests_given_a_long_time_test`, `no_signal_ignored_test`, `restart_limits_window_passes_test`, the supervisor's `limits_window_passes_test`, `subscriptions_end_with_their_process_test`, `pipe_after_the_look_test_`, `alarm_set_again_before_its_moment_test`, the names added to `tls_verified_takes_a_wildcard_test`, `width_test` (renamed only), `string_lines_test`, `string_strip_suffix_test`.

**Changed behavior that no test holds:** a critical extension under `Verified` (C3.1); a file renamed onto `dir/` (C3.2); the failures of `hold_lock` before its write (C3.7); `Os.start`'s answer at the limit of processes (C3.5).

##### Tried and sound

- **Restart sweep.** `S/w/sweep.ern`: a `OneForAll` supervisor restarted fourteen children twice. They waited in `Process.run`, `runEach`, `Test.capture`, `Os.run`, `acceptForever`, a socket's and a program's `readForever`, a `Tcp.connect` with no answer, `Clock.sleep`, a load that never ends and one behind it in turn, a nested `restarting`, `Test.faults` and a `receive`. All began again each time, `Process.live()` stayed at 31, and no child program was left.
- **Kills beside restarts.** `S/w/stress.ern`: 60 rounds of 60 restarting processes with alarms, monitors, subscriptions, listeners and open files, each killed twice at once. Every `Down` came. The host's processes (56) and ports (5) were the same before and after.
- **The two writers.** `io:format`, `standard_error` and `Io` in turn, inside `Test.capture` and out: order kept. A foreign flood at the program's end: no hang.
- **Loads.** `Code.load` at its refusals, within a load, and with its first loader killed.
- **String searches.** 300,000 random strings of joining code points, against a plain definition of E.5: no difference.
- **Foreign returns.** Fifteen returns that do not match their types: each cause names its place.
- **A deadlock's lines**, and ten functions of `Fs` over sixteen shapes of path, which gave C3.2.

##### What I read

**Whole:** both briefs; the diff; `docs/code_style.md`; `docs/design/runtime.md`; `ern_exec.c`; `ern_streams.erl`; `ern_private_dir.erl`; `ern_bits.erl`; `ern_rt.erl` from line 499 on.

**Whole but for long lines, which I cut:** `docs/code_glossary.md`; CHANGES' section 0.17.0; §6.5, §6.6, §6.9, §6.10, §8.4 to §8.6, §12 to §12.5, E.0, E.1, E.15 to E.18, E.21 to E.23, E.27, E.28.

**In part:** `ern_tcp.erl`, `ern_tty.erl`, `ern_fs.erl`, `ern_stdin.erl`, `ern_string.erl`, `ern_io.erl`, `ern_os.erl`, `ern_code.erl` and the job's `ern_out.erl`, each at its changed functions and their callers; E.5; the known issues by family; `otp_bugs.md` by its headings and by search.

**Through the diff alone:** the first 500 lines of `ern_rt.erl`; most of `ern_peer.erl`; the test modules, but for the tests I looked up.

**Not at all:** §8.7 whole, §12.6, §12.7, §12.9, and E.24 beyond `capture`. So the peers' half, across nodes, is the part I judged least, and I ran nothing across two nodes.

Nothing in the clone or a repository was changed, and nothing I started still runs. My small programs are left in `S`.

### C4: the shell's Erlang and the installation

#### C4: the shell's Erlang and the installation's

All programs ran with the clone's `ern`, or with an installation the clone's `make install` made under my scratch. My scripts are in `release_0170/scratch/C4`. Below, `S` is that directory and `CLONE` the clone.

I found no defect in `:reload`, and five in how packages and archives are read. A first user meets C4-1. The rest take an unusual or a made archive.

##### Defects

**C4-1. Lines that name a package by its version drop its `-dev`.**

1. Place: `CLONE/src/toolchain/builder/ern_package.erl:311`, `:820` and `:937`. The shell half reaches them through `ern_installation:built/2`.
2. Quote: `earlier_line(lists:flatten([Name, " ", Version, " is written for ern "]), …`. `Version` there is the entry's.
3. §11.9 says of a `VERSION` with `-dev`: "a job writes it whole, `leaf 0.3.0-dev`". Three of the two jobs' lines write the entry's numbers instead, and so does one of `ern build`'s. One run then names one package by two versions. A first user meets it: an author who installs a checkout between two releases, which is what `-dev` was added for.
4. With `leaf/VERSION` holding `1.0.0-dev`, `mid/VERSION` holding `0.1.0-dev`, and `mid` needing leaf 1.1.0:
   - `ern install mid` printed `ern install: mid 0.1.0 needs leaf from 1.1.0, and leaf 1.0.0 is installed; ern install puts a later one there`.
   - The next command, `ern install`, printed `ern install: leaf 1.0.0-dev is installed`.
   - A package `bld` of `1.0.0-dev` that does not compile printed two lines in a row. The first is `ern install: bld 1.0.0 is written for ern 0.11.0, and this is ern 0.17.0-dev; install a later release of bld`, and the second `ern install: bld 1.0.0-dev does not build, and no bld is installed`.
   - `ern build` over a link to a checkout at `0.1.0-dev` printed `ern build: mid 0.1.0 is written for ern 0.16.0, …`.
5. Fix: write the version `ern_package:version_held/1` gives in these lines, and the entry's only where the line speaks of the entry. A user sees it. No test holds these lines for a `-dev` package; `dev_version_test_` covers the others.

**C4-2. The bound on pax records is on one header, not on "pax records before one member".**

1. Place: `src/shell/ern_unpack.erl:196`, with `?READ_LIMIT` at `:47`.
2. Quote: `inflating(read2, {?INFLATING, Count}) when Count > ?READ_LIMIT -> {error, efbig};`
3. §11.9 refuses an archive "with pax records longer than that before one member", 1 MiB. The code tests each read. Several `x` headers under 1 MiB, one after another, pass, and the host keeps the records of all of them. Only an archive made for it meets this. `ern install x.tar.gz` checks no digest first.
4. 400 headers of 1 MB before one member, an archive of 417 KB, was unpacked in 3.0 s. The run held 504 MB resident, against 99 MB for one such header.
5. Fix: sum the sizes read since the last member's header, and refuse past the limit. A user sees `file too large` where such an archive was taken. The build found that long names together do the same, and one count over the whole archive bounds both.

**C4-3. A block of 512 bytes that is no header can be read as one, and a file is then lost without a word.**

1. Place: `src/shell/ern_unpack.erl:228-249`, `sparse_refused/2` and `is_octal/1`.
2. Quote: "Whether Sum may be a header's checksum, … which tells a header from pax records as long as one."
3. It does not tell them apart. It asks only that bytes 148 to 155 are octal digits, spaces or NUL. Pax records, or a GNU long name, of exactly 512 bytes can hold a date there. Only an archive built on purpose meets it.
4. A pax sparse file whose records are 512 bytes with `20261225` at byte 148 was unpacked as a plain file of 1,024 bytes, its map and its data. A regular file with a GNU long name of 512 bytes, `20261225S` at byte 148, was missing from `lib/ln512`, and nothing was said of it.
5. Fix: compare the checksum with the block's own sum. A user sees the first refused and the second unpacked. No test held the distinction. The build knows a header by its place instead.

**C4-4. A regular file named `BUILD` at an archive's top is dropped without a word, where `ern install dir` keeps it.**

1. Place: `CLONE/src/shell/ernest/unpack/rules.ern:178`, and `CLONE/src/shell/ernest/install.ern:518-531` (`isCopiedAtTop`).
2. Quote: `#(_, _ :: top :: _) when isDirectory(top, "build") -> None`.
3. §11.9 says "a member **under** the directory's `build` is not unpacked". A regular file at that name is not under it. The new case folding makes a Bazel `BUILD` file such a name. The directory path tests `Some("build")` alone, so the two paths give two packages. An author whose repository holds a `BUILD` file meets it, and loses only that file.
4. One package with `BUILD` and `LICENSE`: after `ern install bld`, `lib/bld` holds `build BUILD LICENSE package.conf src VERSION`. After `ern install bld-1.0.0.tar.gz` it holds `build LICENSE package.conf src VERSION`. Both have status 0 and say nothing. On a file system that folds case, the copy from the directory would put a file where the build must make its directory. I could not show that on this machine.
5. Fix: say in §11.9 that a member named `build` in any case is not unpacked, and fold the case in `isCopiedAtTop` too. A user sees one file fewer from a directory. The two paths' difference has no test.

**C4-5. The refusal of a pax sparse file names a file the packer does not have.**

1. Place: `CLONE/src/shell/ern_unpack.erl:228-240`; the test is `ern_unpack_tests:sparse/0`.
2. Quote, from that test: "a sparse file is refused as neither a directory nor a regular file, by its name".
3. GNU tar's pax forms 0.1 and 1.0 put a made-up name in the header and the real one in a `GNU.sparse.name` record. The line gives the made-up one. In every form it says the file is no regular file, which it is on the packer's disk, and never says `sparse`. An author who packs a file with holes by `tar --format=pax --sparse` meets it, a rare case.
4. `u2.sh` packs `priv/table` by GNU tar 1.35. The refusals were `pax10-1.0.0/priv/GNUSparseFile.2898346/table is neither a directory nor a regular file`, and the same with `GNUSparseFile.2898323` for form 0.1. Forms 0.0 and GNU's own name `priv/table`.
5. Fix: give the member its `GNU.sparse.name`, and say `is a sparse file, which no package holds`. A user sees it, and §11.9 and CHANGES.md carry the words.

##### Matters of clarity

All of these are a maintainer's alone. None changes what a user sees.

**C4-6.** `ern_shell.erl:4956`, `reload_finds/3`. The first element of its pair has two kinds of meaning: `{changed, File}` for a source, and `{none, Held}` or `{package, Held}` for a module without one, `Held` itself `{changed, Form}`. Four comprehensions in `reload_changed/1` and `mends_against/4` take it apart by position. Fix: answer `{source, Change, File}` or `{form, Sourceless, Held}`.

**C4-7.** `ern_shell.erl:5310`, `users_left/2`. `{_, Left} = used_placed(…)` does not match `{nowhere, Dependency, Placing}`, which `used_placed/3` also answers. By reading, it cannot come here, since what a loaded module uses is loaded. I found no program that reaches it. Fix: say so in the comment.

**C4-8.** `ern_shell.erl:4377-4378`. `"; :reload brings in what has changed"` is written twice in one `case`, and its words a third time at `:4062`. Fix: one function for the words.

**C4-9.** `ern_shell.erl:5002-5005`, `is_toolchains/1`. Its comment cites `ern_tree:libraries/0`, and the code reads `ern_tree:build("libs")`. Fix: cite what the code reads.

**C4-10.** `ern_installation.erl:275`, `opened/1`. The name says that something is opened. The function sets modes so that every user may read what the build wrote. Fix: `made_readable/1`.

**C4-11.** `ern_shell.erl`, `waiting/1`. "The host reads a stack of a process that runs as it reads its status, once the process takes the ask" does not say what matters: the status and the stack are read by two asks, and the process may move between them. Fix: say that.

**C4-12.** `ern_shell.erl:4386`, `held_file/2`. It answers a `.erc` or a `.ern`, and `held_form/2` then tests the extension to learn which. The name and the comment's first line speak of "the file". Fix: answer `{form, File}` or `{source, File}`.

**C4-13.** `CLONE/test/ern_shell_tests.erl:3581-3598` and `:6574-6591`. The same helper writes and builds a package tree in two tests, my lines of the clones' listing. Fix: one helper in the module.

##### Where the language made the work harder

Nothing. The Ernest I wrote was small.

##### The new tests

Judged by reading the diff.

- **Would fail without their change:** the `:reload` and `:load` tests, `killed_input`, `ended_by_the_host`, `slot_in_a_blocks_let`, `prelude_constructor_doc`, `foreign_prints_on_the_screen`. Of the installation and unpacking: `refused_modes`, `replaced_version`, `dev_version`, `kept_manifest`, `given_file_named`, `empty_path`, `unwritable_no_argument`, `build_case`, `beams_case`, `combining_names`, `sparse`, `unreadable_records`.
- **Would pass without a change:** `ern_installation_tests:leftovers_test_` and `archive_ebin_test_`, whose rules stood at `45f23c36`. Of `write_refusals_test`, only the words of `dirfile` are new. `lib_unwritable_test` looks the same to me: cover, and no regression.
- **Behaviors no test holds:** a name longer than 1 MiB refused `file too large` (I ran it, and it is, for a GNU long name and a long link); C4-4's regular file; the lines of C4-1.

##### What I tried that held

- **Reload:** twice over a changed type and back; with a name forgotten that another declaration holds, a function, a process and an open file among them; with a shadowed function. Over a form of `--load-path`, a form damaged, removed, replaced by a directory and by another module's form.
- **Interrupts:** `C-c` at sixteen moments of a reload with 40 dependent declarations. Each gave a killed binding or a whole reload, and no interrupt reached the next input. Also `C-c` in a new module's binding.
- **Attached:** two sessions on one node that reload in turn, a form of the node's load path reloaded, and `C-d` during a load.
- **Archives:** names with an empty, `.` or `..` segment, a trailing `/` on a file, U+0000 and a line feed, a pax `path` against a GNU long name, a global `path`, two `path` records. Also an archive of two gzip members, refused.

A wait with no interrupt behind another load is in `known_issues.md` as it stands, so it is left out.

I found no copy, helper or check kept from an earlier milestone's reason alone.

##### What I read

- **Whole:** the diff of my part, but for the few tests at the diff's end that only moved; `ern_unpack.erl`; `ern_installation.erl`; `rules.ern`; §11.2 of `shell.md`; §11.9; `docs/code_style.md`; `docs/design/install.md`.
- **In part:** `ern_shell.erl`: every changed function in the diff; loading, reloading, the slot, completion's names and the interrupt's frame whole in the file; documentation, versions and the reading of a form in the diff alone, tried by running. `install.ern`, `shell.ern`, `ern_package.erl`, `ern_rt.erl`, `ern_code_load.erl`, `docs/design/shell.md` (its shape, processes and loading), the glossary's lines that name the shell, `known_issues.md`'s sections on the shell and packages, and the host's `erl_tar`.
- **Not at all:** the unchanged parts of `ern_shell.erl`, `unpack.ern`, and the shell's other Ernest modules. I ran one test module, `ern_unpack_tests`, and none of the shell's.

I edited nothing in the clone or the checkout, and `git status` is clean in both. No process of mine runs, and the installation I made is removed.

### C5: the command line, the builder and the shared code

#### C5: the command line, the builder and the shared code

Read at `d44f8d42`. `CLONE` is `clone`. `CB` is `CLONE/src/toolchain/builder`, `CC` is `CLONE/src/toolchain/cli`, and `T` is `CC/test/ern_cli_tests.erl`. Report lines are of `CLONE/report/toolchain.md`. Every command below was run by me with `CLONE/bin/ern`, `HOME` under my scratch directory. None of the defects stands in `known_issues.md` or `otp_bugs.md`; I searched both by word.

##### Defects

**C5-1. A module moved to a library: the build of one file passes, and the run still runs the old module.**
- Place: `CB/ern_build.erl` `compiled_found/3` (3180) and `stale_forms/2` (3203). §11.1 lines 122 and 164: "Single-file mode does not sweep."
- What: a build passes over a stale `.erc` and takes the module from the next root. In single-file mode it leaves the stale file. `ern run`, `ern test` and `ern shell` have no notion of stale, so they take it. This is the case `CHANGES.md` line 74 says is mended. In 0.16 the build refused until the file was removed.
- Who: a first user who moves a module to a library and builds one file.
- Shown: a package with `src/util.ern` giving 1, built with `ern build src`. Then `src/util.ern` is removed and `ext/util.ern` gives 2.
  ```
  $ ern build --load-path ext --verbose src/main.ern
  read Util from ext/util.erc
  compiled Main from src/main.ern to build/main.erc      [status 0]
  $ ern run --load-path ext build/main.erc
  1                                                      [status 0]
  ```
- Where the two interfaces differ, it goes in a circle. I dropped my own `json.ern` for the library `Json`. `ern build main.ern` gives status 0. `ern run main.erc` then says `Main was compiled against another Json; ern build compiles Main again`, and so do test and shell. The same build again changes nothing.
- `ern build` of the directory removes the file and mends both. At a named package's namespace the single-file build removes it already (§11.9 line 795).
- Fix: a build removes each stale form it passes over for a module it takes, in both modes, and says `removed`. A user sees it, and §11.1's line 164 changes. No test holds single-file mode; `stale_erc_hides_no_module_test` holds the directory's.

**C5-2. `ern test --package-dir chart chart/src` names a build that is refused, and goes in a circle.**
- Place: `CC/ern_cli.erl` `written_to/2` (1643): `beside` wherever `--package-dir` is given. §11.2 lines 172 and 246 promise "what builds it".
- Who: a first user who follows the refusals.
- Shown, from above the package, each line following the one before:
  ```
  $ ern test chart/src
  ern test: chart/src stands in the package chart, which ern test did not read; --package-dir chart reads it
  $ ern test --package-dir chart chart/src
  ern test: chart/src holds no .erc; build it first: ern build chart/src
  $ ern build chart/src
  ern build: chart/src stands in the package chart, which ern build did not read; start it in chart: ern build src
  ```
  After that build, `ern test --package-dir chart chart/src` says the same as before. `ern run --package-dir chart chart/src/chart.ern` does too.
- Fix: under `--package-dir`, say `start it in chart: ern build src`, and then the job with `chart/build`. A user sees it. `source_not_built_beside_test_` (T:9043) holds the wrong advice.

**C5-3. `ern test .` in a package not yet built names a build that is refused.**
- Place: `not_built/2` (1623) against `beside_no_src/3` (616), two changes of this release made apart.
- Who: a first user, in a fresh checkout.
- Shown: `ern test: . holds no .erc; build it first: ern build .`, then `ern build: . holds the package's src; ern build src builds it`. `ern test --package-dir chart chart` from above does the same.
- Fix: where the path holds the root package's `src`, name `ern build src`, then the same `ern test`, which works once it is built. A user sees it. No test holds it.

**C5-4. A program of an installed package is refused, and the remedy fails where that package uses another.**
- Place: `in_package_read/3` and `in_no_package/3` (565, 584). §11.2 line 200, "the installation's aside".
- What: a job that reads the installation's package refuses a path under that package's own `lib`. The new sentence does say so. But the remedy names the inner package, which has no `lib` of its own.
- Who: one who runs a program from an installed package.
- Shown, in a copy of the installation with `chart` and `twin` installed, `twin` using `chart`:
  - `ern run …/lib/twin/build/twin.erc` says `… stands in the package …/lib/twin, which ern run did not read; --package-dir …/lib/twin reads it`.
  - That command says `…/lib/twin/package.conf: chart 0.1.0 is not under …/lib/twin/lib; ern unpack puts it there`.
  - `--package-dir …/build/package` runs it.
- Fix: do not refuse a path under the `lib` of the package the job did read, or name that package in the remedy. A user sees it. `unread_package_installation_test_` holds only a package outside the installation.

**C5-5. Two cases beside "a path in a package not read" still pass, and they build among the sources.**
- Place: `in_package_read/3` and `beside_no_src/3`.
- Who: a first user with several packages in one directory.
- (a) A package inside a package. With a `package.conf` in `mono` and one in `mono/examples/demo`, from `mono`:
  - `ern build --verbose examples/demo/src` says `compiled Demo from examples/demo/src/demo.ern to examples/demo/src/demo.erc`, status 0. The inner package's manifest is never read.
  - With the inner package built in its own `build` too, `ern test .` runs `Demo` twice.
  - The report disagrees with itself. §11.9 line 743 refuses "a path that stands in a package it did not read". §11.1 line 138 and §11.2 line 200 refuse only a job that "reads no root package of its own".
- (b) A directory above packages, itself none. `ern build --verbose .` says `compiled Chart.Src.Chart from chart/src/chart.ern to chart/src/chart.erc`. That is the fault `ern build .` was mended for inside a package.
- Fix: (a) refuse where the nearest package above the path is neither the root package nor under its `lib`. (b) Refuse, or pass over, a directory below that holds a `package.conf`. Both change what a user sees, and the report must settle which of its two sentences holds. No test holds either case.

**C5-6. The new help beside a stale module names a `use` that cannot work.**
- Place: `CB/ern_build.erl:2571`, `listed/2`. `is_stale/3` answers false for a form that holds another path's namespace, so that form is listed as a module.
- Who: one whose load path's directory lies under the source root.
- Shown: `ern build --load-path libs main.ern`, with a stale `libs/vend.erc`, says `no module Vend …; libs/vend.erc was compiled from libs/vend.ern, which is not there`, with ``help: write `use Libs.Vend`, and `Vend` then names it``. Followed, it gives `libs/vend.erc holds Vend, not Libs.Vend; build with --source-root libs, …`.
- Fix: `listed/2` leaves out a form that does not hold the namespace of its path. A user sees it. No test holds it.

**C5-7. An empty path is taken for the working directory in a package.**
- Place: `in_package_read/3`, through `ern_job:absolute("")`. The comment of `resolved_path/1` (715–721) says an empty word is "not taken for the working directory".
- Who: a script with an unset variable.
- Shown, in a package: `ern build ''` says `. holds the package's src; ern build src builds it`, and `ern doc ''` does alike. `ern test ''` says `: no such file or directory`.
- Fix: a clause that passes over an empty path. A user sees it. `given_path_empty_test` (T:14826) has no package.

**C5-8. The stale test makes a build with nothing to do about twice as slow on a large load path.**
- Place: `is_compiled/3` (2063) and `is_stale/3` (3216). Each name looked up reads and decodes the `.erc` again.
- Who: one with many modules on a load path, by the time alone.
- Shown: 150 modules that write 1,500 names of 150 load-path modules. A build that compiles nothing made 5,100 calls of `read_erc` for some 300 files and took 1,070–1,420 ms. With `is_stale/3` answering false, in a variant of the module in my scratch directory, it took 535–730 ms. With 150 modules in one source root I saw no difference. The machine was shared, so trust the count more than the times.
- Fix: read each form once a job. No text changes.

**C5-9. `ern run` ends in an internal error on a damaged `.erc`.**
- Place: `CC/ern_cli.erl:3283`, `Absent = ern_code:absent_calls(Beam)`, asked before `loaded_unit/5`, where the host's refusal is read.
- Who: only one with a damaged or crafted file.
- Shown, with the name of the `ImpT` chunk changed: `ern: internal error: exception error: no match of right hand side value {error,beam_lib,{missing_chunk,…`, status 70. Other damage is refused rightly as `is not a compiled module`.
- Fix: ask after the load. A user sees the refusal in its place.

**C5-10. `ern build --load-path libs .` deletes a module of the load path it was given.**
- What: where `libs` lies under the source root and `libs/vend.ern` is gone, it says `removed libs/vend.erc`, status 0. This follows §11.1's cleanup as written, and 0.16 did it too. A vendored `.erc` without its source is lost.
- Who: one who builds the case on purpose, or vendors compiled forms under the source root.
- Fix: the sweep passes over the roots a `--load-path` gives. A user sees it, and §11.1 gains a sentence. It can as well be a line in the known issues.

##### Clarity

**C5-11.** `CLONE/docs/code_glossary.md:151` and `CB/include/ern_build.hrl:54, 72`. They name `ern_build:taken_dependents/4`, `dependents/4` and `{module, Namespace, Uses}`. The code has only `dependents/5` and `{module, Namespace}`. Fix the names.

**C5-12.** `CLONE/docs/code_glossary.md:143`, **LoadPath**. It lists the record's fields but not the new `stale_under`. Add it.

**C5-13.** `CB/ern_build.erl:230`, the header of `built_tree/8`: "names an earlier release than the running `ern`'s". Since `d44f8d42` it is a release of an earlier minor. A mending left it.

**C5-14.** `CB/ern_package.erl:269` cites `ern_cli:finder/4` for reading the sticky bit. `finder/4` is now one function of that ending, and `ern_cli:package_above/1` (637), the new caller, is not named. The comment should name it.

**C5-15.** `CB/ern_build.erl:3216` and `3803`, `is_stale/3` and `is_sourceless/3`. Two names for one question. They differ in that `is_stale/3` also tests that the form holds the namespace of its path. The sweep's header says "every stale .erc" and calls `is_sourceless`. Make one the other with its extra test, and let the names say the difference.

**C5-16.** `CB/ern_build.erl:3274, 3287, 3126`: `gone/3`, `changed/4` and `recorded_source/3` each rebuild the path of the recorded source. One helper would serve all three.

**C5-17.** `CB/ern_build.erl`, `standing/3` (720) writes out `ern_job:root_of(ern_job:absolute(File), Namespace)`, which is `form_root/2`, 20 lines above, whose comment says it computes "as standing/3" does. Call it.

**C5-18.** `dependency_interface/6` (2978) unwraps `case Error of {another_build, Text} -> Text; Text -> Text end`. `read_erc/1`'s error is a text or a tagged text, and `compile_advice/4` tests the tag again. Let the reader give one shape.

**C5-19.** `CB/ern_job.erl:185–194`. `shown_in_place/1`'s comment says it is how "a line of `--verbose` names" a file. The verbose line of `emitted({memory, _}, …)` (`ern_build.erl:2893`), `say_read/3`, `say_loaded/3` and `ern_package:said/1` use `shown/1`. Either the comment or the calls are wrong. Only `ern install`'s copy could show a difference, and I did not show one.

**C5-20.** `CB/ern_job.erl:551`: `made_own_directory/2` tries a new name without limit, where `made_beside/4` beside it stops at 16. Two rules for one thing.

**C5-21.** `CC/ern_cli.erl:565–603`. `in_package_read/3` reads as a question or a fact and is a refusal. `IsTold` is "the user said the path is meant", `Mended` is the remedy, and `there/2` says nothing of its work. Better: `unread_package_refused`, `IsMeant`, `Remedy`, `path_from_package`.

**C5-22.** `T` 13074–13079, 15195–15202 and `CB/ern_build.erl:2866`: comments edited without being filled again, one line long and the next short.

**C5-23.** `T:18956`: "refuses it with that rule nowhere" does not say what is tested. It means that the refusal does not carry the ending.

##### Where the language made the work harder

**C5-24.** `Bytes.fromString` and `String.toBytes` are refused as unknown names with no help towards `String.toUtf8`. Those are the names a newcomer tries first. I wrote only small programs, and nothing else stood in the way.

##### Kept from an earlier milestone

- `written_to/2`'s clause for `--package-dir` (C5-2) dates from before a build above the package was refused. "Builds beside the sources" is no longer true there.
- §11.1's "Single-file mode does not sweep" (C5-1) was safe while a build refused a stale form it met.
- I found no unused export, copy or table in my part. The exports that no other module calls are called by tests, by the host or by `bin/ern`, or are the vendored `getopt`'s.

##### Tests

- By reading, each new test I checked would fail were its change taken out. `case_line_before_foreign_print_test_` says itself that the old code failed it in about one run of three. The release line across a minor alone is held by `earlier_line_by_minor_test`. I ran no test module.
- Changed behavior no test holds: C5-1's single-file mode, C5-3, C5-4 with a dependency, C5-5 (a) and (b), C5-6 and C5-7.

##### Tried and right

- **Stale forms:** a module moved into a named package, a linked checkout under `lib` with a `-dev` version, and a rebuild that writes nothing.
- **Packages:** `--source-root` let a refused path through each time. The release line was right across a minor and within one, in `build` and `doc`.
- **From `examples` inside a package:** `ern build --load-path ../build demo.ern` is refused, as the guide says. The command it names drops the `--load-path` and then fails on the package's own module. The guide's rule holds, so I count it no defect.
- **Files written:** private modes, the set-group-ID bit, links, closed directories and read-only files.
- **`package.conf`:** 45 hand-made texts and 200,000 random damages of the reader gave no exception.
- **The rest:** foreign prints in order on both streams, names that are not UTF-8, a closed pipe, and `ern doc` run twice writing nothing the second time.

##### What I read

- **Whole:** both briefs, `code_style.md`, my glossary groups, `CHANGES.md`'s 0.17.0 section, §11, §11.1, §11.3, §11.8 and §11.9. In code: `bin/ern`, `ern_build.erl`, `ern_job.erl`, `ern_conf.erl`, `ern_out.erl`, `ern_private_dir.erl` with its tests, `ern_package_tests.erl` and `ern_build.hrl`.
- **In part:**
  - The diff, but for the removed lines of some capture tests around its lines 6500–6640.
  - `ern_cli.erl`: its changed functions, not every unchanged one.
  - `ern_package.erl`: most of it.
  - `ern_page.erl`, `ern_examples.erl`, `ern_chunk.erl`, `ern_literal.erl` and `ern_tree.erl`: their changes, not whole.
  - `ern_cli_tests.erl`: the changed tests, not the file's 19,297 lines.
  - §11.2 and §11.4: for the most part. `docs/design/install.md`: its first half.
  - `known_issues.md` and `otp_bugs.md`: searched by word, not read through.
- **Not at all:** §11.7, `docs/design/code.md`, `getopt.erl` (outside my part), and the unchanged tests of `ern_chunk`, `ern_diagnostic`, `ern_namespace` and `ern_build`.

I edited nothing in the clone or a repository. My large files are removed and no process of mine runs. Small programs remain in my scratch directory, under `w/`.

### C6: the nodes

#### C6: the nodes, release 0.17.0

`CLONE` is `clone` at `d44f8d42`. `S` is `release_0170/scratch/C6`, where every program below was run. I searched `docs/known_issues.md` and `docs/otp_bugs.md` by word for each defect. None stands there, except as C6-4 says.

##### Defects

**C6-1. A peer that a reload removes while its handshake is under way is let in.**

1. `src/nodes/ern_carrier.erl`, `verify/3`, and `src/nodes/ern_gateway.erl`, its `nodeup`.
2. The key is checked only as TLS shakes hands. The removal's `net_kernel:async_disconnect/1` does nothing for a connection still in its handshake, and the `nodeup` does not ask whether a peer is listed for the node.
3. §8.7 and §12.5 say that a peer a reload removed is refused. The holder of the key being removed is the one who meets it, and can hold the handshake open for up to 7 s.
4. `removed.sh`, whose dialing node waits 4 s between TLS and its name. The removed peer connected, its compute ran on the node, and it stayed after a second reload. 0.16.1 does the same.
5. Fix: the connection of a node that no peer is listed for ended at its `nodeup`, and given no worker.

**C6-2. A dial of a peer listed by name says nothing where the name server does not answer.**

1. `src/nodes/ern_carrier.erl:791-804` (`dial_words/1`), `src/nodes/ern_tls_dist.erl:43` (`select/1`), `src/nodes/ern_epmd.erl:64`.
2. `dial_words(_) -> none.`
3. The host asks `address_please` twice for each dial. The first time is in a check process of `net_kernel`'s, which it always kills; the second is in the process that dials. A lookup longer than 7 s ends the first with `killed`, which has no words, so no line is said.
   - §12.5: "A dial that fails is said by the node that dialed", and "where nothing answers before the dial is given up, `it did not answer`". `CHANGES.md` line 117 promises the same.
   - A first user meets it: a laptop off its network, or a VPN's name server that is down.
   - The comment in `ern_epmd` ("asks it in the process that dials") is wrong for the first call. Each dial by name also looks the name up twice.
4. `unshare -rmn sh S/ns.sh S CLONE/bin/ern`, in a namespace of its own whose name server reads and never answers. Two computes took 14.7 s, printed `Left(Io.Unreachable)` twice, and wrote nothing on standard error.
5. Fix: have `ern_tls_dist:select/1` check only the name's form, `element(1, dist_util:split_node(Node)) =:= node`. I ran that in a copy. The same program then said `the peer a was not reached: it did not answer`, and `non-existing domain` and `connection refused` read as before. The user sees a line where there was none.

**C6-3. Where both nodes dial at once, one may say the other was refused, though it is connected.**

1. `src/nodes/ern_carrier.erl:604-606`.
2. `say_later(["the peer ", Name, " was refused: the dial it answered is not known"])`
3. The host ends the losing dial's process while that dial's TLS still shakes hands. `dialed()` then finds no process and answers `unknown`. The line is false, and §12.5's list of lines does not hold it. Two nodes that list each other's addresses and both send after a loss meet it, so a first user can. 0.16.1 had the line too.
4. `S/a3/both.erc` on two nodes that end the connection and dial each other at one moment, 60 times. One node said it 4 times in 59 connections, each just before the good line:
   ```
   ...02.354Z the peer a was refused: the dial it answered is not known
   ...02.354Z the peer a connected
   ```
   `dialed_at_once_test_` makes this case and does not look for the line.
5. Fix: say the line only where the process monitored is alive and holds no host dialed; fail the check in silence where it has ended. The user loses a false line.

**C6-4. About one refused dial in a hundred is said by no line, and some write the host's crash report in Erlang's terms.**

1. `src/nodes/ern_carrier.erl:791-804` (`dial_words/1`) and `filter/2`.
2. `dial_words({recv_status_failed, {error, Reason}})` is the only reason of the host's handshake it reads.
3. A refusal that comes a moment earlier ends the dial in another way: `{f_send_failed, {error, einval}}`, a plain `shutdown`, or a failed match in the host's `inet_tls_dist:hs_data_ssl/2` (`{badmatch, {error, enotconn}}`).
   - None has words, though §12.5 has the line say `it closed the connection`.
   - The failed match also writes the host's raw report, against §12.5's "the host's own reports of its nodes are not written".
   - A first user whose key is not listed can meet it. It is rare: 25 programs of one dial each all said the line.
   - The design note says a reason with no words "is not said", which the report does not.
4. `ern run --config-dir b a2/many.erc 500` against a node that does not list b, with the host's trace of `dial_words/1`:
   ```
   3  {shutdown,none}
   2  {{f_send_failed,{error,einval}},none}
   491  {{recv_status_failed,...},<<"it closed the connection">>}
   4  {{{badmatch,{error,enotconn}},[{inet_tls_dist,hs_data_ssl,2,...
   ```
   and on standard error, four times: `=ERROR REPORT==== ... Error in process <0.1717.0> on node 'ernest@b3e5...' with exit value: {{badmatch,{error,enotconn}}, [{inet_tls_dist,hs_data_ssl,2,...`. A run of 1000 had 8 with no words, one of them the raw report.
   - A near-full table of processes has the same fault. With room for 3 or 4 processes, `a1/near.erc` wrote the raw report of a `system_limit` and no line; with room for 2, nothing at all. `otp_bugs.md` 15 holds the raise, and not that a dial writes it.
   - `otp_bugs.md` does not hold the `enotconn` match. The host expects only `einval` from `ssl:peername/1` there.
5. Fix: give `f_send_failed` and the `badmatch` their words, and stop in `filter/2` the host's report of a dial's process. `shutdown` is also how a simultaneous dial loses, so it needs a look at whether a connection stands. The user sees the line, and no Erlang.

**C6-5. A reload that renames one peer and gives its old name to a new one reads the wrong way round.**

1. `src/nodes/ern_carrier.erl:390-400`.
2. `%% the removals first, since a peer whose key changed is one removed and one added under one name`
3. This is the case beside the one mended (`CHANGES.md` line 65). Additions are said before renames, so the new peer reads as the one renamed. A first user who shifts names meets it.
4. Peers `b=K1`, reloaded as `b=K2, c=K1`, printed `the peer b was added`, then `the peer b is now named c`.
5. Fix: say the renames between the removals and the additions. The user sees two lines in the other order. `reload_lines_test` holds the present order.

**C6-6. A dialing node's own refusal is said at every dial, where any other failed dial is said once.**

1. `src/nodes/ern_carrier.erl:482-498` (`refused/3`, `refused_dial/1`); `docs/design/nodes.md:31`.
2. "A dialing node's refusal of the node that answered its dial is said each time (§12.5)."
3. A program that keeps sending to a peer whose directory was made again writes a line for each dial. The deployment guide (line 186) states it. The report does not, though the design note cites it for that.
4. `a1/tries.erc`, 200 computes on a peer whose address an unlisted key answers: 200 lines `... was refused: no peer has its key; it answered the dial of the peer a`. With another listed peer's key there: 200 lines `the peer c was refused: it answered the dial of the peer a`.
5. Fix: keep these words in the gateway's `said` as the others are kept, or give §12.5 the sentence. The first changes what a user sees. It is arguable, so it is the user's to decide.

**C6-7. A peer's X25519 key is refused in words that are false.**

1. `src/nodes/ern_node.erl:848-867`.
2. `catch _:_ -> none`, then `" is not one public key in PEM"`.
3. The host's decoder raises for an X25519 key, and the raise is read as no PEM. §12.5 and `CHANGES.md` line 64 give `is not an ed25519 key`, which the node's own private key of that kind gets. One who made the key with `openssl genpkey -algorithm x25519` meets it.
4. A `public-key` of that kind: `ern run: b/ernest.conf: peer "p"'s public-key is not one public key in PEM`. `ern reload` says the same.
5. Fix: read the algorithm from the entry's DER, or answer `not an ed25519 key` where `pem_decode` gives one `SubjectPublicKeyInfo` and its decoding raises. The user sees the right words.

**C6-8. An ed25519 entry whose DER is not the one every node writes is taken, and that peer can never connect.**

1. The same clause, `{#'ECPoint'{}, {namedCurve, ?'id-Ed25519'}}`.
2. "one of another kind no node holds"
3. Only the algorithm is read, so a point of 31 bytes or none, a NULL parameter, trailing bytes and a long-form length all pass. The name is the digest of these bytes, so it matches no certificate. Only one who makes the entry by hand meets it, so a line in the known issues is enough.
4. `S/keys/{short31,empty,nullparams,trailing,longform}.pem`: the node started with each.
5. Fix: take only the 44 bytes, the 12 of the fixed prefix and the key's 32. The user sees a refusal where a peer never connected.

##### Tests

By reading, each new test would fail without its change, but for these:
- `dialed_at_once_test_` holds the host's own behavior, passes without any change of this release, and passes over C6-3's line.
- `reload_address_test_`, `reload_interval_test_`, `reload_measures_test_` and `pieces_test_` hold behavior that was there. `reload_key_test_` fails without the change only by the order of its two lines.
- `unreached_test_` and `unlisted_test_` can fail about once in a hundred or fewer runs, by C6-4.

Changed behavior that no test holds:
- A failed dial said again for another reason, and what was said forgotten as a reload removes the peer. The third way, again after the peer has connected, I ran by hand and it holds.
- An attached shell's node saying nothing of its failed dial. `attach_refused_test_` looks for its own line and passes over any other. By hand it holds.
- A dial by name whose lookup does not answer (C6-2).
- "At a full table of processes each line is said", the `said` answer of `counted/4`.
- `Peer.utilization` given 0 or less asking the peer nothing. `given_no_time_test_` holds only the answer.
- A load within a load that faults while the outer goes on. A module the inner one evaluated must be evaluated again at its turn. I ran it (`S/l1`) and it is right: `Low evaluated` is printed twice, and the outer load answers `Right(Unit)`.
- `src/nodes/test/ern_gateway_tests.erl` did not change, though the gateway gained the watching of dials. Only the node tests reach it.

##### Clarity

**C6-9.** `ern_carrier.erl:62-66`, `waiting/0`: a limit named as a state. In `ern_tls_dist.erl` it is bound to `Waiting` (line 143), and `Waiting` is also the map of pending connections (line 103), which is `Pending` everywhere else. Name the limit `most_waiting/0` and the map `Pending`.

**C6-10.** `said` has four meanings: a field of `#dials{}`, an atom kept in that field, the functions `said/1` of `ern_gateway` and `ern_carrier`, and an answer of `counted/4`. The atom could be `already_said`, and `counted/4`'s answer `uncounted`.

**C6-11.** `ern_carrier.erl:766-778`, `unreached/2`: `is_atom(Node)` is always true, and `host(Key)` is `Host` itself. One comparison, `ern_peer:host_of(Node) =:= Host`, does the work of the inner `case`.

**C6-12.** `dial_words/1`'s comment calls a `killed` dial one "the host killed". It is the check process of every dial (C6-2). With `select/1` as proposed, the gateway watches one process a dial and not two.

**C6-13.** `docs/code_glossary.md`, **Dialed**: "the host a dial dials ... `dialed/0`". `dialed/0` now answers the process and the host. The gateway's `Dials` and `Watched` and the carrier's `Counts` have no entry.

**C6-14.** `ern_carrier.erl:10`: "the listener started ... (start/2)". The function is `start/1`.

**C6-15.** `ern_carrier.erl:300-306`, `attaching/1`: the comment names the end and the loss of the session's node. A dial of it that fails is now unsaid too.

**C6-16.** `ern_exchange.erl:91`: `its time ran out before the function's reach arrived`. §12.7 says "before the function's reach and code arrived". The line is wrong where the reach came and the code did not. This changes a line a user sees.

**C6-17.** `ern_exchange.erl` and `ern_arrival.erl` name an `ern_peer:lack()` `Lack`, `ern_peer.erl` still names it `Lacked` in places, and `ern_arrival`'s own `#lack{}` record is `Lack` too.

**C6-18.** `ern_code_load_tests.erl` writes the same six lines of Ernest, `waiting(statuses)`, five times, `loads_head/0` holding one. The line stands 15 times in the repository's tests and sources. One helper would hold it.

**C6-19.** Two comments were left broken by an edit: `ern_carrier.erl:619-622` and `ern_code_load.erl:356-360`.

The clones and restated comments in my listings are not worth a line beyond C6-18. I found nothing left standing for a reason that a later rule removed.

##### Where the language made it harder

Nothing worth an entry in the feedback. My programs met two refusals. One, a compute that captures a local function, had a help that said what to do. `Map.insert` was `unknown name Map.insert` with no help naming `Map.put`.

##### What I looked for and did not find

- A peer killed and started again three times under 184,000 computes: no wrong answer, no hang, no odd line, and the "not reached" line once for each loss.
- By reading, no path takes the shell's node lock and then a load's turn. I did not read what runs under the lock at `ern_shell.erl:7034` and `:7113`.
- A listed peer behind 128 idle connections gets in. A flood faster than its handshake would still push it out, which §12.5's rule allows. I did not run one.

##### What I read

- **Whole:** both briefs, `c6_nodes.diff`, `code_style.md`, `design/nodes.md`, every source file of `src/nodes/`, and §8.3, §8.7, §11.3, §12.5 to §12.7 and E.28 of the report.
- **In part:** `ern_rt.erl` (the load turns), `ern_peer.erl` (lines 1 to 1200), the glossary, `development.md`, `known_issues.md` and `otp_bugs.md` (by search, with the first ten reports). The new and changed tests I read in the diff, and only a few whole in their files.
- **Not at all:** the fixtures under `test/fixtures/`, the unchanged tests of `ern_nodes_tests.erl`, `ern_gateway_tests.erl`, and E.27 as a section.
- I ran no test module of the clone's. What I say of the tests is by reading, but for the runs named above.

Everything I started has ended, and the clone is unchanged. My scratch directory holds 888 KB. `S/slow` in it is a copy of the nodes' beams with `select/1` patched for C6-2. Use it for nothing else.

### C7: the tests, the tools and the site

Reader C7: `test/`, `tools/`, `site/`, the Makefiles and `bin/ern`, at `d44f8d42`.

`CLONE` is `clone`. Line numbers are the clone's. "Shown" means I ran it. "By reading" means I did not. I found none of the defects below in `docs/known_issues.md` or `docs/otp_bugs.md`: I read the first's sections on packages, other jobs, tests and tools and the site, and searched the rest of both by word.

In short: nine defects. C7-1 is the one a visitor meets. C7-2 and C7-3 are what a first user of the toolchain meets.

#### Defects

**C7-1. Hiding the panel at the top of a page scrolls the site's header out of view.**

1. `CLONE/site/root/assets/js/site.js:95-134`, `showLayout` and `readingPlace`.
2. "what stood at the top of the page's view is put back there".
3. With the panel open, the page scrolls in its own column, and `main` begins at that column's top. In the window, `main` begins under the 61-pixel header. So a reader at the very top is "put back" 61 pixels down when the panel closes. A first user meets it: any visitor who opens the panel and hides it without scrolling. A session that expires does the same, since it closes the panel. It breaks `docs/design/site.md`, *The panel*: "Opening, closing and moving the panel keep the reader's place".
4. Shown in headless Chrome, on 6 pages in both layouts. Before opening, `scrollY` is 0 and the header's top is 0. After hiding, `scrollY` is 61 and the header's top is -61. On the homepage the header button's lower edge goes from 44 to -17. After an expiry it is the same, `[61,-17]`. With `site.js` of `45f23c36`, `scrollY` stays 0, so this is new.
5. Fix, tried and working, with `place_kept` still passing: at the start of `readingPlace`, `if (scroller().scrollTop === 0) return () => { scroller().scrollTop = 0; };`. It changes what a visitor sees. No test holds it: `place_kept` (`CLONE/test/ern_browser_tests.erl:908`) reads only a page scrolled 4000 deep.

**C7-2. In a directory it may not enter, `ern` still fails as the host boots, beside the case that was mended.**

1. `CLONE/bin/ern`, the check of `pwd -P`; `CLONE/report/toolchain.md:41`; `CLONE/CHANGES.md:140`.
2. "in one that the host cannot name, as one that is removed: `ern: the working directory cannot be read`".
3. A directory the user has no execute permission on can still be named, so the new check passes and the host dies in its boot. A first user can meet it by running `ern` as another user from a home of mode 0700, which is adduser's default on Debian 13. I made the case with `chmod`, not with a second user. The fault is older than this release: `45f23c36`'s launcher does the same.
4. Shown: in a directory of mode 000, 600 or 444, `CLONE/bin/ern build x.ern` prints `{erl_prim_loader,file_error}`, then `"File operation error: eacces. Target: no_dot_erlang.boot. Function: get_file. "`, then a long host report, with status 1. `ern run` and `ern shell` fail the same way. Modes 311 and 555 work, and so does `ern --version`.
5. Fix: also refuse where `[ -x . ]` fails, with the same line, and let §11's sentence name it: "one that the host cannot name or enter". It changes what a user sees, and it needs a test beside `removed_working_directory_test_`.

**C7-3. `make` in a tree without git prints `fatal: not a git repository` five times.**

1. `CLONE/Makefile:46`.
2. `ERNEST_SOURCES := $(shell git ls-files -- '*.ern' …)`.
3. `:=` runs git at every make and every sub-make, though only `format` (line 749) and `EMACS_CORPUS` (line 844) use the list. A first user who takes the "Source code" archive GitHub makes of a release meets it. The build goes on.
4. Shown: `make -n all` in a copy without `.git` printed `fatal: not a git repository (or any of the parent directories): .git` five times, status 0. With `45f23c36`'s Makefile it printed none.
5. Fix: `=` for `:=`. It changes what is printed.

**C7-4. A Stop pressed after a Restart starts a new session.**

1. `site.js:469-492`, `stopSession` and `restartSession`; `ended` at 401.
2. `session.restarting = true;`, which only `ended` sets back.
3. While the client has not said the end, Stop leaves `restarting` true, so the let-go after 5 seconds connects again. A second path to the same place: a Paste made after a Stop, within those 5 seconds, goes to the session that is stopping and is lost, while the bar still says `running`. The flag is older; the 5-second patience is new and makes the window easy to reach. A visitor on a network that drops packets meets it, and nobody else.
4. Shown with the test's stub client: after Restart then Stop, a second session came after 5015 ms, state `running`. After Stop then Paste, there was one session, the paste stood in its keys, and then the bar said `disconnected`.
5. Fix: Stop's own handler sets `session.restarting = false` first. It changes what a visitor sees.

**C7-5. A Back made while a scroll is ending can keep the wrong scroll in the page moved to.**

1. `site.js:1205-1211`, the `scrollend` handler, with `navigate` at 1068.
2. `keepScroll();`.
3. On a Back, the history has already moved while the page is fetched (`shown === null`). A scroll that ends then writes the old page's place into the new entry. If the fetch succeeds, the right place is put back. If it fails, the page is loaded whole at the wrong place. Only someone who builds the case meets it.
4. Shown: page 4's entry held 500; after a scroll that ended during the Back it held 3000; with the fetch failing, the page opened at 3000. With the fetch succeeding, a smooth scroll during a Back came out right.
5. Fix: skip `keepScroll()` in that handler where `shown === null`. It changes what a visitor sees, rarely.

**C7-6. The bench holds a comparison that is never run, and says nothing.**

1. `CLONE/test/bench/ern_measure.erl`, near line 1299.
2. `{<<"kill">>, {fun() -> ern_rt:kill(spawn(Waiting)) end, …`.
3. `kill` is the prelude's and stands in no library interface, so `ern_measure:entries()` has no such name. The new test `every_host_an_entry_test` (`CLONE/test/ern_measure_tests.erl:55`) holds only the names of `hosts()`, not the scenarios'. A maintainer alone meets it.
4. Shown by listing the scenarios' names against `entries()`: `kill` is the one left over. The names in `reaching()` and `extra_sizes()` are all right today.
5. Fix: remove the scenario, or measure it, and hold the scenarios' names in the same test. No user sees it.

**C7-7. The shell's row in the rules' bench can still time refusals.**

1. `CLONE/test/bench/ern_rules_costs.erl:536`, `session/2`.
2. "one that ends with a status other than 0 stops the part".
3. `ern shell < file` ends with status 0 even where every input is refused or faults. The refusal goes to standard output, which the function sends to `/dev/null`. So the mending does not catch an input that stops compiling. A maintainer alone meets it.
4. Shown: `ern shell` fed `nosuch`, then `1 / 0`, ended with status 0.
5. Fix: keep the output, and stop the part where it holds a refusal or `fault:`. No user sees it.

**C7-8. The Makefile promises more than the tests hold.**

1. `CLONE/Makefile:32-33`.
2. "so that a checkout whose path holds a space or a quote builds and tests as any other".
3. The tests put `filename:absname("../bin/ern")` into shell commands unquoted, in about 60 places, among them `ern_integration_tests`, `ern_guide_tests`, `ern_docs_tests:128` and `ern_harness`'s `?ERN`. A contributor alone meets it.
4. Shown: with my copy moved to a path ending `w w`, `ern_integration_tests:working_directory_test_` failed with `{127, "env: '…"}`.
5. Fix: say "builds" only, or quote the launcher in the tests. No test holds the claim. No user sees it.

**C7-9. Where the browser keeps nothing, widening the window moves a panel the visitor had put below.**

1. `site.js:731-735`.
2. `showLayout(layoutFor(remembered("ernest.panel", "beside")))`.
3. With storage refused, `remembered` answers the default. A rare first user.
4. Shown: panel opened below, window narrowed to 950, then widened. The panel stood beside.
5. Fix: keep the layout pressed last in `panel` too. It changes what a visitor sees.

#### Clarity

**C7-10.** `CLONE/report/toolchain.md:19` lists the refusals written after `ern:`, "of the first word or of a working directory whose name is not UTF-8". It leaves out the new one, a directory that cannot be named, which line 41 gives. Fix: "or of its working directory".

**C7-11.** `site.js`, `session.stopped` holds a timer's number, beside `endings.stopped`, a word. Both `clearTimeout(session.stopped)` calls (403, 476) are needless, since the timer compares the handle itself. The browser checks passed with the call taken out. Fix: drop the field and both calls.

**C7-12.** `site.js:365`, `handle === null ||` admits a client that calls back before `start` returns. The rest does not hold for one: `attached` would read `session.handle.keys` of null, and `ended`'s null would be overwritten. By reading, not shown; the stub never does it. Fix: drop the clause, or say which client needs it.

**C7-13.** `CDPATH` is cleared in five places: the Makefile, `tools/install.sh`, `tools/version.sh`, `test/machines/nodes.sh` and `bin/ern`. Under `make`, the Makefile's covers the two scripts of `tools/`. `install.sh` needs its own when run directly: without it, it ends with status 2 under a decoy `CDPATH`. For `make version`, `version.sh`'s is redundant. Fix: a word in the Makefile saying which it covers.

**C7-14.** `CLONE/site/deploy/README.md:209`, "at a terminal of the operator's", though every line there has the prompt `httpd$`. Fix: "at a terminal".

**C7-15.** Four comments name a function that is no longer so. They stand in files that are not my part: `src/toolchain/cli/test/ern_cli_tests.erl:16637`, `src/shell/test/ern_unpack_tests.erl:170`, `src/runtime/test/ern_tcp_tests.erl:56` (`refused_at_the_handshake/4`, which is `/3`) and `src/runtime/test/ern_peer_tests.erl:796` (`ern_rt:fresh_run/1`, which is `/2`).

#### Where the language made the Ernest harder

None. I wrote only small programs.

#### Kept for a reason that is gone

- The bench's `kill` scenario (C7-6).
- `session.stopped` and its two `clearTimeout` calls (C7-11).
- Nothing else found.

#### The new tests, with their change taken out

**They fail, as they should (each run):**
- Browser: `place_kept`, `kept_layout`, the terminal whose stylesheet loads last, `dropped_pastes`, `silent_stop`, the drag, the slow page, `whole_back`, `reloaded`, the sidebar below, and print. As the code stands, all 37 checks pass.
- The site's generator: 10 tests fail with `45f23c36`'s `tools/`. `manual_without_pages_test` fails with the old manual.
- The launcher: `removed_working_directory_test_` and `cdpath_test_`.
- `ern_harness_tests:pipe_let_go_test`, which hangs until its limit, and `ern_install_tests:masked_install_test`.
- `deployment_test`, against a missing digest, a digest of 63 digits, a missing option, a wrong count and a command not in the rule of `sudo`.

**They pass without the change:**
- `launcher_names_a_missing_iconv_test_`, of which only the form changed.
- The `CDPATH` decoy in `ern_install_tests:staged` cannot tell which clearing holds it, the Makefile's or `install.sh`'s. Each hides the other.

**Changed behavior that no test holds:**
- C7-1's top of the page, and C7-2's directory.
- `preventScroll: true` in `closePanel`. Taken out, a focused button at 4000 scrolls the page to 0, and `place_kept` still passes, since `.click()` focuses nothing.
- Pastes dropped when the terminal or the client does not load (`site.js:312`).
- `keepScroll()` after `arrive` (1107), and `container-type: normal` in print (`site.css:1530`).
- The `CDPATH` of `version.sh` and of `nodes.sh`.
- `certbot-deploy.sh` and `shell.sh`, which are checked by hand.

#### Checked and found right

- The deployment runbook's quoted messages of steps 5 and 12 print as quoted. Those of step 4 match the source by reading.
- I suspected that installing over a running server could hand it another build's files. With the installation's `build` directory moved away, a running program still answered its first `Json.parse` and `Base64.encode`. No finding.
- The bench's `reaching()` searches walk every element at 100 and at 10,000.

#### What was read

- **Whole:** both briefs; the diff of my part (5508 lines); `docs/code_style.md`; `docs/design/install.md`; `Makefile`; `test/Makefile`; `test/run.mk`; `release/Makefile`; `bin/ern`; the scripts of `tools/`. `site.js`; `site/deploy/` with its README; report §2; `ern_measure_tests`, `ern_harness_tests`, `ern_grammar`, `ern_lexical_tests`, `ern_repository`.
- **In part:** `c7_fixtures.diff`, its first half (the rest is, by its names, the site's expected pages and four small programs); `docs/design/site.md`; `site.css`, its changes; `ern_measure`, `ern_call_costs`, `ern_rules_costs`; `ern_browser_tests`, most. The site's, documents', guide's, integration, install, manual and deployment tests, their changes; `docs/code_glossary.md`, my group; `CHANGES.md` 0.17.0, every line skimmed and my part's tried; report §11, by the sentences cited.
- **Not at all:** report §12.6, E.18 and E.21; the tests that other readers have; the Ernest of `tools/`.
- **Not run:** `ern_install_tests` and the release part of `ern_guide_tests` as wholes, since they commit or build.

One slip against the brief: I ran `ern_manual_tests` once in my private copy, and that test itself calls `make -s -C ..`. It built in my copy, not in the clone. The clone's `git status` is clean. No process of mine runs, and the large files are removed. What is left is my scripts, 132 KB, in `release_0170/scratch/C7`: `mut.py` runs the changes to `site.js` and `site.css`, and `src/mine.erl` holds my last browser checks. Both need a built copy of the tree to run again.

### E1: the libraries

**Reader E1, release review of 0.17.0. Clone at `d44f8d42`, compared with `45f23c36`.**

Paths are under `clone/`. `markdown.ern` is `src/libs/markdown/markdown.ern`. "cmark" is this machine's libcmark 0.30.2, which knows no tables. My programs are in `release_0170/scratch/E1/` (`cmp/`, `small/`, `uri/`).

**In short**
- The rewrite of `Markdown` is sound on ordinary text. The repository's 195 `.md` files read the same in the old and the new build, in `parse`, `located`, both renderings and `roff`.
- I found two kinds of text the old code read right and the new reads otherwise (E1, E2). Both are rare.
- `Json`, `Regex`, `Uri`, `Time`, `Utilization`, `Crypto`, `Ets` and `Base64` have no defect of behavior that I found.
- No module's exports gained a declaration, and `since 0.17` stands nowhere in `src/libs`, so no `since 0.17.0` is owed.

##### Defects

**E1. A destination with an open `(` is read as a link. A regression in part.**
- Place: `markdown.ern:1978-1984`, `stepped`: `Some(byte) when byte <= space || byte == 0x7F -> … List.splitWhile(ahead.waiting, fn(#(_, start)) = start > index)`.
- Wrong: a space, tab or line's end ends every destination begun, whatever its depth. CommonMark 0.31 wants a destination's parentheses balanced or escaped. G.2 names 0.31, and the comment at 1801 says "as CommonMark 0.31 reads an inline link". A first user could meet it in prose with an unclosed `(`, but rarely.
- Shown (`cmp/k72.ern`, `cmp/tag.ern`):

| Text | Old | New | cmark |
|---|---|---|---|
| `x[a]( ( )` | text | `Link(a, url = "(")` | text |
| `x[a](\n![a](\t)` | text, then the inner link | one link with the URL `![a](` | text, then the image |
| `[a](b(c "t")` | link to `b(c` | link to `b(c` | text |

- Fix: end there only the destinations whose depth is `ahead.depth`, and drop the others. It changes what such a text shows. Not run.

**E2. A line in `<` `>` that is no tag begins an HTML block. A regression.**
- Place: `markdown.ern:1197-1218`, `isTagAlone`: "A `:` or an `@` in its name makes it an autolink's, and one in an attribute's value is the tag's."
- Wrong: the mend for `<div style="a:b">` looks at the first word alone, so any `<word … >` is now a tag. The text to the next blank line is then raw, and its emphasis and links are lost. G.2 says "a tag alone on its line" and never says what a tag is. A first user can meet it.
- Shown (`cmp/tag.ern`): `<Joe Armstrong joe@x.org>\n*x*` was a paragraph with `Emphasis(x)`, and cmark agrees. It is now `Raw(["<Joe Armstrong joe@x.org>", "*x*"])`. `<see section 3: the *plan*>` went the same way (cmark not run on that one).
- Fix: read the attributes as CommonMark does (name, `=`, value), and give G.2 the sentence. It changes what a user sees.

**E3. `Markdown.parse` of blank lines after deeply nested items takes time that grows with the square.**
- Place: `markdown.ern:640-677`, `continuedFrom` and `continuation`: each blank line walks every item open.
- Shown (`cmp/blank.ern`): 16 KB, items nested in items on one line and blank lines after it, takes 2.1 s. 0.16.1 takes about six times as long. cmark's C reader grows with the square there too, and takes 0.30 s.
- Fix: pass the items over without a walk once the line is blank, and hold the shape in `blank_lines`' test. The same shape in a quote was not run.

**E4. A table in a quote: the code, G.2 and the known issues now disagree.**
- Place: `report/library.md`, G.2: "a table begins at a line that begins no other block, followed by a delimiter row of as many cells". Also `docs/known_issues.md:72`, "`Markdown.parse` begins a table in two places where GitHub draws text".
- Wrong: the new code no longer begins either table. It now does what that line says GitHub does. But G.2's sentence still makes both tables, line 72 is false, and no test holds the new behavior.
- Shown (`cmp/k72.ern`): `> | h |\n| - |` was `Quote([Table …])` and is `Quote([Paragraph("| h | | - |")])`. `> a\n| h |\n| - |` changed the same way.
- Fix: G.2 says the delimiter row continues the containers of the line above it. Line 72 goes, and a test comes. No change in behavior.

**E5. In a list item, a line of spaces inside a code or HTML block loses its spaces.**
- Place: `markdown.ern:669-670`: `if filled || holding then Some(firstPlace(place)) else None`.
- Wrong: at the top level and in a quote such spaces are kept. A first user can meet it but will hardly see it. The old code did the same (compared in an earlier run).
- Shown (`small/small.ern`): `- ```\n  a\n     \n  b\n  ``` ` gives the lines `["a", "", "b"]`. cmark gives `"   "` for the middle one, and `> ``` ` with the same line gives `"   "`.
- Fix: advance by the item's columns where the blank line has them, else go to the first place. It changes the answer slightly.

**E6. A link's text loses the spaces at its ends, and G.2 does not say so.**
- Place: `markdown.ern:1756-1799`, `linkMade`, `trimmedStart`, `trimmedEnd`.
- Shown: `x[ a ](c)` gives `Link(text = "a")`, where cmark gives `" a "`. `x[    ](c)` gives a link with an empty text. The old code did the same on the second (`cmp/tag.ern`).
- Fix: drop the trimming and its two functions, or give G.2 a sentence. Dropping it changes what a user sees.

**E7. `Uri.toString`'s page says something false.**
- Place: `src/libs/uri/uri.ern`, *Errors* of `toString`: "The references `toString` faults on are those that RFC 3986 writes no text for."
- Wrong: it also faults on what `parse` does not read, though the RFC writes it. A first user could meet it.
- Shown (`small/small.ern`): host `a` with port 100000 faults with `the reference has no text`, and port 99999 does not. The host `fe80::1%25eth0` faults too.
- Fix: add "or that `parse` does not read, as a port above 99999". The page changes, not the behavior. The sentence is older than this diff.

**E8. `docs/known_issues.md` lines 69 and 71 have old figures.**
- Line 69 says `report/language.md` takes 60 ms and 4 MB of `*a* b ` takes 5.1 s. I measured 10 ms (old build 70) and 2.3 s (old build 6.1).
- Line 71 says a paragraph of 100,000 short lines takes 1.5 s each time. I measured 52 to 58 ms for lines of `a`, and 268 to 329 ms over five parses for lines of 26 characters.
- I did not measure lines 68 and 70. Fix: measure again and rewrite. Only a maintainer meets this.

**E9. §5.6 does not say that a record update's own base must have one constructor.**
- It says so only of the types along a path. The compiler refuses the rest: ``[several-constructors] `..` is allowed only on a type with one constructor, and Leaf has 2`` (`small/upd.ern`). The guide says it (`guide/language.md:348`).
- This lies outside my part. Fix: one sentence in §5.6. No change in behavior.

##### Clarity

**E10.** `fenceOf` (`markdown.ern:1177`) answers the mark as a `Char` that no caller reads. Line 815 binds it `_`, and line 900 asks only `!= None`. It looks left over from the old reader. Drop it.

**E11.** `markdown.ern:2115`: "A function and no binding: the module holds none". The module has 27 top-level `let`s besides its tests. They are constants, which §4.6 does not evaluate. Say "no binding but constants".

**E12.** `isAsciiWord` (1700) repeats `isAsciiDigit` (998) and `isAsciiLetter` (2139). It is `isAsciiLetter(byte) || isAsciiDigit(byte)`.

**E13.** `holding` names a function (754) and, a hundred lines up, a `Bool` parameter of `continuation` (661). `holds` (1171) is a third thing. Call the function `withBlock` and the parameter `holdsOpenBlock`.

**E14.** `Reading.open` and `Stack.containers` hold the same list under two names and in opposite orders. A reader must recall which end is the innermost at each use. One name with one order would do, or names that say the order.

**E15.** `isEmphasisEdge`, `isGap` and `isSpaceOrTabByte` are three tests over `Option(Int)`. The first is "some byte, and not `isGap`". Write it so.

**E16.** `unstrongInto` and `unemphasizedInto` (2464, 2477) are one function with `Strong` and `Emphasis` exchanged. The clone listing has them.

**E17.** In `KeepLeaves`, `containerClosed` (734-736) still adds an empty list to `ListOpen.items` for each item. Nobody reads it.

**E18.** In `ern_markdown_tests.erl`, `parse_reductions` with `paragraph_reductions` and `block_reductions` with `text_reductions` differ in one pattern. One pair is enough.

**E19.** `src/libs/crypto/crypto.ern:96`: "Faults too where the host cannot take the count, as 2^40". Better: "Faults too for a count the host cannot take, such as 2^40". The fault and its cause are right as run.

**E20.** `Json.Position.column`'s doc, "The column, a code point each", is hard to read. Better: "The column, counted in code points."

**E21.** `src/libs/regex/ern_regex.erl`, above `match/3`: "Asking for each group by number answers every one, at a third of the host's match more on a text of a hundred bytes." It took me three readings. Better: "Asking for each group by number would answer them all, but costs a third more."

**Kept for a reason now gone:** the mark in `fenceOf` (E10), the empty items (E17) and `known_issues.md:72` (E4).

**Foreign functions (E.0 rule 1):** I read all of them in the changed libraries. Each reads what the host owns, or does exactly a host function's work. None should be Ernest instead.

##### Where the language made the code harder

**E22. A character's byte cannot be written as an `Int`, and a constant cannot be a pattern.** `markdown.ern` names 26 ASCII bytes by `let`. `uri.ern`, `base64.ern` and `json.ern` write them in hexadecimal on 14, 15 and 11 lines. In `markdown.ern`, 33 clauses read `Some(byte) when byte == hyphen`, where a pattern would say it. Erlang's `$-` is what is missed.

**E23. `..` is refused on a value whose constructor was just matched.** Adding one line to an open block writes all six fields of `FenceOpen` again. About a dozen sites in `markdown.ern` rebuild a constructor so, among them 619, 736, 757, 759, 775, 1043, 1053, 1063, 1068 and 1098. Principle 2's first case names this: "rebuilds what a pattern already holds".

**E24. `Bytes` has no function that takes a test of a byte.** `all`, `splitWhile` and `findIndex` are missing. `markdown.ern` writes about eleven such loops by hand: `lineEnd`, `markRunStart`, `firstAfter`, `digitsFrom`, `textBegins`, `textEnds`, `spacesBefore`, `runEnd`, `isSpaces`, `gapEnd` and `allBytes`. `base64.ern` and `json.ern` have more.

**E25. The ASCII tests take a `Char`, never a byte.** Four modules write eight of their own: three in `markdown.ern`, two each in `json.ern` and `uri.ern`, one in `base64.ern`.

**E26. `String` searches by grapheme alone.** Text read by a specification goes by code point, so `markdown.ern` has its own `begins` and `holds` through `String.toUtf8`. `uri.ern` splits `Bytes` for the same reason and says so in a comment.

**E27. `Option` has no test of what it holds.** `Option.map(x, isAsciiLetter) == Some(true)` stands at 2 sites (`markdown.ern:1960` and 2090).

**E28. Appending to a list inside a recursion costs, so functions come in pairs.** 14 private functions named `…Into` in `markdown.ern`, and one in `tools/site/code_block.ern`, carry an accumulator that a wrapper reverses.

**E29. Private functions whose type names no type of the program's own.** By a script over signatures, 456 of 1,346 in `src`, `tools`, `examples` and `tour`. The libraries have 120: `Markdown` 65, `Json` 23, `Uri` 16, `Base64` 8, `Utilization` 4, `Ansi` 2, `Time` 1, `Regex` 1. Most of `Markdown`'s are over `Bytes`, as in E24 to E26.

##### What was checked

- **`Markdown`, blocks:** about 27,000 made texts against cmark. No text that the old code read as cmark does was read otherwise by the new.
- **`Markdown`, inlines and destinations:** about 60,000 made texts. The regressions found are E1's.
- **`Markdown`, tables, emphasis and HTML:** 8,000 to 12,000 made texts each, old against new. Beyond the intended mends I found only E2.
- **`located`:** 11,185 texts. The order was `parse`'s, and the line numbers were cmark's.
- **`Uri.parse`:** about 23,000 made texts against RFC 3986's grammar written as a regular expression. No difference. The new refusal of text after an IPv6 address's `]` holds.
- **`Regex`, `Crypto`, `Ets`:** each changed sentence I ran was true. These were `^|,` and `x*`, the looping recursion, `LIMIT_MATCH`, `LIMIT_DEPTH`, `\C`, 2^40 bytes, and `ownedCount`.

##### What was read

- **Whole:** the diff, `markdown.ern` with its tests, `ern_markdown_tests.erl`, `json.ern`, `ern_json.erl`, `utilization.ern`, `ern_regex.erl`, `ern_uri.erl`, E.0, Appendix G, `guide/style.md`, `docs/code_style.md`, and §0's principles.
- **In part:** `regex.ern` and `uri.ern` whole but for their tests, which I read only as the diff shows them. `time.ern`, `crypto.ern`, `base64.ern` and `ets.ern` at their changed functions, and `ansi.ern` in the diff alone. Of the report's other sections, only the sentences cited.
- **Pages:** `ern doc` wrote all ten without an error. I read `Markdown`'s page whole. The other libraries' documentation I read in the source, as far as said above.
- **Not read:** `proxy.ern`, which did not change, the log and the plan.

**The limit on running time was passed three times.** The comparison of the 195 files ran for 116 s. The timing for E8 about 10 s. All were single runs, one after another. No process of mine is left, the large files are removed, and the clone is unchanged.

### E2: the standard library, the examples and the tour

#### E2: the Ernest of the library, the examples and the tour, `45f23c36`..`d44f8d42`

Every program named below is in `release_0170/scratch/E2`. "Shown" means I ran it on the clone. No defect below stands in `docs/known_issues.md`; I searched for each.

##### Defects

**E2 1. A program's first look-up of a name at the limit of open files ends the program.**
- **Place:** `src/runtime/ern_tcp.erl`, `looked_up/1`, and `src/nodes/ern_epmd.erl:73`.
- **Promise:** §12, that an operation that would open a file beyond the limit answers `Left(AtLimit("too many open files"))` and the process that took it lives on. §12.5 says the same of ports.
- **Wrong:** the host looks names up through a program of its own, which it starts at the first name it is asked for. Where that program cannot start, the host ends the node.
- **Who meets it:** a server that many connections bring to its limit and that then looks a name up for the first time.
- **Shown:** `p/look.ern` under `ulimit -n 60` wrote `Can not execute .../inet_gethost : emfile` and ended with status 1.
- **Which release:** 0.16.1 has it too.
- **Fix:** the look-up refused with `AtLimit` before the host starts its program, where the host has no room for it.

**E2 2. `Fs.rename` of a file onto a directory written with a trailing separator answers `NotFound`.**
- Place: `src/runtime/ern_fs.erl`, `not_renamed/2` (about line 591); E.17 (`report/library.md:690`); `src/stdlib/fs.ern:439`.
- Quote: "A `rename` of a directory onto anything else, or of anything else onto a directory, answers `Left(NotAFile)`."
- Wrong: the case mended is a directory onto a file. The case beside it is not. With `dir/` the host says enotdir, and `not_renamed/2` handles only a source that is a directory.
- Who meets it: a first user. `rename("a.txt", "archive/")` says "no such file or directory" of two paths that both exist.
- Shown: `f/ren2.ern` printed:
  ```
  #("file -> empty", Left(Io.NotAFile))
  #("file -> empty/", Left(Io.NotFound))
  #("file -> full/", Left(Io.NotFound))
  #("write empty/", Left(Io.NotAFile))
  ```
- `fs_rename_of_a_directory_onto_a_file_test` tries `full/x` and `plain/`, never a directory with a separator.
- Fix: answer `not_regular` also where the source exists and the second path is a directory. Changes what a user sees.

**E2 3. `Fs.rename` of a directory onto one that holds an entry answers `Exists`, and nothing says so.**
- Place: E.17 (`library.md:690`), E.1, `fs.ern:432-440`.
- Wrong: the report and the page are silent on a directory onto a directory. An empty one is replaced and a full one answers `Left(Io.Exists)`, "already exists". The new `NotEmpty` is the word a reader expects here, and E.1 keeps it for `remove` alone.
- Who meets it: a first user who moves a directory over an old one.
- Shown: `f/ren2.ern` printed `#("empty -> full", Left(Io.Exists))`, `#("remove full", Left(Io.NotEmpty))`, `#("empty -> empty2", Right(Unit))`.
- Fix: say both answers in E.17 and on the page, and choose `Exists` or `NotEmpty`. `NotEmpty` changes what a user sees.

**E2 4. The page of `Process.FaultReport` and E.21 write a constructor the compiler refuses.**
- Place: `src/stdlib/process.ern:127`, a new line; `report/library.md:962`, which writes `Faulted("Ledger.start:6")` and `Ended("Ledger.start:6")` too.
- Quote: "An ended callee with no site is named as `Io.show` writes it, `Ended("<process.84>")`."
- Wrong: the field is named, so the form is an error. `Io.show` writes `Process.Ended(site = "<process.164>")` (`p/trace.ern`).
- Who meets it: a first user who copies the form into a pattern or a test.
- Shown: `x/pos.ern`, `Process.Ended("x")`, gave `[named-fields] Process.Ended has named fields`, with the help ``write `Process.Ended(site = ...)` ``.
- Fix: write `Ended(site = "<process.84>")` in both places. Documents only.

**E2 5. E.27's list of what a spawn and a compute meet leaves out `AtLimit`.**
- Place: `report/library.md:1232` against `1246`.
- Quote: "a spawn `NotListed`, `Unreachable`, `Timeout`, `NotLoaded` and `Other`, a compute the same".
- Wrong: line 1246 says a spawn or compute at a full table answers `Left(AtLimit("error:system_limit"))`, and `peer.ern`'s page lists it. The order is given as whole and is not.
- Who meets it: a reader of the report. Read, not run.
- Fix: add `AtLimit` in its place in the order. Report only.

**E2 6. `Char.isFormat`'s doc block says something false of some characters it holds.**
- Place: `src/stdlib/char.ern:215`, new.
- Quote: "a character that draws nothing and changes how the text around it is shown".
- Wrong: Cf holds signs that are drawn, U+0600 ARABIC NUMBER SIGN, U+06DD ARABIC END OF AYAH and U+110BD among them. The function is right: over every code point it agrees with Unicode 15.1's Cf, 170 of them (`p/cf.ern`).
- Who meets it: a user who drops format characters from Arabic text on the page's word.
- Fix: "most of which draw nothing". Page only.

**E2 7. `Int.pow` faults, and neither its page nor E.8's line says so.**
- Place: `src/stdlib/int.ern:177-186`; `report/library.md:522`.
- Quote: "`base` raised to `exponent`, exactly, or `None` where `exponent` is negative."
- Wrong: beyond the host's integers it faults. `Int.shiftLeft`'s page has an `Errors` section for the same cause, and its line in E.8 says it.
- Who meets it: one who builds the case.
- Shown: `p/big.ern`, `Int.pow(2, 100000000)`, gave `Big.main faulted: error:system_limit`.
- Fix: the `Errors` section and the half sentence that `shiftLeft` has. Documents only.

**E2 8. `Fs.copy`'s page promises more than E.17.**
- Place: `src/stdlib/fs.ern`, `copy`.
- Quote: "A file copied onto itself, by the same path or by another, keeps its content."
- Wrong: E.17 adds "and is emptied where it may open it to read and to write, but not to both at once". The page leaves out the case that loses data. I did not build that case.
- The edit also left a line of about 97 characters. The sentence "no other user can open the file before they are set where they refuse it" cannot be read at once.
- Fix: add the condition, reflow, and split the sentence. Page only.

**E2 9. `string.ern`'s comment on `lineParts` gives a false reason.**
- Place: `src/stdlib/string.ern`, about line 485.
- Quote: "The host takes the longer end where both begin at one byte, so a carriage return before a line feed ends the part with the line feed."
- Wrong: `"\r\n"` and `"\n"` never begin at one byte. The pair wins because its match begins first. The behavior is right.
- Who meets it: a maintainer alone.
- Fix: "The first match from the left wins."

##### Clarity

**E2 10. `Tcp`'s pages name `AtLimit` in one place, `accept`.** `acceptForever`, `listen`, `listenTls`, `connect`, `connectTls` and the module's introduction are silent. `examples/shout.ern` is built around `AtLimit` from `acceptForever`. `Fs` and `Os` state the limit. Shown: `p/limit.ern` under `ulimit -n 60` gave `Left(Io.AtLimit("too many open files"))` from `listen` and `connect`. Fix: one sentence in the introduction. First user.

**E2 11. `Code.docBlocks` gives two blocks of one name that a program cannot tell apart.** A type and its constructor of one name are both `Leaf.Leaf` (`d/main.ern`). The form of a member's name, `Deep.Odd.Point.+`, stands on neither the page nor in E.28, only in a test's comment. Fix: say both on the page, or give `DocBlock` its kind, which a user sees. First user of the function.

**E2 12. The pages of `Code.hashes` and `Code.docBlocks` leave out answers that `Code.load`'s gives.** Shown: a directory is `Left(Invalid)`, an unreadable file `Denied`, a long name `NameTooLong`, and the limit `AtLimit`. Fix: "Any other answer is as `load`'s."

**E2 13. `Test.faultsWith`'s page leaves out E.24's "A fault of `check` is the caller's".** Shown in `t/t.ern`: the case is reported as faulted. A user who asserts inside `check` needs it. Fix: that sentence.

**E2 14. `Fs`'s introduction: "`write`, `append`, `makeFile` and `copy` answer the last where nothing has the name."** "The last" is `Left(Io.NotAFile)`, two sentences back. Fix: write the constructor.

**E2 15. "`host` is read as `listen` reads it" (`tcp.ern:459`, `528`, `577`) is not whole for an IPv4-mapped address.** `listen` answers `Invalid` for `::ffff:127.0.0.1`. `connect` takes it, answering `Refused` where nothing listened (`p/hosts.ern`). Fix: say it at `connect`.

**E2 16. Two comments on a refused host are older than the rule beside them.** `isRefusedHost` in `tcp.ern` and `ip_address/2` in `ern_tcp.erl` say only that U+0000 is refused. The page now refuses everything outside U+0021 to U+007E. The wider rule is held by the host's `inet:getaddr` alone, which no comment says. Behavior is right in 36 texts. Maintainer alone.

**E2 17. `os.ern:182-199` says its four calls are "`Tcp`'s of their names", and points at private functions of another module.** A reader of `Os` must open `tcp.ern` to learn what `callLimited` promises. Fix: one short sentence for each. E2 23 is the cause.

**E2 18. `String.lastIndexOf` is quadratic for a long part that overlaps itself.** Finding `"a"*2000` in `"a"*4000` took 260 ms, against 0 ms for `Bytes.lastIndexOf` (`p/cost.ern`). `known_issues.md:61` covers only the distance to an ASCII character. Only one who builds the case meets it. Fix: a line there.

**E2 19. `shout.ern:16-18`: "a client cannot make the server hold more than 4096 bytes".** E.18 lets a piece of up to 9216 bytes wait in the socket's process. Not shown, and older than this release. Fix: "no line of more than 4096 bytes".

**E2 20. `String.lines` builds `[Foreign.atom("global")]` at each call,** where `Path` and `Bytes` keep `let global`. Fix: the same `let`. Maintainer alone.

##### The language

**E2 21. A hole in a string takes only a name.** A value used once must be bound to a name first: `let shown = Io.show(reason); Failed("got \{shown}")`. By a script's count, 165 such bindings: stdlib 4, libraries 12, shell 53, tools 81, examples 15. The second way, `"error: " <> parseErrorText(error)`, stands beside it at about 100 lines. One program often holds both, as `interpreter.ern`'s changed lines do. Both counts are by pattern and approximate.

**E2 22. Private functions whose signature names no type of the program's own.** 615 of 1,346 by script: stdlib 55 of 88, libraries 122 of 295, shell 178 of 415, tools 227 of 431, examples 25 of 106, tour 8 of 11. `Path` and the collections count as not the program's own. Few names repeat across modules with the same signature and work: `closed`, `closedOrTimedOut` and `afterSequence`, two each. No missing collection function stands out.

**E2 23. Two modules of the library cannot share a private function.** Eleven host functions are declared in more than one module, 28 declarations where 11 would do: `ern_rt:system_process/1` in 6 modules, `ern_rt:call_limited/2` in 3, `binary:split/3` in 3, and eight more in 2 each. `closed` and `closedOrTimedOut` are written twice for the same reason. This is the clones listing's `os.ern:173-213` against `tcp.ern:194-243`.

**E2 24. The library measures styled text and cannot cut it.** `Terminal.width` passes over escape sequences, but no function cuts a text to a number of columns. The shell writes its own `clip`, with a second copy of `Terminal`'s private `afterSequence` (`region.ern:317`, `terminal.ern:167`). `snake.ern` cuts its status line by graphemes with `String.slice`, which is not columns. Three sites.

##### Asked for by the brief

- **`since` marks.** `Char.isFormat`, `Code.DocBlock`, `Code.docBlocks` and `Test.faultsWith` each end with `since 0.17.0`. The four new constructors of `Io.Error` are no declarations and carry none.
- **`foreign fn` that Ernest could do.** I found none among the changed ones. I judged the rest from the list of names and targets, not each body.
- **Kept for a reason since removed.** I found nothing beyond the comments of E2 16.

##### Tried and found right

- The ten string searches against plain ones over graphemes: 40,000 random texts, no difference.
- `Fs`'s 20 functions at `file/`, `new/`, `dir/`, `file/x`, long names, U+0000, and times 0 and -1. Only E2 2 and E2 3 came out.
- `Os.start`, `startTerminal` and `run` in 24 cases, and `Os.write` of no bytes.
- `Test.faults` and `faultsWith`: 18 cases.
- The cut of a trace at 12 and 13 lines and beyond, and a report's `callee`.
- `Code.load` from a binding, with its `NotLoaded` text.
- `Terminal.width`, `Clock.alarm` at 0 and below, `String.fromUtf8*`, `String.lines`, and `any`, `all` and `find` of `Map` and `Set`.
- `snake.ern` at seed 42 on 12 by 60 gives its header's frame, and its bad arguments end with status 2. `philosophers.ern` and `interpreter.ern` print what their headers say. `shout.ern` at the limit logs, waits and goes on. The line counts in `examples/README.md` are right.

##### What I read

- **Whole:** the diff; `string.ern`, `code.ern`, `test.ern`, `fs.ern`, `tcp.ern`, `path.ern`, `io.ern`; `ern_string.erl`, `ern_char.erl`; `shout.ern`; `style.md`, `code_style.md`; E.0 to E.8, E.12 to E.18, E.20 to E.24, E.27, E.28.
- **In part:** `os.ern`, `peer.ern`, `process.ern`, `terminal.ern`, `char.ern`, `int.ern`, `map.ern`; `snake.ern`, `interpreter.ern`, `philosophers.ern`. The Erlang behind `Fs`, `Tcp`, `Code` and `Io`; the diff of `ern_stdlib_tests.erl` up to about its file tests, and `ern_laws_tests.erl`; the report's §0 and §12; `known_issues.md` (lines 43 to 77 whole, the rest searched).
- **Only in the diff:** `set.ern`, `list.ern`, `clock.ern`, `bytes.ern`, `examples/README.md`, `tour/README.md`.
- **Pages of `ern doc`:** written for `fs`, `code`, `test`, `string` and `tcp`, and read in part. The other modules' pages were read as doc blocks only.
- **Not done:** nothing that needs two nodes was run. `Peer`'s new answers and the tour's §8 change are read only. `Code.running`'s edges were not tried.

No process of mine runs, and nothing outside my scratch directory was changed.

### E3: the shell's and the tools' Ernest

#### Reader E3: the shell's Ernest and the tools' Ernest, `45f23c36` to `d44f8d42`

Paths are under the clone, `clone`. `SE` is `src/shell/ernest`. Terminal runs were in tmux, under a HOME of my own. I searched `docs/known_issues.md` for each defect, and none of the six stands there.

##### Defects

**E3 1. A window made narrower hides the end of a line that a program has not ended.**

1. `SE/shell/region.ern:136`, `resized`, with `writingRows`, line 333.
2. `painted(Region(..region, =size), [])`, and `[clip(expand(row), region.size.columns)]`.
3. The kept row is as long as the old width, and the redraw clips it to the new one. The clipped text is drawn nowhere until the window is widened or something more is written. §11.2.4 says the region holds "the last row of a line programs have begun and not ended", "is drawn again when the terminal's size changes", and that of a line not ended "each row it has filled" is written above. The module's own doc says "the region alone keeps the line not ended within a row". A first user meets it, with a program that asks a question beside the prompt.
4. In a 40-column window I ran `Io.print("What is your full name, please? ")` and narrowed the window to 24. The row read `What is your full name,`. `please?` was gone, also after more typing. The pure functions show the same: `resized` writes `...What is your full name, \n> `, and a following `wrote(region, "")` writes `...What is your full name, \nplease? \n> `.
5. Fix: `resized` is `wrote(Region(..region, =size), "")`. It changes what a user sees.

**E3 2. `Tab` before a command's `:` does not indent.**

1. `SE/shell.ern:2014`, `completing`.
2. `if !Command.isCommand(line) && String.isEmpty(String.trim(rowBefore(line, cursor)))`.
3. §11.2.10: "`Tab` with only spaces before the cursor on its line indents four spaces." The rule has no exception for a command. An empty input and `1 +` with the cursor at its start both indent. A first user who goes back to a command's start meets it.
4. `:type 1`, `C-a`, `Tab` gives `::type 1`, and `Enter` then says `no command ::type; :help lists them`. `  :type 1` with the cursor at column 0 or 1, then `Tab`, lists 30 modules and more.
5. Fix: drop the `isCommand` test. It changes what a user sees.

**E3 3. A carriage return takes the color of its line away, and can take the line.**

1. `SE/shell/region.ern:523`, `shown`.
2. `List.filter(String.split(line, "\r"), fn(part) = !String.isEmpty(part))`, the last part taken.
3. An escape sequence counts as text here. A color set once before a redrawn progress line is dropped with the part that held it. Where only a reset follows the last `\r`, the text goes and nothing stands in its place. A terminal keeps both. The report is silent on escape sequences here. A first user with a colored progress line meets the first case.
4. `Io.print("\u{1b}[31mred\rstill\u{1b}[0m\n")` shows `still` uncolored. `Io.print("text\r\u{1b}[0m\n")` shows an empty row.
5. Fix: carry the sequences of the dropped parts, as `styled` does for a wrapped row, and count a part of sequences alone as no text. It changes what a user sees.

**E3 4. `:output path` writes what the live region would not show.**

1. `SE/shell.ern:1514` and `:1626`, against §11.2.3.
2. "`:output path` appends what programs write, as the live region would show it".
3. §11.2.4 now says that a carriage return before a line feed shows nothing and that later text replaces a line. The file gets every carriage return and all the replaced text. A first user who logs a progress line meets it.
4. After `:output out.txt`, `Io.print("hello\r\n10%\r20%\r100%\ndone\n")` leaves `hello\r\n10%\r20%\r100%\ndone\n` in the file. The region shows `hello`, `100%`, `done`. Line mode writes the same bytes to the file.
5. Fix: narrow the sentence to what is meant, a byte that is not UTF-8 written as U+FFFD and the bytes otherwise kept. A user sees no change.

**E3 5. The site's new refusal of an unquoted attribute refuses a sound HTML block, and links beside the mended case still pass unread.**

1. `tools/site/links.ern:534`, `unquoted`, and `tools/site/check.ern:181`, `valuesOf`.
2. `(?!["\s])` after `\s*=\s*`, and `Bytes.split(bytes, String.toUtf8(" \{attribute}=\""))`.
3. The pattern reads inside a quoted value, so ` n = 1` in an `alt` is taken for an attribute. The check reads only ` href="` and ` src="`: one space before, none around `=`, lowercase. A maintainer alone meets it.
4. Run with the real modules, copied to my scratch directory:
   - `<img alt="the loop, n = 1" src="x.png">` is refused as "an HTML block that writes an attribute without \"". `content="width=device-width, initial-scale=1"` is refused so too.
   - `<img alt="a > b" src='x'>` is accepted.
   - A page of `<a href = "gone.html">`, a line that begins `src="gone.png"`, and `<A HREF="gone2.html">` gives `Right(["/"])` from `Check.checked`. That is three broken links passed.
5. Fix: read a tag's attributes one after another, quoted values whole, in one function that both use. No reader of the site sees a change.

**E3 6. A tool's test fails where git speaks another language.**

1. `tools/repository.ern:146`, `saysGitsReason`.
2. `fatal: cannot change to 'no/such/directory': No such file or directory`.
3. It holds git's English words. `make test` runs it, so a contributor with a Swedish or a German locale has a failed gate.
4. `LC_ALL=sv_SE.UTF-8 bin/ern test build/tools` printed `60 cases, 1 failed`: `got Left("... failed: ödesdigert: cannot change to 'no/such/directory': Filen eller katalogen finns inte")`.
5. Fix: hold the line up to `failed: `, and that a reason follows. No user sees a change.

##### Clarity

None of these changes what a user sees. A maintainer alone meets each.

**E3 7. A test and its comment keep a setting that is gone.** `SE/shell/command.ern:381`: "refuses any other word as it refuses one it never had, `rows` among them", with `setting("rows 3")`. The case `width 2` beside it already holds the rule. This is a remnant of `:set rows`. Fix: drop the `rows` case and the clause.

**E3 8. A test holds an event the terminal never sends.** `SE/shell/editor.ern:1206`, `carriageReturnLineEnds`, plays `Terminal.Pasted("abc\r\ndef")`. §12.1 says a paste's "line endings are line feeds". The comments at 434 and 442 explain the same case. `unspaced`, line 730, does not know it, so `C-w` treats that line end as part of a word. Fix: drop the test and the two clauses.

**E3 9. The reads of `Repository` do not say which of them ends the tool.** `tools/repository.ern:28` to `82`: `gitOutput`, `bytesOf` and `textOf` answer why they failed. `gitBytes`, `bytes` and `contents` end the tool. `text` converts bytes. `bytesOf` takes a `Path`, and `bytes` a `String`. Nothing in a name tells the two forms apart, and `contents` is the pair of `textOf`. Fix: one mark for the form that ends the tool, such as `bytesOrQuit`, and one path type.

**E3 10. `written` has two meanings in one function.** `SE/install.ern:685`: the function `written` writes a package, while `entering.written`, `versionWritten`, `stoodWritten` and `Rules.Version(=written)` are a version's text. `entering.written` reads as a `Bool`. Fix: `versionText`, in `Rules.Held` too.

**E3 11. `Lines` does not say when each line is said.** `SE/install.ern:115`: `Lines(verbose, done, stands, passed)`. `stands` is said only where a page is refused. `passed` is `done` again, or none. Fix: the change's line, its ending for a refused page, and a `Bool` for a version replaced.

**E3 12. `ern install` with no argument makes its write test twice in a row.** `SE/install.ern:162` calls `mayWriteAll`, and `held`, line 214, calls it again at once. In the same file, `changeStands`, line 947, writes `"ern install"` itself though `ern uninstall` calls it too. That is right only because uninstall gives `passed = None`. Fix: call `held` first and take its refusal to `listedAlone`, and give `changeStands` the job's name.

**E3 13. Two exports stand in modules they do not belong to.** `Refusal.fileMs`, `SE/shell/refusal.ern:10`, is the wait of every file call and no word of a refusal. Its module doc has to add "and how long each waits". `Rules.sayVerbose`, `SE/unpack/rules.ern:475`, is a job's output and no rule of an archive. Fix: one small module for what a job of the toolchain has: its wait, its lines, `--verbose`.

**E3 14. One name, two works.** `commandWord` completes a command in `SE/shell/complete.ern:122`, and is a path as a shell word in `SE/shell.ern:2770`. `continues` matches an abbreviation in `complete.ern:582`, and asks whether an input goes on in `shell.ern:1967`. `shown` is a function in `region.ern`, `editor.ern` and `shell.ern`, each another thing, and a local for a path's text in `shell.ern` at 548, 552, 623, 649, 1208 and 2633. Fix: rename the later of each pair.

**E3 15. `wordEnd` says less than it does.** `SE/shell/command.ern:193`: "a command's own word is everything from its `:`". Line 184 calls it for `:set`'s argument, `depth 3`, which has no `:`. Fix: "the end of the first word of a line".

**E3 16. `isDirectory` does not ask whether something is a directory.** `SE/unpack/rules.ern:191`: `String.toAsciiLower(segment) == name`. Fix: `isNamed`, or `foldsTo`.

**E3 17. A comment names a function that does not exist, and edited comments were not filled again.** `SE/shell.ern:1383`: "as `Process.status` and `frame` answer them". The function is `statusFramed`. Short or overlong lines stand at `shell.ern:1383`, `install.ern:412`, `complete.ern:102` and `360`, `region.ern:8` and `154`, and `editor.ern:138`. Fix: name `statusFramed`, and fill them.

**E3 18. The site check's names hide its path.** `tools/site/check.ern:96` and `105`: `internal(link)` gives the link as a path of the site, and `unresolvedAt` takes that path as `read`, while `read` in `checked` is every file's bytes. Fix: `sitePath`, and `path`.

**E3 19. `resized`'s page does not say what the function gives.** "The screen's size has changed; the input may no longer fit." Its neighbors say what is drawn. It is also the function of E3 1. Fix: say what becomes of the line not ended, of the input and of the rows under it.

**E3 20. The design says what the code no longer does.** `docs/design/shell.md:394`: "A search for a line feed does not find it yet, so a write is split at the pair first and then at a line feed." `region.ern:512` splits at `"\n"` alone. Fix: drop the sentence.

##### The language

Counts are over the 90 `.ern` files of `src/`, `tools/` and `examples/`, by pattern, so each is near and not exact.

1. **No guard in an `Either` chain.** `let _ <- if bad then Left(...) else Right(Unit);` stands at 14 sites in 7 modules, `SE/install.ern` and `tools/manual.ern` most. The `Right(Unit)` says nothing at any of them.
2. **A hole takes only a name or a field (§2.5).** `let errorText = Io.errorText(error);` or its like is bound only to stand in a hole at 29 sites in 17 files. About 130 bindings in 42 files are read by a hole on the next line.
3. **A pattern written in the source must still be proved.** `match Regex.compile(...) { Right(pattern) -> pattern | Left(error) -> fault(error.message) }` stands at 17 sites in 5 tools, and 9 times in `Regex`'s own tests. `Regex` has no form for a pattern the program wrote.
4. **An `Fs.Entry` has no name.** `Path.name(entry.path)` stands at 11 sites in 6 modules. Four of them add a `fault` for a `None` that `Fs.list` never gives.
5. **An `Io.Error` does not name its path.** `refusedAt(path, Fs.f(path, ...))`, the path written twice, stands at 23 sites in 3 modules. Another 17 `Either.mapLeft` over an `Fs` or `Os` call in 8 modules mostly add the path or the command to the text.
6. **No function finds an element that stands twice.** The diff's tools hold it four ways: `doubled` (`tools/site/check.ern:73`), a `find` over the later ones (`tools/site/book.ern:154`), an `any` (`tools/flakes.ern:96`), and a count for each unique element (`tools/site/manifest.ern:62`).
7. **Private functions of no type of the program's own.** By a script that reads signatures, 566 of 1,323 private functions, 360 of them in the shell and the tools. Most are local by meaning. By name, those a library could hold are few: words joined as a sentence lists them, twice (`Command.choice`, `Install.sentenceList`); the longest common beginning of texts (`Complete.common` and `sharedPrefix`); the text before a separator (`Repository.before`); and `doubled`.
8. **A `let` that is no constant may not be written in the shell's half, and nothing says so.** An attached node evaluates no binding of those units. So `defaults`, `localMs`, `commands`, `settingsAbout`, `fresh` and `Markdown`'s `localPunctuation` are functions of no parameters: six, with five comments that explain it. The compiler accepts the `let`. I did not run what follows from one.

##### What held

- **New exports.** `Refusal.fileMs`, `Refusal.isEscaped`, `Command.isCommand`, `Rules.contentCopied`, `Rules.modeSet`, `Rules.sayVerbose`, `Repository.gitOutput`, `bytesOf` and `textOf`, `Sentence.isEnd` and `codeMasked`, and `Links.chapterAddress`: no doc block ends with `since 0.17.0`. No export of any module in this part carries a `since` line, so they follow their neighbors.
- **`foreign fn`.** I read every declaration in the part, and the host side of about ten. I found none whose work Ernest could do: each reads the toolchain's own reader, checker, build or lexer, or a fact `Fs` does not give.
- **At the terminal, as the report says:**
  - Ticks above an input being typed, one that wraps too. Lines wider than the window, ended and not. `\r\n`, and `\r` within a write and across two.
  - The history search ended each way.
  - `:processes` with frames, queued messages and a call without limit. `Killed, in` and `Killed, waiting in`.
  - Completion after `:load` and by first letters, and the briefs.
- **`ern install` and `ern uninstall`, from an installation under my scratch directory:**
  - No argument, a version replaced, `-dev`, a build that fails in the package or in one that uses it, and an unrelated package that does not build.
  - A closed package directory, a closed `man3`, a page that cannot be written, umask 077, an archive, and the refusals of a directory.
  - Every line was §11.9's.
- **`ern unpack`:** `-dev` under `lib` and in an archive, a link by hand, a link to nothing, and a digest that differs.

##### What I read

- **Whole:** both briefs, `guide/style.md`, `docs/code_style.md`, the whole diff, §11.2.1 to §11.2.16, §11.9, Appendix E.0's admission rules, and the known issues of this area. Of the modules: `shell.ern`, `command.ern`, `complete.ern`, `listing.ern`, `history.ern`, `refusal.ern`, `style.ern`, `install.ern`, `unpack.ern`, `rules.ern`, `repository.ern`, `sentence.ern`, `citations.ern`, `downloads.ern`, `manual.ern`, `flakes.ern`, `check.ern`, `manifest.ern`, `book.ern` and `run.ern` (its first 60 lines in part).
- **In part:** `region.ern` and `editor.ern`, all code, their older tests only where the diff shows them. `words.ern`, `documents.ern` and `unicode_width.ern`, the changed functions and what stands around them. `links.ern`, `code_block.ern`, `document.ern`, `examples.ern`, `report.ern`, `site.ern` and `sizes.ern`, mostly by the diff alone. Of the pages `ern doc` writes, I read thirteen: the shell's but `history`, `install`, `rules`, and three of the tools'. The rest I made and did not read.
- **Not at all:** §11.4 and §0 of the report as sections, the shape rules of E.0 past the second, an attached shell at a terminal, the site built whole, and a read-only file system.

Every process I started has ended, the installation and the builds are removed, and the clone's `git status` is clean. Small scripts and their output remain in my scratch directory.

### W: the costs

#### W, costs: E (d44f8d42) against O (0.16.1)

Jobs ran alone on cores 0-3. Peak is `ru_maxrss`. The node at rest is 84-90 MB and 0.2 s, and a shell is 95-105 MB. The four costs you named were met and are not listed again.

##### Findings

**W1. `Markdown.render` grows with the square where nested quotes or items hold lazy lines.**
- **Place:** `markdown.ern:2327`, `:2336` and `:2446`: each row takes a margin from each quote and item around it.
- **Input:** `>` 12,000 times, then a paragraph of 6,000 lazy lines, 24 KB.
- **Result:** 4.8 s and 5 GB.
- **Which release:** older in kind; 0.16.1's `parse` took so long on the shape that it hid it.
- **Promise:** `CHANGES.md:191`, that the layouts take time that grows with the document.
- **Fix:** no margin past the depth where it leaves the row no column.

**W2. The formatter lays an `else if` chain out as a staircase where a comment stands after `then` and the brace is on the next line.**
- **Place:** `src/toolchain/formatter/ern_format.erl:858` (`{block_body, expr(ThenBranch, Code), [space(), Else]}`) and `:1014` `resolve({block_body, Template, After}, ...)`. By reading, the `else` is nested with the block.
- **Input:** `if x < 0 then // below`, then `{ ... } else if x == 0 then // none`, and so on.
- **Result:** four branches stand at 4, 8, 12 and 16 columns, and the output grows with the square.

| Branches | Source | E writes | O writes |
|---|---|---|---|
| 10 | 334 B | 1,196 B | 576 B |
| 20 | 664 B | 3,660 B | 1,136 B |
| 40 | 1,324 B | 14,540 B | 2,256 B |

- **Promise:** §11.6 (`report/toolchain.md:630`): a line that opens with `else` stands at its construct's line.
- **Which release:** made by 0.17.0, by the step-in of `CHANGES.md:133`.
- **Who:** anyone who writes a comment after `then` with the brace on the next line. The cost is small and the layout is wrong. A brace before the comment is laid out right.
- **Fix:** nest the block alone, and begin the `else` at the `if`'s line.

**W3. `ern run` and `ern test` do `--verbose`'s work for each module, without `--verbose`.**
- **Place:** `src/toolchain/cli/ern_cli.erl:3339` `say_loaded/3`, called at `:3285` for each module loaded.
- **Cause:** each call lists the toolchain's libraries from disk and makes every load-path directory absolute, before it looks at whether a line will be said. The cost is modules times directories.
- **`ern run`:**

| Program | E | O |
|---|---|---|
| 1,000 modules | 0.66 s | 0.55 s |
| 4,000 modules | 2.38 s | 1.92 s |
| 160 named packages that use each other | 0.50 s | 0.36 s |
| 640 such packages | 4.75 s | 2.27 s |

- **`ern test`:** 0.75 / 0.60 s and 2.90 / 2.32 s at 1,000 and 4,000 modules; 5.66 / 3.16 s at 640 packages.
- The runs at 1,000 and 4,000 modules were repeated 3-5 times, and the ones over packages were run once. Peaks are equal.
- A sampling of the 4,000-module run found `say_loaded` in 590 of 1,123 samples.
- **Promise:** none in the report. It is a tool made slower with nothing gained.
- **Which release:** made by 0.17.0.
- **Who:** every run pays about 0.11 ms a module. A small program does not feel it.
- **Fix:** take the directories once per load, in `#reading{}`, or only where `--verbose` was given.

**W4. `String.lastIndexOf` grows with the square for a long part that matches at many places.**
- **Place:** `src/runtime/ern_string.erl:49` `last_match/4` and `:101` `match_at/4`. Each match walks every grapheme of the part, and the search then steps one grapheme on.
- **Input:** `"a"` N times, searched for `"a"` N/2 times.
- **Figures:** N = 2,000 / 8,000 / 32,000: E 55 / 851 / 13,677 ms, O 59 / 939 / 14,936 ms. `é` does the same.
- **Promise:** §10, the runtime adds a fraction of the host's operation.
- **Which release:** predates 0.17.0.
- **Who:** no first user, unless a stranger picks both texts.
- **Fix:** check only the match's end, from the last ASCII byte within the part. Or a line in the known issues.

**W5. The shell holds about 500 times a long line that a program prints.**
- **Place:** `src/shell/ernest/shell/region.ern:469` `filled`, which makes `String.graphemes` of the whole line.
- **Input:** `Io.println` of one line, in `ern shell` at a terminal.

| Line | E | O |
|---|---|---|
| 1 MB | 501 ms, 588 MB | 790 ms, 580 MB |
| 2 MB | 1,014 ms, 1,061 MB | 1,391 ms, 908 MB |
| 8 MB | 3,255 ms, 4,384 MB | 5,414 ms, 3,351 MB |

- The growth is linear, but the peak is far past the input and its copies.
- **Which release:** predates 0.17.0. Not in the known issues.
- **Who:** someone who fetches a few megabytes of JSON on one line and prints it at the prompt.
- **Fix:** cut the line row by row from the text. Or a line in the known issues.

##### Checked and sound (E against O)

**Markdown**
- Prose: 1 MB parses in 181 / 651 ms, 10 MB in 2.2 / 6.4 s. Render of 10 MB takes 4.8 / 5.1 s, peak 637 / 566 MB.
- About 45 other shapes are linear to 1.6 MB.
- One paragraph of 10 MB peaks at 5.8 / 4.5 GB, the known issue.

**String, Json, Map, Set, Io.show**
- The other `String` functions are linear. `fromUtf8` of 100 MB takes 24 / 24 ms, `split` of 10 MB 167 / 1,517 ms.
- `Json`, `Map`, `Set` and `Io.show` are linear at 1,000-100,000 items. All are equal but `Json.parse` of a refused text: 100,000 items cut short 70 / 36 ms, and with a repeated name 355 / 254 ms, one run each.

**Processes, 100,000 of them**
- Spawned and ended 337-358 / 339-341 ms. Monitored 229-238 / 201-230 ms. Calls 139-141 / 138-140 ms.
- Killed 901-1,474 / 937 ms. At 10,000 killed, about 105 / 71-82 ms.
- A program that ends with 100,000 alive takes 0.9 / 0.85 s, 445-471 / 471-481 MB.
- 40,000 supervised children stop in 760 / 754-785 ms.

**Writers**
- `Io.println` of a million lines 2.9 / 3.0 s at 86 MB. 50,000 writers 4.8 / 4.9 s.
- A slow pipe holds what the count of writers makes: 10,000 writers 219 / 217 MB.
- `io:format` from foreign code now goes through the launch's stream: 5.5 / 4.3 us a line, 12.6 / 8.9 us at 50,000 writers. It is linear and bounded; plain `erl` takes 5.9 us.

**Fs, Os, Tcp**
- Copy of 1 GB 207 / 235 ms. `Os.run` of 100 MB 41 / 41 ms. A stream of 1 GB 262 / 266 ms at 90 MB.
- `readLine` of a million lines 1.73 / 1.72 s. 16,000 waiting reads take 0.6 / 1.6 s of CPU, so O's quadratic wait lists are gone.

**Checker and emitter**
- Some 25 shapes to 3,200 declarations are equal or better: local names 0.76 / 2.14 s, alternatives 0.57 / 4.81 s.
- Alternatives under a guard that calls are 1.60 / 1.18 s at 800.

**Formatter**
- Comments at every place to 2.2 MB 2.59 / 2.10 s. Every output passes `--check` again.

**Builder**
- Trees of 100 / 500 / 2,000 modules, built again: 0.36 / 1.06 / 3.79 s against 0.34 / 1.00 / 3.71 s. Fresh, 41.9 / 41.6 s at 2,000.
- `ern test` of the 2,000-module tree takes 208 / 198 s. It grows with the reaches, which is older.
- Load path of 200 / 1,000 / 4,000 forms, built again: 0.22 / 0.49 / 1.47 s against 0.22 / 0.46 / 1.40 s.
- 4,000 stale forms add nothing where none is named. Where one is named, the refusal takes 0.82 / 0.16 s, since all are read now.
- 40 / 160 / 640 named packages, built again: 0.30 / 0.50 / 2.05 s against 0.26 / 0.48 / 2.14 s.

**`ern doc` and `Code.docBlocks`**
- `ern doc` of 1,000 modules 3.05 / 2.92 s; of 4,000 documented functions 0.45 / 0.41 s.
- One doc block of 64,000 lines takes 0.85 / 0.49 s, linear.
- `Code.docBlocks` is linear: 1,001 / 4,001 blocks in 11 / 58 ms, 32,002 in 244 ms, 76,802 lines in 112 ms.

**`Code.load`**
- 100 / 400 / 1,600 loads at once take 59 / 184 / 786 ms against 38 / 165 / 746 ms. The peak at 1,600 is 106 / 376 MB.

**Nodes**
- A peer loads 2,050 / 3,000 / 6,000 functions in 2.8 / 4.6 / 10.8 s against 2.7 / 4.4 / 10.7 s, peak 0.5 / 0.7 / 1.2 GB, mostly the host's compiler.
- 320 loads at once take 9.9 / 9.6 s at 195 / 194 MB.
- 5,000 strangers refused leave the node no larger, in two log lines where O wrote 5,000.
- Silent connections: E holds 128 and closes the oldest. A listed peer still connects at once with 8,000 made. O was unreachable after 133.

**Shell**
- 100,000 lines 3.6 / 15.5 s; 400,000 in 17 s, where O had not ended in 60 s. 100,000 progress writes 4.9 / 14.8 s.
- `:processes` of 10,000 114-119 / 124-134 ms.
- `Tab` after `:load` over a load path of 2,000 modules 65 ms, linear. O completed none there.
- `Tab` over 4,000 names 0.3 s. `:reload` over 1,000 and 2,000 declarations is equal.

**Install and unpack**
- A 100 MB archive: unpack 0.38 / 0.36 s at 191 / 190 MB; install 0.51 / 0.51 s at 211 / 209 MB.
- 1,000 / 4,000 / 16,000 files: 0.25 / 0.59 / 4.53 s against 0.24 / 0.56 / 4.13 s, the known issue. A pax record before each: 5.46 / 5.49 s at 16,000.
- 160 installed packages: `ern install` alone 0.6 / 0.6 s.

**Older, met only by a program made for it, not in the known issues**
- A local function that closes over more than 255 values, or a guard's fallthrough that reads more than 255 locals, ends the build with `ern: internal error ... too_many_arguments,256`, status 70 (`ern_compile.erl:106`). Both releases do it.
- A guard holding a match with alternatives and a guard of its own doubles the build per level: 12 deep is 2.9 / 4.7 s.

##### Not read

- Markdown at 100 MB: not run, since 10 MB of one paragraph already takes 5.8 GB.
- An attached shell's printing and `Tab`: only a plain shell was measured.
- A flood from more than one address: only 127.0.0.1 was tried.
- The diffs of `ern_shell.erl` (read in part), `ernest/install.ern`, `ernest/shell/editor.ern`, `complete.ern`, `ern_parser.erl`, `ern_resolve.erl` and `ern_peer.erl`, and the last part of `ern_build.erl`'s. Their jobs were measured and their code was not read.

`/tmp/ernest_w_0170` is removed, no process of mine runs, and the clone and the checkout are unchanged. My drivers and logs stay in `release_0170/scratch/W/` (3.2 MB).
