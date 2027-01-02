# Ernest Report: The Toolchain

For Ernest 1.1.0.

This file holds the report's §11 and Appendix I, but for §11.2's parts from **The shell** to **Signatures**, **Startup and history** and **The attached shell**, which are in [`shell.md`](shell.md). §0 to §9 and Appendices A, B and F are in [`language.md`](language.md), §10, §12 and Appendices C and H in [`runtime.md`](runtime.md), and Appendices D, E and G in [`library.md`](library.md). The five files are one report. It is normative, but Appendix G is informative apart from its list of libraries, and where a gloss of Appendix F and the section it names differ, the section holds. Where the prose and Appendix A differ, Appendix A holds; where Appendix A is ambiguous, §0 decides.

**Contents**
<!-- contents -->
- [11. Toolchain](#11-toolchain)
- [Appendix I. Error Codes](#appendix-i-error-codes)
<!-- /contents -->

## 11. Toolchain

The toolchain is one command, `ern`, whose first word is its job: `ern build`, `ern doc`, `ern format`, `ern run`, `ern test`, `ern shell`, `ern config`, `ern reload`, `ern stop`, `ern unpack`, `ern install`, and `ern uninstall`. `ern --help` and `ern --version` are options. Given with another word, each is refused, `--help stands alone: ern --help, or ern <job> --help`. A job's `--help` given with another word is refused the same way, `--help stands alone: ern build --help`.

Options are long: `--name`, or `--name value` for one that takes a value. An option that names a directory ends in `-root` where the directory's layout gives namespaces (§4.2), in `-dir` where it is a plain directory, and in `-path` where it is a root that may be given more than once. Only a `-path` option may be given more than once, and any other given twice is refused, `--verbose is given more than once`. `--name=value` is refused with the spelling `--name value`, and so is an empty value. An option that takes no value is refused one so written, `--verbose=x: --verbose takes no value`. An option given without its value is refused with the spelling the job's usage writes, `--build-root takes a value: --build-root build-root`. `--` ends a job's options: a word after it is an argument, whatever it looks like.

A job writes a refusal of its command line, or of what it was given to work on, on standard error after its name and a colon, `ern build: nosuch.ern: no such file or directory`. A refusal made before `ern` reads its job, of the first word, of its working directory or of its own tree (below), is written after `ern:`, `ern: a job is required`. An error at a place in a source is written as §11.5 says, what the shell says at its prompt as §11.2 says, and what a running node says as §12.5 says.

One cause has one text in every job, and the advice after it is the job's. The text is `Io.errorText`'s where it has one (Appendix E.1), and otherwise the host's. Two causes have the host's in place of `Io.errorText`'s: a path that exists where the job would make one, `file already exists`, and one that is no directory where the job needs one, `not a directory`. A refusal of the form of a command line ends by naming the help, `; ern build --help describes the job`, or `; ern --help describes the jobs` where no job is read, and writes nothing after the help. Such a refusal is one of its job, of an option, of the form of an option's value, of options given together or of the count of its arguments.

A refusal whose own words name the help, or the job that takes the option, does not end so. An example in the report may leave out what stands before the refusal's own words, and the help named after them.

A command line without a first word, or with an empty one, is refused, `a job is required`. A first word that is no job is refused, and the refusal names the jobs. A `.erc` given first is refused with the job that runs it, `the job comes first: ern run x.erc`. An option a job takes, given before the job, is refused with where it goes, `--load-path comes after the job: ern <job> --load-path`.

A job that runs a program takes a `.erc`. `ern build`, `ern doc` and `ern format` read a source's text, and the shell's `:load` compiles one. `ern format` takes one path or more, `ern build`, `ern doc` and `ern test` one, `ern install` one or none, and `ern uninstall` a package's name.

A job given no argument where it requires one is refused with what it requires, `a file or a directory is required`. One given more arguments than it takes is refused with what it takes and how many were given, `one file or directory is taken, and 2 were given`, and `no argument is taken, and 1 was given` of a job that takes none.

A path a job is given that names nothing is refused, `x.erc: no such file or directory`. A link to nothing names nothing, and so does a path through a regular file or through a loop of links (Appendix E.1). Where the host will not say what the path reaches, it is refused with the host's reason, `closed/x.ern: permission denied`.

A job reads a file only where its name reaches a regular file, a link followed, and opens nothing else as a file to read: not a directory, a named pipe, a device or a socket. A job that looks for a module along the load path or for a module's source, and `ern build` or `ern doc` that looks for a file where it writes one, passes over a name there that reaches anything else, as though nothing stood there. A job cannot read any other file, one it is given or one it finds as it walks a directory among them, where the name reaches anything but a regular file. The job then says `is no regular file` where it would say the host's reason.

A directory that a walk meets is no such name: it is walked as §11.1 says. Where a job is given such a path as a file to read, it refuses the path where it refuses one that names nothing: `f.ern: is no regular file`.

A job makes each path its command line gives, an argument or an option's value, absolute from the working directory, the one the host names with no link in it, and resolves its `.` and `..` segments without following a link. A `..` at the root names the root, and a `/` that ends a path or stands beside another names no segment. It judges, writes and opens the path as resolved. A refusal names the path as resolved, as §11.5 writes a file.

A value a job writes is written in the escape of the notation it comes from: the job's own, `\xHH`, JSON's, or Ernest's (§2.5) for a fault's cause and for what is typed at the prompt. A path typed at the prompt, the one `:output` is given, is written in the job's own. Each escapes a control character, a format character and a line or a paragraph separator (§2.1): U+202E is written `\xE2\x80\xAE`, `\u202E` and `\u{202E}`. The job's own escape writes such a character in a path, in a word of the command line or in a text read from a file as its bytes in UTF-8, each as `\xHH`: `ern build: a\x1Bb.ern: no such file or directory`, and U+009B is written `\xC2\x9B`. A backslash is written as itself.

A value quoted from `ernest.conf` or from a manifest is written as JSON writes it, `"a\u001Bb"`, and an escaped character above U+FFFF as its two surrogates, `\uDB40\uDC01`.

`ern` finds the toolchain's tree from its own path, following each link on it. Where that tree holds no build, as in a checkout before `make` and for a copy of `ern` alone, it refuses to start: `ern: /home/ada, the tree of /home/ada/bin/ern, holds no build of the toolchain; make builds a checkout's, and an installation's ern is started through a link, not a copy`.

`ern` refuses to start in a working directory whose name is not UTF-8, `ern: the working directory's name is not UTF-8`, and in one that the host cannot name or enter, as one that is removed or closed to the user, `ern: the working directory cannot be read`. `ern --help` and `ern --version` run in any working directory. A job reads from the directory it is started in only what its command line names or its user asks for, a file, a root, or a module the shell loads. The exception is a package: a job started in one, and given no `--package-dir`, reads its manifest and what the manifest names under `lib`, and `ern build` and `ern unpack` write there, as §11.9 says. Started where there is none, `ern build`, `ern doc`, `ern run`, `ern test` and `ern shell` read the installation's package (§11.9).

A job trusts whoever the host lets write what it is given, the directory it is started in, or the toolchain's own tree, the installation's package in it (§11.9): it holds what it reads to no owner and no mode. The exceptions are four tests: of a root package's directory (§11.9), of a node's configuration directory, its `ernest.conf`, its `startup` and its key, each by its mode and not its owner (§11.2, §12.5), of `ernest.pid` (§11.2), and of what `ern install` copies from a directory, each entry by its mode (§11.9).

`ern` starts the host without the flags, the installation, the code path and the limit of ports the environment would give it: `ERL_AFLAGS`, `ERL_FLAGS`, `ERL_ZFLAGS`, the flags variable named for the host's major release, `ERL_OTP29_FLAGS`, `ERL_ROOTDIR`, `ERL_LIBS` and `ERL_MAX_PORTS`. It starts the host writing no crash dump, `ERL_CRASH_DUMP_SECONDS` set to 0 (§11.8). It calls the host's compiler without the options `ERL_COMPILER_OPTIONS` would give it. A program's environment is the one `ern` was started in all the same: those nine, and what the host's own start sets or changes, `BINDIR`, `EMU`, `PROGNAME`, `ROOTDIR` and the head of `PATH`, reach a program as they were given (Appendix E.23). `PWD` is the exception: a program finds it naming the working directory, as the launcher's shell sets it, where it was unset or named another directory. `PATH` names the host, which is the `erl` found on it, and `HOME` the shell's startup file (§11.2).

A word of the command line that is not UTF-8 is refused before the job begins, `ern build: a word that is not UTF-8: n\xFFme.ern`, each byte past ASCII written `\xHH`; an argument of a program is refused as §11.2 says.

A `.erc` a job is given that is no compiled module is refused, `x.erc is not a compiled module`. One compressed as a whole is none. A `.erc` whose code the host will not load, its code chunk damaged or in a form the host's release does not read, a later major release's among them, is no compiled module to a job that loads it, `ern run`, `ern test` and the shell, nor to `ern build` where it is the `.erc` of one of its sources (§11.1).

Where the toolchain's own library in C does not load, a job that loads a `.erc`, `ern run`, `ern test` and the shell, is refused with the command that builds the library, `ern run: /home/ada/ernest/build/runtime/priv/ern_fs_open.so does not load; make -B builds it for this machine and its Erlang/OTP`.

Any other job takes of a `.erc` only what it reads: `ern doc` its documentation, and `ern build` a dependency's interface. Where it cannot read that in a `.erc` it is given, which another build wrote, it names the build the form records as `ern run` does (§11.2). It refuses a dependency that another build wrote, whether it can read the interface or not, as a build refuses a module it cannot read: `no module Util, which Main names: lp/util.erc: compiled by ern 0.13.0, and this is ern 0.14.1; ern build of its source compiles Util again`. Where the dependency's namespace is a named package's (§11.9), the refusal ends `; ern build builds it` in place of `; ern build of its source compiles Util again`, and `; ern install builds it` where the root package is the installation's.

Where the running build wrote the `.erc` and its documentation is damaged, `ern doc` refuses it, `util.erc: the documentation chunk is of another compiler version`, and the shell's `:doc` finds no documentation in it.

A job writes on standard error what the host logs as a warning or worse, with the text the host gives it and no blank line after it. Where the job's lines are stamped, the time stands first, as §11.2 writes it. A shell writes it where it writes what a program writes to standard error (§11.2). What a node's host logs is the node's, whichever process logged it, an attached session's among them (§12.1). What the host logged before a job's end is written before the job ends, with three exceptions:

- where the host ends the job (§10, §11.2, §12.5);
- where the job ends at once, as at the host's interrupt (§8.6);
- where standard error can no longer be written.

What the host logs, or a node says (§12.5), once the job's output is flushed at its end is not written.

These reports of the host's are not written:

- its report of an outcome that the program sees as a value or a fault, or that the job says in a line of its own;
- its reports of its nodes (§12.5);
- its report of a `.erc` whose code it will not load;
- what it logs as it ends the job (§11.8), but for the one line that names its reason, which is its message there, `no more index entries in atom_tab (max=1048576)` at the atoms (§11.2).

Its warning of a module's `on_load` function that failed is written, unless it repeats the last one written of that module. Where the function raised, its report of the process that ran it is not written, unless the function raised beneath as many frames as the host keeps of a stack, its own counted (§10). The host keeps eight until the run's launch and 64 from it. Its reports of a module's file it refuses are written (§12.3), and so are those of the file of an Erlang module that it cannot read.

The emulator's own reports, a refused file's among them, reach the host's logger after the emulator makes them, and one it makes as the job ends may not be written.

A failure of `ern` itself is a defect of the toolchain, and it is reported on standard error with the host's stack. The host's termination or hangup ends a job at once, and a run once the runtime has stopped as §8.6 says (§11.8); a hangup to a node started with `--config-dir` is a reload (§8.6). A job whose standard output or standard error can no longer be written (§12.1) writes nothing more to the stream and ends at once; a run in progress ends as §8.6 says (§11.8). A stream closed as the job begins is one that can no longer be written.

A file a job writes is written whole or not at all: a job that ends as it writes leaves the file as it was. That is said of a job that ends while the machine runs. No job waits for what it writes to reach the disk, and what a file holds once the machine itself has ended, at a loss of power, is the file system's.

A link where `ern build` or `ern doc` writes a file is replaced by the file, and so is a named pipe, a device or a socket. A link to the module `ern format` lays out, or to the `ernest.conf` that `ern config --peer-dir` writes, is followed. Two jobs that write one file at once leave it as one of them wrote it. A file its owner may not write is not replaced: the job refuses it, `x.ern: permission denied`, and writes nothing beside it. A file whose directory the job cannot write a file into is refused with the directory, `closed: permission denied, and m.ern is written whole by a rename there`.

The toolchain's manual page, `ern(1)`, is this section, rendered as §11.4 renders a manual page. Its SYNOPSIS is each job's usage line. Its DESCRIPTION is this section, with §11.1 to §11.6 and §11.9 as its subsections. Its OPTIONS is §11.7 and its EXIT STATUS §11.8.

### 11.1 `ern build` (compiler)

`ern build [--source-root src-root] [--build-root build-root] [--load-path dir]... [--emit-erl] [--verbose] file.ern | src-dir` compiles a module to `file.erc`, or every module under `src-dir`, as below. That file carries these, and dependent modules are checked against them:

- the inferred types of the module's exported declarations;
- each exported type's declaration, whether it is abstract and what it derives (§3.10, §4.4);
- each exported alias, its parameters and its body, each alias the body names written as its expansion (§3.12);
- the name of each type and each alias it keeps private, and the names of the constructors of each private type it does not carry whole, by which a dependent refuses them as private (§11.5);
- each function's requirement (§4.9);
- which of them are values rather than functions (§4.6);
- the private types its exported declarations name, and the private types those types' declarations name, a mailbox type an exported function receives and a type an exported abstract type's fields name among them. By them a dependent describes a value of each where it is printed or checked (Appendix E.1, §8.4), and the dependent cannot name them (§4.2).

A module depends on each other module that a qualified name in its source names (§4.2). A `use` alone makes no dependency. Where its source writes a `use`'s last segment unqualified in a type and the segment there names what the `use` reaches (§4.2), it depends on the module that exports what is reached. It depends too on each module that declares a type the interface of a module it depends on names; the compiler checks it against the interfaces of them all, and the `.erc` records them.

The `.erc` records beside the interfaces, compressed, each definition's *canonical form* and its hash (§8.7). The form and its version are as Appendix H states them. Beside the form the `.erc` records a binding's name and the lines of its source, which the hash leaves out. The interface holds the hash of each of the module's definitions by its qualified name, by which a dependent's forms name it, and marks each foreign declaration; it holds too, for each function, the bindings and the foreign declarations its reach names (§8.7), which a dependent's reaches take in.

A lambda or a local `fn` that a `Peer.spawn` or a `Peer.spawnMonitored` starts, or a `Peer.compute` or a `Peer.computeAnywhere` runs, is compiled, beside its use, to a function of the module that takes the values it captures, in the order the spawn frame carries them (§12.6). The module lists every function for the code table by its identity, these among them, each with the bindings and the foreign declarations its reach names (§8.7). It exports the functions its module exports. It exports every binding's getter, through which a received definition (§8.7) reads a binding of its module where the node holds it with its value.

A unit adds one name to the host's, its own (§10), and names its functions by their position in it: its definitions in the order of their forms, a type taking a position though it has no function, then its foreign declarations in the order written. The function a lambda or a local `fn` that a spawn starts or a compute runs is compiled to is named by its definition's position and its own (Appendix H). The interface holds the position of each function a dependent may name, by which the dependent's code calls it. The interface of a module of the standard library holds too the host's module and function that each of its exported foreign declarations names (§8.4).

A call of a foreign function of the standard library's, written or through a pipe, is compiled to a call of the host's function its declaration names, with no call of the declaration's own function between them. Its arguments reach the host as they are, its return is not checked (§8.4), and a raise in it faults as §12.3 says. A call of `compare` at `Int`, `Float`, `String`, `Char` or `Bool` (§3.10) is compiled to the host's comparison of its two operands. A program's foreign function, and a library's (Appendix G), is called through its declaration's function, which checks its return (§8.4).

A top-level binding whose initializer is a constant (§4.6), as `[#(1, "a")]` is and `1024 * 1024` is not, is compiled to that value where it is read; any other is read from the value its initializer gave (§8.5). The interface holds the value of each such binding a dependent may name, which the dependent's code holds.

The compiler makes a unit from its definitions' forms and what the module adds that is no definition's, the source's lines beside them, which give its code its lines and its spawn sites theirs (§6.9); a definition that arrives (§8.7) is compiled so from its code frame (§12.7). A build's units are one per source module. A node reads the units of its build that it takes (§4.2) from its build directory, at its start and never after. One started with `--config-dir` reads the shell's from `ern`'s (§11.2), at its start and never after. After its start a compiled module reaches a node through `Code.load` (Appendix E.28) or a shell's `:load` (§11.2) alone. A node reads a definition's form from its `.erc` when a peer first asks for it (§8.7); where the `.erc` has been written over since the node started, the spawn fails with `Other`.

The `.erc` carries the module's documentation too: every doc block of §2.2, with each of its lines' numbers in the source, each declaration's signature, and each function's parameter list as the module writes it. On the BEAM that is the EEP 48 `Docs` chunk, which the host's own documentation tools read. It also records the path from `build-root` to its source, the digest of its source, and each `use`'s target.

Given `src-dir`, `ern build` compiles every `.ern` under it in dependency order, each module after those it depends on and otherwise in the order of their paths, creating directories as needed. A cycle among the modules (§4.1), through the load path's modules as among the sources, is reported with the modules in it and, for each, the place where it first names another of them: `ern build: module cycle: Other, Shapes; other.ern:3:20 names Shapes; shapes.ern:4:9 names Other`. A module read compiled has its `.erc` alone for its place. No build holds a cycle. A doc example that would make one fails under `ern test` (§11.2) with the same text, in which the example's own module has no place.

A module that does not compile does not stop the others: every module is compiled but one that depends on a module that failed or was itself left uncompiled, and every failure is reported. A module so left uncompiled is reported in a line of its own after the errors, `Main is not compiled, since it names Util, which failed`, or `which is not compiled` where `Util` was itself left uncompiled. Where several of the modules it depends on failed or were left, the line names one of them.

A module is recompiled in these cases, and otherwise found current:

- its source, or the path from `build-root` to it, has changed;
- the interface of a module it depends on has changed, the hashes of its definitions aside;
- the hash of another module's definition that its forms reference has changed;
- a module that a qualified name in its source names is no longer found, or §4.2 would now refuse a `use`'s target;
- an interface of the standard library has changed;
- it was compiled by another build of `ern`, another version or the same version's code changed;
- its `.erc` is no compiled module (§11).

A change confined to a dependency's bodies recompiles only a dependent whose forms reference a definition whose hash the change changed.

A module outside the source root is read from its `.erc` under `build-root`, then under each `--load-path` root, then under the build of each named package (§11.9), and then under the build of each library of the toolchain's own (Appendix G), found by namespace as §11.2 finds it. Cross-module references link at load, against the `.erc` files so found.

A module whose source the source root holds is the source root's, compiled or not, and no module of its namespace under a later root is found for it (§4.2), a named package's namespace aside (§11.9). Of the source root's modules a build compiles the sources it is given and no other. A module of the source root that is not among them, and on which one of them depends, is read from its `.erc` under `build-root`.

Where such a module's source has changed since its `.erc` was compiled, the module that depends on it fails as a module that does not compile fails: `build/util.erc was compiled from src/util.ern, which has changed since; ern build compiles Util again`. Where `build-root` holds none, it fails so too: `no module Util, which Main names: build/util.erc: no such file or directory; ern build compiles src/util.ern`. A command that names a file writes each of `--source-root` and `--build-root` that the build was given, `; ern build --source-root src compiles src/util.ern`.

Where a source beside a package's `src` names a module of the package by its file's path, `Src.Leaf`, the message ends instead with the module's own name and the commands of *Source root*, below: `; name it Leaf, and build with ern build src && ern build --source-root examples --build-root examples/build --load-path build examples/used.ern`. Where the module depends on the missing one only through another module's interface, the message names that module, the first the build reaches: `no module B, which A names`.

A `.erc` that holds another namespace than the build names is not written over. A build given no `--source-root` refuses it and names the source root that the `.erc`'s path and the namespace it holds give: `src/geo/shape.erc holds Geo.Shape, not Src.Geo.Shape; build with --source-root src, Geo.Shape's source root, or remove src/geo/shape.erc`. Where the path does not end in that namespace's segments, the advice is the removal alone. A build given `--source-root` refuses it and asks for its removal: `src/geo/shape.erc holds Src.Geo.Shape, not Geo.Shape; remove it to build Geo.Shape there`. A `.erc` found for a dependency that holds another module is refused as `ern run` refuses one (§11.2); a build given no `--source-root` gives it the advice above instead, the source root or the removal.

The namespace a `.erc` holds is tested before its staleness, its staleness before the build that wrote it (§11), and that before a change of its source. A `.erc` whose records are not of the kinds a build writes is taken, before these tests, for one another build wrote. A `.erc` under the build root is stale when the path it records, taken from that root, names a source under the source root that is not there. A stale `.erc` is not read, and is no module where a name is looked up (§4.2): the roots after it are looked in. Where none of them answers the name, its refusal (§11.5) ends with the stale file: `src/main.ern:2:5: [unknown-module] no module Util under the source root or on the load path; build/util.erc was compiled from src/util.ern, which is not there`.

`--emit-erl` writes the module's Erlang source as `.erl` instead, for reading, each function under a comment that names its definition; it carries no interface. Its first line is a comment that names the module's source by its path, as §11.5 writes one, `%% Generated by ern build from src/net/http.ern`.

`--verbose` writes on standard error, a line each as it decides them, what the build decides without saying:

- the source root and the build root it took, `source root src` and `build root build`;
- each module it compiled, with its source and the file written, `compiled Net.Http from src/net/http.ern to build/net/http.erc`;
- each module not among its sources that it read, with the `.erc` found for it, `read Ets from build/libs/ets/ets.erc`, and none that it refuses.

A module found current is not named. A path is written as §11.5 writes one. Without the flag a build says nothing but its errors; with it or without, it writes on standard error each stale `.erc` it removed, a line each, `removed build/old.erc`. A build that finds no `.ern` under `src-dir` says so on standard error, `ern build: empty holds no .ern`, before the lines of the `.erc`s it removed, and exits with status 0.

In a root package (§11.9), `--verbose` writes after the build root the manifest it read, `manifest package.conf`, and each named package it put on the load path. A package's line gives the version its `VERSION` holds, or `no version`. Where `lib/epx` is a link, the line gives its target, taken from `lib` with no further link followed. Where the package stands in the installation's package, the line gives its directory. Each is written as §11.5 writes a path: `package epx 0.2.1`, `package leaf 1.3.0 at /home/ada/src/leaf`, and `package epx 0.3.0 at /usr/local/lib/ernest/build/package/lib/epx` under `manifest /usr/local/lib/ernest/build/package/package.conf`.

**Source root.** Each file's namespace comes from its path under the source root (§4.2). `--source-root` names it. Without it, a path under the standard library's or the shell's source root (§4.2) uses that root, and a path under the root package's `src` uses that `src` (§11.9). Otherwise single-file mode uses the current directory, and directory mode uses the directory passed to `ern build`. So `ern build net/http.ern` compiles `Net.Http`, and `ern build app/net/http.ern` compiles `App.Net.Http`.

A build given no `--source-root` refuses three paths:

- in a root package that has a `src`, a directory that holds that `src`: `ern build: . holds the package's src; ern build src builds it`;
- a path that stands in a package the job did not read (§11.2): `ern build: chart/src stands in the package chart, which ern build did not read; start it in chart: ern build src`;
- a directory beneath which the walk of directory mode (below) finds a package the job did not read. A package that §11.2 passes over does not count, and the refusal names the first found: `ern build: . holds the package chart, which ern build did not read; start it in chart: ern build src`.

A source that stands in a package beside its `src`, in its `examples`, is built against the package's modules by two commands started in the package's directory. The first builds the package. The second builds the source: its source root is the directory beside `src` that holds it, `examples`, its build root a `build` in that directory, and its load path the package's build: `ern build src && ern build --source-root examples --build-root examples/build --load-path build examples/hello.ern`. For a file at the package's top the second is `ern build --load-path build top.ern`. A job that did not read the package refuses the path of such a source with the two commands. The refusals of a module of the package that such a source names give them too (above, §11.5). `ern doc` writes its own job in the second.

Output mirrors the source root, not the directory argument: `ern build --source-root src --build-root build src/net` writes `src/net/http.ern` to `build/net/http.erc`, not `build/http.erc`. `build-root` defaults to the source root, and for each of the toolchain's own source roots (§4.2) to its build root beside the toolchain, where its modules are built, and to the root package's `build` where the source root is its `src` (§11.9).

**Path shape.** The name of each `.ern` file compiled, and of each directory between it and the source root, is one or more words joined by single `_`, a word being a lowercase letter followed by lowercase letters and digits: `http`, `httpv2`, `ordered_set`. Extensions are `.ern` and `.erc`.

A path that breaks the rule is an error: `http_2` breaks it, whose second word begins with a digit, and so does a `_` that does not stand between two words. The root itself and files that are not modules are not checked. The error names the file by its path from the working directory, ``src/Net/http.ern: path component `Net` must be lowercase``, and in directory mode fails that file alone, as a module that does not compile does. In single-file mode, a directory that breaks the rule is refused with the source root that leaves it out of the namespace, the deepest such directory: ``tA/main.ern: path component `tA` must be lowercase; --source-root tA leaves it out of the namespace``. A file whose name does not end in `.ern` is refused, `notes.txt does not end in .ern`.

In directory mode, a file or directory under `src-dir` whose name begins with a dot is not a module and is passed over, as an editor's lock file `.#http.ern` is. So is a symbolic link to a directory. A link to a file is read as that file, and is a module at the link's path. A name that is not UTF-8, of a `.ern` file or of a directory that holds one, is an error, `a name that is not UTF-8: src/n\xFFme.ern`, its bytes written as §11 writes those of a word that is not UTF-8.

A `.ern` under a directory that the job cannot read, a link to nothing among them, is an error with the host's reason, `src/closed.ern: permission denied`, and fails that file alone, as a module that does not compile does. Where its path breaks the shape, it is not read, and the shape's error is its only one. A directory under `src-dir` that the job cannot read is refused with the host's reason, `src/sub: permission denied`, and nothing is compiled.

**Names the host holds.** The host holds a name of at most 255 characters. A module's Erlang name is `ern@` and its path under the source root, `.ern` dropped and `@` for `/`: `net/http.ern` is `ern@net@http`. A module whose Erlang name is longer is an error at its file: ``the module's Erlang name, `ern@` and its path, is 265 characters long, and the host's names are at most 255``.

`ern build`, `ern doc`, and the shell's `:load` and `:reload` refuse a module at the namespace of a module of a library of the toolchain's own (Appendix G), where the refused module's source lies outside that library's source root. They refuse it only where a compiled module the job takes from the load path depends on the library's module (§4.2, §11.2). Any compiled module counts, a library's of the toolchain's own and a named package's (§11.9) among them. The test passes over a compiled module under one of the program's own roots: the build root, the loaded module's root (§11.2) and the session's source root (§11.2). Where the tested module is a compiled form, the test passes over a compiled module under the same root as that form too.

`ern build` and `ern doc` test every module of the sources they are given, one found current among them, and `:load` and `:reload` every module they take, a compiled form among them; `ern doc` given a `.erc` tests none.

A module so refused fails as a module that does not compile fails: in `ern build` and `ern doc` that file alone, and in `:load` and `:reload` as §11.2's **Loading and reloading** says. The test comes before the module is compiled, and a module it refuses is not compiled: its refusal is its only error.

A compiled module that depends on a module at the namespace of a library's module counts as one that depends on the library's, even where its own root of the load path holds another module at that namespace.

The refusal names one module that depends on the library's module, and ends with the file to rename. It names that module by its library or its named package, and by the module's own name where it has neither: `ansi.ern: Ansi hides the library Ansi, which the library Markdown names; give ansi another name`, `src/base64.ern: Base64 hides the library Base64, which the package server names; give base64 another name`, and `crypto.ern: Crypto hides the library Crypto, which the module Leaf names; give crypto another name`. Where several modules depend on the library's module, the refusal names the first in the load path's order (§11.2), and among one root's modules the first by namespace, compared by code point. A named package's modules are those of its build as the job finds it, which `ern build` builds first where the root package is not the installation's (§11.9).

`ern build`, `ern doc` and the shell's `:load` refuse a file whose namespace's first segment is taken (§4.2), naming the segment, whose it is, and the part of the path to rename, a file or a directory, as written: `fs/entry.ern: the standard library has the name Fs; give fs another name`, and `ernest/shell.ern: the toolchain has the name Ernest; give ernest another name`. A segment that two of §4.2's takers take is named the prelude's. `Prelude` is refused at any depth: `shop/prelude.ern: the prelude has the name Prelude; give prelude another name`. The file fails alone, as a module that hides a library's does.

A member's name, as the unit lists it and its documentation keys it, is its type's name and its own joined by `.`: `Vec.+`. A member whose name so joined is longer than the host holds is an error, a foreign member and a derived `compare` (§3.5) among them. A `foreign fn` whose implementation (§8.4) names a module or a function longer than the host holds is an error, and so is one whose implementation names a unit, a module `ern@` and a path.

**Cleanup.** After a successful directory-mode compilation to `.erc`, `ern build` removes every stale `.erc` from the mirrored build subtree, and each directory of the subtree that the removals leave empty. Beyond those it removes only a stale compiled module at a named package's namespace (§11.9), and each it passed over (below). It removes no `.erc` whose source lies outside the source root, none that this build of `ern` cannot read, no directory that was empty before, and not `build-root` itself. The sweep passes over each name that begins with a dot, each symbolic link, and a `lib` that stands beside a `package.conf` (§11.9). `ern build --source-root src --build-root build src/net` sweeps `build/net/` and leaves `build/main.erc`. Single-file mode does not sweep. In either mode a build that succeeds also removes each stale `.erc` it passed over for a module it took from a later root.

### 11.2 `ern run`, `ern test`, and `ern shell` (runner)

`ern run [--config-dir dir] [--load-path dir]... [--libs-dir dir] [--package-dir dir] [--main name] [--verbose] [file.erc [argument]...]` loads the module and, on demand, the modules on the load path. They are found by namespace: `A.B.C` is `a/b/c.erc`, each segment written as its file's name is (§4.2), `OrderedSet` as `ordered_set`. A type-member reference `A.B.C.T.member` is found through the interface of `a/b/c.erc`, the module that owns `T`. A cycle among the modules a program depends on is refused as `ern build` refuses one (§11.1), before anything runs.

The runner starts the system processes (§8.2) and calls the entry point (§8.1): the `export fn main` of the loaded module, or the function of that module that `--main` names, by its name alone, `--main check`. A qualified name is refused with what to write, `--main takes the function's name: --main check`, and any other word that is no name with the form, `--main name`.

`ern run` runs a compiled form as it stands and reads no source. A file whose name does not end in `.erc` is refused with what builds it, `ern run: main.ern does not end in .erc; build it first: ern build main.ern`. A `.erc` that does not stand at the path of the namespace it holds is refused, `ern run: other/main.erc is not at util.erc, the path of its namespace Util`. `ern test`, and `ern shell` given a file, refuse them the same way.

Where the source stands in the `src` of a root package read from the working directory, whose modules are built into its `build` (§11.9), the refusal goes on with the command that takes the compiled module: `src/main.ern does not end in .erc; build it first: ern build src/main.ern, then ern run build/main.erc`. Under `--package-dir` the two commands are those to give in the package's directory: `chart/src/main.ern does not end in .erc; build it first in chart: ern build src/main.ern, then ern run build/main.erc`.

A compiled form another build of `ern` wrote, another version or the same version's code changed (§11.1), is refused before anything runs. A form records the build that wrote it as the three numbers of its version, a `+` and a mark of that build's code, and the form's version is what it records before its last `+`.

The refusal names the file, the form's version and the three numbers of the running `ern`'s version, `ern run: main.erc: compiled by ern 0.14.0, and this is ern 0.14.1; ern build compiles it again`. Where the two versions are one, it reads `ern run: main.erc: compiled by another build of ern 0.14.0; ern build compiles it again`. Where the form records no version, or one that is not three numbers as §11.9 writes a version, it reads `ern run: main.erc: compiled by another build of ern; ern build compiles it again`. `ern test`, and `ern shell` given a file, refuse one the same way.

The load path holds the standard library and the root of the loaded module: the directory reached from the module's file by going up one directory per segment of its namespace. `--load-path` adds a directory, and `--libs-dir dir` the `ebin` directory of each application under `dir`, in the order the options are given. After them stands the root package's `ebin`, and then the build and the `ebin` of each named package, in the manifest's order (§11.9). Last stands the build of each library of the toolchain's own (Appendix G), a root each, in the order of their directories' names, and none needs an option. Where a named package's namespace is found is §11.9's.

A directory under `dir` is an application's where it holds the directory `ebin`, and adds nothing where it holds none. The `ebin` directories a `--libs-dir` adds stand in the order of their applications' directory names, by code point. A directory's application is its name up to its first `-`, as the host names it: `foo-1.0` and `foo-bar` both hold the application `foo`. The host finds an application's `priv` beside its `ebin`, and so too beside a directory named `ebin` that `--load-path` names, whose application is named by the directory that holds it. A load path directory of another name, the loaded module's root among them, holds the application of its own name only where no `ebin` holds it. The build of a library of the toolchain's own holds none.

A `--libs-dir` under which no directory holds `ebin` is refused: `no directory under erl/epx holds ebin, which --libs-dir names`. Where the directory holds `ebin` itself, the refusal goes on to say what to write instead: `; --libs-dir takes the directory that holds the application: --libs-dir erl`. Two or more directories of one application's name under `dir` are refused, naming them: `lib holds more than one directory of the application foo, foo-1.0 and foo-1.1, which --libs-dir names`.

`--verbose`, of `ern run` and `ern test`, writes on standard error the manifest the job read and each named package it put on the load path, as `ern build`'s does (§11.1), and a line for each module the job reads, the standard library's and the shell's aside, with the file it read, `read Main from build/main.erc`, as it reads it. Each Erlang module that a `foreign fn` names and that the host loads from a directory of the load path has such a line too, as the host loads it, `read foo from erl/foo/ebin/foo.beam`. Under `ern test` each case (below) that runs has a line as it begins, `began shop opens`, its name written as its own line writes it (below). Under `--config-dir` every module of the load path is read so at the start (§8.7). A path is written as §11.5 writes one, and standard output stays the program's.

Under `--verbose`, `ern run` writes too, once the program's end has ended its processes (§8.6), how many it ended, `the end ended 3 processes`, and `the end ended 1 process` for one.

`--config-dir dir` starts the run's node with `dir` as its configuration directory (§8.3, §11.3), whose `ernest.conf` gives it its peers. `ern test` and `ern shell` take it too: `ern test --config-dir dir` runs the tests on such a node, and `ern shell --config-dir dir` is one like any other, whose inputs find, call and send to its peers' services (§8.7).

A node started with `--config-dir` that cannot read a module of its load path at its start is refused, `ern run: build/util.erc: permission denied`. The node passes over a `.erc` whose path from its root is no namespace's (§4.2), such as `old-tries/hello.erc`. One whose load path holds a file that holds another module than its path names is refused with advice of its own, `build/main.erc holds Main, not Build.Main; remove it, or keep a build root outside the program's root`, and where the file's path does not end in the segments of the module it holds, with the removal alone, `build/moved.erc holds Extra, not Moved; remove it`.

A function typed at the shell has a hash as any definition has (§8.7), and a spawn or a compute of it on a peer carries it, with its reach, to a peer that lacks it, as a definition of the build crosses (§8.7). A service at a type the session declares names that type by its hash, as any service does. `:load` and `:reload` work in a shell started with `--config-dir` as in any.

`ern run --config-dir dir` with no `.erc` starts a bare node (§8.7), whose load path is the one above without the root of a loaded module, and `ern shell --config-dir dir` with no `.erc` is a bare node with a prompt (§8.7). `ern run` with neither a `.erc` nor `--config-dir` is refused, `a .erc is required, or --config-dir for a bare node`.

A module compiled against another interface of a module it depends on, or against another standard library, is refused before anything runs: `Main was compiled against another Geo.Shape; ern build compiles Main again`. Before anything runs, a run refuses a module at the namespace of a library's module as §11.1 refuses one, whatever the module's interface, naming the file found: `ern run: build/ansi.erc: Ansi hides the library Ansi, which the library Markdown names; give ansi another name`. Where the refusal of another interface holds too, this one stands in its place. `ern test`, `ern shell` given a file, and `:load` refuse it the same way.

A file at a module's path that holds another module is refused before anything runs too, `build/geo/shape.erc holds Src.Geo.Shape, not Geo.Shape; remove it, and build Geo.Shape from its source root`. So is a file given at a named package's namespace or under it, outside that package's build, as §11.9 refuses one found there, `ern run: build/epx.erc: Epx is the package epx's, which package.conf names; give epx another name`. So is one given in a named package's build at any other namespace, `ern run: lib/epx/build/tool.erc holds Tool, and the package epx provides Epx and what stands under it`. `ern test`, and `ern shell` given a file, refuse each the same way.

A module the load path lacks is refused before anything runs too, with the module that depends on it, `no module Util, which Main names, on the load path`, by `ern test` and by `ern shell` given a file as by `ern run`.

A file or a directory that stands in a package the job did not read is refused where the job is given no `--package-dir`: `ern run: chart/build/main.erc stands in the package chart, which ern run did not read; --package-dir chart reads it`. The package is the nearest directory that holds `package.conf`, the path itself or one above it, the path resolved as §11 says. One that every user may write and that has the sticky bit is passed over. The job has read the root package, unless that is the installation's package, and each package under the root package's `lib`, also where the root package is the installation's (§11.9). The job reads nothing in the package it refuses, and the refusal comes before those of the file.

A refusal of a module the load path lacks ends with what finds it where nothing else ends it and the module's compiled form stands in the root package's `build`, the installation's aside: `no module Http, which WebServer names, on the load path; --load-path http-0.2.0/build finds Http`. It writes the path as §11.5 does.

The words after `file.erc` are the program's, `Os.arguments` (Appendix E.23), even one that begins with `-` and a `--` among them; an argument that is not UTF-8 is refused before anything runs, `ern run` naming it by its position.

An Erlang module that a `foreign fn` names (§8.4) is the host's own or a `.beam` file of that name in a directory of the load path, and the host's own is found first. The host's own is a module of an application the host's installation holds, the toolchain's among them. The toolchain's modules are its own Erlang and the Erlang modules of its libraries (Appendix G), each beside its library's `.erc`, and a `.beam` of such a name in another directory of the load path is not found. The working directory is such a directory only where it is a root of the load path. The path-shape rule of §11.1 applies to every `.erc` opened as a module and to each directory between its load-path root and it. Other files are not checked.

`ern test [--case text] [--config-dir dir] [--load-path dir]... [--libs-dir dir] [--package-dir dir] [--verbose] file.erc | dir` runs every top-level `let` of type `Test.Case(m)` in the module (Appendix E.24), exported or not, one at a time in the order the module declares them, each in a process of its own whose mailbox type is `m`, an `m` left open being `Never`, as §8.1 has it for an entry point. The test's name alone is its process's spawn site (§6.9), and the entry process's is `the tests of` and the module's name, `the tests of Ini`.

`ern test` refuses, before anything runs, a module whose source, the one its `.erc` records, has changed since the `.erc` was compiled: `build/doubles.erc was compiled from src/doubles.ern, which has changed since; ern build compiles Doubles again`. It refuses so one whose source is not there, `build/doubles.erc was compiled from src/doubles.ern, which is not there`.

The module's initializers (§8.5) run first, in the entry process, which then runs the tests; a service binding among them starts its service and offers it as under `ern run` (§6.5, §8.7). `ern test` prints each test's line as the test ends: the test's name with `passed`, with `failed` and the text of `Test.Failed`, with `faulted` and the cause, or `ended by the host` and the cause where the host ended the test's process (§6.9), each followed by what follows a cause in `ern run`'s line (below), or with `killed` where the test's process is killed.

`ern test` runs the module's doc examples too (Appendix E.0 shape rule 6), after its tests, each as a case named by the declaration it documents and the example's number among that declaration's, `List.take example 2`, a member's by its heading (§11.4), `List(a) <> List(a) example 1`, and the module's own as `module List example 1`. The module's own run first, then each declaration's in the order the module writes the declarations.

An example is read as a module's `use`s and declarations (§4.2) followed by its body, the statements of a block (§5.4). The body begins at the first statement that begins no top-level declaration: an expression, or a `fn` or a `let` that a `;` ends. Any other `fn` or `let` is a declaration, read as a module's. A token begins the body where it cannot continue the declaration before it. A token that can continue that declaration, a `(` or a `-` among them, continues it.

An example without a body is refused where it ends, ``an example ends with an expression, not a declaration``, with the help ``write the body after the declarations, and end a `fn` or a `let` before it with `;` ``. An example whose first token is `use` is read as an expression or as a `use` by the rule for an input at the prompt (**Inputs**).

An example is compiled as its `use`s and declarations and a function whose body is the example's body. It is compiled in a module of its own that depends on the module, and a private declaration's inside its module. Where it does not compile, it fails with the diagnostic's place, error code and message, ``Stock.changed example 1: failed: 4:5: [reserved-word] `after` is a reserved word, and names nothing``. The line is the module's source's, as a frame's is (below), and the column is the example's own. Where the diagnostic has a help (§11.5), the case's line writes it after the message and `; `. In an example in a module of its own, an unknown name that the module exports has the help that names it qualified, ``write `Checks.add` ``, in place of any other.

The example's module may name any module the module's build root or the load path holds, as a module may (§11.1). A private declaration's example is compiled with its module's source, the one its `.erc` records. A qualified name in an example resolves as a module's does (§4.2), in a module of its own as inside its module.

An example in a module of its own has the `use`s it writes and none of the module's. A `use` that it writes after its first declaration or in its body is refused with §11.5's help ``a `use` stands before its module's first declaration``. An example compiled inside its module has the module's `use`s, and a `use` that the example writes, wherever it stands, is refused as ``a `use` stands in no example of a private declaration``, with the help ``an example of a private declaration has its module's `use`s``. A help that writes a `use` says there where it goes, ``write `use Shop.Order` at the module's head, and `Order` then names it``.

The line an example ends in, and each line of its value, is read without the spaces and tabs around it, and the empty lines at the example's end are passed over. An example that ends in `// => v`, on a line of its own, runs as a test runs, in a process whose mailbox type is that of the function it is compiled into, an open one being `Never`. It fails where `Io.show` of its value is not `v`, `expected v, got w`. The failure writes the two texts whole, and says at which character they part as `Test.equal`'s does (Appendix E.24).

The value `v` begins at the example's last line that begins with `// =>`, and goes on over the `//` lines that follow to the example's end. One space joins the text of each to the text before it, and a line that holds no text adds nothing. A `// =>` with no text after it to the example's end begins no value. An example that ends in neither a value nor a line `// refused: c` is compiled and not run, and its case's line says `compiled` where it compiles. Where such an example holds a comment that begins with `=>`, it fails before it is compiled, ``a value is a line `// => v` that ends the example``.

An example whose last line is `// refused: c`, on a line of its own, whatever stands above it, is compiled and not run, and its case's line says `refused` where the first diagnostic it is refused with has the error code `c` (§11.5). It fails where it compiles, `expected the refusal no-equality, and it compiled`, and where that diagnostic has another error code, with its place, its error code and its message as above, ``expected the refusal no-equality, got 7:1: [unknown-name] unknown name Secret.mak; the nearest name Secret exports is `Secret.make` ``. One whose `c` is no error code of Appendix I fails before it is compiled, naming the nearest by §11.5's measure for a near name, `no-equalty is no error code; the nearest is no-equality`, and where none is near, `zzz is no error code`.

An example refused otherwise than by a diagnostic, as `ern run` refuses a module it depends on, fails with `ern run`'s refusal, whatever its last line.

A case passes where its line says `passed`, `compiled` or `refused`. A job that ran a case, and that no refusal or signal ended, writes last on standard output one line that counts its cases and those that did not pass, `14 cases, 2 failed` or `1 case, 0 failed`, and the faults §11.8 counts that stand in no case's line, `14 cases, 0 failed, 1 fault outside a case`.

Under `--case text`, `ern test` runs only the cases whose name, as the case's line writes it, holds `text`, a doc example's among them. An example passed over is not compiled. A module's initializers run as they do without the option. Under a directory a module's name is written as its first such case begins, after what its initializers wrote, and not at all where it has none. The last line counts the cases passed over, where there is one, `1 case, 0 failed, 112 passed over`.

A job under `--case` in which no case's name holds the text is refused after its last module, ``ern test: no case's name holds "reads a line"``, one that finds no case at all among them. A module whose initializer faults has named no case. Where no case ran and an initializer faulted, the job says the fault alone.

A trace names a frame of an example's own code by its case and the line of the module's source the frame stands at, `Ex.f example 1:5`, and holds no frame of the function it is compiled into.

Each example runs as a program of its own (§8.5) in an empty directory of its own, made for it under `TMPDIR`, or `/tmp` where it is unset or empty, and removed after it; the modules the example names are initialized in that directory, and `Os.workingDirectory` (Appendix E.23) names it. An example whose program ends before the example returns, an initializer faulting among them, fails with `faulted` and the cause, and the next example runs; a signal, or a stream that can no longer be written, during an example ends the module's run. The examples run are the fenced `ernest` blocks of the module's doc blocks (§2.2) that open at most three spaces from the doc block's margin. One that opens elsewhere, as in a quote or deeper in a list, is a case that fails, `an example opens at most three spaces from the margin`.

A deadlock while a test runs (§8.6) is that test's fault, its report carrying §12.4's lines of the waiting processes beneath the trace as `ern run`'s does, and the run goes on with the next test; under `--config-dir` a test that waits forever is not found (§8.6). Every other fault is reported on standard error as `ern run` reports it (below); a test's own fault, one that stood as the test returned among them, whatever it returned (§6.3), and the end of an example's program (above), is reported by the case's line, its trace beneath it. A module with neither tests nor examples prints `no tests`. A module two of whose tests have one name is refused before any test runs, `two tests of Dup are named "same"`.

As a case's process ends, every process the case started, directly or through one it started, is killed (§6.9); one it spawned on a peer runs on there, as at the program's end (§8.6). A case has ended once its process and each of those have ended. A process the case's end kills does not fault for a callee the end killed.

Under `ern test` the line of a fault of a process a case started, directly or through a process it started, ends by naming the case, after everything else the line names, the name written as a string literal is (§2.5): `, started by the case "via a helper"`. A process the initializers started has its plain line.

Given a directory, `ern test` runs the tests of every `.erc` under it, the files found by the walk that finds `ern build` its sources (§11.1), in the order of their paths. Each module is run as `ern test file.erc` runs it, from its own root (above), as a program of its own, with the module's name on a line before what its run writes, followed, where another `.erc` under the directory holds a module of that name, by the file's path between parentheses, as §11.5 writes a path: `Board (build/board.erc)`. Each `.erc` is read once for the job. A directory between the directory given and a module's root is held to no shape.

Under `--config-dir` the runs are one node, which keeps its connections between them. Between two runs it tells no peer how busy it is (Appendix E.27), a peer's find, spawn, compute or utilization that arrives answers `Unreachable`, and a message to an adapted address of the node is dropped. There a unit is held for its run and not the node's life (**What a node holds**), and an adapted address made by an earlier run is dead, as one made by an earlier start of the node is (§8.7): a message to it is dropped.

A module with neither tests nor examples is passed over and not run, and a directory with none prints `no tests`. A directory that holds no `.erc` and holds a `.ern`, each found as `ern build` finds its sources, is refused with what builds it, `ern test: src holds no .erc; build it first: ern build src`. In the `src` of a root package whose modules are built into its `build` (§11.9), or in a directory of that package that holds that `src`, the refusal says what tests it too, `; build it first: ern build src, then ern test build`. Under `--package-dir` it says where, `; build it first in chart: ern build src, then ern test build`.

A module that cannot be loaded, that the job refuses for its source (above), or two of whose tests have one name, ends the job at its turn, as it ends `ern test file.erc`.

A directory beneath which the walk finds a package the job did not read is refused where the job is given no `--package-dir`, before any module is run: `ern test: . holds the package chart, which ern test did not read; start it in chart: ern test build`.

The runtime writes on standard error, unasked:

- a fault of a process;
- a node's connections and their loss, a spawn a peer asked for that the node did not start and a frame it could not read or deliver (§12.5);
- a limit of the host's that its loads near;
- the end's wait for the subscribers of `Os.subscribeTermination` and a subscriber it waits for no longer (§8.6);
- the host's failure that ends the program;
- what the host logs as a warning or worse, as §11 says.

It writes nothing of a program's own act, a message dropped among them, and nothing else the host says of itself.

`ern run` reports every fault of every process the runtime started, on standard error, as it happens, while the program runs and while its end waits (§8.6), a line each. Excepted are the faults of the system processes, of the runtime's own processes, and of those that `Test.faults` and `Test.faultsWith` started (§6.9, Appendix E.24). The line names the process as `Io.show` writes it (Appendix E.1), its spawn site and the cause of §6.9, `the process <process.84> of Counter.worker:23 faulted: division by zero`. Where the process restarts (§6.9), `faulted, restarted:` stands before the cause. Where the host ended the process (§6.9), `ended by the host:` stands in place of `faulted:`, `Shim.load ended by the host: boom`. The entry process's line names its entry point alone, `Hello.main faulted: division by zero`, and an initializer's is §8.5's.

After the cause the line names, in this order:

- the callee. Where the fault was carried from a call (§6.6), it is the callee's site, `, the fault of the callee Ledger.start:6`. Where the cause says how the callee ended, it is the site as a `Down` gives it, `the process <process.91> of Shop.till:62 faulted: callee was killed, the callee Ledger.start:6`, or, of a callee with no site, the process as `Io.show` writes it, `callee had ended, the callee <process.84>`;
- the peer where the fault was carried from a compute (§8.7) or from a callee of another node (§6.6), `, on the peer p`;
- the peer whose spawn or compute started the process (§8.7), `, spawned by the peer desk`. A peer the configuration no longer lists is named by its key's digest as §8.7's lines name one, `, spawned by the node` and the digest.

The callee, and the peer the fault was carried from, are named as the fault's report gives them (Appendix E.21).

A term of the host's that a cause or an `Other(text)` holds as the host writes it, a host error's reason among them (§7.4, §12.3, Appendix E.1), stands on one line, as `~0tp` of the host's `io_lib:format/2` writes it. The cause is written in Ernest's escape (§11), a line feed as `\n`; `ern test` and the shell write a cause so too, and `ern test` a test's name.

Where standard error is neither a terminal nor the stream the environment's `JOURNAL_STREAM` names, each line begins with its time, a fault's being its report's `time` (Appendix E.21), in UTC as RFC 3339 writes it, to the millisecond: `2026-09-27T14:22:11.836Z the process <process.84> of Counter.worker:23 faulted: division by zero`. Beneath the line it prints the fault's trace (§7.3, Appendix E.21), a frame a line, indented by four spaces, and beneath a fault a compute carried from a peer (§8.7) the trace that crossed with it; the cause a program sees in `Down` (§6.9) is the text alone. The report is the runtime's own subscriber of `Process.subscribeFaults` (Appendix E.21). A killed entry process is reported on standard error by its site and `killed`, in a line written as a fault's is, its time first where the lines are stamped: `Main.main killed`.

A line a program writes with `Io.log` (Appendix E.1) begins with its time where those lines do, the time `Io.log` was called. Nothing else a program writes is changed.

The host limits what one runtime loads in its life, and gives none of it back; the limits are the host's, as OTP 29 sets them: 65,536 module names, 524,288 export entries, one for each function a module exports or calls in another, 524,288 function entries and 1,048,576 atoms. The runtime loads a program's units at its start, and the shell's at each input, `:load` and `:reload`. Each time it loads units, it reads how much of each limit the host has used. Where one has reached four fifths of its limit, the runtime says so on standard error, written as a fault's line is: `the host has used 52429 of its 65536 module names, which it never gives back`. It says so once for each limit in the host's life, which under `ern test` over a directory spans every module's run.

Where the program's end waits for subscribers (§8.6), the runtime says:

- how many and which, once, each by its spawn site, `the end waits for 2 subscribers: Counter.counter:7, Log.writer:3`;
- one that subscribes while the end waits as it is told, `the end waits for Store.late:9 too`;
- each subscriber as it answers, ends or restarts before it answers, `the subscriber Counter.counter:7 answered`, `ended without answering` or `restarted without answering`, and one whose delivery was killed `is no longer waited for` (§8.6);
- a wait an `Os.exit` or a termination cut short (§8.6) with each subscriber whose answer the end had not taken, `the end was cut short, 1 subscriber unanswered: Counter.counter:7`. A wait the interrupt cuts short has no line.

Each is written as a fault's line is. A line names its subscribers in the order they were spawned.

The end may take an `Os.exit` or a termination before an answer given before it, so `the end was cut short` may name a subscriber that answered, one that answers and then calls `Os.exit` among them.

`ern shell [--config-dir dir] [--load-path dir]... [--libs-dir dir] [--package-dir dir] [--source-root src-root] [--main name] [--attach name] [file.erc]` runs an interactive shell with every loaded module in scope. `--source-root` names where the shell finds a module's source. By default that is the root package's `src`, where the shell reads a manifest and the package has one (§11.9). Otherwise, for a shell given a file, it is the root of the loaded module (above), where that root holds the source the file records (§11.1). Otherwise it is the working directory. `--attach name` attaches the shell to a listed peer (§11.2's **The attached shell**).

In the shell, but for an attached one (§11.2's **The attached shell**), and under `ern test`, `Os.arguments` is the empty list. `Os.exit` in a process a session started (§12.1), and in any process under `ern test`, faults its caller, as Appendix E.23 says, and ends neither the shell nor the run of the tests. From a process of the shell's own it ends the shell with its status (§11.8). It faults any other process on the shell's own node too, one a peer spawned there among them. A *process of the shell's own* is a session's own process on the shell's own node, an input's process aside (§11.2's **The attached shell**).

#### 11.2.14 What a node holds

A node holds the units of its build that it takes (§4.2), the shell's of its build of `ern` where it is started with `--config-dir` (§11.2's **The attached shell**), the units its loads and reloads made (§11.2's **Loading and reloading**), the units its peers' spawns brought, the definitions of one exchange one unit (§8.7), and the units `Code.load` made (Appendix E.28). The canonical form of every definition it holds, with its name where the form does not hold it and the lines of its source (§11.1), is kept beside the code, the build's read from its `.erc`. The node ships a definition onward as its own, and a received definition's code shows, faults and reports as the sender's does (§6.9). A trace names a received definition as the sender's build does, its name and its line (Appendix E.21).

A unit, once loaded, is held for the node's life, with two exceptions. One that `ern test` made over a directory is held for its run. A session's own, an input's, is let go as §11.2's **Inputs** says, and at the session's end as §11.2's **The attached shell** says.

A load or an arrival that would pass one of the host's limits on what it loads (above) ends the node at once, as exhausted memory does (§10, §11.8). Nothing of a node's code is on its disk but what its load path holds (above) and the shell's: a node restarted holds them again, and is sent the rest again.

#### 11.2.17 `ern reload` and `ern stop`

`ern reload --config-dir dir` sends the node started with that directory, named by its `ernest.pid`, the hangup signal. `ern stop --config-dir dir` sends it the termination signal (§8.6) and returns once the node has ended. It waits for that on the lock the node holds on `ernest.pid` (§12.5), let go once the node's process has ended, however it ends. A second `ern stop` while the first waits is a second termination (§8.6). `kill -TERM` by `ernest.pid` signals without waiting.

Each signals only a node that holds `ernest.pid` (§12.5), and fails where there is no file or no node holds it. Each refuses an `ernest.pid` that is not its user's own: `ern stop: dir/ernest.pid: is another user's, and names no node of this user's`. The superuser's is refused to another user, and another user's to the superuser. Each follows no link at `ernest.pid`, and refuses one that is a link with the host's reason, `ern stop: dir/ernest.pid: too many levels of symbolic links`. `ern config` is §11.3's.

`ern reload` first reads the directory as the node reads it at a reload (§12.5), making no certificate, and where the node would refuse the configuration, it refuses before it signals, with status 1, in the job's own form: `ern reload: a/ernest.conf:3:5: is not JSON`. It does not compare the node's own key or its `listen` with the running node's, a change the node alone refuses (§12.5). `ern reload`'s exit status 0 says that the signal was delivered, and `ern stop`'s that the node has ended.

### 11.3 Configuration setup

A node's configuration directory is the one `--config-dir` names (§8.3). `ern config --config-dir dir [--listen address:port] [--peer-dir dir]` creates the configuration directory `dir`, prints the public key of one that exists, or, given `--peer-dir`, lists a peer in it. `--config-dir` is required, as `ern reload` and `ern stop` require it, and its absence is refused, `--config-dir is required: it names the configuration directory`.

Without `--peer-dir`, and where `dir` does not exist, `ern config` creates the directory, which only its owner can open, and prints the node's public key in PEM, which is what another node's configuration lists. The directory holds:

- the node's ed25519 private key, `private-key.pem`, readable only by its owner;
- the certificate the node signs itself, `certificate.pem`, readable by all and writable by its owner alone;
- `ernest.conf`, readable by all and writable by its owner alone. Its `listen` is the one `--listen` gives. Where `--listen` gives none, it has no `listen`, and the node only dials (§12.5).

It says the creation on standard error before it prints the key, the directory written as §11.5 writes a path, `created n`.

It creates no directory but `dir`, and fails where the parent does not exist: `--config-dir no/such/n` is refused with `no/such: no such file or directory`. A `--listen` that is no `listen` of §12.5 is refused before the directory is made, as a node refuses it, `--listen names no address: localhost:8655`, an IPv4-mapped address among them, `--listen names an IPv4-mapped address, [::ffff:127.0.0.1]:0, which no listener takes`. Each of these two refusals of `--listen` ends by naming the help (§11).

Without `--peer-dir`, and where `dir` exists and holds `private-key.pem`, `ern config` prints that key's public key as it prints a created directory's, the key read as a node reads its own (§12.5), and changes nothing; `--listen` is refused there, `--listen is not taken for a directory that exists: ern config changes nothing in n; edit listen in n/ernest.conf`. A directory `dir` that holds no `private-key.pem` is refused, `n exists and holds no private-key.pem`, and a `dir` that is a file as §11.7 refuses one, `f: not a directory, which --config-dir names`.

Given `--peer-dir dir`, `ern config` creates no directory and prints nothing: it lists the node whose configuration directory is `dir`, a directory of this machine, among the peers of the directory `--config-dir` names, which exists. The peer's name is its directory's, the last segment of the directory's absolute path. Its public key is the one its `certificate.pem` certifies. Its `network-address` is its `listen`, with `127.0.0.1` for a host of `0.0.0.0` and `::1` for one of `::`, and is left out where the peer has no `listen`.

The peer's directory, its `ernest.conf` and its `certificate.pem` are read as a node reads its own (§12.5), and no certificate is made where it holds none (§11.7); its private key is not read. A certificate that names another host than its key gives is refused, `a/certificate.pem: names another host than its key gives, and a peer refuses it; remove it, and its node makes one from its key at its start`. The directory `--config-dir` names is read whole as a node reads its own, and no certificate is made for it. The peer is listed last in `peers`, and `ernest.conf` is written again with every other field as it was, in the layout of a file `ern config` creates.

`--listen` with `--peer-dir` is refused, `--listen and --peer-dir are not given together: --peer-dir creates no directory`. `--peer-dir` is refused:

- where `dir` holds this node's own key, `a has this node's own key, and a node is no peer of itself`;
- where a peer of its name is listed, `a/ernest.conf: a peer is named "foo" already; edit its entry there, or remove it and list foo again`;
- where a listed peer has its key, `a/ernest.conf: the peer "b" has the key of foo already`;
- where its `listen` names port 0, `a/ernest.conf: listen names port 0, which the host picks as the node starts, so no network-address can name it`;
- where the peer's entry breaks a rule of **Its configuration** (§12.5), an address of the other family among them.

Where several refusals hold, `ern config` says one of them. A refusal writes nothing.

`ernest.conf` holds what §12.5 says and Appendix C shows; a freshly created file lists no peer and no service. A configuration directory is made for one machine (§8.7). The node writes `ernest.pid` there at its start (§12.5), and the shell runs the inputs of its `startup` file (§11.2).

### 11.4 Documentation extraction

`ern doc [--man] [--source-root src-root] [--build-root build-root] [--doc-root doc-root] [--load-path dir]... [--verbose] file.ern | file.erc | src-dir` writes the module's documentation to stdout as CommonMark. The documentation is read from the compiled module, so `ern doc file.erc` writes the same text, and a source path is compiled first. A file that ends in neither `.ern` nor `.erc` is refused, `notes.txt ends in neither .ern nor .erc`.

`ern doc` refuses a source path as `ern build` does (§11.1), `ern doc: . holds the package's src; ern doc src documents it`. It takes a `.erc` in any package.

Given a file, the job writes nothing under `doc-root`, and `--doc-root` is refused, `--doc-root is not taken with a file: its document goes to standard output`. Given a `.erc`, the job reads that file, the manifest of the package it is started in (§11.9) and, for a manual page's footer, a `VERSION`, and no other. `--source-root`, `--build-root` and `--load-path` are then each refused, `--source-root is not taken with a .erc: its document is read from the file alone`. Where several such options are given, the refusal names the first the command line gives.

The text is: a title naming the module, `# Ernest module Net.Http`, the module's `since v` line (E.0 shape rule 6) as *Since v.* where the module has one, and the module's doc block. A `since v` line, the module's or a declaration's, is written with the first segment of the module's path before the version, *Since http 0.1.0.*, where the namespace that segment names is neither one §4.2 takes nor a library's of the toolchain's (Appendix G). For a named package's module that segment is the package's name (§11.9). Then, in source order, every exported declaration and every declaration with a doc block, a member (§4.5) excepted, each under a heading of its name as a caller writes it, `Net.Http.parse`.

Under the heading stands, in a code block:

- a function's declaration as a caller names it, each parameter's name beside its type, a parameter written as a pattern by the name its `as` gives the whole (§5.10), `Set(list) as set : Set(a)` as `set : Set(a)`, and by `_` where it has none, `_ : Plan`, its restrictions marked (§11.5) and its requirement after its result (§4.9), `Net.Http.parse(text : String) : Option(Request)`;
- a binding's name and type;
- a type declaration or an alias standing whole in §11.6's layout, `type alias Pair(a) = #(a, a)`, an abstract type's without its constructors, `abstract type Stack(a) derives equality`, and a built-in type as §9 lists it, `Map(k=, v)`.

A type declaration or an alias writes its own name plain. Every other name in a declaration is printed as §11.5 prints one in a diagnostic of that module. An alias a declaration names is written as its expansion (§3.12), in an alias's own body too.

After it come a `since v` line of its own as *Since v.*, the line *Private to the module.* where the module does not export it, and the rest of its doc block. The doc blocks of its constructors or fields are a list. The list stands before the first heading of the type's doc block, or after that doc block where it holds no heading. An abstract type has no such list (§4.4). Each item opens with the constructor's name, or the field's name and type, in code and a colon, `` - `Circle`: A circle. ``, and holds the doc block whole; a constructor's fields are a list within its item, before the first heading of its doc block. A constructor without a doc block has an item only where a field of it has one, its name alone, `` - `Square` ``, and a field without one has no item.

A member (§4.5) is headed by the form a program writes at its type, each operand written as its type, each name as a caller writes it: `Int + Int`, `compare(List(a), List(a))`, `-Int`, and `Geo.Vec(Int) + Geo.Vec(Int)` for a `+` that `geo.ern` declares on `Vec(Int)`. The first line of its code block is the form with each operand written as its parameter's name, one written as a pattern as a function's is, then its result type and its requirement: `left + right : Int`, `compare(left, right) : Ordering needs a.compare`, `-int : Int`. The rest of its section is a declaration's. The members follow the module's other declarations, each type's together, the types in the order of their first members in the source; of a type's members `compare` comes first, then the infix operators by their text's code points, then `negate`, the prefix `-`.

The document ends with a rule, `---`, and a line that names the toolchain's version text (§11.7) and the module's source, written as §11.5 writes a path: `Generated by ern 0.16.0 from src/net/http.ern.`

`ern doc src-dir` compiles the directory as `ern build` does (§11.1), writing no `.erc` and removing none. It writes one such document per module into `doc-root`, each named as the module's `.erc` is with `.md` for `.erc`, `net/http.md`, and `_index.md` listing them. `doc-root` is `build-root` where `--doc-root` names none. The job makes it, and each directory above it, where it is not there, and refuses one that is no directory once it has compiled the modules, with the host's reason, `ern doc: out: file already exists`. For the standard library's own source root it also writes the prelude's page, `prelude.md`, titled `# Ernest prelude`, first in the listing.

A declaration's heading is level two, so a heading inside its doc block, or a constructor's or a field's, is level three or deeper; a heading in the module's doc block is level two or deeper. A shallower one is an error at its `///` or `//!` line, which every job that parses the module reports, `ern format` among them. Where the doc block is of `///` lines and stands first in its file, the error has the help ``a module's doc block is written with `//!` ``. Appendix E.0 shape rule 6 says what a doc block contains.

The check reads each line outside fenced code, after at most three spaces: a heading that `#` begins, as CommonMark has it, and a line of `=` alone, level one, or of `-` alone, level two, where the line directly above it is neither blank nor a line of fenced code. Whatever else that line is, a list's item or a table's row among them, the check reads the two as a heading. A `---` meant as a rule has an empty line above it. The check reads no heading in a block quote or after a list item's marker.

**Manual pages.** `--man` writes a manual page instead, in the roff of man(7), which `man` reads. The page is laid out by `libs/markdown`, one of the libraries Appendix G lists, which reads the document above as CommonMark and writes it as below. Its code runs as a program's does, its top-level bindings and the standard library's evaluated first (§8.5). The page is named `Ernest.` and the module's name as a caller writes it, in section `3ern`: `Ernest.Net.Http(3ern)`, and the prelude's `Ernest.Prelude(3ern)`. The prefix names the manual's section and no namespace of §4.2's; the shell's modules have no page.

`ern doc --man src-dir` writes every page into one directory, `man3` under `doc-root`, where `man -M doc-root` finds it, in a file named as `man` finds it, `man3/Ernest.Net.Http.3ern`, and writes no index.

The page's header names the page and its manual, `Ernest Manual`, and its footer `Ernest` and the toolchain's version text (§11.7), `Ernest 0.16.1`. A named package's module (§11.9) has instead a footer that names the package and the version its `VERSION` holds, `leaf 1.2.0`. Any other module the job is given, by a directory or by a file, has instead, where the job's root package holds a `VERSION`, a footer that names the first segment of the module's path and the version that `VERSION` holds, `epx 0.7.0`, whether or not the module has a `since` line. A footer is the toolchain's where the namespace that segment names is one §4.2 takes or a library's of the toolchain's (Appendix G), or where the `VERSION` gives no version.

Its NAME line is the page's name and the module's first sentence, the text of the first paragraph of its doc block up to the first period a space follows outside emphasis, code spans, and links, or the whole paragraph where there is none; a module whose doc block has no paragraph has its page's title there.

The page's body is the page above after its title, under DESCRIPTION:

- a heading of level two is a subsection and a deeper one a paragraph in bold;
- a code span and strong emphasis are bold;
- emphasis is in italics;
- a code block is indented and not filled, and a function's declaration of more than 69 characters, which would pass 80 columns so indented, is written with one parameter to a line, and with its result type where `ern format` puts that of such a head (§11.6);
- a list item follows its bullet or its number;
- a block quote is indented;
- a table is its rows in columns and is not filled;
- a link is its text with its URL after it.

A page's roff begins with a comment that holds the document's last line.

**What is written.** `ern doc src-dir`, with `--man` or without, writes a module's document or page only where none is there, or where the one there is older than what it is made from: the module's source, the module's `.erc` in `build-root` where `ern build` has written one, the compiled `libs/markdown` that lays a manual page out, or any file of the toolchain's own code. A page whose footer would differ from the one it holds is written again too. Any other file as new as all of them is left as it is.

A module whose `.erc` in `build-root` is as new as its source, and that this build of `ern` wrote (§11), is read from the `.erc` and not compiled again, and where every document or page is as new as what it is made from, nothing is compiled. `_index.md` is written where its text would differ from the one there, and left as it is otherwise.

A module that does not compile does not stop the others, as in `ern build` (§11.1), and every failure is reported as the build reports it. No document or page is written of a module that failed or of one that depends on a module that failed. One written before is left as it is. `_index.md`, headed `# Modules`, lists each module of the directory whose document stands.

A document, a page and `_index.md` are regular files: where anything else stands at the place of one, a link among them, none is there.

A run of `ern doc src-dir`, with `--man` or without, in which no module failed removes every document `ern doc` wrote of a module under the directory whose source is gone, as the build removes its `.erc`. It says each removal on standard error, with `--verbose` or without, as the build says its own (§11.1), `removed build/net/web.md`. Every run writes `_index.md` again where it lists such a module. A document names its module in its title and stands at the module's place, and a file that does not is kept. A doc root holds the documents of one source root, and a run removes the document of a module of another. No run removes a page, and the page of a module whose source is gone stays.

Where `ern doc src-dir` finds no `.ern` under `src-dir`, it says so on standard error with status 0, `ern doc: empty holds no .ern`, and makes no directory. It writes no `_index.md` where none stands, and the rules above hold of one that stands and of the documents of gone sources.

`--verbose` writes on standard error, a line each as it decides them, what the job decides without saying, as `ern build`'s does (§11.1): the source root and the build root it took, the doc root where `--doc-root` names one, the manifest it read, each named package it put on the load path, each module it compiled or read, and each document or page it wrote, `_index.md` among them. A path is written as §11.5 writes one.

### 11.5 Diagnostics

An error is reported as `file:line:column: [code] message`, then the source. Each diagnostic has an error code, one of Appendix I's, which `code` writes. Lines and columns count from 1. A line ends at a line feed, and a column is a code point: a tab is one column, and a letter written as two code points is two. The file is the source's path from the working directory, or its absolute path when it lies outside that directory or that directory is the root. A path is written as the job reached it, no link in it followed and in the job's own escape (§11).

No line after a diagnostic's first begins with a path. The source shows a gutter of line numbers, the line before the earliest line any of its spans covers, the erroneous span underlined with `^`, any second span the message depends on, underlined with `-` and labeled, and at most one `help:` line naming the fix. Where the lines shown are not one after another, a line `...` stands for those passed over. The source shows a tab as a space, a control character below U+0080 as its picture, `␛` for U+001B, and any other character §2.1 refuses as U+FFFD. A byte that begins no character is shown as U+FFFD, one column. Each error is followed by an empty line, but the last that an input or a command writes at the prompt.

A type a module keeps private, named by a dependent or at the shell's prompt, is refused as `Plain.Msg is a type Plain keeps private`, an alias as `Plain.Mat3 is an alias Plain keeps private`, a private function or binding as `Plain.start is a function Plain keeps private`, `a binding` for a binding, and a constructor of a private type as `Plain.Add is a constructor of Plain.Msg, a type Plain keeps private` (§4.2, §11.2).

A refusal of a value bound to its node (§3.11) that names a foreign type another module keeps private says so: `the function Peer.compute runs captures m, whose type Matrix.Matrix is bound to its node, since it holds a value of the foreign type Matrix.HostMatrix, which Matrix keeps private`.

A field selected of a value of a private type (§3.5), in another module or at the prompt, is refused as `Plain.Msg is a type Plain keeps private, and its fields are its module's alone`, and so is a record update's path that reaches the type (§5.6). The refusal of a private name, and of such a field or path, in a dependent and at the prompt, has the help ``help: `export fn parseAndAdd` in Parse exports it``, `export let`, `export type`, `export type alias`, and for a foreign function and a foreign type `export foreign fn` and `export foreign type`, alike. A previous version's type has §11.2's help instead.

A use of a member that its module does not export, by an operator, a `compare`, a prefix `-`, a requirement that names it or a `derives compare` over a field of its type (§4.2), is refused in another module and at the prompt as `Bank.Money.+ is a member Bank keeps private`, `Bank.Money.compare` and `Bank.Money.negate` alike, with the help:

- ``help: `export fn Money.+` in Bank exports it``;
- ``help: `export foreign fn Money.+` in Bank exports it`` for a foreign member;
- for a derived `compare` the help of its type, ``help: `export type Money` in Bank exports it``.

A qualified name whose first segment is found nowhere (§4.2) is refused by naming the module, `no module Geo under the source root or on the load path`, for a type, a name and a fill's namespace alike (§5.6). Its help line names, where one is near by the measure below, the nearest of the namespaces a qualified name may begin with there (§4.2), ``help: the nearest name is `Address` `` for `Adress.call`. Where none is near, the first segment is refused once in a module, or in an input at the prompt, at its first use; where one is near, at each use. Any other qualified name that names nothing, one under `Prelude` among them, is `unknown name List.foo`, a type and a fill's namespace `unknown type`, and a constructor `unknown constructor`.

Where a module under the source root or on the load path has the first segment found nowhere as the last segment of its namespace, the help line writes a `use` of that module in place of the nearest name's help, ``help: write `use Shop.Order`, and `Order` then names it`` for `Order.parse`. Where several modules have it, the help writes a `use` of each of the closest three, the closest first: ``help: write `use Shop.Order` or `use Billing.Order`, and `Order` then names it``, and three as `` `use A.Order`, `use B.Order` or `use C.Order` ``. A module `:load` would refuse is passed over. The segment is refused at each use.

The *closest* module is the one whose namespace shares the most leading segments with the namespace of the module where the name is written. Of two as close it is the one whose namespace is first by code point. At the prompt, and in an example in a module of its own (§11.2), every module is as close.

Where the module of that last segment is the one where the name is written, and it declares the name, the help writes the name in place of any `use`: ``help: write `Closed` `` for `Order.Closed` in `shop/order.ern`. For a fill's namespace it writes the module's own in its shortest resolving form (below), ``help: write `..Shop.Order` `` (§5.6).

A qualified name unknown under a namespace at the root has a help line where a module of two segments or more has that namespace's segment as its last and exports the name written. The module where the name is written counts where it declares the name. The help writes the name through the closest such module, and gives way only to a help that itself stands in place of any other, as `String.take`'s below: ``help: Supervisor here is the root's Supervisor; write `Shop.Supervisor.mine` to reach Shop.Supervisor`` for `Supervisor.mine` in `shop/app.ern`.

At the prompt, where the name itself names a module the session has not loaded, the `:load` that §11.2 answers with stands in place of that help. Where it does not, a help that writes the `use` of a module the session has not loaded, where `:load` would load it, writes that `:load` first (§11.2): ``help: :load Shop.Order, then write `use Shop.Order`, and `Order` then names it``. Where the help writes several `use`s and such a module is among them, it writes each `use` in full, with `or` between them and that module's `:load` before its own: ``help: :load Billing.Order, then write `use Billing.Order`, or write `use Shop.Order`, and `Order` then names it``.

An unknown name `T.fromX` or `T.ofX`, where the namespace `X` exports `toT`, and an unknown name `T.parse`, where `String` exports `toT`, have the help line that names that conversion, which Appendix E.0's shape rule 3 places in its argument's module: ``help: the conversion from String to Int is `String.toInt` ``. An unknown name `X.toT`, where the namespace `T` exports `fromX`, has the help line that names the conversion that shape rule 3 places in the module of the type it builds: ``help: the conversion from Option to Either is `Either.fromOption` ``. The namespace that exports the conversion is looked for among the standard library's namespaces and those the module or the session names, and `X` and `T` are written as the name writes them.

An unknown name `Bytes.fromString` or `String.toBytes` has in the same form the help that names `String.toUtf8`, and `String.fromBytes` or `Bytes.toString` the help that names `String.fromUtf8` (Appendix E.5). The help line of a conversion stands in place of the nearest name's below, and gives way where that one does.

`ern build` or `ern doc` given no `--source-root` may compile a source that stands under a directory `src` below its source root. Where a namespace that the source names is found nowhere, and its first segment names one under that `src`, the help names the `src` in place of any help above: ``help: build with --source-root src, Util's source root`` for `Util.one` in `src/main.ern`. Where it names one under several such directories, the help names the deepest. The help writes as much of the namespace as stands there, `Net.Http's source root` for `Net.Http.get`. The first segment is refused once.

A module of the root package's own that a source beside the package's `src` names, and that is found nowhere, has the help that gives the commands that build the source against the package (§11.1), in place of any help above: ``help: `ern build src && ern build --source-root examples --build-root examples/build --load-path build examples/hello.ern` builds it against the package's modules``. It is refused once.

The help line of any other such refusal names, where one is near, the nearest name of its kind that the namespace exports, a function or a binding, a type, or a constructor: for `List.foldl`, ``help: the nearest name List exports is `List.foldLeft` ``. The nearest name is the one most similar to the name written, and of two as similar the later by code point. It is near where its similarity is 0.85 or above. The similarity is the host's `string:jaro_similarity/2` of the two names, each without its namespace, in lower case with each `_` left out.

Where none is near, and one to three names of its kind that the namespace exports begin with the one written, so compared, the help line names them in order by code point, ``help: the names List exports that begin with `fold` are `List.foldLeft` and `List.foldRight` ``, three as `` `a`, `b` and `c` ``, and one as ``help: the name String exports that begins with `ends` is `String.endsWith` ``. A help line that §4.2 gives the refusal stands in its place, and at the prompt so does the `:load` that §11.2 answers with. At the prompt, where none of them stands and `:browse` takes the namespace (§11.2), the help line of an input's refusal is `:browse List lists List's names`; a refusal in a file that `:load` compiles has none.

An unknown type or constructor written unqualified has a help that writes it qualified where the standard library and the modules the module names export exactly one type or alias, or one constructor, of its name that code there may write: ``help: write `Shapes.Shape` ``, in its shortest resolving form (below).

Elsewhere it has the help that names the nearest, by the measure above, of the types and aliases, or of the constructors, in scope there: ``help: the nearest name is `Option` `` for `Optional`. The names in scope are the module's or the session's, the prelude's, and, for a type, the last segment of each `use` there, where the segment names what the `use` reaches (§4.2). The help stands where no other help stands, and the helps below of a type with no constructor and of an alias named as a value stand in its place. An unknown name written unqualified has no such help.

An unknown type written unqualified has another help where its name, read as a qualified name's first segment (§4.2), names the namespace of a module that exports a type or an alias of that name. The help writes that type or alias, in place of the nearest name and of the help above that writes the name qualified: ``help: write `Order.Order`; Order here is the namespace Shop.Order``, under `use Shop.Order`.

Where a module keeps private a type or an alias of that namespace's whole name, the refusal is that of the private name written whole (above), `Shop.Order is a type Shop keeps private`, under a `use` of `Shop.Order`.

A segment that is an error unqualified in a type (§4.2), a prelude type's name by which a `use` reaches a type or an alias, is refused as ``Unit is the prelude's type and Game.Unit, which this module's `use` reaches``, with the help ``write `Prelude.Unit` or `Game.Unit` ``. At the prompt the message has `the session's` for `this module's`.

An unknown name before a field's selection, `io.println`, where that name with its first letter in uppercase names a module in reach there, has the help ``a module's name begins with an uppercase letter, `Io.println` ``. Where the module exports no such name, the help writes the module alone, `Int` for `int.to_string`. Any other unknown name that, with its first letter in uppercase, is a constructor visible there, `Counter.inc` beside `Counter.Inc`, has in place of any other the help ``the constructor is `Counter.Inc` ``. An unknown name `not`, `return`, `catch` or `try` has the help that the table of tokens below gives for a token after that name.

A `use` that §4.2 refuses is reported at its target. A target that names no namespace is refused as a first segment found nowhere is, by a message that names the target whole: `no module Libsodium.Nope under the source root or on the load path`. At the prompt it is refused in §11.2's words, `no module Libsodium.Nope is in scope`. Where the target's first segment is another `use`'s last, and the target written whole through that `use` names a namespace, its help writes the target whole, ``write `use Net.Http.Client` `` for `use Http.Client` under `use Net.Http`. Otherwise, where a module's namespace ends in the target as written, the help writes a `use` of the closest such module (above): ``write `use Acme.Shop.Price` `` for `use Shop.Price`. Where another `use` there gives the target's last segment, there is no such help.

A target that names a type is ``Libsodium.SecretBox.Key is a type, which no `use` names``, an alias and a constructor alike, but where §11.2 answers it at the prompt with a `:load`. Its help writes the `use` of the declaration's module, its target whole, and the name the `use` then gives the declaration: ``write `use Libsodium.SecretBox`, and `SecretBox.Key` then names it``. Where that `use` would shorten nothing, the help is `` `Stack.Item` names it without a `use` ``, and for a prelude name `` `Some` names it without a `use` ``.

Where a `use` of the module or the session gives the name already, the help is `` `Box.Key` names it ``. Where another `use` hides that name's first segment, there is no help. A target that names what its module keeps private is refused as a private name is, above, and its help writes the `use` too: ``help: `export type Priv` in Libsodium.Box exports it, and `use Libsodium.Box` then names it `Box.Priv` ``. Where the module needs no `use`, or has one, the help ends ``and `Root.Priv` then names it``, and where another `use` hides that name's first segment it writes the export alone.

A `use` that shortens nothing is ``a `use` of Io shortens nothing``, with the help `` `Io` names it already``. At the prompt, where a `use` of the session gives the name to another module, the help is `` `Box` names Top.Box, by the session's `use`; `:forget Box` ends that `use` ``. Where another `use` gives its last segment, it is reported as the second `use` of one last segment, below.

The second `use` of one last segment is reported, the first labeled: ``the `use`s of A.B.C.D and X.Y.Z.D both give the name D``, and for one target twice ``A.B.C.D has two `use`s``. Where the targets differ, the help names each by the fewest of its last segments, two or more, that tell it from the other, and by its whole name where fewer do not. Such a name whose first segment another `use` gives is passed over for the next longer one, and where none is left there is no help. The help writes each `use` those names need: ``write `use A.B.C` and `use X.Y.Z`, and name them `C.D` and `Z.D` ``. Where the names need no `use`, the help is ``name them `A.D` and `X.D` ``.

A parse error names:

- the token it found by its kind and its text, a number's text as `Int.toString` or `Float.toString` writes its value: ``the name `erlang` ``, ``the type name `Coin` ``, ``the reserved word `let` ``, ``the integer `1` `` and ``the float `1.5` ``. A type name directly after an expression is called a name, ``the name `Io` cannot follow an expression``;
- a string, an interpolation, a character, a doc block and the end of input by their kind alone: `a string literal`, `an interpolation`, `a character literal`, `a doc block` and `the end of input`;
- a symbol as written, `` `->` ``.

The parser reports one error per file. The checker reports the first error of each definition, a recursive group (§3.9) being one definition, the errors after it that a block's check reaches, each first segment found nowhere that the definition names (above), and the error of each field of a type (below). An error in what a module declares ends the module's check and is reported alone:

- a name declared twice;
- a `use` that §4.2 refuses;
- a type parameter written twice;
- a constructor named as a type or an alias;
- a constructor's second positional field;
- a type or an alias named `Prelude`;
- an alias that names itself;
- an alias's parameter that its body does not name;
- a member of a type the module does not declare;
- a member of an alias;
- a member's name longer than the host holds (§11.1);
- a `compare` derived beside a declared one or over a field that has none or keeps its own private;
- a `derives equality` on a type that is not abstract or over a field without equality;
- an abstract type with no constructor (§4.4).

Where a module has several errors in what it declares, of one kind or of several, the checker reports one of them.

Within a block, an error in a statement that binds nothing, or in a `let` whose annotation fixes its name's type, does not stop the block, and the statements after it are checked; an error in any other binding does. An error that shows only once a definition's types are all inferred is looked for where the definition has no other error, and the first found is reported alone. A `match` that is not exhaustive (§5.9), a restriction a call places (§3.10) and a requirement not supplied (§4.9) are among such errors.

A type mismatch is reported at the innermost expression whose type is fixed: the last expression of a body or block, a branch, clause or element after the first, an argument, an operand, or a pattern. The message shows both whole types. The label marks the span that fixed the expectation: an annotation, a callee's type, the first branch, clause, or element, the left operand, the value matched, or the use that gave a function its result type. No message, label or help cites the report. A message writes source text in backticks, what the user wrote or is to write, and a name the program declares or binds and a printed type plain.

A selection or an operator resolved after a later use fixed its operand type (§3.5, §4.8) has that use labeled as well, ``this fixes `+`'s operands as Int``. Where the mismatch is at a lambda that receives, and a function that receives nothing is expected, a use in the lambda is labeled as well, `this makes the lambda receive`. The use labeled is the first `receive`, `self`, call that takes a wrap or call of a function that receives after which §3.9 no longer makes the lambda's mailbox none. Where each of them leaves that open, it is the first of them.

The help line names the part in which the types differ. Where the whole types differ, and the expected type has one constructor, visible there, whose one positional field is of the found type, the help line writes the constructor, ``help: write `Path(...)` ``. Where the expression is a constructor's name alone, and the constructor given its fields is of the expected type, the help line writes the constructor so too, ``help: write `Io.Invalid(...)` ``.

Where the mismatch is at a lambda of two parameters or more, and the lambda fits once its last parameter is moved first, the help line writes the parameters in that order, each with its pattern and its annotation: ``help: the lambda fits with its last parameter moved first, `fn(below, row)` ``. A fold's step written element first may be such a lambda (Appendix E.2). A lambda refused for a type that would contain itself has this help too, where it fits so. This help stands in place of any other but an integer literal's (below) whose literals all stand outside the lambda.

Where the whole types differ, and the found type is an `Either` whose second argument, or an `Option` whose argument, is the expected type, the help line says where the value is, ``help: the value is in the `Right`: take it out with a `match`, or with `<-` in a function that answers an `Either` ``, and for an `Option` the same with `Some` and `Option`. It says so of an expression's type alone, and of no pattern's. It does not say so where the argument is a type variable alone, as `None`'s is.

Where the mismatch is at an expression, the expected type is `String`, and `T.toString`, `T` the found type's own module, `Int` for `Int` and `Uri` for `Uri.Reference`, takes the found type and answers `String`, the help line writes that call on the expression where it is a name and on `...` otherwise, ``help: write `Int.toString(total)` ``. The left operand of `<>` whose right operand is a `String` has that help too, where no help above is given.

A hole of a type with such a `toString` has the help that writes the call in the hole, on the hole's expression where it is a name or a field's selection and on `...` otherwise, ``help: write `\{Uri.toString(reference)}` ``. Where the type has no `toString`, the help writes `Io.show`, ``help: write `\{Io.show(items)}` ``. Where the type is a type variable of the signature, `a`, the hole's help is ``help: under `needs a.show`, write `\{Io.show(x)}` `` (§2.5, §4.9).

A string literal of one character where a `Char` is expected, an expression or a pattern, has the help that writes it as a character, ``help: a character is written `$7` ``. So has a mismatch at an operator other than `<>` whose other operand is such a literal, in place of the help that writes `Char.toString`. So has a mismatch at a lambda, where a `Char` is expected and a `String` is found, as `fn(char) = char == "7"` where a function of a `Char` is expected. The help writes the first such literal that meets a parameter where a `Char` is expected of the parameter: as the other operand of an operator other than `<>`, or as a pattern of a `match` on the parameter. Where no literal meets one so, the mismatch has no such help.

A string or a character literal in a bitstring's segment that is no `utf` segment has the help that writes the literal in a `utf8` segment, ``help: write `"HTTP/":utf8` `` (§5.11). Any other expression of type `String` as the value of a segment in a construction, but a `utf16` or a `utf32` segment, has the help that writes its bytes, the call on the expression where it is a name and on `...` otherwise, ``help: write `String.toUtf8(name):bytes` ``.

Where one type is `Int` and the other `Float`, as whole types or as an operator's two operands, the help line writes the conversion on the `Int`'s expression where it is a name and on `...` otherwise, ``help: write `Int.toFloat(n)` ``. It writes an integer literal that some `Float` equals as that `Float`, ``help: write `2.0` ``. Where the two are no operator's operands and the `Float` stands where an `Int` is expected, there is no such help, since `Float` has several conversions to `Int` (§3.1).

Where an `Int` and a `Float` do not fit, an integer literal elsewhere in the definition may be the cause, a `-` before it or not. Where the refused expression fits once one or more such literals are the `Float`s they equal, and no `Float` then stands where the definition needs an `Int`, the help line writes the first of them, the literal as its value is written (Appendix E.1), ``help: `0` fixes the type as Int: write `0.0` ``. A literal is one of them only where the types leave it no `Int`. This help stands in place of the conversion's above, but not where the refused expression is itself the literal, nor where the definition has another such mismatch that no literal mends and the conversions mend every one.

Where the literal stands in a tuple, itself or in a tuple inside it, the help writes the outermost tuple with each such literal in it, ``help: `#(0, 0)` fixes the type as #(Int, Int): write `#(0.0, 0)` ``. It writes a tuple inside in the same way, and each other part as a call's argument is written below, or in a pattern as the pattern it is.

Where the whole types differ, the expected type is `Process` and the found type an `Address`, the help line writes `Process.fromAddress` on the expression where it is a name and on `...` otherwise, ``help: write `Process.fromAddress(asker)` `` (Appendix E.21).

Where the types differ inside another type only at a function type's mailbox, which the expected type gives and the found one does not (§3.9), the help line names that function type as expected, ``help: a function inside another type keeps its effect: give it the type (Int) -> Unit receiving Int``.

Where the types differ only at a function type's mailbox, which the found type gives and the expected one does not, and the annotation that fixed the expected type stands in the module the check reads, or in the same input at the prompt, the help line writes that annotation so that it takes a function that receives. For the parameter of a function that a `fn` or a `foreign fn` declares, it writes the parameter's function type with a mailbox type, where the parameter is annotated, and the function's result with one too, where the function names no mailbox type.

The mailbox type it writes is the function's where it names one, and otherwise `receiving e`, or the first letter after `e` that neither the declaration nor one around it names: ``help: `f : (Int) -> Int receiving e` and `: Int receiving e` in twice's declaration let it take a function that receives``.

Where that annotation is the field of a constructor of the module's own type, the help gives the type a parameter for the mailbox type, named as a function's is, ``help: `type Handler(e) = Handler(run : (Int) -> Int receiving e)` lets it hold a function that receives``, the declaration with its own `export` and `abstract`. For a `let`'s annotation, and for a result's that fixed the function a body answers, it writes the found mailbox type, ``help: `handler : (Int) -> Int receiving Msg` lets it hold a function that receives``, and none where that type is a variable no annotation names. No such help is given where the function type stands in an alias's expansion.

Where the mismatch is at a lambda that writes no result type, the expected type is a function's whose result is `Unit`, and the types differ at the result alone, the help line writes the block that discards the lambda's value, ``help: `{ let _ = ...; Unit }` discards the value on purpose`` (§5.4). A statement whose type has no constructor (§3.5) has, in place of the help ``help: `let _ = ...` discards it on purpose``, ``help: a function that never returns has a type variable for its result, `: a`, as `fault` has`` (§5.2).

Where the mismatch would bind a type variable of an annotation (§3.9), the help line says that the variable stands for every type a caller may choose; where it would bind two to one another, that the two stand for types a caller chooses apart. Where it could name others, it names the same in every run.

A discarded value of type `Test.Result`, of a statement or of a lambda as above, has in place of the help that writes `let _` ``help: a test answers one result: check both at once, `Test.equal(#(x, y), #(1, 2))`, or write a case for each check`` (Appendix E.24).

Other errors are placed and told as follows.

- A use of a definition whose check failed draws no error of its own from what that definition's signature leaves open. A definition that uses the failed one may have its own signature left open by that use. A use of that definition draws no error from the open part either. The failed definition's error stands alone. A use of an alias as a type, where the alias's declaration has an error, draws no error of its own. Each field whose type has an error is reported, and is left open: the declared type keeps its constructors and their fields, and a use reads that field at whatever type the use needs, so it draws no error of its own from that field.

- An effect error names the `receive`, the `self`, the call that takes a wrap or the call of a function that receives, and the function, `let`, or guard whose type names no mailbox, and labels the annotation that made it so. Its help names the mailbox type where one is known. Where none is, it writes `receiving e`, but at a `receive` it says instead that the mailbox type is the type of the messages the function takes.
- Where the annotation that made an effect error so is a function type that ends in a `receiving`, the label says that the `receiving` is the result type's, and the help writes the result type in parentheses without it, the mailbox type after. Where the `receiving` stands in an alias's expansion, the label says that it is the alias's, ``the `receiving` is Handler's, and f receives nothing``, and the help writes the alias with the mailbox type after, ``write `: Handler receiving Msg` ``.
- Where the call of a function that receives stands in a top-level `let`'s initializer and the next item gives it no help, the effect error's help is ``run f in a process of its own with `Process.run` `` (Appendix E.21), `f` the function called. No other effect error has that help. A `receive` there has the help `receive in a process the initializer spawns`, and a call that takes a wrap has none.
- A call given in one of §5.2's places, where a function of no parameter is expected and the lambda that calls it fits the type expected, has the help that writes the lambda in its place, the other arguments, fields or elements as `...`: ``write `Process.run(fn() = tick(0))` ``, and as the whole `f` of `spawn` or `spawnMonitored` ``to start loop in a process of its own, write `spawn(fn() = loop(0))` ``. A callee has no such help, and neither has a field's value in an update that names a path (§5.6). The help is that of §5.2's refusal, and, where the call answers no function, of a mismatch at the call and of the call's effect error, one in a top-level `let`'s initializer among them.
- §5.2's refusal of a call whose result is a variable has, where a function of parameters is expected, the help ``give the function itself, `loud`, or a lambda that calls it``; as the argument of `Code.running` (Appendix E.28), ``give the function itself, `tick` ``; and elsewhere where no function is expected, ``call it in a branch of its own, as a `match` or an `if` has``. No other refusal of §5.2 has a help but the lambda's, and a field's value in an update that names a path has none.
- §5.2's refusal is reported at the call, the name in it labeled with its type, `tick : (Int) -> a`, in place of the call's effect error, of a mismatch where the call answers a type with no constructor, of an error that asks for an annotation of a type the call left open, and of §3.11's and E.28's refusals. A refused call with an error in its own arguments or in their number has that error alone, and of the calls refused among one call's arguments, one construction's fields, one literal's elements or one operator's operands the first stands alone.
- §5.2's message is `` `tick(0)` never returns, so spawn is never called ``, the callee plain or `the callee` where it is no name; and for a constructor's argument, a field's value or a base `so Some is never made`, for an element `so the list is never made`, the tuple or the bitstring, for an operand `so + is never applied`, for a hole's expression `so the string is never made`, and for a callee `so nothing is called`.
- §5.2's message and the helps above write a call as its callee and its arguments, none in parentheses, and a pipe as the call it is. They write:

  - a callee that is a name or a field's selection as written;
  - an argument that is a name, a constructor without arguments, a field's selection or `[]` as written;
  - a literal as its value is written (Appendix E.1), a `-` before it or not;
  - any other as `...`.

  A help writes an update's base that is a name as written, `..j`, any other as `...`, and a fill as written.
- A call of a selected field, `operations.intersection(...)`, names the field as written where a message would say `the callee`.
- A call given an argument, whose callee is a call that answers `Unit`, has the help ``statements are separated by `;` `` (§5.2, §5.4). So has an operator's mismatch where its left operand is of type `Unit`: at its right operand, and for `&&` and `||` at the left. A field selected of an expression of type `Unit` has the help of the token after a `.` in the table of tokens below, ``nothing ends with `.`, and statements are separated by `;` ``.
- A field that no constructor of the type of a selection's operand has (§3.5), or that the constructor given or matched does not have (§5.6, §5.10), has the help that names the fields there are, in the order they are declared: ``Point has the fields `x` and `y` ``, ``Cup has the field `size` ``. For a selection they are the fields that every constructor of the type has. Where there are none, or more than eight, there is no help.
- An error in a hole's expression is reported inside the string, where it is reported outside one, and asks for no more input (§11.2). A hole that holds no expression, or that does not close, is reported at its `\{` (§2.5). Its help is ``a string in a hole takes the other quote, `'...'` in `"..."`; a raw string takes `\{` as written``, the example written by the quote around the hole.
- Where the line ends before such a hole does, the help is instead ``a hole stands on one line; bind its value with a `let` first``. Where the quote that ends the string stands directly after a `$` in the hole, it is ``the quote is written `$\"` in a hole``, with that quote. Where that quote stands in a string between the other quotes, it is ``the quote is written `\"` in a hole``. Where that quote stands in a raw string, or strings of both quotes are open around the hole, it is ``bind the hole's value with a `let` first``.
- A comment in a hole is refused at the comment. A `\` in a hole outside a literal is refused as a character that begins no token is (§2.1). Before a quote it has the help of a string in a hole, and elsewhere the help `a raw string, between backticks, takes a backslash as written`. A string of the source that a help writes again in a hole takes the quote that opens no string around the hole, ``write `'a':utf8` ``, and backticks where strings of both quotes are open around the hole.
- A hole in a pattern's string is refused `a string in a pattern holds no hole`, with the help `bind the value and compare it in a guard` (§5.10). An unknown escape's help lists the escapes and names the raw string: ``the escapes are `\'`, `\"`, `\\`, `\n`, `\r`, `\t` and `\u{...}`, which writes any code point, a bell as `\u{7}`; a raw string, between backticks, takes a backslash as written``. In a character literal the help is ``the escapes are `\'`, `\"`, `\\`, `\n`, `\r`, `\t`, `\s` and `\u{...}`, which writes any code point, a bell as `\u{7}` ``. A `$` with whitespace or the input's end after it has the help ``a space is written `$\s`, a tab `$\t` and a line feed `$\n` ``. The help of the unknown escape `\(` in a string is ``a hole is written `\{...}` ``.
- A doc block that documents nothing (§2.2) has the help ``a doc block stands directly above a top-level declaration, a constructor or a named field; a comment is written `//` ``, but one that stands first in its file, before a `use`, ``a module's doc block is written with `//!` ``. A `//!` that is not the module's has the help ``a `//!` line stands at the head of a module, before its first `use`, declaration and `///`; a comment is written `//` ``, and in an input at the prompt or in a doc example ``an input and an example have no module doc block; a comment is written `//` ``.
- An alias written `alias Callback = (Int) -> Int`, or `type Callback =` before a function type or a tuple type, has the help ``a type alias is written `type alias Callback = ...` ``, with the name as written.
- A doc example's `let` before its body that binds a pattern, or binds with `<-`, is refused as a top-level `let` is (§11.2), with the help ``end the `let` with `;`, and the example's body begins at it`` in place of any other.
- An `after` that the parser refuses where an expression has ended has a help line that gives the place of a `receive`'s `after` clause (§6.3). An `after` clause that stands alone has §6.3's help. An `after` clause that a pattern clause follows has the help `move it after the pattern clauses`. Any other refused `after`, one where a name or a pattern is expected among them, has none.
- A `->` after a function's parameters is refused with ``a function's result type follows `:` and its body `=`, not `->` ``, whatever follows it, and its help line writes both, ``as in `fn(x) : Int = x + 1` `` (§4.5, §5.3).
- An error whose span holds a use of a name the module's own declaration hides from the prelude (§4.2) labels that use with the prelude's qualified name: `Unknown here is this module's constructor, and the prelude's is Prelude.Unknown`.
- A call that gives a function fewer arguments than it takes has the help ``a call supplies all the arguments; this one lacks `ms : Int` ``, each parameter it lacks named as §11.4 names it, two as `` `a : Int` and `b : Int` ``, where each has a name there and the arguments given fit the parameters before those. Otherwise its help is ``a call supplies all the arguments; there is no partial application`` (§5.2). A call that gives `List.sort` two arguments has the help `` `List.sort` orders by the elements' own `compare`; `List.sortBy` orders by a key `` (Appendix E.2). A call that gives `spawn` more than one has the help `` `spawn` takes the function the process runs, which holds its arguments: `spawn(fn() = count(0))` `` (§6.2).
- A call of a `Reply` with one argument, `reply(n)`, has the help ``write `answer(reply, n)` ``, the callee and the argument each written as the item above writes a call's (§6.6). A construction that lacks only its one field of type `Reply`, where a function from a `Reply` is expected, `Address.call(server, Hold(amount = 1), 100)`, has the help that writes that function, its parameter the field's name, ``write `fn(reply) = Hold(amount = 1, =reply)` ``, and for a positional field, the constructor's only one (§3.5), the constructor alone, ``write `Get` ``.
- An operand that a `receive` guard's comparison does not take (§6.3) has the help ``bind it with a `let` before the `receive`, and compare the name``, where it names no variable of the clause's pattern, and otherwise the help ``receive the message and `match` it``. A guard, or a part of one, that is neither a comparison nor an operand, as a call, has the help ``bind what the guard needs that does not come from the message with a `let` before the `receive` and compare that; or receive the message and `match` it, which takes it out of the mailbox``.
- An unknown constructor, unqualified and without arguments, has in two places the help ``a value's name begins with a lowercase letter, `total` `` (§2.3), in place of the help that writes it qualified, above. The first is where it stands as the whole pattern of a block's `let`, of a `<-` or of a parameter, `{ let Total = 5; ... }`. The second is in an expression, where a local is in scope under the constructor's name with its first letter in lowercase. In both it has the help only where that name is no reserved word.
- An unknown constructor `Ok` or `Error`, unqualified, with an argument or without, has in place of any other the help ``Either's constructors are `Right` for a result and `Left` for an error`` (§9.3). An unknown constructor `True` or `False`, unqualified, has in place of any other the help ``a Bool is written `true` or `false` `` (§3.1).
- An unknown constructor `Nil`, unqualified, has in place of any other the help ``there is no `Nil`: the value that says nothing is `Unit`, and an empty list is `[]` `` (§3.1, §3.3).
- An unknown name that the first table below lists, a name without a `.` being that name unqualified, has the help of its row, in place of any other but the help `:quit ends the shell` below.
- An initializer that depends on itself (§8.5) is refused with the functions between, `the initializer of tally depends on itself, through start, count`. The help of a lambda is ``a recursive function is declared with `fn tally(...) = ...` ``, whatever else the cycle holds. A cycle that another `let` closes has no help. Where a function closes the cycle, and the initializer or a function between spawns a process, the help is ``count reads tally when it is called; use `self()` in the process, or give count the address as an argument``. Where a function closes it and none of them spawns, the help is ``count reads tally when it is called; a `fn tally() = ...` builds the value when it is asked for``.
- An operator on a type without its member, but for one that needs an order (below), is refused naming the operator, `` `-` is not defined on Distance ``, and a prefix `-` on a type without `negate` (§5.1) as `negation is not defined on Distance`. The negation has the help ``help: `fn Distance.negate` declares it`` for a type the module or the session declares, and `+` on `String` the help `` `<>` joins two strings ``; no other refusal of this item has a help.
- Where an operator or `compare` needs an order of a type that has none (§3.10), the type a tuple's, a list's, an `Option`'s or an `Either`'s component among them, the help names where to give that type one:

  - for a type of the module, ``give Stack a compare, `derives compare` on its declaration or `fn Stack.compare` ``;
  - for a type of another module whose source the job or the session compiles, ``give Stack a compare in shapes.ern, `derives compare` on its declaration or `export fn Stack.compare` ``, its file written as a diagnostic's is;
  - for a foreign type and for a type with no constructor, each of the two helps above without its `derives compare`;
  - for any other, but a previous version's type that derives `compare` (§11.2), which has none, ``hold it in a type of your own that declares `compare` ``.
- Where `==` or the equality constraint meets another module's abstract type that derives neither `equality` nor `compare` (§3.10), the help names the declaration to end, ``end Stack's declaration in stack.ern with `derives equality` ``, for a type whose source the job or the session compiles, its file written as a diagnostic's is, and ``declare Stack again with `derives equality` `` for a type of the session, each where the declaration may end so (§4.4); for any other there is none. A `derives equality` refused over a field that holds such a type has the same help. An abstract type that derives `compare` and is without equality at arguments with equality is named outside its module without its fields, `Entry.Entry, an abstract type whose fields have no equality`, and has no help.
- A type with no constructor (§3.5) named as a value or as a pattern is an unknown constructor, with the help ``Quiet is a type with no constructor; a type of one value is declared `type Quiet = Quiet` `` for a type the module or the session declares, and `Never is a type with no constructor, and has no value` for any other, each where no other help of an unknown constructor stands. `abstract` on such a type is refused with ``Quiet has no constructor for `abstract` to hide``, its help the declaration without the word, `` write `export type Quiet` ``, and at the prompt without `export` (§11.2), and `derives` after such a declaration with `` `derives` follows a type's constructors, and Quiet has none `` (§3.5, §4.4).
- A type or an alias written with another number of arguments than it has parameters is refused at its name, `Pair takes 1 type argument, not 0`.
- An alias that names itself is refused at the first of its cycle's aliases in source order, at the name in its body that leads into the cycle, as `the alias Tree names itself`, or `the alias A names itself through B and C`, the others in the cycle's order. An alias's parameter that its body does not name is refused, at the parameter, as `the parameter t of Tagged occurs nowhere in its body`. Each has the help that writes the alias as a type whose one constructor holds its body, ``a type that holds itself has a constructor, `type Tree = Tree(List(Tree))` `` and ``a parameter that only tells two types apart is a type's, `type Tagged(t) = Tagged(Float)` `` (§3.12).
- A type variable that is no parameter, in a type's fields or in an alias's body, has the help that writes the declaration's head with it, ``help: `type Box(a) = ...` declares it`` and ``help: `type alias Items(a) = ...` declares it`` (§3.9, §3.12).
- `abstract` on an alias is refused at the word with ``Mat3 is an alias, which has no constructor for `abstract` to hide``, its help ``a type that hides what it holds has a constructor, `export abstract type Mat3 = Mat3(...)` ``, and at the prompt without `export` (§11.2), and `derives` after an alias's body with `` `derives` follows a type's constructors, and the alias Mat3 has none ``.
- An alias as the first segment of a qualified name, `Money.toString`, or as a fill's namespace, `..Money` (§5.6), where no `use` of the module ends in its name (§4.2), is refused there with `Money is an alias, which is no namespace`, its help the name with the expansion in the alias's place, ``write `Int.toString` `` and ``write `..Int` ``, where the expansion is a type's name alone, and none otherwise. Where that name names a member (§4.5), `Money.compare(a, b)`, the help is the one the name with the expansion draws, ``write `compare(a, b)` ``.
- A member of an alias is refused at its declared name with `Pair is an alias, and takes no member`, its help ``declare it on the type, `fn Vec.+` `` where the expansion is a type the module or the session declares (§3.12, §4.4).
- An alias named as a value or as a pattern is an unknown constructor, with the help `Point is an alias of #(Int, Int), and has no constructor` where no other help of an unknown constructor stands. The error of a type of a recursive group named at other parameters through an alias (§3.12) labels the name in the alias's body.
- At the prompt, an input that is `quit`, `exit`, `q` or `halt`, alone or called with no argument, where the name names nothing, has the help `:quit ends the shell` for the error it meets, and so does such an input with a `.` after it (§11.2).
- A `#` before a `{`, which §2.1 refuses, has the help ``a map is made by `Map.fromList([#(k, v)])` `` (Appendix E.3), and the `@` of an `@external`, which it refuses too, the help ``a foreign function is declared `foreign fn now() : Int = "erlang:system_time/0"` `` (§4.7).
- A construction as a pipe's right-hand side, `x |> Some(2)` or `x |> W(b = 2)` (§5.7), is refused with ``a construction is a value, not a call, and `|>` does not fill it``, and the help `put the piped value in the construction itself`.

| The unknown name | The help line |
|---|---|
| `String.take` | ``String has no take: `String.slice(text, 0, count)` is the first count graphemes`` (Appendix E.5) |
| `Bytes.take` | ``Bytes has no take: `Bytes.slice(bytes, 0, count)` is the first count octets`` (Appendix E.20) |
| `String.substring` | ``String has no substring: `String.slice(text, index, end)` is the graphemes from index up to end`` (Appendix E.5) |
| `String.padLeft` | ``String has no padLeft: `String.padStart` pads the start`` (Appendix E.5) |
| `String.padRight` | ``String has no padRight: `String.padEnd` pads the end`` (Appendix E.5) |
| `String.concat` | `` `a <> b` joins two strings, and `String.join(parts, "")` a list of them `` (§4.8, Appendix E.5) |
| `List.append` | `` `xs <> ys` joins two lists, and `xs <> [x]` puts an element last `` (§4.8) |
| `List.flatten` or `List.concat` | `` `List.flatMap(xss, fn(xs) = xs)` joins a list of lists, and `xs <> ys` two lists `` (Appendix E.0, admission rule 4) |
| `List.takeWhile` or `List.dropWhile` | ``List has no takeWhile: `List.splitWhile(list, test)` answers the prefix and the rest``, the name as written (Appendix E.2) |
| `List.head`, `List.first` or `List.tail` | `` `x :: rest` in a `match` takes the first element from the rest, and `List.get(xs, 0)` answers the first alone, or `None` `` (§5.10) |
| `Process.send` or `process.send` | ``a send is written `send(address, message)` `` (§6.2) |
| `Process.sleep` | ``a process sleeps with `Clock.sleep(ms)` `` (Appendix E.15) |
| `Process.self` | ``a process's own address is `self()`, and the process itself `Process.current()` `` (§6.2, Appendix E.21) |
| `Clock.time` | ``Clock has no time: `Clock.now()` is the time in milliseconds`` (Appendix E.15) |
| `todo` or `panic`, where no constructor `Todo` or `Panic` is visible | ``a fault is written `fault("...")` `` (§7.3) |
| `show` | ``a value as Ernest writes it is `Io.show` `` (Appendix E.1) |
| `toString` | ``each type's is in its module, as `Int.toString`, and a value as Ernest writes it is `Io.show` `` (Appendix E.0, shape rule 3, E.1) |
| `length` | `` `List.size` counts a list's elements, and `String.size` a string's graphemes `` (Appendix E.2, E.5) |
| `integer_to_list` | ``the conversion from Int to String is `Int.toString` `` (Appendix E.0, shape rule 3) |
| `exit` | ``a process ends as its function returns; `kill(process)` ends another, and `Os.exit(status)` the program`` (§6.9, Appendix E.23) |
| `spawn_link` | `` `Process.spawnOwned` starts a process that is killed when its caller dies, and `spawnMonitored` one whose end its caller is told `` (§6.2, Appendix E.21) |

Appendix E.0's shape rule 2 gives each operation one name. An unknown name of the table below, under a namespace that exports the table's name for it, has in place of any other the help that writes that name, the namespace as written, ``List has no length: `List.size` counts``. The names, and the words after the name in the help, are:

| The unknown name | The name exported | The words |
|---|---|---|
| `length` | `size` | `counts` |
| `each` | `forEach` | `calls a function on each element` |
| `insert` | `put` | `inserts` |
| `lookup` or `nth` | `get` | `looks up by index or key` |
| `has` or `member` | `contains` | `tells whether it is there` |
| `foldLeft` | `fold` | `folds a container that has no order` |
| `unwrap` or `getOrElse` | `withDefault` | `answers the value, or a default` |

A token the parser refuses has, where no other sentence of the report gives it one, the help line of the first row of the table of tokens below that fits where it stands, a name in the table being that name unqualified:

| Where the token stands | The help line |
|---|---|
| a `<-` after a statement of a block | `` `<-` binds after `let`, as `let n <- o`; write `a < -1` to compare with a negative number`` (§5.5, §2.6) |
| a `<-` after a `\|\|` inside a list's brackets | ``there are no comprehensions: `List.map` and `List.filter` make the list`` (Appendix E.2) |
| a `<-` where the parser expects a delimiter | names `a < -1` (§2.6) |
| a `++` whose second `+` stands where the parser expects an expression | names `<>` (§4.8) |
| a `fn` where the parser expects a type | names the form a function type is written in, `(Int) -> Int` (§3.4) |
| a `()` where the parser expects an expression, a pattern or a type | names `Unit` (§3.1) |
| a token other than `->` after two or more types in parentheses | ``a tuple type is written with `#(`, as `#(Int, Int)` `` (§3.2) |
| a type name where the parser expects a `fn`'s name | `a function's name begins with a lowercase letter` (§2.3) |
| a type name where the parser expects a `let`'s name | `a value's name begins with a lowercase letter` (§2.3) |
| a `#(`, a `[` or a `_` where the parser expects a top-level `let`'s name | ``a top-level `let` binds one name; a pattern is bound in a block`` (§4.6, §5.4) |
| a `,` after an expression or a pattern in parentheses | ``a tuple is written `#(a, b)` `` (§3.2) |
| a `,` after a statement of a block | ``a tuple is written `#(a, b)`, and statements are separated by `;` `` (§3.2, §5.4) |
| an `=` straight before a `>`, where a clause's `->` is expected | ``a clause is written `p -> e` `` (§5.9) |
| an `=` after a constructor's argument, or elsewhere where a clause's `->` is expected | none |
| an `if` after a clause's pattern | ``a clause's guard follows `when`, `n when n > 0 -> a` `` (§5.9) |
| a `when` after a function's head | ``a guard stands in a clause, `match x { n when n > 0 -> a \| _ -> b }` `` (§5.9) |
| a token other than `{` after `receive` | ``a `receive` holds its clauses in braces, `receive { Inc(n) -> a \| Stop -> b }` `` (§6.3) |
| an `=` after a parameter, where §4.7 does not refuse it as a mark | `a parameter has no default value` (§4.5) |
| an `=` straight before a `<` | ``less than or equal is written `<=` `` (§4.8) |
| an `=` straight after a `/` | ``inequality is written `!=` `` (§4.8) |
| an `=` after an argument of a function's call | says that an argument is given by its position, and names `==` (§5.2) |
| an `=` after a field's selection | ``there is no assignment: a record with a field changed is a new value, `Point(..p, x = 1)` `` (§5.6) |
| an `=` after any other expression | says that there is no assignment, and names `let` and `==` (§5.4, §4.8) |
| a `:` after a named field's value or an update's base | none |
| a `:` after a constructor's positional argument that is a name, in a construction or a constructor's pattern | ``a field takes its value with `=`, `made = ...` ``, the name before the `=` (§5.6) |
| a `:` after a name in an expression, where a name follows the `:` | ``a module's function is written with `.`, as `List.map`, and a function of Erlang's is declared as a `foreign fn` `` (§4.2, §4.7) |
| a `:` after a type name or a qualified name in an expression, where a name follows the `:` | ``a module's function is written with `.`, as `List.map` `` (§4.2) |
| an integer where the parser expects a bitstring segment's specifier | ``a size is written `size(31)` ``, the integer written (§5.11) |
| a `:` after a bitstring segment's specifier, where what follows it to the segment's end is specifiers joined by `-` | ``specifiers are joined by `-`, as `size(31)-bytes` ``, every specifier of the segment as it writes them (§5.11) |
| a `->` where the parser expects `then` | ``an `if` is written `if c then a else b` `` (§5.8) |
| a `->` after an expression | ``a lambda is written `fn(x) = x + 1` `` (§5.3) |
| a `;` after a clause's body | ``clauses are separated by `\|`, and a clause of several statements is a block, `p -> { a; b }` `` (§5.9, §5.4) |
| a `<>` after a pattern | ``no pattern takes a part of a string; match on `String.stripPrefix` or `String.stripSuffix` `` (§5.10, Appendix E.5) |
| a `!` after an expression | ``a send is written `send(address, message)` `` (§6.2) |
| the token after a `.`, where it is a `}`, the end of the input, `fn`, `let`, the name `use` before a type name, `type`, `abstract`, `foreign` or `export` before a token that may follow it in a declaration, or a type name after a `.` that follows an expression other than a type name | ``nothing ends with `.`, and statements are separated by `;` `` (§5.4) |
| an integer after a `.` that follows an expression other than a type name, which is refused at the integer | ``a tuple's component is taken by a pattern, `let #(first, _) = p` `` (§3.2, §5.10) |
| a `.` straight after a `+`, `-`, `*`, `/`, `<`, `>`, `<=` or `>=` between operands | `` `+` takes two Floats as it takes two Ints, and a Float has a digit before its `.`, `0.5` ``, the operator as written (§4.8, §2.5) |
| a `_` where the parser expects an expression | ``a function that leaves an argument open is a lambda, `fn(x) = f(x, 1)` `` (§5.3) |
| a `%` where the parser expects an expression or a declaration | ``a comment begins with `//` `` (§2.2) |
| a token after the name `case`, or after a call of it | ``a `match` is written `match x { 1 -> a \| _ -> b }` `` (§5.9) |
| a token after the name `not` | ``negation is written `!b` `` (§4.8) |
| a token after the name `catch` or `try` | ``nothing catches a fault: a failure a program expects is a value, an `Either` `` (§7.1, §7.3) |
| a type name, a `#(`, a `[` or a name after `let assert` | ``use `match` for a pattern that can fail`` (§5.10) |
| a name after the name `use`, at a module's head or first in an input at the prompt | ``a `use` names a module, whose name begins with an uppercase letter, as in `use Shop.Order` `` (§4.2) |
| a string after the name `use`, first in an input at the prompt | ``a module is loaded with `:load`, as in `:load Main` `` (§11.2) |
| a name after the name `use` in an expression | ``a callback is a lambda, `f(x, fn(n) = ...)`, and `let n <- e` takes the value of an Either or an Option`` (§5.3, §5.5) |
| a token after the name `return` | ``there is no `return`: a block's value is its last expression's`` (§5.4) |
| a name, a type name or a literal directly after the closing quote of a string between quotes, a hole in it or none, with no space between | ``the string ends at the quote before it; a `"` in the string is written `\"` ``, with that quote (§2.5) |
| the name `andalso` or `orelse` after an expression | ``they are written `&&` and `\|\|` `` (§4.8) |
| the name `div` or `rem` after an expression | ``integer division is written `/`, its remainder `%` `` (§3.1) |
| the name `end` after an expression | ``there is no `end`: a `match`, a `receive` and a block end at `}` `` (§5.4, §5.9, §6.3) |
| the name `import` or `open` before two or more type names joined by `.`, where the parser expects a declaration or at the start of an input at the prompt | says that there is no `import`, or no `open` (§4.2), and gives the `use` of those type names, as typed: ``there is no `import`: write `use Libsodium.SecretBox`, and `SecretBox` then names it`` |
| the name `import` or `open` where the parser expects a declaration, at the start of an input at the prompt, or before a type name | says that there is no `import`, or no `open` (§4.2) |
| the name `alias` before two or more type names joined by `.`, where the parser expects a declaration or at the start of an input at the prompt | ``write `use Libsodium.SecretBox`, and `SecretBox` then names it``, the type names as typed (§4.2) |
| the name `use` before a type name, or the type name after it, anywhere but before the module's first declaration | ``a `use` stands before its module's first declaration`` (§4.2) |
| the name `use` after `export`, where the parser expects a declaration | ``a `use` takes no `export` `` (§4.2) |
| a `.` and a name, or a `{` after the `.`, after the type names of a `use` | ``write `use Libsodium.SecretBox`, and `SecretBox` then names it``, the type names as typed, and after one type name `` `Io` names it without a `use` `` (§4.2) |
| the reserved word `as` after the type names of a `use` | ``a `use` names its target by its last segment, `Order`, and by no other name``, the last type name as typed (§4.2) |
| a `-` where the parser expects a declaration, before the name `import` | the help of the name `import` |
| a `-` where the parser expects a declaration, before any other name or a reserved word | ``a module has no attributes: its name is its file's, and `export` stands before what it exports`` (§4.1, §4.2) |
| the name `pub` where the parser expects a declaration | ``a declaration is exported with `export`, as `export fn` ``, the word after `pub` as typed, and without its `as` clause where that word begins no declaration (§4.2) |
| `fn`, `type` or `let` after the name `pub` at the start of an input at the prompt | ``there is no `pub`, and a declaration at the prompt is written without it`` (§11.2) |
| the name `opaque` after `export` | ``a type whose constructors its module keeps is `export abstract type` `` (§4.4) |
| a `{` straight after the name or the parameters of a type's declaration | ``a type's constructors follow `=`, as in `type Msg = Inc(Int) \| Reset` `` (§3.5) |
| a `..`, or a `_` after a named field's pattern, directly in a constructor's pattern | ``leave the other fields out, `Point(x = 1)` ``, the named fields written before it, and where none is written ``write `_` for each positional field, and leave a named one out`` (§5.10) |
| a `..` where an element of a list is expected, or a `\|` after an element, in a pattern or an expression | ``a list's head and tail are written `x :: ...` ``, the elements written before it joined by `::`, `a :: b :: ...`, and `x :: ...` where none is written (§3.3, §5.10) |
| a name, a type name, a literal, a `_`, a `#(` or a `[` after a clause's body, where that token begins a pattern and `or`, `when` or `->` follows the pattern | the help of a `;` after a clause's body |
| `type`, `export`, `abstract` or `foreign` in a block, where a statement begins or straight after a statement | ``a block declares a `fn` or a `let`, and `type` stands at the module's top level``, with the refused word in place of `type` (§5.4) |
| a `[` after an expression | ``a list's element is taken with `List.get(list, index)`, and statements are separated by `;` `` (Appendix E.2, §5.4) |
| any other name, type name or literal after an expression | ``a call is written `f(x)`, and statements are separated by `;` `` (§5.2, §5.4) |

A printed type writes an alias as its expansion (§3.12). A printed type elides an effect variable bound to none (§3.9). An effect variable that occurs once in a printed type, and is not process-only, is printed as none, with two exceptions: within a parameter's type, and where an annotation of the definition names it, the variable itself is printed, as §3.9's examples show. In a type printed before its definition ends such a variable is printed as none too: `let h : Int = fn(x : Int) = x` is reported as `found (Int) -> Int`.

The compiler shows the two inferred restrictions of §3.9. In a printed type a variable with the equality constraint is `a=`, and a process-only effect variable that occurs in no value position `e+`: `equal : (a=, a=) -> Bool`, `skip : () -> Unit receiving e+`. An effect variable that occurs in a value position is not marked: `self : () -> Address(m) receiving m`. A printed type is not an annotation: `e+` is written in none, and `a=` only as §4.7 says.

A diagnostic prints the name of a type, an alias, a function, a binding or a constructor plain where the module or the session declares it, as §9 lists it where the prelude declares it, and otherwise whole, from the root. A member is printed as its type's name and its own, `App.Util.Vec.+`, and a namespace whole. A name nothing declares is printed with the namespace its first segment names whole, `Top.Shell.Util.nope`, and as written where that names none. Printed otherwise are:

- a prelude name that a declaration of the module or of the session hides, or a binding where the error stands, `Prelude.x`, and a module's own name that a binding hides there, whole;
- a prelude type whose name is an error unqualified there (§4.2), `Prelude.Unit`;
- a session's type that a later input declares again, and a type of a module's previous version, as §11.2 says;
- a qualified name that §4.2 refuses for its form, as the source writes it.

Code that a diagnostic writes, in its message or in its help, writes each name in its *shortest resolving form* where the error stands, a type's among them: an annotation a help writes, the form a message asks for, `write Util.Circle(radius = ...)`, a fill as §5.6 quotes one, and the patterns of a `match` that does not cover its type. The form is the plain name for a declaration of the module's own that no binding hides there, and otherwise the shortest form that resolves there to the declaration, through a `use` or whole (§4.2). A name no form reaches there is printed as a diagnostic prints a name (above) in a message, and a help whose code would hold it is not given. An error whose own sentence states its names otherwise prints them so.

What the source writes and a help writes again, a parameter, a field or an annotation, keeps its names as the source has them. A parameter that a call lacks is named as §11.4 names it instead (above). A pattern a diagnostic writes has the parentheses it needs and no others (§5.10).

A type variable is printed under its annotation's name; an unnamed one is `a`, `b`, ... for a value variable and `e`, `e1`, ... for an effect variable, avoiding the names in use and those a pattern the message shows binds.

An error at a rejected call site is reported at the first argument whose type breaks the restriction, names the argument's place, `which equal requires of its first argument`, and labels the callee with its type, which carries the restriction. Where the callee is not a name, `pair()(r)`, or a later use breaks the restriction, the error is reported at the function's name and shows its type. A declaration's printed type ends in its requirement as declared, `(List(a)) -> OrderedSet.Set(a) needs a.compare`, in a diagnostic, in `ern doc` (§11.4), and in the shell's `:type` and its completion listing (§11.2) alike.

### 11.6 `ern format`

`ern format [--check] [--verbose] path...` lays out each module named, and every module under each directory named, as `ern build` finds them (§11.1), in the one layout below, and writes it back in place. A module already in the layout is left as it is: nothing is written.

A directory named is no source root: the path shape is checked from it, and nothing a namespace decides (§4.2). One under which no `.ern` stands is said on standard error, with `--check` or without, `ern format: empty holds no .ern`, and is no failure. A file named alone is a module when its name ends in `.ern` and meets §11.1's path shape; one that is not is refused and left as it is. A file under a named directory whose path from that directory breaks the shape is refused and left as it is, and the other modules under the directory are laid out. A file the job cannot read, named alone or under a named directory, is refused and left as it is, and the other modules named are laid out. The layout has no options.

`ern format -` lays out the module on standard input and writes it to standard output, and a diagnostic names that module `-`. `-` stands alone: a path beside it is refused. With `--check` nothing is written back, and nothing to standard output: each module not in the layout is said on standard error, a line each, with the command that lays it out, `ern format: src/main.ern: not in the layout; ern format src/main.ern lays it out`, and the module on standard input as `-`, `ern format: -: not in the layout; ern format - lays it out`. The path is written as §11.5 writes one, and into the command as §11.7 says.

`--verbose` writes on standard error a line for each module written back, `formatted src/x.ern`, its path written so too. A module that does not parse is left as it is, and its diagnostic is written as §11.5 says; `ern format -` without `--check` writes such a module to standard output as it came.

Only line breaks, the spaces between tokens and one spelling change. A field, not a path, given or matched by its own name alone, `seen = seen`, with no comment within it, is written as a pun, `=seen` (§5.6, §5.10), and a module that holds such a field is not in the layout. Every other token is written as it was written, so a literal keeps its spelling and a parenthesis stays. An interpolation is one token, written whole as it was written, and a field in its holes is made no pun.

Every comment stays beside the token it was beside. A comment that ends a line is not counted in that line's width. No rule moves a comment or breaks a token, so a line passes 100 columns by a comment or by a token too long for it. A form that holds a raw string or a block comment of several lines, at any depth, does not fit on one line.

A block comment on a line of code is one space apart from the tokens around it, but for none after an opening bracket and none before a closing bracket or a separator. One that ends a line in the source ends it in the layout, and one that opens a line stays beside what follows it there. Where the layout begins a line between two tokens, a comment that stands between them on their line goes with the second after a `,`, a `;`, a `{`, an `=`, a `<-`, a `->`, a `then` or an `else`, and with the first anywhere else.

A blank line inside a construct is kept where the layout breaks the line there, one where there were several, but none after an opening bracket or brace and none before a closing one. Where the layout sets what stood above it and below it on one line, it goes. One blank line stands between two top-level declarations. A module's `use`s stand each on a line of its own, in the order written, with no blank line between two of them and one between the last and the first declaration.

A module's doc block stands with one blank line after it. Any other doc block stands directly above what it documents, and no blank line stands among a doc block's lines, where a comment among them stays. A comment above a doc block stands one blank line apart from the block. A comment between a doc block and what it documents stands with no blank line on either side. A doc block's text is kept as written, but each Ernest example in it that §11.2 reads as an example, or that parses as a module, is laid out as one, each of its lines measured with the indentation and the `/// ` or `//! ` before it; any other is left as it is.

The layout indents by steps of four spaces, and fits a line within 100 columns where these rules can:

- **A line stands a step in from the line on which the innermost construct open around it began**: a bracket, a brace, an expression an operator carries on, or a body after a `=`, `->`, `then` or `else` that ends a line.

  A line that opens with a closing bracket or brace, or with `else`, stands at its construct's line. An item standing after its bracket counts as beginning a line there, and so does an expression or a pattern standing after its opening parenthesis.

  A further clause, and a further line of a type's alternatives, opens with its bar two columns left of the step.

  Only a bracket's items are aligned; nothing is lined up under an `->`, an `=` or a trailing comment.
- **An operator's expression stays on one line where it fits, and otherwise breaks before each operator of its loosest level.** A line that opens with a binary operator carries on the expression above it. A further line of the same expression stands at the same step. A line whose operator binds more tightly carries on the operand begun on the line above, and stands a step further in.
- **A block, a `match` and a `receive` run over lines however short**, a statement or a clause a line. What follows the closing brace, an `else`, a `then`, a `;` or a `)`, follows it on its line, but an operator begins the next line.
- **A bracket stays on one line when the whole line fits, and otherwise holds one item a line.** A bracket is the parenthesis, square bracket or `<<` around a call's arguments, a type's arguments, a function's parameters, a function type's parameters, a constructor's fields, declared or built, or the items of a tuple, a list or a bitstring.

  The first item stays on the bracket's line, each further item stands under it, and the closing bracket ends the last item's line. The outermost bracket breaks first, and of two on one line the first. A bracket of one item does not break.

  A comment before the first item, a doc block among them, puts that item on a line of its own, and the items a step in.
- **A last item that opens a brace keeps the items on the bracket's line** where that line fits up to the brace, as a lambda whose body is a `match` does. The brace and the bracket close together.

  An item opens a brace when it is a `match`, a `receive` or a block, or a lambda, a call or a constructor whose body, last argument or last field opens one. A list, a tuple, a bitstring, a parenthesized expression, an operation and an `if` open none, and neither does an item that goes on past its brace, a bitstring's segment with a size or a type among them.
- **A first item that opens a brace keeps the bracket's line too** where the bracket's line fits up to the brace, and the items after it fit on the closing brace's line. So `spawnMonitored(fn() = {` stands on one line, the block's lines a step in as a last item's are, then `}, fn(down) = Ended(down))`. Where the last item opens a brace too, the last item's rule holds, which asks only that the bracket's line fit up to the first item's brace. An item after the first that does not fit on the closing brace's line then breaks as its own rule says.
- **An `if` stays on one line when it fits, and otherwise breaks at every `then` and `else`.** A branch that opens a brace, as an item does, stays beside its `then` or `else` when that fits, and an `if` stays beside its `else`: `then {`, `} else {`, `else match x {`, and `else if` are each written on one line. An `if` after a `then` begins the next line.
- **The clauses of a `match` or a `receive` are laid out alike.** Where every clause's body fits whole on its `->`'s line, each stays there. Otherwise every body of the construct begins the line after its `->`, a body that is a block opening its brace at the end of the `->`'s line. A `receive`'s `after` clause is a clause.
- **The body after a lambda's `=`, a `let`'s `=` or `<-`, or an alias's `=`, stays on its line when it fits**, whole or up to a brace that ends its first line, and a `let`'s up to a `then` that ends its first line too. Otherwise it begins the next line. A lambda, a `let` and an alias have no other rule of their own.
- **A function's body begins on the line after its head's `=`, however short.** A body that is a block opens its brace at the end of the head's line. A `foreign fn`'s implementation string stands where a body does. A requirement (§4.9) follows the result type on its line, and `derives` (§3.5) the last constructor on its.
- **A head's result type stays on the line of the parameters' closing parenthesis where that line fits up to the head's `=`, a block's brace with it, the type whole.** Otherwise it begins the next line, a step in, opening with its `:`, `    : Either(ParseError, #(Expression, List(Token))) = {`. The parameters break first: a head that does not fit one line holds a parameter a line before its result type moves. A function's head, a lambda's and a `foreign fn`'s are laid out so.
- **A type whose alternatives do not fit breaks after its `=`**, and holds one alternative a line, as a `match` holds one clause a line.

### 11.7 Options

Each option, the jobs that take it, and the section that says what it does:

- `--attach name`, of `ern shell`: the listed peer the shell attaches to, with `--config-dir` and no file (§11.2).
- `--build-root build-root`, of `ern build` and `ern doc`: the root the compiled modules are written under (§11.1), and under `ern doc` read from (§11.4).
- `--case text`, of `ern test`: the cases to run, those whose name holds the text (§11.2).
- `--check`, of `ern format`: nothing written back, and each module not in the layout named (§11.6).
- `--config-dir dir`, of `ern run`, `ern test` and `ern shell`, and of `ern config`, `ern reload` and `ern stop`, which require it: the configuration directory (§8.3, §11.3).
- `--doc-root doc-root`, of `ern doc` given a directory: the root the documents or the pages are written under, the build root where it is not given (§11.4).
- `--emit-erl`, of `ern build`: the module's Erlang source written instead (§11.1).
- `--help`, alone, or alone after a job: the jobs, or the job's options, written to standard output.
- `--libs-dir dir`, of `ern run`, `ern test` and `ern shell`: a directory of the host's applications, each one's `ebin` a directory of the load path (§11.2).
- `--listen address:port`, of `ern config`: the `listen` of the directory it creates (§11.3, §12.5).
- `--load-path dir`, of `ern build`, `ern doc`, `ern run`, `ern test` and `ern shell`, given more than once: a root under which modules are found (§11.1, §11.2).
- `--main name`, of `ern run` and `ern shell`: the function run as the entry point, by its name alone (§11.2).
- `--man`, of `ern doc`: a manual page written instead (§11.4).
- `--package-dir dir`, of `ern run`, `ern test` and `ern shell`: the root package, in place of the directory the job is started in or the installation's package (§11.9).
- `--peer-dir dir`, of `ern config`: a node of this machine, by its configuration directory, listed among the peers of the directory `--config-dir` names (§11.3).
- `--source-root src-root`, of `ern build` and `ern doc`: the source root (§11.1); of `ern shell`, where the shell finds a module's source (§11.2).
- `--verbose`, of `ern build`, `ern doc`, `ern format`, `ern run`, `ern test`, `ern unpack`, `ern install` and `ern uninstall`: what the job decided or wrote, a line each on standard error (§11.1, §11.2, §11.4, §11.6, §11.9).
- `--version`, alone: `ern` and the toolchain's version text, written to standard output: `ern 0.11.0` for a release; `ern 0.11.0-dev` for a build made in a checkout, the repository's own and one `make install` installs from it; and `ern 0.11.0+1a2b3c4d` for an archive made from a checkout that does not stand at the release's tag or whose tree has uncommitted changes, the commit after `+`, with `.dirty` after the commit where the tree had them. A build whose version text is not the version alone is no release (§12.5).

An option a job does not take is refused with the jobs that take it, `--check is not an option of ern build; ern format takes it`.

A `--load-path`, a `--libs-dir`, a `--package-dir`, a `--source-root`, and a `--config-dir` of any job but `ern config`, or of `ern config` with `--peer-dir`, name a directory that is there; one that names none is refused with the path and the option, `nonexist: no such file or directory, which --load-path names`, and one that names a file so, `p: not a directory, which --load-path names`. A `--peer-dir` names a configuration directory that holds its `certificate.pem`; one that names nothing is refused as a `--load-path` is, and one that holds no `ernest.conf` or no `certificate.pem`, `conf: no configuration directory, which --peer-dir names`.

A `--config-dir` of `ern run`, `ern shell` or `ern test` that names none is refused with what makes it too: `ern run: nodir: no such file or directory, which --config-dir names; ern config --config-dir nodir makes it`.

A path that a help writes into a command or after an option stands between single quotes where it holds a character other than an ASCII letter, a digit, `/`, `.`, `_`, `-`, `+`, `:`, `@`, `%`, `=` or `,`, a single quote in it written `'\''`: `ern config --config-dir 'no such dir' makes it`. The help above is one, and so are `ern build`'s (§11.2), a `chmod`'s (§11.2, §11.9, §12.5) and §11.1's `--source-root`. A path that begins with `-` is written with `./` before it, `--package-dir ./-work/app`. A path that holds a character the job escapes (§11) is written into no command: the help, or the refusal's clause, that would hold the command is left out.

### 11.8 Exit status

A job exits with status 0 when it has done what it was asked, and with status 1 when it refuses its command line or cannot do it: an option it does not take, a module that does not compile, a file it cannot read or write, a node whose carrier cannot start (§12.5). `--help` and `--version` exit with status 0.

`ern test` exits with status 1 unless every case that ran passed and no process faulted during the run. Where there was no case to run and no process faulted it exits with status 0, but under `--case` it is refused (§11.2), with status 1. A fault of a process that a `Test.faults` or a `Test.faultsWith` outside a case started does not count, nor one of a process a case started, directly or through a process it started (§11.2, Appendix E.24). The fault of a process the initializers started, a service's among them, counts. `ern format` exits with status 1 where a module does not parse, and with `--check` where a module is not in the layout.

`ern run` exits with the status `Os.exit` gives when a process calls it, and with status 0 when the entry point returns with no fault standing (§6.3). A bare node (§8.7) exits by the termination that ends it, as below, or with the status an `Os.exit` on it gives. `ern run` exits with status 1 when the entry process faults, by a deadlock (§8.6) as by any other cause, or is killed.

The shell exits with status 0 when it ends, whatever its inputs did; with the status `Os.exit` gives where a process of the shell's own calls it (§11.2); and with status 1 where it cannot start, a file that does not load or an initializer that faults, or where its standard input faults it (§12.1), and says so as it ends, `the shell ends: its standard input is not UTF-8: \xFF\xFE`.

An attached shell exits with status 1 where its attach is refused or its node is lost, and with status 0 where the node ended (§11.2). A fault of the shell's own for any other cause is a failure of `ern` itself.

A failure of `ern` itself exits with status 70. A job whose program exhausts the host's memory (§10), whose host would pass one of the four limits §11.2 names, or whose node dials a peer with its table of processes full (§12.5), exits with status 1, writing nothing of the host's but its message (§11). A job whose standard output or standard error can no longer be written exits with status 141, 128 plus the number of `SIGPIPE`, where the stream is no terminal; a stream is what it was as the job started.

A job the host's termination or hangup ends, `ern run` among them once the runtime has stopped as §8.6 says, ends by that signal where the signal began the end, and with the status of what began it, or of an `Os.exit` since, where the signal cut short an end already begun (§8.6). A signal that comes before the runtime can take signals is §12.4's. A job the host's interrupt ends, at once (§8.6), ends by that signal too: the command shell that started it reports its status as 130, 128 plus the number of `SIGINT`. Where a signal cuts short the end of a run under `ern test`, of a module's tests or of an example, the job ends by that signal.

A job whose keys the host can no longer read, or whose terminal can no longer be written, ends by the hangup's signal, with `--config-dir` or without it (§12.1), which it sends itself once its output is flushed: the command shell that started it reports its status as 129, 128 plus the number of `SIGHUP`. `ern shell` says so as it ends, `the shell ends: its terminal is gone`.

### 11.9 Packages

A *package* is a directory that holds a *manifest*, the file `package.conf`. Its Ernest stands under `src` and is built under `build` (§11.1), and its Erlang stands compiled under `ebin`. Its version is its file `VERSION`, one line that holds a version, `-dev` after it or not (**The manifest**), and ends in a line feed. A `VERSION` longer than 4 KiB is not of that form, and a job reads no more of it. A `VERSION` not of that form gives its package no version. So does one the job cannot read. No job reads the root package's `VERSION` but `ern doc --man`, which names it in a page's footer (§11.4).

A package's C stands in its directory `c_src`, whose Makefile builds it into `priv`. A package that holds a `c_src`, and no `priv` or one that holds no name but those that begin with a dot, holds C that is not built.

```json
{
  "ernest": "0.11.0",
  "packages": [
    {
      "name": "epx",
      "version": "0.2.1",
      "url": "https://example.org/epx/epx-0.2.1.tar.gz",
      "sha256": "<64 hexadecimal digits>"
    }
  ]
}
```

**The manifest.** `package.conf` is JSON, an object of two fields, `ernest` and `packages`. `ernest` is a version, the least release of Ernest the package is written for. `packages` is a list that holds an entry for every package whose modules the package's own modules use, directly or through another package.

An entry has a `name` and a `version`, and may have a `url` and a `sha256`, its archive's address and digest, to which `ern unpack` alone holds an archive (**`ern unpack`**). In the root package's manifest, an entry's version is the one the root package is built with. In a named package's, it is the least version of its package that the named package works with (**The build**).

A name is written as a file's name is (§11.1). The package's namespace is the one §4.2 makes of its name: the package `pixel_map` provides `PixelMap`. A version is three numbers joined by `.`, `0.2.1`, none written with a leading zero. Two versions compare number by number, the first number first.

A `VERSION` may add `-dev` to its version, `0.3.0-dev`, for a package built between two releases, its numbers those of the release it works toward. It compares as its three numbers do, and a job writes it whole, `leaf 0.3.0-dev`. An entry's version and a manifest's `ernest` never hold `-dev`.

Of an entry's other fields, a `url` is an RFC 3986 URI whose scheme is `https`, in either case, and whose host is not empty. A `sha256` is 64 hexadecimal digits, their letters lowercase.

A manifest holds neither the name nor the version of its own package: a package's name is its directory's under `lib`.

A job refuses a manifest that is not JSON, that holds a number, whole or not, too large for the host to read, that gives a field it does not know or one twice, that lacks `ernest`, `packages`, or an entry's `name` or `version`, that gives a field a value not of its form, or that names one package in two entries. It says every fault, a line each, in the order of where each stands. An absent field's fault stands at the end of the object that lacks it. An entry that gives a name an earlier entry gives has a fault at its end too, each such entry one. Faults at the end of one object stand in the order this paragraph names them.

A manifest that is not JSON, or that holds such a number, is one fault. The fault of a manifest that is not JSON has the line and the column where the text stops being JSON, counted as §11.5 counts them: `ern build: package.conf:1:38: is not JSON`. A manifest larger than 1 MiB, of which the job reads no more, is one fault too: `ern build: package.conf: larger than 1 MiB`.

A refusal over a manifest names the job, the file and what is wrong: `ern build: package.conf: two entries name leaf`. A refusal writes a digest whole, which the examples here cut short.

**The root package.** `ern build`, `ern doc`, `ern run`, `ern test`, `ern shell` and `ern unpack` read the manifest of the directory they are started in, where it holds one. That directory is then the job's *root package*, and a package its manifest names is a *named package*. A job started in the installation's package's own directory reads it as such a root package, and `ern build` and `ern unpack` there write it by the rules of any other. Started where there is none, each but `ern unpack` takes the installation's package as its root package where the installation holds one (**The installation's package**), and otherwise has none. `ern unpack` started where there is no manifest is refused, `ern unpack: package.conf: no such file or directory`.

A directory holds a manifest where it holds the name `package.conf`, whatever the name reaches. A manifest the job cannot read is one fault of the manifest's form, refused with the host's reason, `ern build: package.conf: permission denied`. A link to nothing is refused as a path that names nothing is (§11), `ern build: package.conf: no such file or directory`. A job that cannot tell whether the directory holds the name is refused with the host's reason too.

A job given a file or a directory as its argument reads the manifest only where the path, resolved as §11 says, begins with the working directory's segments, and otherwise is as one started where there is none. No job reads a manifest in a directory above the one it is started in. A path that stands in a package the job did not read, or a directory that holds one, is refused by the name `package.conf` alone, and that manifest is not read (§11.1, §11.2). An attached shell reads none: its load path and its named packages are its node's (§11.2).

`ern run`, `ern test` and `ern shell` take `--package-dir dir`. The root package is then `dir`, and not the directory the job is started in. The job reads the manifest of `dir` whatever path it is given, and no other. A `dir` that holds no manifest is refused, `ern run: /opt/chart/package.conf: no such file or directory`.

The examples here are of a job started in its root package. A refusal writes each path of the root package that it names, the manifest and `lib` among them, as §11.5 writes a path, wherever the path stands in its text. So a job started elsewhere under `--package-dir` writes `ern run: /opt/chart/package.conf: epx 0.2.1 is not under /opt/chart/lib; ern unpack puts it there`.

A job given no `--package-dir` is refused where every user may write its root package's directory and the directory has the sticky bit, as `/tmp` has: `ern run: .: may be written by every user`. Every user may write a directory where its mode lets those write it who are neither its owner nor of its group. The directory's owner is not tested. The installation's package is held to no such test (§11).

A named package stands under the root package's `lib` at its name, `lib/epx`, a directory or a link to one. A job that reads the manifest, `ern unpack` aside, refuses a named package that is not there: `ern build: package.conf: epx 0.2.1 is not under lib; ern unpack puts it there`. No job reads a `lib` but the root package's: a named package's own `lib` is passed over.

A job that reads the root package's manifest refuses a running `ern` whose release, the three numbers of its version text (§11.7), is earlier than the release the manifest's `ernest` names: `ern unpack: package.conf: written for ern from 0.9.0, and this is ern 0.8.2`. The line writes the version text whole, `and this is ern 0.11.0-dev`. The test is made wherever the manifest's `ernest` is of its form, whatever the manifest's other faults. A job refused so says no other refusal of its root package. The installation's package is held to no such test.

`ern format` started in a directory that holds a manifest makes the test too, whatever paths it is given, and refused so says nothing of them: `ern format: package.conf: written for ern from 0.17.0, and this is ern 0.16.0`. It refuses a manifest larger than 1 MiB the same way, `ern format: package.conf: larger than 1 MiB`. It reads nothing else of the manifest, and one in which it finds no `ernest` of its form is no refusal.

Where a module does not compile and its package's `ernest` names a release of an earlier major number than the running `ern`'s, `ern build`, `ern doc`, `ern install` and `ern uninstall` write a line of its own that names that release and the running `ern`'s version text whole, after that package's errors and before the lines that say what was left uncompiled or what stays. Every module a job compiles in a root package counts as the root package's, one outside its `src` among them. The installation's package, as a root package, has no such line.

The root package's line names its manifest, `ern build: package.conf: written for ern 0.17.0, and this is ern 1.0.0`. A named or an installed package's line names the package and ends with what the program can do: `ern build: epx 0.6.0 is written for ern 0.15.0, and this is ern 1.0.0; name a later release of epx`, and `ern install: http 0.1.0 is written for ern 0.13.0, and this is ern 1.0.0; install a later release of http`.

A job says its root package's refusals in this order, each group whole: the manifest's form, the directory every user may write, the entries' namespaces (**The namespaces**), the named packages not under `lib`, a path given under `lib` (**The build**), and, in `ern build`, the build's rules. An entry's namespace and its place under `lib` are tested only where the entry is of its form.

A job refuses first what its command line alone shows, an option it does not take, an option's spelling and the count of its arguments among it, and a directory an option names that is not there or is no directory (§11.7). A job that refuses so says no refusal of its root package. A job whose root package is refused says no other refusal of the path it is given, a file that is not there among them.

The applications under a `--libs-dir` (§11.2) are refused after the root package's refusals and those of the file the job is given, its name, its kind and its place among them. An application that an option and a named package both hold (**The load path**) is refused next, before the refusals of the program the file holds, another build's form and a module the load path lacks among them. A job whose root package is refused says no refusal of its `--libs-dir`.

In single-file mode `ern build` refuses the file it is given before it builds a named package: a path that names nothing, one that is no regular file, a name that does not end in `.ern`, and a path that breaks §11.1's rule of its shape. Where it refuses the file, it builds no named package.

In directory mode (§11.1), a directory named `lib` that stands beside a `package.conf` is passed over, as a name that begins with a dot is, by every job that walks a directory, `ern format` among them.

**The installation's package.** An installation of Ernest holds a package beneath its prefix in `lib/ernest/build/package`, the *installation's package*: a manifest and a `lib`, and nothing else of a package's. The first `ern install` makes it, and `ern install` and `ern uninstall` write it (**`ern install` and `ern uninstall`**), as do `ern build` and `ern unpack` started in its directory (**The root package**); an Ernest installed over the installation, as `make install` does, removes each package's `build`. `make install` names the packages it keeps on one line, each by its name and the first line of its `VERSION`, or by its name alone where it holds no `VERSION`: `kept: epx 0.3.0, http 0.1.0; ern install builds them`. The installation's package's manifest names each installed package at the version installed, and its `ernest` names the release of the `ern` that last wrote it. The repository's own build (§11.7) holds none.

A job that takes the installation's package as its root package, started where there is no manifest (**The root package**), builds no named package and holds none of the build's rules (**The build**): it reads the named packages' builds as they stand, as `ern doc` reads those of any root package. Its refusal of a named package not under `lib` ends `; ern install puts it there`, `ern run: /usr/local/lib/ernest/build/package/package.conf: epx 0.3.0 is not under /usr/local/lib/ernest/build/package/lib; ern install puts it there`, and its refusal of a path given under `lib` ends `which ern install builds`.

Where the root package is the installation's, and a refusal of a module found nowhere, §11.5's, the shell's or a run's (§11.2), names one at or under the namespace of a named package whose `build` is not there, the refusal gains an ending: `main.ern:2:16: [unknown-module] no module Epx under the source root or on the load path; epx 0.3.0 is installed and not built; ern install builds it`. Where the root package is not the installation's, that ending is `; epx 0.2.1 is under lib and not built; ern build builds it`.

Where the root package is not the installation's, and such a refusal names one at or under the namespace of a package that the installation's manifest names and the root package's does not, the refusal gains an ending, with the version that entry names: `src/first.ern:4:13: [unknown-module] no module Matrix under the source root or on the load path; matrix 0.4.0 is installed, and a package reads only what package.conf names`. The job reads the installation's manifest for this ending alone. Where the root package's own source root or build root holds the namespace, the refusal has no such ending.

**The load path.** The build of each named package, `lib/epx/build`, stands on the job's load path, in the manifest's order (§11.1, §11.2). Under `ern run`, `ern test` and `ern shell` its `ebin` stands there too, `lib/epx/ebin`, as an application's does (§11.2). The host takes the package's name for the application's, and finds the package's `priv` beside that `ebin`. A named package's `build` or `ebin` that is not there adds nothing. A directory that an option names too, by a path that resolves to the same one (§11), stands on the load path once, at the option's place.

An option's directory holds the application §11.2 gives it, the root package's own `ebin` aside (below). A named package holds the application of its own name where `lib/epx/ebin` is there.

`ern run`, `ern test` and `ern shell` refuse a job where an option's directory and a named package hold one application and are not one directory of the load path: `ern run: erl/epx, under --libs-dir, and the named package lib/epx both hold the application epx, and the host loads one; leave out --libs-dir erl, or take epx out of it`. A `--load-path` directory is named `erl/epx/ebin, which --load-path names,`, and its refusal ends `; leave out --load-path erl/epx/ebin`. A directory that two options add has no such ending. A package of the installation's is named as `the installed package`. Where several are held so, the refusal names the first by the options' order.

Under `ern run`, `ern test` and `ern shell` the root package's own `ebin` stands on the load path too, at the place §11.2 gives it: a `.beam` of the root package's is found before a named package's of the same name, and no job checks for one. The host takes the root package's directory's name, up to its first `-`, for the application's, and finds `priv` beside the `ebin` by it. Where an option's directory holds that application too, the host finds it there, and its `priv`. Where a named package that has an `ebin` has that name, the application is the named package's, and the root package's `ebin` holds none.

A root package's `ebin` that is not there adds nothing, and one an option names too stands once, at the option's place. The manifest does not put the root package's own `build` on the load path; §11.1 and §11.2 place it, as they place any directory.

No job compiles a package's Erlang or its C. No job but `ern run`, `ern test` and `ern shell` runs code of a package. A package's `ebin` and `priv` stand as they were built, and no job checks that the host can load what they hold. A call that reaches a module or native code the host cannot load faults as §12.3 says.

**The namespaces.** A job that reads a manifest refuses an entry whose namespace is one §4.2 takes or one a library of the toolchain's own provides (Appendix G): `ern run: package.conf: the entry for io names Io, which no package may take`, and `ern run: package.conf: the entry for json names Json, which a library of the toolchain's own provides`.

A named package's namespace, and every namespace under it, is found under that package's build alone, and in the package's own build under its `src` too. A compiled module at one of them under any other root of the load path, found where a job looks for a module or read at a node's start under `--config-dir` (§8.7), is refused as a `.erc` found at a module's path that holds another module is (§11.1, §11.2), in the words of the build's refusal below at the file found: `ern run: /home/ada/src/leaf/build/leaf.erc: Leaf is the package leaf's, which package.conf names; give leaf another name`. The package's build provides no other namespace, wherever it stands on the load path, and a compiled module given there at another namespace is refused (§11.2).

Where a compiled module refused so stands under a root that only a `--load-path` puts on the load path, the refusal first names leaving that option out, the root written as §11.5 writes a path: `ern run: /home/ada/src/leaf/build/leaf.erc: Leaf is the package leaf's, which package.conf names; leave out --load-path /home/ada/src/leaf/build, or give leaf another name`. Where the root package is the installation's, the refusal that names the option ends `; leave out --load-path /home/ada/src/epx/build, give epx another name, or start the job in a directory that holds a package.conf`.

A build removes such a compiled module that is stale (§11.1), in directory mode or given one file, says so as it says each stale `.erc` it removes, and finds the module in the roots after it; `ern doc`, which removes no `.erc` (§11.4), passes over it.

A module outside the named packages is one whose source lies under no named package's `src`. A job that compiles one, `ern build`, `ern doc` and the shell's `:load`, refuses it at a named package's namespace or under it, and fails that file alone, as a module that does not compile fails (§11.1): `src/leaf.ern: Leaf is the package leaf's, which package.conf names; give leaf another name`, the part of the path to rename named as §11.1 names it. Where the root package is the installation's, the refusal names both ways out: `util.ern: Util is the package util's, which /usr/local/lib/ernest/build/package/package.conf names; give util another name, or start the job in a directory that holds a package.conf`. `:load` of a module the package's build holds loads that module and compiles no such file, and `:reload` passes one over (§11.2).

**The build.** `ern build` reads the named packages' manifests, and holds the manifests to each other before it compiles. Of the other jobs that read a root package's manifest, `ern unpack` alone reads a named package's (**`ern unpack`**). `ern build` refuses the build where one of these rules is broken, and says every rule broken before anything compiles, a line each. Each entry's lines come first, in the order of the root package's entries: its manifest's form first, then this list's rules in its order, a module's by its path. Each cycle's line comes last.

- A named package holds a manifest and a `VERSION` of its form: `ern build: package.conf: lib/leaf holds no package.conf`, `ern build: package.conf: lib/leaf holds no VERSION`, and `ern build: package.conf: lib/leaf/VERSION is not one line that holds a version`. Its `VERSION` says its entry's version: `ern build: package.conf: the entry for leaf says 1.2.0, and lib/leaf holds 1.3.0; remove it, and ern unpack puts 1.2.0 there`. Where `lib/leaf` is a link, the text ends `; change the entry to 1.3.0 to build the link`. A `VERSION` not of its form is held to no entry's version.
- The running `ern` is of the release a named package's `ernest` names or of a later one, as the root package's is tested (**The root package**): `ern build: package.conf: leaf 1.2.0 is written for ern from 0.11.0, and this is ern 0.10.2`.
- The root package's `ernest` names the latest release that a named package's `ernest` names, or a later one. One line says so, naming the first named package of that release in the manifest's order: `ern build: package.conf: written for ern from 0.15.0, and matrix 0.4.0 from 0.16.0; write "ernest": "0.16.0"`. The rule is made where the rule above passes and the root package's `ernest` is of its form. It is not made where the root package is the installation's.
- For each entry of a named package's manifest, the root package's manifest holds an entry of that name whose version is that entry's or a later one: `ern build: package.conf: mid 0.4.0 needs leaf from 1.3.0, and the entry for leaf says 1.2.0`, and `ern build: package.conf: mid 0.4.0 needs codec from 1.1.0, and no entry names codec`. The line ends with the entry to write, the named package's own, `; add {"name": "codec", "version": "1.1.0", "url": "https://example.org/codec/codec-1.1.0.tar.gz", "sha256": "71be…"}`, or, where the root package's manifest holds an entry of that name, `; write {"name": "leaf", "version": "1.3.0"} in its place`. Where several lines are of one package needed, the first that names its latest version alone has that ending. Where the root package's entry of that name is not of its form, the rule says nothing of it.
- Every module under a named package's `src` stands at the namespace of the package's name or under it, `Epx` and `Epx.Window` for `epx`: `ern build: lib/leaf/src/util.ern: the package leaf provides Leaf and what stands under it`. A module is found as directory mode finds one (§11.1), its namespace is its path's, and no source is read: a `.ern` the job cannot read is held to the rule as any other.
- The named packages hold no cycle, each with the packages its manifest names: `ern build: package.conf: a cycle among the packages: mid, leaf`. A cycle is the named packages under `lib` that each reach themselves and each other through the packages their manifests name. Its line names them in the order of the root package's entries, and the cycles stand in the order of their first packages.

The rule of a package's modules tests no namespace of a path that breaks §11.1's rule of its shape. Such a path fails where the package is built. A `src` that cannot be walked is refused in the words directory mode has for it (§11.1), in the place of the package's modules. A `src` that is there and reaches no directory, a file or a link to nothing among them, is refused in the same place, `ern build: lib/leaf/src: not a directory`. A named package whose directory does not hold the name `src` has no module: its build compiles nothing, writes nothing and removes nothing, and `--verbose` names no root of it.

The rules are held of each named package that stands under `lib`. Its manifest is read as the root package's is, and a fault of its form names its file: `ern build: lib/leaf/package.conf: two entries name codec`. A manifest with such a fault is held to the rules in what it holds of its form, its `ernest` and each entry of its form. The namespace of a named package's entry is not tested. A rule's line names a named package by its name and its entry's version, `leaf 1.2.0`, and in `ern install` and `ern uninstall` by the version its `VERSION` holds, `leaf 1.2.0-dev`. Any other line that names a package under `lib` with a version writes the version its `VERSION` holds.

An entry whose package no module depends on is accepted.

`ern build` then builds each named package, whatever file or directory it builds, compiling its `src` into its `build` as it compiles a directory (§11.1), after the packages its manifest names and otherwise in the root package's order.

`ern build` refuses a path it is given that is the root package's `lib`, a named package's directory, or a path under one, and `ern doc` refuses each but a `.erc`: `ern build: lib/epx/src/epx.ern is the package epx's, which ern build builds`, and `ern build: lib holds the named packages, which ern build builds`. A path under `lib` and under no named package's directory is refused as `lib` is. Each job refuses its `--build-root` there the same way, after the paths it is given. `ern doc` given a named package's `.erc` reads it as it reads any (§11.4).

A path is under a directory, in this section, where its segments, resolved as §11 says, begin with the directory's: `lib/epx/src/epx.ern` is under `lib/epx` for a named package that is a link as for one that is a directory. No link is followed: a path that reaches the same file by other segments is under neither `lib` nor a named package's directory.

The load path of a named package's build is the standard library, the builds of the packages its own manifest names, each under the root package's `lib`, and the builds of the toolchain's libraries. Under `--emit-erl` the named packages are built as without it, and the root package's modules are written as `.erl`. `--verbose` speaks of the named packages' builds as of the root package's, each package's source root and build root first, and of them all before the root package's modules. `ern doc` builds no named package, and reads their builds as they stand.

A module of a package that does not compile fails as §11.1 says: a module that depends on it, of a named package or of the root package, is not compiled, and every failure is reported.

**Versions.** A version of a package from 1.0.0 on keeps every name that a version from 1.0.0 on before it exports, at its type and with what it does. A type that a program can match keeps its constructors and gains none, and each constructor keeps its fields and gains none. A version that breaks this is a version of a package of another name. A version before 1.0.0 promises nothing. A program's version promises what the program's own documents say, and nothing of the names its modules export. No job checks the promise.

A release of Ernest that refuses a program the last one accepted, or changes what it does, steps the major number. One that mends a defect to do as this report says does not. So a new module of the standard library or of a library (Appendix G) steps it, and a new constructor of a type of theirs that a program can match. A new function does not. Each minor release stands on a floor of its own (§8.7), and each release builds a program again (§11).

**`ern unpack`.** `ern unpack [--download] [--verbose]` takes no argument, and reads no network without `--download`. It says nothing but its refusals, a link it removed, what it downloads and adds (below), what it finds of a package's C and of two entries that differ (below) and, under `--verbose`, a line on standard error for each named package: `unpacked lib/leaf-1.2.0.tar.gz as lib/leaf` for one it unpacked, and `lib/epx stands at 0.2.1` for one that stood at its entry's version. For each named package that does not stand under `lib` at its entry's version, by its `VERSION`, it unpacks the package's archive there, in the manifest's order.

Where the manifest names a package and the directory holds no `lib`, the job makes `lib` first. Where it cannot, it is refused with the host's reason and does nothing more: `ern unpack: lib: permission denied`. A `lib` that is a link, or that is there and is no directory, is refused before the job locks or writes anything, and the job does nothing more: `ern unpack: lib is a link, which ern unpack does not follow`, and `ern unpack: lib is no directory; remove it, and ern unpack makes lib`. A `lib` the job cannot write into is refused at its lock where `lib/.unpack` is not there, `ern unpack: lib/.unpack: permission denied`, and otherwise at each entry it must unpack, as a write that fails is; a `lib` it cannot read is refused at each such entry, `ern unpack: lib: permission denied`.

An entry the job refuses stops no other, and the job says every refusal of its run. An entry whose namespace is refused (**The namespaces**) ends the job before it unpacks any. The job says its lines first, in the manifest's order, and then its refusals, in the manifest's order, those of a write that failed last.

It reads the archive from `lib`, under the entry's name, `-`, its version and `.tar.gz`: `lib/epx-0.2.1.tar.gz`. The archive is a tar archive compressed by gzip, read as the host's `erl_tar` reads one. Its members all stand in one directory, named as the archive is without `.tar.gz`, `epx-0.2.1`. That directory is a package whose `VERSION` says the entry's version.

A member's name is that directory's name, alone or with segments after it, joined by `/`, none `..`. An empty segment and a `.` name nothing, wherever they stand in a name. A directory a member stands in need not be a member, and the archive holds it all the same. Members are written in the archive's order, so where two have one name the last stands. Each file has its member's mode until the job sets its own (below). Where the earlier keeps the later from being written, the entry is refused as a write that fails is: a directory before a file of its name, a file before a member under it, or a file whose member's mode keeps its owner from writing it.

A file or a directory whose own name begins with a dot is unpacked as any other, `leaf-1.0.0/ebin/.gitignore`. A member that is the directory's `build` or stands under it is not unpacked, a file of that name among them. A member's `build` or `ebin` is that name in any case of its letters: `BUILD` is not unpacked, and a `.beam` under `EBIN` is held to the refusals of `ebin`'s (below).

A member is a directory or a regular file, tar's contiguous file among them. An archive that holds a symbolic link, a hard link, a named pipe, a device or a sparse file is refused. A member of a kind the host does not know is passed over, whatever its name, a pax global header among them, which `git archive` writes.

The job checks the archive's SHA-256 against the entry's, and an archive that fails the check is read no further. It unpacks the bytes it checked, the archive's directory as `lib/epx`, inflating them a piece at a time and writing each file as it inflates it, and holds no file whole in memory but the `VERSION`, of which it reads at most 4 KiB. Each directory and each file is left with the permission bits the host's mask leaves it (Appendix E.17). A file whose member's mode lets its owner run it may be run by whoever may read it, and nothing else of a member's mode is kept. A file whose mode the host refuses to change keeps its mode, and the job says nothing of it.

A link at `lib/epx` is removed, and not followed, once the archive has passed every check, and the job says so on standard error, with `--verbose` or without, before the package's own line, `removed the link lib/epx`; a refused archive leaves it.

Anything else there, a directory of another version or of none among it, is refused and left as it is:

- `ern unpack: package.conf: the entry for epx says 0.2.1, and lib/epx holds 0.2.0; remove it, and ern unpack puts 0.2.1 there`;
- `ern unpack: package.conf: the entry for epx says 0.2.1, and lib/epx holds no VERSION; remove it, and ern unpack puts 0.2.1 there`;
- `ern unpack: package.conf: the entry for epx says 0.2.1, and lib/epx/VERSION is not one line that holds a version; remove it, and ern unpack puts 0.2.1 there`;
- `ern unpack: package.conf: the entry for epx says 0.2.1, and lib/epx is no directory; remove it, and ern unpack puts 0.2.1 there`.

The archive stays where it is.

Once it has unpacked what it can, the job holds each named package that stands under `lib` at its entry's version to the build's rule of a named package's entries (**The build**). It says each line of that rule as a refusal, in the build's words, after its others: `ern unpack: package.conf: mid 0.4.0 needs codec from 1.1.0, and no entry names codec; add {"name": "codec", "version": "1.1.0"}`. Of any other fault of a named package's manifest it says nothing.

The job says a line for each of those packages that holds C that is not built, with the command that builds it: `ern unpack: lib/epx holds C that is not built; make -C lib/epx/c_src builds it`.

It compares each entry of their manifests with the root package's entry of the same name. Where the two have a `url` each, and the owners of the two differ, it says so: `ern unpack: mid 0.4.0 takes http from github.com/ada, and package.conf from github.com/bob`. A `url`'s owner is its host and, where its path has more than one segment, the first of them, in either case of their letters. Where no owners are found to differ, the two name one version and their `sha256`s differ, it says that: `ern unpack: mid 0.4.0 names another archive of leaf 1.3.0 than package.conf does`.

These lines are no refusals. They stand before the job's refusals, the lines on C first, each kind in the manifest's order, and leave its status as it is.

Given `--download`, the job downloads the archive of each named package that stands neither under `lib` at its entry's version nor in `lib` as an archive, from its entry's `url`, before it unpacks any. It says so as each begins: `ern unpack: downloading https://example.org/epx/epx-0.2.1.tar.gz`.

Where a named package's manifest, under `lib` or in its archive, names a package that no entry of the root package's names, the job takes the entry of the latest version so named, downloads its archive too, and goes on until no entry is missing. It then adds those entries last in `packages`, all in one write, before it unpacks any package, and says a line for each, `ern unpack: package.conf: added http 0.6.0, which ernest_httpd 1.0.0 needs`. It changes nothing else in the file. An archive of a version that gave way to a later one stays in `lib`.

Where it has refused anything by then, it adds no entry. It refuses to choose between two entries whose owners differ, `ern unpack: package.conf: mid 0.4.0 takes http from github.com/ada, and foo 0.1.0 from github.com/bob; add the entry of the one to use`, or that name one version with two `sha256`s, `ern unpack: package.conf: mid 0.4.0 names another archive of leaf 1.3.0 than foo 0.1.0 does; add the entry of the one to use`. An entry without a `url` or a `sha256` is neither downloaded nor added, and is refused as without the option. A manifest that changed as the job worked is refused, `ern unpack: package.conf: changed as ern unpack worked, so no entry is added; run it again`.

An archive the job downloads stands in `lib` only once it is whole, its SHA-256 is the entry's and the job refuses nothing that it holds, but for a `.beam` that another named package holds too. Until then a refusal names its `url` in place of its path: `ern unpack: https://example.org/leaf/leaf-1.1.0.tar.gz: holds leaf-1.1.0, and no leaf-1.2.0`. A download that fails is refused with the reason, `ern unpack: https://example.org/epx/epx-0.2.1.tar.gz: 404 Not Found`, and stops no other.

The job reads `https` alone, a redirect's address among it, and follows 20 redirects at most. It holds the server's certificate to the host's authorities. It goes through the proxy that the environment's `https_proxy` names, but for the hosts of `no_proxy`, and refuses one whose address is not `http`. It waits as long as the server takes. Where Erlang/OTP was installed without `inets`, the job refuses each download: `ern unpack: https://example.org/epx/epx-0.2.1.tar.gz: this Erlang/OTP has no inets, which --download needs`.

The job holds `lib/.unpack` locked while it works, as a node holds `ernest.pid` (§12.5), making the file where it is absent and leaving it at its end. A second run waits for the lock. `ern install` and `ern uninstall` hold the installation's package's `lib/.unpack` so, for the whole of their work. A link at `lib/.unpack` is refused, with the host's reason, as one at `ernest.pid` is (§11.2).

The job unpacks into `lib/.epx-0.2.1.private`, which no other user may reach, sets each file's mode there, moves the package to `lib/.epx-0.2.1` and renames it `lib/epx`. Where the host refuses to close the first of those directories to other users, the entry is refused as a write that fails is. A job that ends as it unpacks leaves `lib/epx` as it was, as the archive holds it, or absent where a link stood, and never with part of an archive. What the machine's own end leaves there is the file system's (§11). A run that unpacks a package first removes whatever a run left beside `lib/epx`, each name in `lib` that begins with `.epx-`, a link removed and not followed.

The job refuses an entry it must unpack that has no `sha256`, and gives the archive's SHA-256 where the archive is there: `ern unpack: package.conf: the entry for leaf has no sha256; lib/leaf-1.2.0.tar.gz has 71be…`. It refuses a named package whose archive is not there, in one line that says where to put it and, where the entry has a `url`, what to download: `ern unpack: package.conf: epx 0.2.1 is not under lib; download https://example.org/epx/epx-0.2.1.tar.gz to lib/epx-0.2.1.tar.gz, or run ern unpack --download`, and `ern unpack: package.conf: leaf 1.2.0 is not under lib; put leaf-1.2.0.tar.gz in lib`.

It refuses an archive whose SHA-256 is not the entry's, `ern unpack: lib/leaf-1.2.0.tar.gz: its sha256 is 71be…, and the entry for leaf says 9f2c…`. It refuses one that holds no manifest or no `VERSION`, `ern unpack: lib/leaf-1.2.0.tar.gz: holds no package.conf`, one whose `VERSION` is not of its form, `ern unpack: lib/leaf-1.2.0.tar.gz: leaf-1.2.0/VERSION is not one line that holds a version`, and one whose `VERSION` says another version, `ern unpack: lib/leaf-1.2.0.tar.gz: holds leaf 1.3.0, and the entry for leaf says 1.2.0`. An archive whose `VERSION` says `1.2.0-dev` is refused the same way.

It refuses an archive the host cannot read with the host's reason, one that holds a name that is not UTF-8 among them: `ern unpack: lib/leaf-1.2.0.tar.gz: Unexpected end of file`. It refuses so an archive that holds a name longer than 4,096 bytes, `file name too long`, and one whose pax records and names too long for a header come to more than 4 MiB together, `file too large`. A path the job cannot write is refused with the host's reason, `ern unpack: lib/.leaf-1.2.0.private: no space left on device`, the directory named where the host does not say which file of it failed.

It refuses one with a member of another kind, `ern unpack: lib/leaf-1.2.0.tar.gz: leaf-1.2.0/fifo is neither a directory nor a regular file`, and one with a name that breaks the rule above, `ern unpack: lib/leaf-1.2.0.tar.gz: other-1.0/x stands outside leaf-1.2.0`, and `ern unpack: lib/leaf-1.2.0.tar.gz: leaf-1.2.0/a/../b is no member's name`, a line for each such member, in the archive's order. Where no member stands in the package's directory, it says so in one line, with the first segment of the first name that is a member's, and refuses nothing else of the archive: `ern unpack: lib/leaf-1.2.0.tar.gz: holds other-1.0, and no leaf-1.2.0`.

It refuses an archive whose `ebin` holds a `.beam` of a name that another named package's `ebin` holds, that of its archive where the package does not stand at its entry's version, and that under `lib` where it does: `ern unpack: lib/leaf-1.2.0.tar.gz: util.beam is mid's too, and the host loads one`. It refuses one whose `ebin` holds a `.beam` named as a module of the host's own or of the toolchain's, which §11.2 finds first, `ern unpack: lib/leaf-1.2.0.tar.gz: lists.beam is the host's own module, which is found first`, or named as a unit is, `ern@` and a path (§11.1), `ern unpack: lib/leaf-1.2.0.tar.gz: ern@leaf.beam is named as a unit is`. A named package that stands at its entry's version, one linked by hand among them, is held to none of these refusals.

Nothing of a refused archive is unpacked.

**`ern install` and `ern uninstall`.** `ern install [--verbose] [dir | name-version.tar.gz]` enters a package into the installation's package, from the package's directory or its archive, and `ern uninstall [--verbose] name` takes the package of that name out. Neither reads a network or the manifest of the directory it is started in. Each writes its lines on standard error, and says nothing but:

- its refusals;
- the build's errors;
- each stale `.erc` the build removed (§11.1);
- the last lines of a job whose build did not pass or whose page is refused (below);
- a line for each file at the top of a package's directory that it left out (below);
- the line of a package replaced (below);
- a line for a package that holds C that is not built (below);
- the line of `ern install` with no argument that says which packages are installed (below).

Under `--verbose` it writes what `ern build` writes of the build below (§11.1), a line for each manual page it writes or removes (below), and a line for the package, `installed epx 0.3.0 as /usr/local/lib/ernest/build/package/lib/epx` or `uninstalled epx 0.3.0`.

`ern install` given a word that begins with `https://` or `http://`, the scheme in either case, refuses it as it was given, before it looks at the installation: `ern install: https://example.org/epx/epx-0.3.0.tar.gz: ern install reads no network; download the archive and name the file`.

The repository's own build refuses `ern install`: `ern install: this ern runs from its checkout, which holds no package; make install PREFIX=dir installs one that does`.

Before it writes anything, each job refuses an installation's package it cannot write, or, where there is none, the directory it would make it in, with the host's reason and who may: `ern install: /usr/local/lib/ernest/build/package: permission denied; run ern install as a user who may write there`. On a file system mounted read-only the reason is the host's alone, `ern install: /usr/local/lib/ernest/build/package: read-only file system`. It refuses so a `share/man/man3` beneath the prefix that it cannot write, which it writes too (below), or, where there is none, the nearest directory above it that is there. It then holds the lock (**`ern unpack`**). `ern install` with no argument is refused so only where a package's `build` is not there (below).

Every user may read each directory and file it writes, and its owner alone may write it. Every user may run a file that its owner may run. Both hold whatever the host's mask. A directory or file whose mode the host refuses to change keeps its mode, and so do the entries of a directory the host refuses to list. The job says nothing of either. The directory no other user may reach, in which the job writes a package first, is the exception (**`ern unpack`**).

`ern install` given a path that reaches a directory takes a package's directory, which holds `package.conf`, `VERSION` and `src`: `ern install: /home/ada/src/epx: holds no VERSION`. Its version is its `VERSION`'s, `ern install: /home/ada/src/epx/VERSION is not one line that holds a version`. Its name is the one namespace at the top of `src`, a module `src/epx.ern` or a directory `src/epx` that holds one, each found as directory mode finds a module and held to its rule of a path's shape (§11.1): `ern install: /home/ada/src/epx/src holds no module`, and `ern install: /home/ada/src/epx/src holds Epx and Util at its top, and a package provides one namespace and what stands under it`. A name an entry may not give is refused as the entry is (**The namespaces**), in the two jobs' words: `ern install: /home/ada/src/json/src: the package json names Json, which a library of the toolchain's own provides`.

The job copies `src`, the regular files at the directory's top, `ebin` and `priv` where the directory holds them, and `c_src` where it holds C that is not built, into the installation's package's `lib` under a name that begins with `.epx-`. It renames the copy `lib/epx` once whole, as `ern unpack` writes a package. The files at the top are `package.conf` and `VERSION`, each copied whatever its mode, and any other the package keeps there that every user may read, its license and its notices among them, but one named `build`, in any case of its letters, where the installation builds the package. Once the change stands, the job names each of those others that it left out since not every user may read it, `ern install: /home/ada/src/epx/LICENSE is left out, since not every user may read it`.

The job copies each file as the host copies one, holding none whole in memory, and a hard link as the file it names. The copy passes over a name that begins with a dot, and any other entry at the directory's top. Beneath the top it holds directories and regular files alone, as an archive does, a link or any other entry refused as the job lists it: `ern install: /home/ada/src/epx/priv/libx.so is neither a directory nor a regular file`. A `src`, an `ebin`, a `priv` or a `c_src` to copy at the top that is a link or any other entry but a directory or a regular file is refused so, and one that is a regular file as no directory, `ern install: /home/ada/src/epx/ebin: not a directory`.

A directory the job copies that not every user may read and enter, and a file beneath the top that not every user may read, are refused as the job lists them: `ern install: /home/ada/src/epx/priv/key.pem may not be read by every user`, and `ern install: /home/ada/src/epx/priv may not be read and entered by every user`. Its last line then names the command that opens them, with each entry at the directory's top that is refused or holds one that is: `ern install: chmod -R go+rX /home/ada/src/epx/priv lets every user read everything there`. The directory given is not tested, nor any above it. An entry changed between the listing and the copy is copied as it then stands, a link followed, so whoever may write the directory while the job runs decides what is installed.

A `package.conf` or a `VERSION` that is neither a directory nor a regular file is refused in one line, as such a file beneath the top is: `ern install: /home/ada/src/epx/VERSION is neither a directory nor a regular file`. One the job cannot read is refused with the host's reason alone, `ern install: /home/ada/src/epx/VERSION: permission denied`. A `VERSION` that is a directory is refused as one not of its form. A `package.conf` that is a directory is refused before anything is copied, as §11 refuses a path to read that is no regular file: `ern install: /home/ada/src/epx/package.conf: is no regular file`. The entry the job writes into the installation's manifest names the package and its version, without `-dev`, and holds no `url` and no `sha256`.

`ern install` given any other path takes a package's archive, named as `ern unpack` reads one, `epx-0.3.0.tar.gz` for `epx` at 0.3.0: `ern install: epx.tgz is not named name-version.tar.gz, as a package's archive is`. The job copies the archive into the installation's package's `lib` and unpacks it there by `ern unpack`'s rules but the digest's, each refusal naming the archive given: `ern install: epx-0.3.0.tar.gz: holds no package.conf`, and `ern install: epx-0.3.0.tar.gz: holds epx 0.4.0, and its name says 0.3.0`. The entry it writes holds the archive's SHA-256.

Either way, the job holds the package's `ebin` to `ern unpack`'s tests of an archive's, against every other installed package, `ern install: /home/ada/src/epx: util.beam is mid's too, and the host loads one`. A directory whose `src` gives no name is refused for that, and its `ebin` is not tested against the other packages'. The job removes first what a run left beside `lib/epx`, as `ern unpack` does. It writes the entry into the installation's manifest in place of one of that name, and keeps the directory, the archive and the entry that stood there aside, under a name that begins with `.epx-`, until the build has passed or the change stands.

The job then builds the installation's packages, the installation's package as the root package, as `ern build` builds a root package's named packages (**The build**), a package no longer current compiled again (§11.1).

The job says the build's refusals in the two jobs' words, which name no manifest and speak of what is installed: `ern install: foo 0.1.0 needs epx from 0.3.0, and no epx is installed; ern install puts it there`, and `ern install: foo 0.1.0 needs epx from 0.4.0, and epx 0.3.0 is installed; ern install puts a later one there`. Where the entry of the package that needs it has a `url`, the line ends with what to download in place of that: `; download https://example.org/epx/epx-0.4.0.tar.gz, and ern install puts it there`. Where the package entered is the one too early, the line says what stays: `ern install: foo 0.1.0 needs epx from 0.3.0, and the installed epx 0.3.0 stays`.

A package other than the one entered that is written for a later release than the running `ern` is refused with the command that removes it: `ern install: leaf 1.0.0 is written for ern from 0.15.0, and this is ern 0.14.2; ern uninstall leaf`. So is one that is not under the installation's `lib`: `ern install: zeta 0.3.0 is not under /usr/local/lib/ernest/build/package/lib; ern uninstall zeta`. Any other is the build's, without its manifest.

A fault of the package's own manifest and an error of its source name the file under the directory given, as §11.5 writes a file: `epx/src/epx.ern:5:25`. Of an archive they name the file in the installation's package, which the job removes where it fails.

A package depends on the one entered where its manifest names it, or names a package that depends on it. The job puts its change back where a module of the package entered fails or is left uncompiled, where a module of a package that depends on it fails, and where the build refuses. Otherwise the change stands. The refusals of a build that refuses are the job's last lines. To put the change back, it removes what it wrote, puts back what it kept aside and builds again, saying nothing of that build, so that the installation's package stands as it stood.

Where a module failed, the job's last lines say what does not build, in the order the build took the packages. A package one of whose own modules failed has a line, and so does the package entered where its modules were left uncompiled. A package whose modules were only left uncompiled for another package's failure (§11.1) has none:

- `ern install: epx 0.4.0 does not build, and the installed epx 0.3.0 stays`, or `and no epx is installed` where none stood;
- for a package that depends on it, `ern install: foo 0.1.0 does not build over epx 0.4.0, and the installed epx 0.3.0 stays; ern uninstall foo first`;
- for a package that does not depend on it, the line `ern install` with no argument gives it (below), `ern install: bar 0.2.0 does not build; ern uninstall bar, or ern install a version that does`.

Where the change stands though the build did not pass, the job's status is 1 (§11.8). After those lines its last line is `ern install: epx 0.4.0 is installed`, or, after a refused page, the line given below.

Where `ern install` enters a package in place of another version of it, `0.3.0` and `0.3.0-dev` being two, and the change stands, its last line names that version, `ern install: epx 0.3.0 is installed in place of 0.4.0`. Where the version is the same and a file outside `build` is new, gone or of another content, the line is `ern install: epx 0.3.0 is installed in place of another 0.3.0`. After a refused page the line given below names it so too.

`ern install` with no argument builds the installation's packages, a package whose `build` is not there among them, with nothing to put back. Where the installation holds none, it does nothing and says so, with status 0: `ern install: no package is installed; ern install dir installs one`.

Where it holds some and its build does not refuse, the job's last line names each, with the version its `VERSION` holds, in order by name: `ern install: epx 0.7.0, libsodium 0.2.0 and matrix 0.4.0 are installed`, two as `ern install: epx 0.7.0 and libsodium 0.2.0 are installed`, and one as `ern install: epx 0.7.0 is installed`. A package that does not build stands as it is, and its line says so: `ern install: foo 0.1.0 does not build; ern uninstall foo, or ern install a version that does`. Where the build refuses, its refusals are the job's last lines.

`ern install` says a line for each installed package that holds C that is not built, in order by name, before its last line: `ern install: /usr/local/lib/ernest/build/package/lib/epx holds C that is not built; make -C /usr/local/lib/ernest/build/package/lib/epx/c_src builds it`. It says none where its change does not stand or the build refuses.

Where the job may not write what it would write, and each package has its `build`, `ern install` with no argument builds nothing and writes nothing. It holds no lock, and says the lines of C that is not built and the line that names the packages, with status 0.

`ern uninstall name` takes the package out, its directory, its archive and its entry. It refuses a name the installation's package does not name, `ern uninstall: no epx is installed`, and, before anything is removed, a package another installed package needs, a line for each that needs it: `ern uninstall: mid 1.0.0 needs leaf; ern uninstall mid first`.

`ern uninstall` then builds the packages as `ern install` does, with nothing in the package's place. Where the build refuses or a module fails, the package stays out, and the job's status is 1 (§11.8). The job then says the build's refusals, or a line for each package that does not build, as `ern install` does, `ern uninstall: bar 0.2.0 does not build; ern uninstall bar, or ern install a version that does`. After them its last line is `ern uninstall: epx 0.3.0 is uninstalled`, or, after a refused page, the line given below.

Once its build has passed, each job writes the manual page of each module of the installed packages into `share/man/man3` beneath the prefix, where `man` finds Ernest's own: `share/man/man3/Ernest.Epx.3ern`. A page is named, laid out and written as `ern doc --man` writes a directory's (§11.4), from the package's build, and names its module's source from the package's directory, `src/epx.ern`. Where its build fails, `ern install` with no argument writes the page of each module that compiled, and so does a job whose change stands. Each job then removes there each page at the namespace of a package it entered or took out, or under it, whose module the installation does not hold.

Under `--verbose` each page written or removed is a line, `wrote /usr/local/share/man/man3/Ernest.Epx.3ern` or `removed /usr/local/share/man/man3/Ernest.Epx.Gone.3ern`, before the package's. A page the job cannot write or remove is refused with the host's reason, and what the build left stands. Before the refusal the job removes the pages it is to remove and, under `--verbose`, says the package's line. After the refusal `ern install` says that the package is installed, `ern install: epx 0.3.0 is installed; ern install writes its pages`, and `ern uninstall` that it is uninstalled, `ern uninstall: epx 0.3.0 is uninstalled; ern install writes the pages`.

An install or an uninstall that runs to its end leaves the installation's package whole. Two started at once run one after the other. While one runs, a job that reads the installation's package may be refused for a moment, between a package standing in `lib` and the packages that use it being compiled again. One that is ended as it works leaves what it had written, and the entry and the directory may then say two versions, which an install of that package puts right. A node that runs meanwhile keeps the modules it read at its start: where it spawns on a peer a definition of a package replaced since, the spawn fails with `Other` (§11.1).

## Appendix I. Error Codes

The error codes of §11.5, each with the sections whose rules it names, ordered by its first section and then by code.

| Error code | Section |
|---|---|
| `control-character` | §2.1 |
| `illegal-character` | §2.1 |
| `invalid-utf8` | §2.1 |
| `detached-doc-block` | §2.2 |
| `trailing-doc-comment` | §2.2 |
| `unclosed-delimiter` | §2.2, §2.5 |
| `name-too-long` | §2.3 |
| `reserved-word` | §2.4, §3.4 |
| `digit-outside-base` | §2.5 |
| `empty-base-prefix` | §2.5 |
| `empty-character` | §2.5 |
| `float-too-large` | §2.5 |
| `hole-type` | §2.5 |
| `letter-after-character` | §2.5 |
| `letter-after-number` | §2.5 |
| `line-break-in-literal` | §2.5 |
| `malformed-hole` | §2.5 |
| `malformed-unicode-escape` | §2.5 |
| `misplaced-underscore` | §2.5 |
| `non-scalar-escape` | §2.5 |
| `unknown-escape` | §2.5 |
| `uppercase-base-prefix` | §2.5 |
| `constructor-named-as-type` | §3.1 |
| `one-component-tuple` | §3.2 |
| `second-receiving` | §3.4, Appendix A |
| `derived-and-declared` | §3.5 |
| `derives-both` | §3.5 |
| `derives-without-constructors` | §3.5, §3.12 |
| `duplicate-declaration` | §3.5, §4.2, §4.3, §4.6, §5.4 |
| `inconsistent-field-type` | §3.5 |
| `partial-field` | §3.5 |
| `several-positional-fields` | §3.5 |
| `underivable-member` | §3.5, §4.4 |
| `unknown-derivation` | §3.5 |
| `unknown-field` | §3.5, §5.6, §5.10 |
| `infinite-type` | §3.9 |
| `nonuniform-recursion` | §3.9 |
| `rigid-type-variable` | §3.9 |
| `type-argument-count` | §3.9, §3.12 |
| `type-mismatch` | §3.9 |
| `unbound-type-variable` | §3.9, §3.12 |
| `ungeneralized-type-variable` | §3.9 |
| `missing-member` | §3.10, §4.9 |
| `no-equality` | §3.10 |
| `crossing-type-variable` | §3.11 |
| `node-bound-value` | §3.11 |
| `uncalled-primitive` | §3.11, Appendix E.28 |
| `unseen-captures` | §3.11 |
| `alias-member` | §3.12, §4.5 |
| `alias-namespace` | §3.12 |
| `recursive-alias` | §3.12 |
| `unused-alias-parameter` | §3.12 |
| `ambiguous-type` | §4.2 |
| `duplicate-use` | §4.2 |
| `exposed-private-type` | §4.2 |
| `member-of-undeclared-type` | §4.2, §4.5 |
| `overqualified-name` | §4.2 |
| `prelude-as-name` | §4.2 |
| `prelude-namespace` | §4.2 |
| `private-name` | §4.2 |
| `toolchain-namespace` | §4.2 |
| `unknown-module` | §4.2 |
| `unknown-name` | §4.2, §5.4 |
| `use-of-declaration` | §4.2 |
| `use-shortens-nothing` | §4.2 |
| `duplicate-variable` | §4.3, §4.5, §5.10 |
| `abstract-constructor` | §4.4 |
| `abstract-fields` | §4.4 |
| `abstract-hides-nothing` | §4.4 |
| `non-abstract-equality` | §4.4 |
| `private-abstract-type` | §4.4 |
| `arrow-result-type` | §4.5, §5.3 |
| `invalid-member` | §4.5, §4.9 |
| `let-member` | §4.5 |
| `local-member` | §4.5 |
| `multiple-clauses` | §4.5 |
| `named-member` | §4.5 |
| `refutable-parameter` | §4.5 |
| `unused-receiving` | §4.5 |
| `bind-outside-block` | §4.6, §5.5 |
| `refutable-let` | §4.6 |
| `ungeneralized-let` | §4.6 |
| `duplicate-mark` | §4.7 |
| `foreign-without-result` | §4.7 |
| `misplaced-equality-mark` | §4.7 |
| `process-only-mark` | §4.7 |
| `member-signature` | §4.8 |
| `undefined-operator` | §4.8, §5.1 |
| `undetermined-type` | §4.8, §5.5, §5.6 |
| `duplicate-requirement` | §4.9 |
| `effect-variable-requirement` | §4.9 |
| `field-of-type-variable` | §4.9 |
| `lambda-requirement` | §4.9 |
| `member-misfit` | §4.9 |
| `requirement-in-let` | §4.9 |
| `undeclared-requirement` | §4.9 |
| `unknown-requirement-variable` | §4.9 |
| `unnameable-requirement` | §4.9 |
| `reserved-word-operand` | §5 |
| `argument-count` | §5.2, §5.6 |
| `never-returns` | §5.2 |
| `not-a-function` | §5.2 |
| `discarded-value` | §5.4 |
| `empty-block` | §5.4 |
| `local-function-shadows` | §5.4 |
| `missing-block-value` | §5.4, §11.2 |
| `used-before-let` | §5.4 |
| `not-either-or-option` | §5.5 |
| `duplicate-field` | §5.6, §5.10 |
| `empty-parentheses` | §5.6 |
| `empty-update` | §5.6 |
| `fieldless-path` | §5.6 |
| `fill-lacks-field` | §5.6 |
| `misplaced-path` | §5.6 |
| `missing-field` | §5.6 |
| `named-fields` | §5.6, §5.10 |
| `no-fields` | §5.6, §5.10 |
| `one-positional-field` | §5.6, §5.10 |
| `overlapping-paths` | §5.6 |
| `piped-construction` | §5.6, §5.7 |
| `several-constructors` | §5.6 |
| `missing-else` | §5.8 |
| `non-exhaustive-match` | §5.9 |
| `unreachable-clause` | §5.9 |
| `mismatched-alternatives` | §5.10 |
| `nested-or` | §5.10 |
| `pattern-hole` | §5.10 |
| `wildcard-expression` | §5.10 |
| `complex-segment-pattern` | §5.11 |
| `conflicting-specifiers` | §5.11 |
| `float-segment-size` | §5.11 |
| `literal-overflows-segment` | §5.11 |
| `misplaced-specifier` | §5.11 |
| `rest-segment-not-last` | §5.11 |
| `size-before-binding` | §5.11 |
| `unaligned-bitstring` | §5.11 |
| `uncomputable-size` | §5.11 |
| `unit-specifier` | §5.11 |
| `unknown-specifier` | §5.11 |
| `no-mailbox` | §6.1 |
| `wrong-mailbox` | §6.1 |
| `after-only-receive` | §6.3 |
| `misplaced-after` | §6.3 |
| `receive-guard-call` | §6.3 |
| `receive-guard-operand` | §6.3 |
| `receive-guard-order` | §6.3 |
| `cannot-receive` | §6.8 |
| `implementation-arity` | §8.4 |
| `implementation-names-unit` | §8.4, §11.1 |
| `malformed-implementation` | §8.4 |
| `cyclic-initializer` | §8.5 |
| `host-name-too-long` | §11.1 |
| `let-beside-declaration` | §11.2 |
| `unsettled-binding` | §11.2 |
| `shallow-heading` | §11.4 |
| `unexpected-token` | Appendix A |
| `type-not-known-whole` | Appendix E.1, E.12 |
| `running-mailbox-variable` | Appendix E.28 |
| `running-non-declaration` | Appendix E.28 |
| `running-result-type` | Appendix E.28 |
