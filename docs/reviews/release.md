# The review before a release

What a release runs to be ready, and nothing else. Between releases an item closes on the check CLAUDE.md's *The work* gives it. A review runs before a release, and when the user asks; each finding is fixed, planned, or dropped, and the commit messages say which. A full review, every reader over the whole of its area, runs seldom, as [`full.md`](full.md) says.

**A patch** runs less, since each of its items was read back and passed `make test-full` in its commit (the log's *A Patch's Review*):

- steps 1, 4, 5 and 6 whole;
- of step 2, `make sections` and the projects' tests, and each other check only where the patch changed what that check runs;
- of step 3, the round and these readers:
  - K over the report's diff;
  - C over each part where the patch added a process, a protocol or a table of state;
  - S as step 3 has it;
  - W over what changed in what it measures.

**The number.** A release that refuses a program the last one accepted, or changes what it does, steps the major number. A defect mended to do as the report says does not. A release that only adds is a minor, but for what a patch may add (below). A new module of the standard library is no addition here, since it takes its name from programs (§4.2), and neither is a new constructor of a type that programs match. A patch changes nothing the floor rests on (§12.5). The plan's milestone names the number, and an item that breaks a program makes the milestone the next major as it enters (the log's *0.18.0 Is Released as 1.0.0*).

**The number is also the nodes'.** Nodes of two patches connect, and nodes of two minors do not ([`design/nodes.md`](../design/nodes.md), *Why the floor is one minor release*). So an addition to the standard library is a minor's however small it is, and so is a changed frame. A user reads the rule in the FAQ's question on a version number, in the README's *Where it stands* and in the deployment guide's §6.4, and a change of the rule changes all three with the report's §8.7, §11.9 and §12.5.

**What a patch may add** is one of two things:

- a function of a library of Appendix G, written in Ernest alone: no `foreign fn` beneath it is new, and no Erlang that it rests on has changed. Its code crosses to a node of the earlier patch as a program's does. That node lacks a new function of the standard library, which is called by its name, and new Erlang (the log's *A Patch May Add a Library's Function*);
- a job of `ern`, or an option of one, that changes nothing two nodes share. No program calls a job, and it runs on one machine (the log's *A Patch May Add a Job*).

**A minor or a major** runs step 3's reader of the known issues whatever else its review runs, the patch rule's steps among them (the log's *The Known Issues Read at Each Minor*).

**Its review starts with [`language_feedback.md`](../language_feedback.md) empty.** Each entry is decided before it, one at a time with the user: a report change, an item, a line of the known issues or a drop. What a decision builds in the release is built before the review too, which reads it.

An entry that the review adds is decided with its findings, before the tag where it can be, so that the release goes out with the file empty. One that cannot becomes an item of the next patch where it changes no rule and adds nothing that a patch may not, as a help does, and otherwise of the next minor. One that would break a program is always decided before a major's tag, since after it the entry waits for the next major. The log's *The Language Feedback Is Decided Before a Minor's Review* and *An Entry Left at a Release Is an Item of the Next* have the reasons.

Where no bench runs, neither does `make bench-release`: the minor's release run stays the reference, and the figure in `guide/why.md` stands.

1. **A fresh clone builds and passes:** `git clone`, then `make` and `make test-full`, in a directory of its own, on a machine running nothing else, before the readers start. `make test-full` installs into a scratch prefix and from the release archive, and runs from there (`installation_test_`, [`design/install.md`](../design/install.md)).

   The code's readers start from four listings made in that clone. `make sizes` lists each module's lines and its growth, and `make clones` the code repeated. `make restated` lists the comments that restate the report, and `make slowest` the slowest tests. `make lengths`, `make terms`, `make citations`, `make unchecked` and `make edits` are made there too, and each listing is handed to the readers whose brief starts from it, since a reader runs no `make` target.
2. **Seven checks**, over the commit the review starts on. Once the findings are made, `make sections`, the projects' tests and `make bench` run again over the release's commit. `make load` runs again where the round changed the runtime, and `make sanitize` where it changed the helper. Dialyzer runs in the clone's full run. The checks are:
   - `make sanitize`, the helper and the library in C under Clang's analyzer, and the helper under the sanitizers.
   - `make load`, the loads of [`memory_checks.md`](../memory_checks.md).
   - `make service`, a program started, stopped and started again by the host's service manager, whose launchd checks run only on a Mac, and on the first one at hand.
   - `make sections`, which names a section of the report no test cites, and names only a section of a milestone not yet built, which that milestone's item names.
   - `make test-browser`, the site's client in a headless Chrome. The test's client is a stub, so the panel is run against a real shell by hand too, on a server of the site's. A session is started, a block pasted and loaded, a transcript's input pasted, and Stop, Restart and the warning are tried.
   - The projects' tests: `make test` of ernest-template and of each package `site/package.conf` names. Each runs in a clone of its `main` with its submodules and the archives its `lib/` asks for, and `ERN=` the checkout's `bin/ern`. A case that fails is a finding, decided before the tag, and the project's message names it (the log's *The Projects' Tests Before the Tag, Decided*).
   - `make bench`, three runs with the machine idle. The median of each row's ratio to Erlang's is no worse than in the rows the log last recorded, and the log's entry for this review then holds the rows.

     Then, over the release's commit, `make bench-release` keeps the last of its three runs as the release's run, the second reference every later run is compared with. From it the figures in `guide/why.md` are written again: the cost of a spawn, of a send, of a call and of a foreign call.

     The release's run lives in `test/build/bench/release/`, on the machine that ran it, and goes with `make clean`. A machine without one runs `make bench-release` over its own first run.
3. **The readers** of [`full.md`](full.md), run as it runs them, with its briefs. A reader's *changed* is counted from the commit at which it last read its area, or that part of it. The log names that commit, at a release or a full review. Where it names none, the reader reads the area whole. The review's log entry names each reader that ran and the commit it read (the log's *A Reader Counts from Its Own Last Reading*).
   - **The report:** P, the principles, and K, the cold reader, over the report's diff.
   - **A newcomer:** N, with a program no earlier newcomer wrote.
   - **The skeptics:** L and M, the Erlang and the Gleam programmer, over `README.md`, `guide/why.md`, the tour and `guide/faq.md`, and the guide's chapters that changed.
   - **The first reader:** F over each paragraph of its pages that changed. Each is read whole, so that a paragraph that grew one sentence at a time is read as its reader meets it.
   - **The code:** C and E in their parts, each part over what changed in it. A part with no change is not read. S is a reader of its own, over what changed in what it reads. It reads too the code that a change newly lets untrusted input reach and, where a change mends what input reaches, the code's other paths to the same thing.
   - **The costs:** W over each job and function whose code changed, measuring its peak and its time against its input.
   - **The guide:** U, when a rule of the report changed, over the sections of the guide that teach what changed.
   - **The argument:** K, when a rule [`soundness.md`](../soundness.md) covers changed, over the argument's paragraphs for those rules beside the report's sections: every step that does not follow from the rule it cites.
   - **The known issues:** one reader over each line of [`known_issues.md`](../known_issues.md) against the code at the commit the review starts on, a probe run where reading leaves a line open. After the reading, each line is still true, a fixed one is gone, and one whose kind has a way out is sent that way (the log's *What Becomes of a Known Issue*).
   - **The round:** K, once the findings are fixed and the release's commit is made (step 5, up to the tag). It reads the diff, from the commit the review started on to the release's commit, of the report, the guide, the tour, `README.md` and the release's section of `CHANGES.md`. These are the lines the review's own fixes wrote and no reader has read.

     A second round reads only the lines the first round's fixes wrote, and the session reads back what the second round fixes. A third runs only on the user's word (the log's *The Release Review Read Back* and *The Round's Own Fixes, Read*).

4. **The findings:** the lines are sorted as [`full.md`](full.md)'s *The findings* says, with one difference: a matter of clarity that is not `fix` is dropped. The round runs as its *How it runs* says, smaller. A `decide` line is argued as CLAUDE.md's *Who decides* says, after the log is searched for the decision it may sharpen and the program that shows it is run.

   A name a reader lists is decided after the word is searched across the report, the code and the shell, never from its module alone. Where it means something else anywhere in Ernest, the two meanings are weighed on §0's principles. A word may carry two where a reader who knows Ernest first keeps them apart. The log names the principle that decided and the other meaning the verdict weighed.
5. **The release:**
   - `VERSION` names the release. `make version V=x.y.z` set it once the last release was tagged, and a release of another version, a patch, sets it now. The target sets `VERSION` and every line the tests hold to it, which `tools/version.sh`'s header lists.
   - Where the release is a patch, the standard library's listings, the form's version (Appendix H) and the protocol's version are unchanged since the minor. The listings of the libraries of Appendix G have lost and changed none, and the libraries declare no `foreign fn` that they did not. The tests hold all of it for the lines `Name.function : type`. Read against the minor's tag are the listings' type declarations, the Erlang beneath a function that a library gained, and the type of each foreign declaration of the shell's under `src/shell/`. None of them has changed. They must not, since two patch levels stand on one floor and a shell of one runs on a node of the other (report §8.7, §11.2).
   - Every module of `src/stdlib/` and `src/libs/` that appeared since the last release ends its doc block with its `since`. So does every exported declaration that appeared since then in a module older than the declaration (Appendix E.0 shape rule 6). `make test` holds the shape and the versions.
   - The About text of the repository on GitHub follows the opening of `README.md`, and no test holds it.
   - The release is named in `README.md`'s *Installing*, its two download links and the archive's name. `make version` leaves these as they are, since between releases they name the newest one out.
   - The release's section of `CHANGES.md`, first in the file, is committed before the tag. It is the release's note, in the form below, which a test holds. Between releases it stands headed `## x.y.z, unreleased`, each item's build writing its lines in its commit, and the release dates the heading and writes what the release is. The release step copies it as the notes of the release on GitHub, so that the note is written once (the log's *A Release Carries No History* and *The Release Cleanup*).
   - The tag is signed, `git tag -s vVERSION`, on the commit of the last round's fixes (step 3), with an SSH key GitHub holds as a signing key, so that GitHub marks it verified.
   - A fix held back as [`full.md`](full.md)'s *The findings* says is pushed with the tag, and not before. Where the fix stands in the repository alone, a runbook's or a server's configuration, what it mends on a machine is done before the push, since the push says what was open.
   - Once the tag is pushed, each open issue of the tracker that the release answers is closed with a comment, as [`clean_room.md`](../clean_room.md)'s *The answer* has it. The comment names the release and the section where the issue's answer is read.
   - Then the archive `make release` writes in a fresh clone of the tag, `ern-VERSION.tar.gz`, and its checksum, `ern-VERSION.tar.gz.sha256`, are both published beside the tag, since an archive made before the tag says its commit (§11.7). The checkout itself can hold the page of a module that is gone, or a module git does not track, and `make release` there packs either. Both are attached before the release is published on GitHub, where the repository's releases are immutable: no file is added, replaced or removed after that, and a version's number is not used again. A fault found in an archive later takes a new version.
   - Once the tag is made, `make version V=<next minor>.0` runs and is committed at once. `VERSION` then names the release the checkout works toward, and a development build says `0.8.0-dev` while 0.7.0 is the latest release.
   - Once ernest-httpd has released on the new release, the site is built from the tag and deployed with the new Ernest, the server and the image, as [`site/deploy/README.md`](../../site/deploy/README.md) says. The shell a visitor starts is then the release the pages describe. The deploy is on the user's word.

     A patch waits on no release of ernest-httpd: its deploy is the site built from its tag and the image from its archive, and the server stays as it runs.

   The section restates no change, and its date stands in its heading and nowhere else. It says:
   - what the release is, in words, naming no milestone, review or log entry, since a reader of the notes is a user;
   - what a program written for the previous release changes, which is the reader's next step and no history;
   - whether its nodes connect with the nodes of the last release, §8.7, and that a fleet moves whole where they do not;
   - where the major number stepped, that it did because a program written for the previous release changes, and that the release's report is what holds;
   - the report's diff between the last release's tag and this one's, `git diff v0.2.0 v0.3.0 -- report/` for 0.3.0;
   - and what changed, one line a change naming the report's section or Appendix E's entry where it is read, and nothing else.
6. **OTP's release notes and the issues' states**, read beside the checks, before the findings are made. The notes of each OTP release since the last review, and each issue's state on OTP's tracker, are read against the issue numbers in [`otp_bugs.md`](../otp_bugs.md).

   A defect OTP has fixed is a finding: its report's first line names the release that fixes it, and the report goes, with the code that meets the defect, once Ernest requires that release. Report 27's code is the emitter's `no_ssa_opt_destructive_update` (`ern_compile:compiled/2`): it goes once a release Ernest requires holds OTP's fix, and so does the half of `literal_grown_in_place_test` that fails when the fix runs it. An issue closed with no fix keeps its report, its first line saying so.

**The models.** The readers run as [`full.md`](full.md)'s *The models* says, and the checks need none. The findings are worked as [`full.md`](full.md)'s *The findings* says. The session runs the release to the tag and the archive; the push, the release on GitHub and its About text wait for the user's word (CLAUDE.md, *What is the user's*).
