# Changes

Each release's note, newest first, from 0.7.0 on. The next release's note stands first while it is written. A note says what the release is, what a program written for the release before changes, and each change in one line naming the section where it is read.

## 1.1.0, unreleased

What changed:

### The library

- `String.drop` taking 0.6 µs for 1,024 graphemes of ASCII, where it took 63. Of text with `å` in it, it takes 12 µs where it took 78. Its answers are the same: Appendix E.5.

### The compiler and the shell

- A long line that a program prints at the shell's prompt taking a small part of the memory it took. On a terminal of 80 columns, a list of 1,000,000 numbers printed by `Io.println` took the shell to 3.3 GB, and takes it to 470 MB. A line of millions of characters is written more slowly, 8 million in 5.7 s where it took 4.5: §11.2.

### The nodes and the installation

- A node starting beside a directory that no module's name can hold, such as `old-tries/` or an unpacked `ern-1.0.2/`. `ern run`, `ern test` and `ern shell` with `--config-dir` were refused where a `.erc` lay in one beneath a root of the load path, and pass it over: §11.2.
- `ern build` giving the entry that the program's manifest lacks. The entry is of a package that another package needs, and that the manifest does not name or names too early. The refusal ends with it, its link and its digest as the needing package's own manifest has them. `ern unpack` refuses so too once it has unpacked that package, where it said nothing: §11.9.
- `ern install` giving the link to download where a package needs another that is not installed, or is installed too early: §11.9.
- `ern unpack` saying which of the packages under `lib` hold C that is not built, each with the command that builds it. A package's C stands in its `c_src`, whose Makefile builds it into `priv`. `ern install` says the same of the installed packages. Given a directory whose C is not built, it copies the `c_src` too, which it left out: §11.9.
- `ern unpack` saying where a package under `lib` takes another package from another owner than the program's manifest does, as its link names the owner, `github.com/ada`. It says too where the two name one version with two digests. Neither is a refusal: §11.9.
- `ern unpack --download` downloading the archives that `lib` lacks, over HTTPS, and then those of the packages that the named packages need. It adds the entry of each package that the program's manifest does not name, and says so. An archive is kept only where its digest is its entry's and it holds the package at the entry's version. Without the option `ern unpack` reads no network, and its refusal of an archive that is not there names the option: §11.9.
- `ern unpack` and `ern install` refusing an archive that holds nothing of the package's directory in one line, `holds http-0.5.0, and no http-0.6.0`. They said a line for each member: §11.9.

### The documents

- Where a security hole is reported, said in the README that an installation holds under `share/doc/ernest/`: `README.md`.
- How a program uses packages, in three steps over a real one, with how it takes a new version and what git keeps: `guide/language.md` §9.6. How a package is written and released is a section of its own, §9.7.

## 1.0.2, 2027-01-02

Ernest 1.0.2 is a patch of 1.0.1. It builds and runs where Erlang/OTP prints a warning as it starts, as in an image of Debian made without the packages that others recommend. The documents say where Erlang/OTP 29 comes from, and why Ernest requires it. The language is 1.0's, and so is the type of each function the library exports.

A program written for 1.0.1 is built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. Its source needs no change. `make install` keeps the installed packages, and `ern install` builds them again. A node of 1.0.2 connects with one of 1.0.1 and with one of 1.0.0, as patches of one minor do: §8.7.

The report of this release is what holds. What changed in it since 1.0.1 is its diff, `git diff v1.0.1 v1.0.2 -- report/`.

What changed:

### The language

- What a restart in place leaves of what foreign code did to the process, its dictionary, flags, links and monitors, said where it was silent. Nothing behaves otherwise than in 1.0.1: §6.9.

### The nodes and the installation

- A node starting where Erlang/OTP finds no `libsctp` and prints a warning first. `ern run`, `ern test` and `ern shell` with `--config-dir` ended in `the host's distribution was not started`: §12.5.
- `make` finding the headers of such an Erlang/OTP. It said that there is no `erl_nif.h`: `README.md`.

### The documents

- Where Erlang/OTP 29 comes from, the systems that have it as a package and the source for every other: `README.md`.
- Why Ernest requires Erlang/OTP 29, with a technical note: `guide/faq.md`.

## 1.0.1, 2027-01-01

Ernest 1.0.1 is a patch of 1.0.0. Six programs and libraries written in Ernest moved to 1.0.0, and this release says what they met and did not find said: in the helps of `ern build`, at the shell's prompt, in the library's pages and in the guides. The language is 1.0's, and so is the type of each function the library exports.

The help to know of is for a fold. Erlang gives a fold's step the element first, and Ernest gives the accumulator first. A step written in Erlang's order was refused with two types to compare. The refusal now writes the parameters in the order that fits: ``the lambda fits with its last parameter moved first, `fn(below, row)` ``.

A program written for 1.0.0 is built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. Its source needs no change. `make install` keeps the installed packages, and `ern install` builds them again. A node of 1.0.1 connects with one of 1.0.0, as patches of one minor do: §8.7.

The report of this release is what holds. What changed in it since 1.0.0 is its diff, `git diff v1.0.0 v1.0.1 -- report/`.

What changed:

### The library

- The page of `Tcp.read` saying that over TLS `Left(Closed)` means the far end's closing alert only while the socket lives, since a socket that the program itself has ended answers it too: Appendix E.18.
- The report and the page of `Process.spawnOwned` saying that the process and whatever else its caller owns end in no order, so a read of the caller's socket may answer `Left(Closed)` before the process is killed: Appendix E.21.
- The page of `Ansi` showing how a program takes the styles away from a text, by `Regex.replace`: Appendix G.3.
- The report and the pages of `Bytes` and `String` saying that a value built from others may hold more memory than its octets, and that `Bytes.repeat(bytes, 1)` and `String.repeat(text, 1)` copy it: Appendix E.20.

### The compiler and the shell

- What `:doc` and `:browse` list of a namespace ending with the `:load` of its own module, `:load Greet puts it in scope`, where the session has loaded `Greet.Loud` and not `Greet`. The first `Shift-Tab` on such a namespace shows that line, where it showed nothing: §11.2.
- A help where a lambda fits with its last parameter moved first, as a fold's step written in Erlang's order does, the element first: ``the lambda fits with its last parameter moved first, `fn(below, row)` ``. A refusal for `a type that would contain itself` has it too: §11.5.
- A value given by a path in an update, as in `Outer(..outer, inner.name = n)`, having the help it has where its field is given plainly, `Int.toString(n)`. The help wrote a name that no program can write, `Int.toString($value3)`: §11.5.
- A refusal that names one of an annotation's type variables naming the same one in every run. It could name `a` in one run and `b` in the next: §11.5.
- The help to annotate a parameter that is a pattern writing a constructor's name as the source does, ``annotate the parameter, `Shape.Box(x) : ...` `` under `use Geo.Shape`. It wrote `Geo.Shape.Box(x)`: §11.5.
- The help for an `if` without its `else` naming `else Unit`, for a branch with nothing to do: §5.8.
- The refusal of a dependency on the load path that another build of `ern` wrote ending `; ern build of its source compiles Leaf again`. It ended `; ern build compiles Leaf again`, and `ern build` of the program, run again as it said, was refused again: §11.

### The guides

- Which form writes the bytes of a text, `String.toUtf8("hi")` for a text alone and a `utf8` segment in a pattern or beside other segments. An `if` whose branch is an interpolation is bound before the string whose hole reads it: `guide/style.md`.
- When a `let` read once stays out of the hole: where the string fits its line with the names and not with the values: `guide/style.md`.
- `else Unit`, for an `if` that has nothing to do in its other case: `guide/language.md`, section 2.7.
- `KillMode=mixed` in the unit for systemd, so that a stop signals the node alone and a subscriber can end the programs it started: `guide/deployment.md`, section 1.5.
- What a version number promises of a program's source and of its nodes, and why two nodes need the same minor release: `guide/faq.md`.
- How a fleet moves to a new release of `ern`, node by node at a patch and whole at a minor: `guide/deployment.md`, section 6.4.

## 1.0.0, 2026-12-31

Ernest 1.0.0 settles how names, characters and strings are written. A name means what its own file says, and a module elsewhere in the program never changes it. A hole in a string holds any expression. A character is written `$a`, and a string stands between either quote. The compiler says what to write for many more mistakes, the words of other languages among them.

`Process.spawnOwned` starts a process that ends with the one that started it. A read over TLS tells a connection that was cut from one that was closed. `ern test --case` runs the tests whose name holds a text. A node runs functions of a peer's that it refused before, as after a reload that faulted.

From this release on, a release that refuses a program the last one accepted, or changes what it does, steps the major number. A defect mended to do as the report says does not. The next release that steps it is 2.0.0.

Every program is built again, as after each release. `make install` over an installation keeps the packages installed there, and `ern install` builds them again once their sources are changed as below. A node of 1.0.0 and one of 0.17.2 do not connect: §8.7.

A program written for 0.17.2 writes its character literals anew and, where its modules stand in directories, some of its names.

A character is now written after a `$`, `$a`, where it was `'a'`: §2.5. A space is `$\s`, and the other escapes are as before, `$\n`. A string stands between either quote, so `'a'` is now the string `"a"`. Where a `Char` is expected, `ern build` refuses it, with the help ``a character is written `$a` ``. A build may report only the first refusal in a function, so change every literal in one pass.

Three changes of the character have no refusal to show them. Where nothing asks for a `Char`, `'a'` is taken as a string: `Io.show('a')` is `"a"`, and `['a', 'b']` is a list of strings. `Io.show` writes a `Char` as `$a`, so a doc example whose value holds one expects `// => $a`: Appendix E.1. `Json.errorText` writes `unexpected "<" at line 1, column 1`, where it wrote `'<'`: Appendix G.6.

Where the modules stand in directories, a qualified name is now written whole, from the root, or through a `use`, wherever the module that writes it stands: §4.2. In `shop/cart.ern`, `Order.parse` no longer names the `parse` of `shop/order.ern` beside it. The module gains `use Shop.Order` at its head, or writes `Shop.Order.parse`. The namespace after the `..` of a fill is one of these names: in `shop/order.ern` itself, `Ops(..Order)` is written `Ops(..Shop.Order)`, §5.6. A `use`'s target is written whole too. `ern build` refuses each name and each `use` that names nothing, and its help says what to write. A source that 0.17.2 is to build too writes such a name whole, since 0.17.2 refuses a `use` of a module beside the one that writes it, and a whole target for a module beneath either of the two. A program whose modules all stand at the root changes no name.

Two changes of the names have no refusal to show them. The first takes two modules of one last segment, one of them at the root or a library's. `Json.parse` in a module beside `shop/json.ern` named that file's `parse`, and now names the library's. Where the types fit, nothing is reported: §4.2. The second is a module that a program names in a `use` alone, with no name under it. It is no longer taken, so its top-level bindings are not evaluated: §11.1.

A program changes these things too. A match on `Fs.Kind` that names every kind gains a clause for `Device`, and one on `Io.Error` that names each constructor gains one for `Truncated`. A test for `Fs.Other` that meant a device tests for `Fs.Device`, which no refusal shows: Appendix E.1, E.17. A match on `Io.Invalid` is written `Io.Invalid(_)`, and a program that makes the error gives it a text: Appendix E.1. What reads `#(line, block)` of `Markdown.located` reads `Markdown.Located(=line, =block)`, or `found.line` and `found.block`: Appendix G.2.

Three answers change with no refusal to show it. Over TLS, a read answers `Left(Truncated)` where the connection ended without the far end's closing alert, where it answered `Left(Closed)`. A `match` with a clause `Left(Closed)` and one for every other error still builds, and takes the other: Appendix E.18. `Os.read` answers `Exited` at the program's own exit, so what a job it left behind writes after may be lost: Appendix E.23. The process of a proxy ends with the reason `Killed`, where it was `Returned`, and at a restart of its starter too: Appendix G.7.

A doc example can fail that passed. The `//` lines after a `// => v` are now part of the value, so a remark written there is taken for it. A value written with spaces before it, or with an empty line after it, is now compared. An example that holds a `// => v` and does not end in it fails, where it was compiled and not run. An example in a block quote, or more than three spaces from the margin, fails, where `ern test` passed over it: §11.2.

What a program prints as it starts, and which of its faulting bindings it reports, can change with no refusal to show it. A top-level binding that names a constant declared further down is now evaluated before the bindings that stand between the two, where it was evaluated after them: §8.5.

The report of this release is what holds. What changed in it since 0.17.2 is its diff, `git diff v0.17.2 v1.0.0 -- report/`.

What changed:

### The language and the report

- A hole holding any expression, `"took \{micros / 1000} ms"` or `"fields: \{String.join(fields, ', ')}"`, where it held a name or a field alone. A string in a hole takes the quote that the string around it does not, and a hole holds no comment: §2.5.
- A string written between single quotes as between double quotes, `'say "hi"'`, with the same escapes and holes: §2.5.
- A character written `$a`, where it was written `'a'`: §2.5.
- A qualified name's first segment naming what a `use` of the module gives, or else a namespace at the root, whatever directory the module stands in. It was looked up under the module, then beside it, then beside each namespace around it, and last at the root. So a module added nearer took a name over, and beside `shop/json.ern` no name reached the library `Json`. No module added elsewhere now changes which namespace a name means: §4.2.
- A `use`'s target written whole, from the root: `use Shop.Cart.Item` in `shop/order.ern`, where `use Cart.Item` was accepted: §4.2.
- A `use` of a module beside the one that writes it accepted, `use Shop.Order` in `shop/cart.ern`, and one of the module itself. Each was refused, ``a `use` of Shop.Order shortens nothing``: §4.2.
- A qualified name accepted in every form that resolves to it. Under `use Acme.Shop` and `use Acme.Shop.Price`, `Shop.Price.format` was refused, as neither the shortest form nor the whole. `Prelude.Some` is still refused where the plain `Some` is the prelude's: §4.2.
- A name of the prelude's or the standard library's namespaces, and `Ernest`, refused as the first segment of a module's namespace alone. `shop/supervisor.ern` builds, as `Shop.Supervisor`, where such a name was refused at any depth. `Prelude` still is: §4.2, §11.1.
- The namespace after `..` read as any qualified name's first segments are. A fill from the module's own declarations is `Ops(..Shop.Order)` in `shop/order.ern`, or `Ops(..Order)` under `use Shop.Order`, where `Ops(..Order)` needed no `use`: §5.6.
- A `use` making no dependency by itself. A module that only a `use` named was taken by a run, its top-level bindings evaluated, and a build refused a module cycle through it: §11.1.
- A string literal in a `utf` segment of a bitstring, standing for its characters. `<<"HTTP/":utf8, rest:bytes>>` matches a value that begins with the five bytes of `HTTP/`, and `<<"HTTP/":utf8, version:bytes>>` builds one, where a program wrote a segment for each character: §5.11.
- A top-level binding waiting for no constant that it names, since a constant has its value from the program's start. `let a = Io.println(c)`, `let b = Io.println("b")` and `let c = "a"` print `a`, then `b`, where they printed `b`, then `a`. The report now states the order whole: a module evaluates next the first declared of the bindings whose dependencies all have their values. So of two bindings of one module that fault, the first in that order is reported, which the report left open: §8.5.
- A peer's lambda that a node refused for a binding without a value running once a load there gives what it calls the value. It was refused until the node was started again: §8.7, §12.7.
- A peer's function that calls two versions of a module, after a reload that faulted, running where the version that reads the binding has its value. It was refused, since the other version had none: §8.7.
- A peer's lambda that calls a type's `compare`, where that function reads a binding of the type, running where the peer holds another version of the type's module. It was refused, `NotLoaded`: §12.7.
- A peer's lambda that needs nothing running on a node that holds nothing of its module, where the function around it uses a type whose `compare` reads a binding. It was refused, `this node could not take the code it received: it names a binding this node does not hold`: §12.7.
- A peer's function that a node refused for want of a host's module running once the module is installed there. One that stood beside a lambda that had run was refused until the node was started again, `was not on the peer b when its code arrived`: §8.7, §12.7.
- A promise that a `Peer.spawnMonitored` that fails has not run its function, so that a program may spawn again and run it once. The runtime kept it before, and the report did not say it: Appendix E.27.
- A package from its version 1.0.0 on adding no constructor to a type that a program can match, and no field to such a constructor. The report held it to every name at its type, and did not say whether a type may grow: §11.9.
- The version of a program from 1.0.0 on promising what its own documents say, and nothing of the names its modules export. The report held a program to a library's promise, to keep every name: §11.9.

### The compiler and the shell

- A name whose first segment is found nowhere helped with a `use` of each module that ends in it, the closest three at most. It had no help where more than one did. It is now ``help: write `use Billing.Order` or `use Shop.Order`, and `Order` then names it``: §11.5.
- A name unknown under a namespace at the root helped with a module that ends in that segment and exports the name. In `shop/app.ern` it is ``help: Supervisor here is the root's Supervisor; write `Shop.Supervisor.mine` to reach Shop.Supervisor``: §4.2, §11.5.
- `ern build src/main.ern`, given no `--source-root`, saying which to give, ``help: build with --source-root src, Util's source root``. It said that `src/util.erc` was missing: §11.5.
- `:doc` and `:browse` of a name they do not find helped as an input that writes the name is, ``no documentation for Order.parse; write `use Shop.Order`, and `Order` then names it``: §11.2.
- `Tab` in the shell completing a name in every form an input takes, whole and through each `use`, where it completed a name under a `use` in one form alone. After `use` it completes the modules of two segments or more, where it offered types: §11.2.
- Every unknown module that a definition names refused in one build. For `Bee.one + Cee.one` a build named `Bee` alone, and `Cee` only once `Bee` was mended: §11.5.
- A module's name written in lowercase helped wherever it names a module, ``help: a module's name begins with an uppercase letter, `Int` `` for `int.to_string(3)`. It had the help only where the module exports the name after the dot: §11.5.
- A constructor that takes a value, written without it where its type is expected, as `Io.BadFile` for an `Io.Error`, helped with ``write `Io.BadFile(...)` ``. It had no help: §11.5.
- A mismatch of a pattern `x :: rest` marked from its first character, where it was marked from the `::`: §11.5.
- The refusal of a file that takes a name of the standard library, the prelude or the toolchain saying whose name it is, `test.ern: the standard library has the name Test; give test another name`. It said `Test is the standard library's namespace, and no segment of a module's`: §11.1.
- `:reload` compiling again a declaration that names a changed alias through a `use`, by its last segment alone, as `Size` under `use Geo.Size`. The declaration kept the alias's old body: §11.2.
- `:doc` and `:browse` writing each type that a declaration names as an input writes it. `:browse` shows `type Lib.Box.Pair = Pair(a : Lib.Box.Key)`, where it showed `Key`: §11.2.
- A type declared at the prompt that lacks a `compare` helped as a module's own is, ``give Color a compare, `derives compare` on its declaration or `fn Color.compare` ``. The help was to hold it in another type: §11.5.
- A string or a character literal in a segment that is no `utf` segment helped with ``write `"HTTP/":utf8` ``, and a computed `String` in a segment with ``write `String.toUtf8(name):bytes` ``. Both had no help: §11.5.
- An integer literal that is the cause of an `Int` against a `Float` named in the help, wherever in the definition it stands, alone or in a tuple. For `List.foldLeft(items, 0, fn(sum, item) = sum + item.price)` it is ``help: `0` fixes the type as Int: write `0.0` ``, where there was no help, or `Int.toFloat(...)`, which mended nothing. It is named only where no `Float` then stands where the definition needs an `Int`, and not where the conversions the helps write are the whole mend: §11.5.
- A doc example's expected value going on over the `//` lines after `// => v`, each joined to it by one space, or beginning on the line after a `// =>`. Such an example was compiled and not run, so a wrong value passed unseen, and so did one written with spaces before it or an empty line after it: §11.2.
- A doc example that holds a comment beginning with `=>` and does not end in a value failing, ``a value is a line `// => v` that ends the example``. It was compiled and not run: §11.2.
- A doc example in a block quote, or more than three spaces from the margin, failing, `an example opens at most three spaces from the margin`. `ern test` passed over it: §11.2.
- `ern format` leaving a block comment that opens the body of a doc example beside what follows it, where it put the comment on a line of its own: §11.6.
- A compiled module of a `--load-path` directory read whether its source is there or not, and never removed. A library's `build` copied beside `src` was refused as compiled from a source that is not there, and a build could remove its files: §11.1.
- The refusal of a module that is not compiled giving the command with the options it was given, `; ern build --source-root src compiles src/util.ern`. Without them the command compiled `Src.Util`: §11.1.
- A `use` of a module that the package does not hold, in a source beside the package's `src`, no longer helped with the commands that build it against the package's modules. They ended in the same refusal: §11.5.
- The refusal of a module of the root package, where that package is installed too, ending with what finds the module, `; --load-path build finds Leaf`. It said that `leaf` is installed and `package.conf` does not name it: §11.9.
- The line that a package is written for an earlier release, where a module of it does not compile, said for an earlier major number alone. It was said for an earlier minor: §11.9.
- The fields of a constructor standing before the first heading of the constructor's own doc block in a page of `ern doc`, where they stood under it: §11.4.
- An unknown `List.head`, `List.first` or `List.tail` helped with ``help: `x :: rest` in a `match` takes the first element from the rest, and `List.get(xs, 0)` answers the first alone, or `None` ``. It had no help: §11.5.
- A string of one character where a `Char` is expected helped with ``a character is written `$7` ``, inside a list, a tuple, a constructor, a pattern or a lambda too, and on either side of an operator: §11.5.
- An `=>` in a clause helped with ``a clause is written `p -> e` ``. It had no help: §11.5.
- A field that a type or a constructor does not have, as `result.output` of an `Os.Finished`, helped with ``Os.Finished has the fields `status`, `stdout` and `stderr` ``. It had no help: §11.5.
- An unknown name that another language gives what Ernest names otherwise helped with Ernest's. `Map.insert` has ``help: Map has no insert: `Map.put` inserts``, and `Process.sleep` ``help: a process sleeps with `Clock.sleep(ms)` ``. So have `lookup`, `nth`, `has`, `member`, `foldLeft`, `unwrap` and `getOrElse` under a namespace that exports the other name, `List.append`, `String.concat`, `String.substring`, `String.padLeft`, `Process.self`, `Clock.time`, and `length`, `toString`, `exit`, `spawn_link` and `integer_to_list` alone. `Bytes.fromString`, `String.toBytes`, `String.fromBytes` and `Bytes.toString` name `String.toUtf8` and `String.fromUtf8`: §11.5.
- Eight forms of Erlang's and Gleam's helped with Ernest's: `spawn(Main, count, [0])`, `if x > 0 -> 1`, a `when` after a function's head, a `receive` without braces, a clause's guard after `if`, `_` as an argument, `1.0 +. 2.0` and `@external`. None had a help: §11.5.
- A name or a literal straight after a string's closing quote, as in `"say "hi" too"`, helped with ``the string ends at the quote before it; a `"` in the string is written `\"` ``. It was told how a call is written: §11.5.
- `Tab` and `Shift-Tab` in the shell reading an unfinished hole as they read an input outside a string: §11.2.
- `Shift-Tab` in the shell showing a call's signature while a string argument is typed, `String.split("a,b", "`. It showed nothing before the string was closed: §11.2.
- `Tab` in the shell completing nothing in a string's text, in a comment or after a `$`, where it wrote a name there: §11.2.
- `Tab` after `:type` completing the fields along the path of a record update, `:type Outer(..p, inner.al`, as at the start of an input: §11.2.
- A compiled form held to what a build writes before anything of it is used, and otherwise refused, as no compiled module or as one that another build wrote. One made to harm, given to a job or on its load path, could put control characters into an error of `ern build`, or take gigabytes of memory before its refusal: §11, §11.1.
- A line that a program writes over at a terminal, as a progress line is, keeping in the shell the last 16 of its styles since a reset. It kept them all, and a few tens of kilobytes of text with many styles could hold the shell's screen for minutes: §11.2.
- An escape sequence that a program writes in two parts read as one by the shell. After a carriage return the second part was shown as text, `1mnew`: §11.2.
- A peer that asks a shell's node for a function answered from the latest version in which the bindings that the function reads have their values. After a `:reload` that faulted it was refused with `NotLoaded`, though an older version held the function and the value: §11.2.
- A list whose rows each leave a type open, as `None` and `[]` do, checked in time that grows with the rows, 10,000 in 0.07 s, where it took 3.5 s: §3.3.
- A `receive` guard that names a function whose own head is refused, as one with a misspelled type is, refused with that head's error alone, where it ended `ern build` in an internal error. So did a negated string or `Bool` in a bitstring, `<<-true>>`, now refused as `negation is not defined on Bool`, and a type whose name is 248 characters or longer, which now builds: §6.3, §5.11, §2.3.
- A module of many functions that read top-level bindings, or that holds a long string in one, built in less time and memory. One of 300 functions over 300 bindings takes 3.5 s and 0.8 GB, where it took 6.4 s and 3.1 GB, and one that holds a string of 1 MB takes 1.3 s and 0.8 GB, where it took 4.3 s and 3.6 GB: §11.1.
- A bitstring that is no whole number of bytes refused with a count that says what it leaves out. For `<<"a":utf8, 1:size(4)>>` it is `the bitstring is 4 bits beside its segments of whole bytes, not a multiple of 8`, where it said `4 bits` alone: §5.11.
- A library in C that does not load refused with the command that builds it, `make -B`, where `make` alone, which the refusal named, did nothing: §11.
- `make` in a checkout, where no Erlang/OTP is on the path, saying so, `make: erl, of Erlang/OTP 29, is not on the path`. It named the package of a missing header: `README.md`.

### Tests

- `ern test` naming the module that has two tests of one name, `two tests of Dup are named "same"`: §11.2.
- A doc example that a module's missing dependency refuses failing with the whole of `ern run`'s refusal, `; --load-path build finds Leaf` with it: §11.2.
- `ern test --case text` running only the cases whose name holds the text, a test's or a doc example's, of a module or of every module under a directory. The last line counts the rest, `1 case, 0 failed, 112 passed over`: §11.2.

### The library

- `Io.Error` gaining `Truncated`, which `Io.errorText` writes `truncated`. A read of a socket over TLS answers `Left(Truncated)` where the connection ended without the far end's closing alert, as when someone on the network cut it, where it answered `Left(Closed)`. A read's `Left(Closed)` over TLS now says that every byte the far end sent before its alert was read. Some clients never send the alert, `wget` among them, so a server that takes `Left(Closed)` for the ordinary end of a connection takes `Left(Truncated)` for one too. A match on `Io.Error` that names each constructor names this one: Appendix E.1, E.18.
- A read over TLS answering at once after a fatal alert that came while no read waited, where it waited until its time ran out, or forever with none: Appendix E.18.
- A listener over TLS serving a certificate and a key written over its files at the next handshake, where the host read them again within 2 minutes. A named pipe in a file's place, or a lease another process holds on it, fails the handshake that meets it, where it held the listener and some calls of `Fs`. A handshake that cannot open the files at the limit of open files fails with `Left(BadFile("cert.pem: too many open files"))`: Appendix E.18.
- `Tcp.listenTls` refusing a certificate whose public key does not decode, `cert.pem: no certificate`, and a key encrypted with an empty password, `key.pem: not a key`, where it listened and each handshake failed: Appendix E.18.
- `Markdown.render` and `Markdown.roff` keeping a no-break space, or another space that is no space or tab, at the end of a table's row, where they left it out: Appendix G.2.
- `Json.parse` holding at most about 190 bytes for each byte of the text while it reads, where arrays nested in each other took up to about 420. A list of small objects takes about 40, as before: the page of `Json.parse`, Appendix G.6.
- `Fs.Kind` gaining `Device`, for a terminal, a disk or `/dev/null`, where `Fs.stat` and `Fs.list` answered `Other` for a device as for a named pipe or a socket. A match that names every kind names this one: Appendix E.17.
- `Float.toStringDecimals(float, count)`, the value with `count` digits after the point and never an exponent, `0.67` for `0.6666666666666666` at 2. It rounds the exact value the `Float` holds to the nearest, a tie to the even digit: Appendix E.9.
- `Process.spawnOwned(f)`, which starts a process as `spawn(f)` does and kills it when the process that called it ends or restarts, as a socket is closed. A helper written so needs no monitor of its owner, nor a message for the owner's end: Appendix E.21, §6.9.
- `Tcp.ipAddressText(bytes)`, the text of an IP address's 4 or 16 bytes as `Tcp.remote` writes it, which `Tcp.ipAddress` reads back, and `None` for another count of bytes: Appendix E.18.
- `Io.Invalid` holding a text, which `Io.errorText` answers, `the port 70000 is not from 0 to 65535` or `the host "127.0.0.1 " holds a space`, where it was `invalid argument`. A program's argument or a variable's value is named by its place or its variable, `argument 3 holds U+0000`, and never written. Nor is a host that holds a `/` or a `@`, since a URL may hold a password: Appendix E.1, E.17, E.18, E.23.
- `Tcp.connect` and the other openers answering `Left(Invalid(text))` for a host whose last label is a number in hexadecimal, as `10.0x0`, where they looked it up as a name. They answer so for one whose last label is digits alone: Appendix E.18.
- The cause of a value from foreign code that does not match, where the part that fails lies deep, naming the first steps to it and then `...`, `field 3, field 3, ..., is leaf`. It named every step: §12.3.
- The path in an `Io.BadFile` on one line, as `a\x0Ab: no such file or directory` for a directory whose name holds a line feed, where it made two: Appendix E.1.
- `Code.load`, `Code.hashes` and `Code.docBlocks` saying why they refuse a file, in the words of `ern run`, `m.erc is not a compiled module`: Appendix E.28.
- `Markdown.located` answering a `Markdown.Located` for each block, its `line`, its `block` and `within`, the block quotes and list items the block stands in. So a program tells a document's own heading from one in a quote or a list: Appendix G.2.
- `Os.read` and `Os.readForever` answering `Exited` as the program exits, after all that was written before the exit, where they waited until no process held the program's output. `Os.run` answers then too. A job that a shell leaves under a terminal, or a process that `setsid` runs, no longer holds the answer back. What it writes after the exit comes before `Exited` or is lost, and its later writes fail, which may end it. A program that read on until such a process ended has the process write to a file, or has the shell wait for it: Appendix E.23.
- Two limits that the report now says, of what the runtime did before. `Code.running` reads each process's stack at a moment of its own, so a process that starts or moves during the call may be listed or not: Appendix E.28. A `callForever` of an address adapted on a third node waits without end where that node goes out of reach: §6.6.

### The guides

- When a value is written in its hole and when it is bound first, and which quote a string takes: `guide/style.md`.
- The wait for a process's answer or its end standing in a process of its own, by `Process.run`. In the caller's mailbox a late message could be taken for the next process's: `guide/language.md`.
- The function that moves the counters in `examples/upgrade` named `move`, where it was `moved`, and its line `here: Upgrade sent to 1`, where it was `here: 1 moved`. The function sends each counter the message on which it moves, and does not know that it has: `guide/deployment.md`.

## 0.17.2, 2026-12-29

Ernest 0.17.2 is a patch of 0.17.1. It mends what the projects written in Ernest met on 0.17, it closes three holes, and it says two limits that a program on a network has to know. The language is 0.17's, and so is the type of each function the library exports.

The three holes concern a program that shares its machine, or its network, with someone it does not trust:

- One concerns a program that reads or writes files in a directory where another user of the machine may write. That user could stop every call of `Fs` but `close` until the program was started again. Every release before this one has it: Appendix E.17.
- One concerns a program that copies files into such a directory with `Fs.copy`. That user could make the copy's permission bits land on another file of the program's own, a private key among them, which others could then read. Releases from 0.3.0 have it: Appendix E.17.
- One concerns a program that connects with `Tcp.connectTls` under `Verified`, twice in one run, to one IP address and port, with two different files of certificates. Over TLS 1.2 the second connect could resume the first one's session, and the far end was not checked against the second file. A far end given by its name was checked each time. Releases from 0.9.0 have it: Appendix E.18.

Installing 0.17.2, building the program again and starting it closes all three, with no change of its source. A link that such a user puts where the program writes is followed as before, and the program then writes over the file it names: Appendix E.17.

The two limits are as before, and their pages now say them:

- `Tcp.read` over TLS answers `Left(Closed)` for a far end that closed, and also for a connection that someone on the network cut. So a message carries its length, or a mark that ends it: Appendix E.18.
- `Json.parse` holds up to about 350 bytes for each byte of the text while it reads. So a program refuses a long text it did not write before it parses it: the page of `Json.parse`, Appendix G.6.

A program written for 0.17.1 is built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. Its source needs no change, with two exceptions:

- A program that writes to a terminal with `Fs.append` now gets `Left(Other("resource temporarily unavailable"))` where the terminal has no room for the bytes, or where another process, one of the program's own among them, writes to it at that moment. 0.17.1 waited. `Io.println` still waits for the program's own terminal: Appendix E.17.
- A test that compares the text of a failed `Test.equal` may meet another text. Over two tuples, or two lists of one length, it names the element. Of two texts alike in their first character alone, as two strings are in their opening quote, it no longer says `differing at character 2`: Appendix E.24.

`make install` keeps the installed packages, and `ern install` builds them again. A node of 0.17.2 connects with one of 0.17.1 or 0.17.0, as patches of one minor do.

To build Ernest, `make` now needs Erlang's header `erl_nif.h`. An OTP built from source has it, and Debian and Ubuntu keep it in the package `erlang-dev`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.17.1 is the report's diff, `git diff v0.17.1 v0.17.2 -- report/`.

What changed:

### The compiler and the shell

- A `Test.Result` that a statement discards, the first of two `Test.equal` lines in a test, helped with one `Test.equal` over both or a case for each check. The help offered `let _ = ...`, under which the test passed where that check failed: §11.5.
- An integer literal that fixed a type as `Int` where a `Float` follows named in the help, ``help: `0` fixes the type as Int: write `0.0` `` for `List.foldLeft(floats, 0, fn(sum, x) = sum + x)`. The help said at most where the types differ: §11.5.
- An unknown `List.each` helped with ``help: List has no each: `List.forEach` calls a function on each element``, under every namespace that exports `forEach`: §11.5.
- A `receive` guard that compares with a computed value which names nothing of the message helped with ``bind it with a `let` before the `receive`, and compare the name``. The help was to receive the message and `match` it, which takes messages the guard would have left: §11.5.
- The message for a heading too high in a doc block, `a heading of level 1 in the module's doc block, the level of the page's title`, where it read `which the page's title is`: §11.4, Appendix E.0.
- A compiled module out of its place refused with the path it is to stand at, `ern run: other/main.erc is not at util.erc, the path of its namespace Util`: §11.2.
- A control character in a path written as `\x1B` in every refusal of `ern build` and `ern test`, and in the refusal an attached shell repeats from its node. A module whose namespace is taken, and a test whose source is gone, wrote it as it is: §11.
- A `.erc` whose interface holds a name with a control character taken for one another build of `ern` wrote. A build's error and `:browse` wrote the name as it is: §11.1.
- A build of modules that name a library found nowhere looking the tree through once for the helps, where each module looked it through again: 500 such modules are refused in 0.8 s, where it took 5 s: §11.5.
- A progress line that a program writes over in the shell keeping its styles, each once. A line written over by `\r\e[K` or by a color without a reset grew by that sequence at each print, so 800 prints of the first took 2.6 s, and of a color of 24 bits 15 s. Both take 0.1 s: §11.2.

### Packages and the installation

- `ern install` of a directory whose files some user may not read, as a checkout made under a mask of 077, ending its refusals with the command that opens them, `ern install: chmod -R go+rX ./src lets every user read everything there`: §11.9.
- `ern install` naming each file at the top of a package's directory that it leaves out since not every user may read it, a `LICENSE` among them. It said nothing: §11.9.
- `ern install` saying that it put a package in place of another at the same version, where the files are not the same, `ern install: epx 0.3.0 is installed in place of another 0.3.0`. It said nothing: §11.9.
- `ern install` of an installed package's directory without its `src` refused for that alone. A second line called the package's own `.beam` another package's: §11.9.
- The refusal of an application held by both an option and a package naming the way out, `leave out --libs-dir erl, or take epx out of it`, and a package that `ern install` entered called the installed package: §11.9.
- `make install` writing the installation whole where `lib/ernest` was removed by hand and the link `bin/ern` was not. It stopped at `ln: failed to create symbolic link`, with half the tree written: §11.9.
- `make` needing Erlang's header `erl_nif.h`, for a second part in C, the library that `Fs` opens a file through. An OTP built from source has it, and Debian and Ubuntu keep it in the package `erlang-dev`, which their `erlang` brings. Where it is missing, `make` says so: Appendix E.17.
- `ern` starting through a link to the directory it stands in, and saying that its tree holds no build where none does, as in a checkout before `make`. Both ended in a fault of the host's boot: §11.
- A program in a package's `examples` refused with the two commands that build it against the package, `ern build src && ern build --source-root examples --build-root examples/build --load-path build examples/hello.ern`. Three refusals each gave advice that led to the next, `use Src.Leaf` among it: §11.1, §11.5.
- The guide's section on packages showing how a package's own examples are built and run, and where a `.ern` file that is data stands: `guide/language.md`.

### `ern doc`

- A type's constructors and fields listed before the first heading of its doc block, in a page, a manual page and `:doc`. They stood after the block, under its last heading: §11.4.
- A function's long declaration standing in a manual page with a parameter to a line. It was one line that a terminal of 80 columns broke: §11.4.

### Tests

- A failed `Test.equal` over two tuples, or two lists of one length, naming the first element that differs and its two values, `parity: failed: element 4: expected "even", got "odd"`. It wrote both whole, with a character to count to: Appendix E.24.
- `differing at character 2` no longer said of two texts that share one character, as two strings share their opening quote: Appendix E.24, §11.2.

### The library

- `Fs.open`, `read`, `write`, `append`, `copy` and `sync` waiting for no other process to open a named pipe. One that another process puts at the path as the function opens it answers `Left(NotAFile)`. Someone who may write a directory that a program reads could stop every call of `Fs` but `close` so, until the program was started again: Appendix E.17.
- The same functions answering `Left(Other("resource temporarily unavailable"))` at once for a file that another process holds a lease on, as a file server on Linux does. A call waited for the lease, up to its milliseconds or the kernel's 45 seconds: Appendix E.17.
- A read of a file of the kernel's that has nothing to give yet, such as `/sys/kernel/security/apparmor/revision`, answering the same at once. It waited, so that a link to such a file in a directory a program reads had the same effect: Appendix E.17.
- `Fs.append` to a terminal answering the same where the terminal has no room for all the bytes, or another process writes to it at that moment. The terminal has then taken the first of the bytes, or none. It waited until someone read the terminal, with the same effect. A program whose processes append to one terminal at once meets it with short lines, and an append of more than some 19 KB may stop partway on any terminal. `Io.println` is as before: Appendix E.17.
- A terminal that another process puts at a path as `Fs` opens it no longer becoming the program's controlling terminal. A program that a service manager started ended when that terminal was closed: Appendix E.17.
- `Fs.copy` creating a file with its permission bits. It set them by the path after it had made the file. Someone who put a link there between the two gave the source's bits to a file of the program's own, such as a private key: Appendix E.17.
- A file that `Fs.copy` creates in a directory with a default access list having the bits the list gives, as one that `Fs.write` creates has. It had those the mask leaves: Appendix E.17.
- `Fs.copy` of a file onto itself always keeping its content. It emptied one that the host opens to read and opens to write, and refuses to open for both at once: Appendix E.17.
- `Code.load`, `Code.hashes` and `Code.docBlocks` waiting for no named pipe and no lease either: Appendix E.28.
- `Tcp.connectTls` under `Verified` checking the far end's certificate at each connect. A connect over TLS 1.2 to an address and a port that an earlier connect of the run had verified resumed that connect's session, and the certificate was not checked against the file given, though it was another. A far end known by its name was checked each time: Appendix E.18.
- `Tcp.connectTls` answering `Left(BadFile(text))` at once for a file of certificates that another process holds a lease on. It waited for the lease, past its milliseconds: Appendix E.17, E.18.
- `Code.hashes` and `Code.docBlocks` answering `Left(Invalid)` for a `.erc` that someone has altered so that a name in it is no name. The calling process faulted: Appendix E.28.

### The library's pages

What each function does is as before, and its page says more.

- `Fs.write`: a write that fails partway leaves the beginning of the new bytes and nothing of the old: Appendix E.17.
- `Fs.makeTempDir`: a function that removes a directory with what it holds: Appendix E.17.
- `Tcp.read`: over TLS, what arrived just before the far end's reset may be lost. The report had promised it: Appendix E.18.
- `Tcp.read`: over TLS, a connection that someone on the network cut is read as one that the far end closed, `Left(Closed)`, so a message carries its length or a mark that ends it: Appendix E.18.
- `Tcp.close`: a socket cannot end its sending side alone, and what that costs a far end that reads to the connection's end: Appendix E.18.
- `Tcp.remote`: it does not wait for a handshake, and may answer `Left(Closed)` where one has failed: Appendix E.18.
- `Tcp.listenTls`: a certificate's or a key's file that could not be read is read again at each handshake. Who may write the directory of the two files is trusted with the whole program: Appendix E.18.
- `Os.start`: the program has the ambient capabilities `ern` was started with, and a process it put in another group is not killed with it: Appendix E.23.
- `Os.write`: after a write that timed out, one write of no bytes waits until the program has taken what was written: Appendix E.23.
- `Bytes` and `String`: a part keeps the whole in memory, and `repeat(part, 1)` copies it: Appendix E.20.
- `String.split` and `String.splitOnce`: a separator is found as whole graphemes, and `Bytes.split` finds a protocol's: Appendix E.5.
- `Path.from`: `None` does not show that a path stands outside a directory: Appendix E.14.
- `Json.parse`: what it holds while it reads, up to about 350 bytes for each byte of the text, so that a program refuses a long text it did not write before it parses it: the page of `Json.parse`, Appendix G.6.
- `Test.equal`: how two values of an abstract type are compared so that a failure shows them: Appendix E.24.
- `Foreign.toString`: it takes a binary alone, with the binding that makes one of a list of characters: Appendix E.12.
- What a foreign value holds outside the heap brings no collection nearer: §10.

### The guides

- Stopping a process that may have ended, by its `Down`, and one that answers and lives on: `guide/language.md`.
- A `<-` block whose steps fail with different types: `guide/language.md`.
- One time over a message that comes in several reads: `guide/language.md`.
- The digest of a package's archive in a file beside the archive. The guide had the README in the archive give it, which cannot be: `guide/language.md`.
- A service's limit of open files and how a server reads it, and the capability for a port below 1024 kept from the programs the server starts: `guide/deployment.md`.

## 0.17.1, 2026-12-27

Ernest 0.17.1 is a patch of 0.17.0 for how the release's archive is made, and for which tracked files the build of a checkout refuses. The language, the library and `ern` are 0.17.0's but for the version they name.

Every file of the archive now names root as its owner. Where a user other than root unpacked an earlier archive, as the README's steps have you do, the files are that user's, and there is nothing to do.

Where root unpacked an earlier archive, on a machine or in the build of an image, the files can belong to another user. For as long as the directory stands, that user can change them, and root runs the changed files at the next `make` there. Root's `tar` gives the files to the machine's user of the name the archive holds. Where the machine has no such user, the files get the number beside the name, 1000 since 0.11.0 and 1001 before. User 1000 is often a machine's first.

`ls -l` in the directory the archive unpacked to, `ern-0.17.0` for 0.17.0, shows the owner. Where the directory is gone, `tar tvf` of the archive shows the name. Where the owner is a number that no user has, remove the directory, since the next user made with that number gets the files.

If another user changed a file there before root ran `make`, root has run that user's code. Nothing shows for certain whether it happened, and no install undoes it. A machine where it did is to be handled as one broken into.

Where the owner is a user you would not let act as root:

1. Remove the directory, and run no `make uninstall` in it.
2. Note the installed packages, the names under `lib/ernest/build/package/lib` beneath the prefix.
3. Remove `bin/ern` and `lib/ernest` beneath the prefix. They are root's, but were copied from the directory.
4. Install 0.17.1 from its own archive, or the earlier release again, its archive unpacked by a user other than root. `make install` writes the manual pages, the documents and the Emacs mode over the old ones.
5. Install each package again, with `ern install` of its directory or its archive.

`make test`, `make install`, `make release`, `make format` and `make version` refuse a checkout where git tracks a symbolic link or a submodule. They refuse a tracked path that begins with `-` or holds anything but ASCII letters, digits and `_ . / @ + -`. `make site` refuses a tag whose tree holds such an entry. A copy follows a link, and would take in a file from outside the checkout. The shell would split a path with another character, run a part of it, or read it as an option. Ernest's own repository has never held such an entry, so only a checkout that adds one meets the refusal.

`make install`, `make release` and `make format` build before they refuse, and a build runs the checkout's own code. So the refusal is no guard against a checkout whose code is not trusted.

An archive that a fork made with an earlier `make release` names the user who made it in the same way, and is made again with 0.17.1's.

A program written for 0.17.0 needs no change but to be built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. `make install` keeps the installed packages, and `ern install` builds them again. A node of 0.17.1 and one of 0.17.0 connect, as two patches of one minor do.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. The report's diff since 0.17.0, `git diff v0.17.0 v0.17.1 -- report/`, changes only the version each file names.

## 0.17.0, 2026-12-27

Ernest 0.17.0 holds what the first projects written in it asked for, and many mends of the compiler, the node, the shell and `Markdown`. A failure that a program acts on has a constructor of its own in `Io.Error`: `NotEmpty`, `NameTooLong`, `BadFile(text)` and `AtLimit(text)`. A `use` reaches the type its target names, so that under `use Epx.Window` the type `Window` is the one that `epx.ern` exports. A qualified name written whole is accepted beside its shortest form, so that a constructor `Io.show` prints reads back as code.

The shell writes each line a program ends above the input, and `:reload` brings in a package's module that `ern build` has built again. A node says why a listed peer was not reached, and bounds the connections that wait to shake hands. A deadlock's line and `:processes` count the messages left waiting. `Markdown.parse` follows CommonMark in more places, in time that grows with the text. `Test.faultsWith`, `Char.isFormat` and `Code.docBlocks` are new.

A program written for 0.16.1 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.17.0 and one of 0.16.1 do not connect, as two minor releases never do. Its modules are formatted again, since `ern format` lays a few forms out anew, comments among them. A line of `-` or `=` directly under a line of a doc block takes an empty line above it.

A match on `Io.Error` that names each constructor names the four new ones. These matches change:

- `Left(Exists)` from `Fs.remove` or `Fs.rename` for a directory that is not empty becomes `Left(NotEmpty)`: Appendix E.17.
- `Left(Other("file name too long"))` becomes `Left(NameTooLong)`: Appendix E.1.
- `Left(Other(text))` for a TLS key's or certificate's file, or for the directory `Os.start` starts a program in, becomes `Left(BadFile(text))`: Appendix E.18, E.23.
- `Left(Other("too many open files"))`, and any other limit of the host, becomes `Left(AtLimit(text))`: §12, Appendix E.1.
- `Left(Other("illegal operation on a directory"))` from `Fs`, and `Left(NotFound)` from `Fs.rename` of a directory onto a file, become `Left(NotAFile)`: Appendix E.17.

Under a `use` that reaches a type, three names change, and the help of each refusal says what to write. In `foo/x.ern`, `Shop.Order` under `use Shop.Order` is written `Order`. The prelude's `Unit` under `use Game.Unit` is written `Prelude.Unit`. `type Handle = Window` under `use Epx.Window` declared a new type, and is now refused. A comparison of two functions or of two addresses that the compiler had passed is refused too.

Some answers change with no refusal to show it, and these four are among them. A guarded clause with alternatives tries its next alternative where the guard is false, where the `match` could go to the next clause. A search of a `String` finds the line feed after a carriage return. So `String.split(text, "\n")` cuts a text from Windows into lines that keep their `\r`, where it answered the text whole. `ern test` of a directory that holds sources and no `.erc` exits with 1, where it exited with 0. A `Peer.compute` whose process is killed answers `Left(Other("the process was killed"))`, where the text was `Killed`.

`ern build .` in a package that has a `src` becomes `ern build src`, and a package is built, documented and tested from its own directory. The shell's `:set rows` is gone.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.16.1 is the report's diff, `git diff v0.16.1 v0.17.0 -- report/`.

What changed:

### The language and the report

- A `kill` of a process that runs a long native call holding up no other kill and no spawn, where each could wait until the call returned. The process killed ends as its call returns, as before: §6.9, §12.
- A restart that a supervisor asks for while the child's `send` or call waits in an adapted address's function restarting the child. It faulted the address's target with `throw:'$ern_restart'`, and the child ran on past its `send`: §6.5, §6.9.
- An alarm, a subscription to the terminal's keys, to faults or to the program's end that a wrap asks for as its process restarts dropped with the wrap, where the new run was given it. One to the program's end asked for as the process ended stayed, so that no deadlock was found: §6.9, Appendix E.15, E.16, E.21, E.23.
- The entry process's fault once the end's wait is over, as the streams are flushed after another process's `Os.exit`, not reported, as no other process's is: §8.6.
- `Os.exit` in a wrap neither telling nor waiting for the wrap's own process where that process subscribes to the program's end, as when the process calls it itself: §8.6, §6.9.
- A signed bitstring segment of 4,194,304 bits or more taking each value it holds, `<<5:size(4194304)-signed>>`, where it faulted with `segment overflow: 5 does not fit 4194304 signed bits`. An unsigned `0` at a negative size faults with a text that names both, `segment overflow: 0 does not fit -8 bits`: §5.11.
- A guard false at an alternative of a clause tried at the clause's next alternative that matches, with that alternative's variables, as a `receive` did. `#(Some(x), _) or #(_, Some(x)) when x > limit -> x` is `5` for `#(Some(1), Some(5))` whatever the guard. Where the guard called a function, added or named a top-level `let`, the `match` went to the next clause: §5.9.
- A later alternative of a guarded clause that an earlier alternative of it covers accepted, as the two clauses written apart are, `#(x, _) or #(_, x) when x > 3`. It was refused, `this alternative can never match`: §5.9.
- A qualified name written whole, every segment from the root, accepted as well as its shortest resolving form, `Shop.Order.Closed` under `use Shop.Order` and in a sibling module. A module's own names are accepted whole in it too, `Net.Http.parse` in `net/http.ern`, so that what `Io.show` prints of a constructor reads back as code there. A form between the two is still refused: §4.2, Appendix E.1.
- The refusal of a name for its form naming it as the source writes it, `Http.parse is written only where a binding hides parse` in `net/http.ern`, where it named the declaration whole, `Net.Http.parse`: §4.2, §11.5.
- A fill from the module's own namespace, `Ops(..Order)` or `Ops(..Shop.Order)` in `shop/order.ern`, taking the module's declarations, exported or not. It was refused, `` `Ops(..Order)` lacks twice: Shop.Order has no twice``. A form between the two is refused as a qualified name so written is: §5.6, §4.2.
- A `use` reaching the exported type or alias whose whole name is its target: under `use Epx.Window`, `Window` alone in a type names the `Window` that `epx.ern` exports, where the module declares no type or alias `Window` and the prelude no type. Its constructor is still written `Epx.Window(...)`. The segment is the type's shortest form, so a longer form that is not whole is refused, `Shop.Order` under `use Shop.Order` in `foo/x.ern`, where it was accepted: §4.2.
- A prelude type's name that a `use` reaches a type by refused unqualified in a type, ``Unit is the prelude's type and Game.Unit, which this module's `use` reaches``, under `use Game.Unit` where `game.ern` exports `type Unit`. `Unit` there named the prelude's type, which is now written `Prelude.Unit`, and a diagnostic prints it so: §4.2, §11.5, Appendix I.
- A type whose one constructor is named as a type or an alias that a `use` reaches refused, `type Handle = Window` under `use Epx.Window`, as one named as a prelude type is, with the help that writes the alias. It declared a new type: §3.1, §4.2.

### The toolchain and the shell

- Two local `fn`s of one name in different blocks of one definition kept apart, `{ fn g() : Int = 2; g() }` inside a block that declares a `g` of its own. The two were taken for one, so that a program answered wrong, never ended or stopped the compiler: §5.4.
- A size in a later alternative's bitstring reading the variable an earlier segment of that bitstring binds, `<<1, n, x:size(n)-bytes>> or <<2, _, n, x:size(n)-bytes>>`. It read a parameter or a `let` of the name `n`, and with none `ern build` ended in an internal error: §5.11.
- The form's version 6, every definition's hash moving with it, since the two changes above change what a definition hashes to. A node of this release and one of 0.16.1 do not connect, as two minor releases never do: Appendix H, §12.5.
- A variable that one alternative of a clause binds by a `float` segment and an earlier one binds otherwise, `Number(x) or Raw(<<x:float>>)`, never a negative zero in the clause's body, where `x == 0.0` was `false` for one: §3.1, §5.9.
- `Io.show` in a local `fn` at a type built from the enclosing function's type variable, `Io.show(xs)` of a `List(a)` under `needs a.show`, compiled, where `ern build` ended in an internal error: §4.9.
- A `Peer.spawn` of a lambda a `let` binds that holds a local `fn`, and one that a local `fn` makes of a lambda bound outside it, compiled, where `ern build` ended in an internal error: §3.11.
- A guard on a clause with alternatives that is a block with a local `fn` compiled, where `ern build` ended in an internal error: §5.9.
- A spawn on a peer of a function that calls `Io.show` at a type built from a requirement's type variable refused, as one that uses `a.show` by itself is. It was accepted, and `ern build` ended in an internal error or the peer showed the value without the type's `show`: §3.11, §4.9.
- `Code.running` listing a process that waits in the body of a clause with alternatives, `Ping(=reply) or Ask(=reply) -> ...`, where it listed none: Appendix E.28.
- A fault's trace naming the function whose last expression is a bitstring that is not byte-aligned, where it began at the caller. The frame of a bitstring whose size is past the host's limit has its line: Appendix E.21.
- A member that a requirement is supplied with keeping its equality constraint, `List.sort([Box(f)])` of a function `f` refused where `fn Box.compare` tests what the box holds with `==`, as `Box(f) < Box(f)` is. The program was accepted, and it compared two functions, or two addresses: §3.10, §4.9.
- A comparison in a local `fn` of a value of the function around it refused where the value proves to be a function or an address, as the same comparison outside the `fn` is. It was accepted: §3.10, §5.4.
- Functions that use one another read alike in more orders. A program where one function sends to a process that another spawns builds whichever stands first, where it was accepted in one order and refused in the other. A function whose local `fn` compares a parameter that no annotation types still builds in one order alone. A `==` on a function's value among them is refused, and so is an annotation's type variable that they use as one type: §3.9, §3.10.
- A member and a function that use each other compiled, `fn Tree.compare` that calls a function that sorts trees, where `ern build` refused the program or ended in an internal error: §3.9, §4.8.
- A type variable inside a mailbox type, the `a` of `receiving Pairs(a)`, read as one in any other type. A requirement may name it, `fn larger() : Unit receiving Pairs(a) needs a.compare`, which was refused. It is never none, where a call could give the type `receiving Cell(none)` or end `ern build` in an internal error. A top-level `let` and an `Io.show` whose type leaves such a variable open are refused until an annotation fixes it: §3.9, §4.6, §4.9.
- A `derives compare` over a field whose type declares its `compare` at an alias, a tuple or a function type, `fn Pair.compare(l : Ranked(a), r : Ranked(a))`, compiled. It was refused with a help to change a signature that the program does not write: §3.5, §3.12.
- A `derives compare` over a field whose type's `compare` needs `show`, `fn P.compare(l : P(a), r : P(a)) : Ordering needs a.show`, compiled. It was refused, `T.compare cannot be derived: Int has no show`: §3.5, §4.9.
- A call that gives a function to another module's abstract type accepted wherever that module may write it, where one was refused if the type holds the function through a private type: §3.9, §11.1.
- A `Map`'s key in an annotation putting the equality constraint on the type variables the key holds and on no other, `Map(Tag(a), Int)` of a `type Tag(a) = Tag(Int)` constraining no `a`: §3.10.
- A member declared at any type, `fn Pair.compare(l : a, r : a)` with `needs a.compare`, refused where the program sorts pairs, where `ern build` never ended: §4.8.
- An alias written at another number of arguments than it takes, inside an alias that a recursive type names, refused where it stands, where `ern build` ended in an internal error: §3.12.
- `Code.running` of a function whose signature names an unknown type refused for that type alone, where `ern build` ended in an internal error: Appendix E.28.
- A literal in a bitstring segment of 4,194,304 bits or more checked as in any other, where `ern build` ended in an internal error. A refusal at a segment wider than 64 bits writes what it holds as `0 to 2^128 - 1`, and one at a signed segment of no bits says that it holds no value: §5.11.
- The label `Down here is this module's type, and the prelude's is Prelude.Down` given for a foreign type too. It is no longer given for a parameter or a `let` that has the name of a function of the module: §4.2, §11.5.
- A block of 4,000 local `fn`s that name one another built in 1.6 s, where it took 22 s: §5.4.
- `ern unpack` and `ern install` parting a member's name at each `/`, before a combining mark too, as the host parts it, where such a `/` was read as a part of the name beside it: §11.9.
- `ern unpack` and `ern install` refusing an archive that holds a sparse file, `leaf-1.2.0/priv/table is neither a directory nor a regular file`. One of GNU tar's form was unpacked with its holes held in memory, and one of pax's as a file of other bytes: §11.9.
- `ern unpack` and `ern install` refusing an archive with a pax record the host cannot take, `lib/leaf-1.2.0.tar.gz: bad argument`, where the job ended in a fault and unpacked no other package: §11.9.
- `ern unpack` and `ern install` refusing an archive that holds a name longer than 4,096 bytes, `file name too long`, or whose pax records and names too long for a header come to more than 4 MiB together, `file too large`. A small archive made for it took gigabytes of memory: §11.9.
- `ern unpack` and `ern install` taking a member's `build` or `ebin` for that directory in any case of its letters. One under `Build` is not unpacked, and a `.beam` under `EBIN` is held to the refusals of `ebin`'s: §11.9.
- `ern install`, `ern uninstall` and `ern unpack` going on where the host refuses to change a file's or a directory's mode, which it then keeps, where each was refused. A host that refuses to close to other users the directory a package is first written in is still refused: §11.9.
- `ern install` and `ern uninstall` leaving the installation's manifest as it was where the disk is full. The job put an empty copy in its place, and every job that read it was then refused, `package.conf: is not JSON`: §11.9.
- `ern install` and `ern uninstall` refusing an installed package that is not under the installation's `lib` with the command that takes it out, `ern install: zeta 0.3.0 is not under /usr/local/lib/ernest/build/package/lib; ern uninstall zeta`. The line named the manifest, and `ern install`, the job that had refused, as the way out: §11.9.
- `ern install ''` refused, `ern install: : no such file or directory`, as `ern build ''` is, where it installed the package in the working directory: §11.9.
- `ern install` of a directory naming a file of the package by its path under that directory in an error and in a fault of the manifest, `epx/src/epx.ern:5:25`. It named the copy in the installation, which the job had removed: §11.9.
- `ern install` of a package's directory leaving out a file at its top named `build` in any case of its letters, `BUILD` among them, as the package's archive does. It copied one not named `build` in lower case: §11.9.
- `ern install` of another version saying as its last line which one it replaced, `ern install: epx 0.3.0 is installed in place of 0.4.0`: §11.9.
- `ern install` with no argument naming the installed packages, with status 0, for a user who may not write the installation where each package is built. It was refused, `permission denied`: §11.9.
- The line that names the older release of a module that does not compile, `ern build: package.conf: written for ern 0.16.0, and this is ern 0.17.0`, written only where the package's `ernest` names an earlier minor than the running `ern`'s. It was written for an earlier patch too: §11.9.
- A value whose type is a type variable, which a foreign type's own variable leaves open at the prompt, printed as the host writes its term, `[1,2] : a`, as `Foreign.term` of it is. It was read by its shape, `[1, 2] : a`: §11.2, Appendix E.1.
- A node's start that the host refuses to write `ernest.pid` for, on a full disk or a file system that takes no locks, leaving no file, where it left an empty one: §12.5.
- A node refusing to start where `ernest.conf` gives a peer a `public-key` that is no ed25519 key, `ernest.conf: peer "store"'s public-key is not an ed25519 key`, where it started and that peer could never connect. It refuses one edited by hand so too, whose bytes are not the form `ern config` prints, and a reload refuses such a file: §12.5, Appendix C.
- A reload saying the peers it removed first, then those it renamed and then those it added. A peer given a new key so reads `the peer store was removed` and then `the peer store was added`: §12.5.
- A peer that a reload removes, or gives another key, while the two shake hands refused, and nothing it sends served. It connected, ran what it spawned on the node, and stayed connected past the next reload: §8.7, §12.5.
- The line of a node whose dial of a listed peer is answered by a key that no peer has naming the peer dialed. It ends `was refused: no peer has its key; it answered the dial of the peer store`, where it read as a stranger's dial: §12.5.
- A node that dialed and refuses the node that answered saying so once, and again for another reason or after the peer has connected since, where it wrote the line at each dial: §12.5.
- Two nodes that dial each other at one moment saying no refusal, where one could write `the peer store was refused: the dial it answered is not known` just before `the peer store connected`: §12.5.
- A node whose own dial meets its full table of processes saying so, `the peer store was refused: this node's table of processes is full`. The host wrote its report of a crashed process, in Erlang's terms, as it could at a dial that a peer refused: §12.5.
- A peer's name looked up once at each dial, where the name server was asked twice: §12.5.
- A spawn on a peer whose function did not reach the peer in time said `its time ran out before the function's reach and code arrived`, where the line named the reach alone: §12.7.
- A node holding at most 128 connections whose handshake has not ended, a later one closing the oldest, `a connection from 10.0.0.7:53114 was closed: 128 connections wait to shake hands`. It shook hands with as many at once as its host has schedulers, and took no other while they waited, so that a few connections that sent nothing kept a peer out: §12.5.
- A node saying at once the first node it refuses for a key no peer has, and the first dial it refuses for a certificate that names another host than its key gives, where it wrote a line for each. Of those that come in the 60 seconds after, it says only how many, `41 more nodes were refused: no peer has their key`. The closed connections are counted the same way: §12.5.
- A damaged `.erc` whose bytes the host cannot decode refused as one another build of `ern` wrote, and compiled again by `ern build`, where some ended the job in an internal error: §11, §11.1.
- The shell writing a format character in a refusal of what was typed and in a fault's line, as `\u{200D}`, as the other jobs write one, where it wrote any that is no bidirectional control as itself, U+200B and U+200D among them. `ern unpack` and `ern install` write one in a name or a path as `\xE2\x80\x8D`, as they write a control character: §11, §11.2, §11.9, Appendix E.1.
- `ern doc` refusing a damaged `.erc` whose documentation does not read, `the documentation chunk is of another compiler version`, and `:doc` saying `no documentation for Util.one` of it, where some ended the job in an internal error: §11.2, §11.4.
- `ern doc` and `:doc` taking documentation that holds a character no source holds, a control character among them, as another compiler version's too, where they wrote it: §2.1, §11.1.
- A stale `.erc`, one whose source is not there, no module to `ern build` and `ern doc`, which look in the roots after it. The refusal of a name that nothing else answers stands at its place and ends with the stale file, `[unknown-module] no module Util under the source root or on the load path; build/util.erc was compiled from src/util.ern, which is not there`. A build that takes the module from a later root removes the stale file, `removed build/util.erc`, so that `ern run` finds the module the build took. A module moved from the source root to a library was not found until the file was removed by hand: §11.1.
- `ern build` compiling a module again where a name or a `use` of it would now be refused as longer than its shortest form. It took the module as current, and a build of the same sources elsewhere refused it: §4.2, §11.1.
- The help that names a `use` for a module found nowhere given where the source root is a package's own directory. The sources under its `lib` were counted as more modules of the name: §11.5, §11.9.
- `ern build` and `ern doc` replacing a symbolic link where they write that leads to nothing or to a file the user may not write, `permission denied` before: §11.
- A file that not every user may read written so that no other user may read it at any time, as `ern format` lays out a module or `ern config --peer-dir` writes `ernest.conf`: §11.
- A `package.conf` or an `ernest.conf` that is not JSON refused with the line and the column where it stops being JSON, `package.conf:1:38: is not JSON`. One that ends in a byte that is no UTF-8 ended the job in an internal error, and one that ends in a character of white space that JSON does not have was read: §11.9, §12.5.
- `ern test` of a directory that holds sources and no `.erc` refused, `src holds no .erc; build it first: ern build src`, where it printed `no tests` and exited with 0. In a package's `src`, whose build writes to `build`, it goes on with `, then ern test build`, and the refusal of a source given to `ern run`, `ern test` or `ern shell` with `, then ern run build/main.erc`. Under `--package-dir chart` each says where the two commands are given, `build it first in chart: ern build src, then ern test build`: §11.2.
- `ern build .` and `ern doc .` refused in a package that has a `src`, `. holds the package's src; ern build src builds it`. The build compiled `Main` as `Src.Main` among the sources, and `ern run build/main.erc` then ran the old program: §11.1, §11.4.
- A path that stands in a package the job did not read refused, `chart/build/main.erc stands in the package chart, which ern run did not read; --package-dir chart reads it`. The program ran with the installation's packages, whatever version they were. `ern build` and `ern doc`, which take no `--package-dir`, name the directory to start in, and `--source-root` says that the path is meant: §11.1, §11.2.
- `ern build`, `ern doc` and `ern test` of a directory that holds a package the job did not read refused, `. holds the package chart, which ern build did not read; start it in chart: ern build src`. The build compiled `chart/src/main.ern` as `Chart.Src.Main` among the sources, and `ern test .` ran the package's tests without the packages it names. A package inside the root package is refused so too, by its own path or from above, but for those under `lib`: §11.1, §11.2.
- A refusal of a module that the load path lacks and the root package's own `build` holds saying what finds it, `no module Http, which WebServer names, on the load path; --load-path build finds Http`. Only a job started outside the package said so: §11.2.
- A module of a package that a project names and has not built refused with what builds it, `; epx 0.2.1 is under lib and not built; ern build builds it`: §11.9.
- Each refusal of a compiled form that a build mends ending `; ern build compiles Util again`, where some ended `; compile Util again first` and others `; build Util again`: §11, §11.1, §11.2.
- The refusal of a module that is not compiled yet naming the file to compile, `no module Util, which Main names: build/util.erc: no such file or directory; ern build compiles src/util.ern`, where it ended `; compile Util first`: §11.1, §11.4.
- A module cycle refused with the place where each module of it first names another, `ern build: module cycle: Other, Shapes; other.ern:3:20 names Shapes; shapes.ern:4:9 names Other`, under `ern run`, `ern test` and `:load` too. It named the modules alone: §11.1, §11.2.
- The help for a top-level `let` that spawns a service which reads the `let`, itself or through a function it calls, `let tally = start()`, saying to use `self()` in the process or to pass the address as an argument. It wrote a `fn`, which starts a service at each call: §8.5.
- A foreign function that gives `io:format` a term its format does not take faulting with the host's own reason, and what is printed after it written. The fault said `terminated`, every later line faulted too, and `ern test` ended in an internal error: §12.3, §11.2.
- What foreign code writes to its group leader, as `io:format/2` does, or to the host's `standard_error`, standing in the order its process wrote it among what the process writes through `Io`, by `ern run`, `ern test` and the shell. It was written past the runtime's streams, so that a foreign line could stand before an earlier `Io.printlnError`, or before the line of the case `ern test` ran before it. At the prompt it reaches the session's screen and `Test.capture` takes it, where it went to the shell's own standard output and standard error. Its text on standard error is UTF-8, as on standard output, where during a run `io:format(standard_error, "~ts", ["café →"])` wrote `é` as the one byte 0xE9 and `→` as the text `\x{2192}`. A write to the host's `user` and `erlang:display/1` keep no order with them: §12.1, Appendix E.24.
- `ern test --verbose` saying on standard error each case that runs as it begins, `began shop opens`, so that the last such line names the case that a run which does not end waits in: §11.2.
- `ern run --verbose` and `ern test --verbose` saying each Erlang module that a `foreign fn` names and the host loads from the load path, `read foo from erl/foo/ebin/foo.beam`: §11.2.
- `ern doc --verbose` saying that it wrote `_index.md`, as it says each page: §11.4.
- The host's report of an Erlang module's file that it cannot read written on standard error, with its reason. The run said only that the load path has no such module: §11.
- `ern format -` of text that is not UTF-8 writing it back as it came with its diagnostic, where the job ended in an internal error: §11.6.
- A `--main` that is no function's name refused before the file is read, by `ern run` and `ern shell` alike, where the file's own refusal could come first: §11.2.
- `ern --help=x` and `ern --version=x` refused as a job's flag given a value is, `--help=x: --help takes no value`: §11.
- A package's `VERSION` taking `-dev` after its three numbers, `1.3.0-dev`, which compares as `1.3.0` does, so that a linked checkout between two releases stands at its entry's `1.3.0`. A job that names the package by its `VERSION` writes it whole, `leaf 1.3.0-dev is installed`, in `--verbose`, `ern install`'s lines and a manual page's footer. An entry, a manifest's `ernest` and an archive's `VERSION` never hold it. An `ern` of 0.16 refuses such a `VERSION`, `VERSION is not one line that holds a version`: §11.9.
- The line of an initializer that faults as `ern shell` starts beginning with its time where standard error is a file or a pipe, as `ern run`'s does: §11.2.
- `ern shell --help` saying where a file's source root is found, and `ern config --help` that the directory may be one that exists, whose public key is printed: §11.2, §11.3.
- `ern config --listen` of an IPv4-mapped address refused with the help named, as any value not of its form is, `; ern config --help describes the job`: §11, §11.3.
- `:reload` loading a module whose source is not under the source root, one of a package or of `--load-path`, as a new version once `ern build` has built it again, `Leaf, from lib/leaf/build/leaf.erc`. It said `no source has changed`, and the session ran the old code until it was quit: §11.2.
- `:load`, `:reload` and the start of `ern shell` with a file saying where such a module's source has changed since its compiled form was built, `lib/leaf/build/leaf.erc was compiled from lib/leaf/src/leaf.ern, which has changed since; ern build compiles Leaf again`. Each took the old form and said nothing: §11.2.
- `:load` refusing a compiled form with `Twig was compiled against another Leaf; :reload brings in what has changed` where `:reload` would bring in a change of the loaded `Leaf`, its source or its compiled form. It named `ern build`, which had nothing to compile: §11.2.
- `:load` of a loaded module answering `Leaf is loaded already; :reload brings in what has changed`, where it said that `:reload` compiles it again: §11.2.
- A reload by another session said as `Counter reloaded by session 3`, where it was `Counter compiled again by session 3`: §11.2.
- An input whose process is killed, by itself or by a process it started, answering `Killed`, where the shell waited for ever: §11.2.
- `:reload` compiling the session's declarations again in the order they were entered, where one that calls another could keep the version from before the reload, unsaid: §11.2.
- A `:reload` in which a module fails naming each loaded module that depends on it, `B is not loaded, since it names A, which failed`, as `:load` does: §11.2.
- `:load` listing the modules it loaded in the order they were evaluated, each after those it depends on: §11.2.
- `:doc Prelude.Some` showing the page of `Option`, where it answered `no documentation for Prelude.Some`: §11.2, §11.4.
- `Tab` offering types after the `:`, and patterns after the `{`, in `let #(a, b) : `, `let x <- foo(fn(x : ` and `let x <- match y { `, where it offered values: §11.2.
- A deadlock's line of the processes it left waiting counting the messages their mailboxes hold, `5 processes of Philosophers.layFork:77 wait in Philosophers.held:90, 5 messages queued`, and so does the faulting process's first line where it waits in a call. A request no clause takes now shows there: §12.4.
- `:processes` writing each process's waiting frame and the messages its mailbox holds, `Counter.serve receiving in Counter.count:37, 1 message queued, 2904 bytes`: §11.2.
- A waiting frame naming the program's own frame where the wait is in a library's function, `Killed, waiting in Waits.accepting:12 on Tcp.listen`, where a deadlock's and an interrupted input's named `Tcp.acceptForever`'s line. An interrupted input that ran names the frame it ran in, `Killed, in Loops.collatz:4`, where it said `Killed` alone: §11.2, Appendix E.21.
- A fault's trace of more than twelve lines keeping its nine innermost, the count and its three outermost, so that `main` and the calls into a deep recursion show. A trace the host cut at its 64 frames keeps its twelve innermost and the count: Appendix E.21.
- A process the host ended, by foreign code's exit or the end of a host process it is linked to, said `Shim.b2 ended by the host: boom` by `ern run`, `ern test` and the shell. It read as the program's own fault, `faulted: boom`: §6.9, §11.2.
- A call whose callee had ended before it, which has no site, naming the callee as `Io.show` writes it, `callee had ended, the callee <process.84>`, where the line named none, or named the site in some runs and not in others: §11.2, Appendix E.21.
- A message, an argument or a reply from foreign code that does not match its type naming the part that fails, `message does not match Ends.Msg: field 1, is <<"5">>`: §12.3.
- A node saying a failed dial of a listed peer, `the peer foo was not reached: connection refused`, `: it closed the connection` or `: it did not answer`, once, and again for another reason or after the peer has connected since. The dialer said nothing, and a thousand sends to a peer that was down left no line: §12.5.
- A line of standard input that is not UTF-8 refused with its bytes, `the standard input is not UTF-8: caf\xE9`, each byte past ASCII as `\xHH`, where it said only that it was not UTF-8: §12.1.
- The shell writing each line a program ends above the input as the line ends, and the last row of a line not yet ended just above the input, where it kept the last lines in five rows. A program that wrote six lines and then text with no line feed showed its second line nowhere. `:set rows` is gone, since nothing is left for it to set: §11.2.
- The shell showing nothing of a carriage return before a line feed, and the text after any other carriage return in place of what its line held, so that a progress line drawn with `\r` stands on one row. Lines ended by `\r\n` were written again at each key, and a progress line filled a row at each width it passed: §11.2.
- The shell drawing a line a program has not ended whole when the window is made narrower. A question such as `What is your full name, please? ` lost what stood past the new width: §11.2.
- The input a history search ends on, at `Enter` and at `C-c`, written as it was typed with its prompt, `> 2+2`, where the search's own prompt was written, ``> (reverse-i-search)`2+': 2+2``: §11.2.
- A history search marked `failed` where no input holds its text, though the line being typed holds it: §11.2.
- `Shift-Tab` on a module showing its first sentence and its version, `Since 0.1.0.`, where it showed a line of its example above the sentence and no version: §11.2.
- The brief of a type declared over several lines with its name bold, `type Error =`, where its `=` was, and a listing's `module` and `namespace` lines with their names bold: §11.2.
- A command with spaces before it completed and documented as a command, ` :ty` to ` :type `, as it runs: §11.2.
- `Tab` with only spaces before the cursor on its line indenting a command too. At the start of `:type 1` it wrote a second colon, `::type 1`: §11.2.
- `Tab` reaching a name by more than one first letter of a word, `List.fiMa` to `List.filterMap`: §11.2.
- `Tab` after `:load` offering every module `:load` takes, a named package's from its build and the toolchain's libraries, `Json`, among them, where it offered only the source root's, a source at a package's namespace among them, which `:load` refuses: §11.2, §11.9.
- A job's line for a directory where it writes a file, `ern install`'s, `ern uninstall`'s and `ern unpack`'s among them, saying `the wrong kind of file`, as `Io.errorText` writes `NotAFile`. It said the host's `illegal operation on a directory`: §11, §11.9, Appendix E.1.
- `ern format` keeping a block comment that opens a line beside the token after it on that line, where it put the comment on a line of its own: §11.6.
- `ern format` putting a closing bracket after a comment at its construct's line, and a comment in an empty bracket a step in, as the Emacs mode does. It put the bracket under the items and the comment at the bracket's column: §11.6.
- `ern format` not counting a block comment that ends a line after code in the line's width, as it counts no line comment, and ending the line after it, where it broke the code before the comment: §11.6.
- `ern format` keeping a block comment beside what follows it on its line where the layout begins the next line there. So one that labels an argument moves with it, and one after a `;`, a `=`, an arrow, a `then`, an `else` or an opening brace moves with what it introduces. It left the comment at the end of the line above, beside another argument, and after a brace wrote it against the brace: §11.6.
- `ern format` putting a block a step in where a comment ends the line of its head's `=`, its `then`, its `else` or its clause's `->`, as the Emacs mode does, where it put the brace at the head's column. An `else` after such a block begins a line, at its `if`'s column: §11.6.
- `ern format` laying out a module where a raw string or a block comment of several lines stands in an `if`, a call or an operator's expression with a `match` or a block after it, where some ended the job in an internal error. What holds such a text does not fit on one line, so a call that holds a raw string of several lines beside another argument holds one argument a line. A `let` whose raw string's first line would pass 100 columns begins it on the next line: §11.6.
- `ern format` breaking a long expression before each operator of one level, `+` and `-` alike, where it broke before one and left the other on the line. A chain of thousands that mixes the two is laid out in time that grows with its length, 32,000 terms in 0.4 s, where it took 203 s: §11.6, §2.6.
- `ern format` keeping a head's parameters, a pattern or a bracket on one line where they fit and a comment ends the line, `fn f(a : Int, b : Int) : Int // why`, where it broke them one a line. A clause's pattern whose `->` ends at column 100 stays on its line too: §11.6.
- `ern format` leaving out a carriage return at a line's end inside a block comment, as at every other line's end: §2.2, §11.6.
- `ern format` counting a line's width in code points, a letter written as two counting two, where it counted the letters the eye sees: §11.5, §11.6.
- `ern format` laying out a first item that opens a brace, nested in another such item, in time that grows with the depth, where it doubled with each level, 18 levels taking 6 s: §11.6.
- A doc block that documents nothing refused as one, with its help, where it was refused as an unexpected token with none. One stands inside a type's head, before its `=`, anywhere in an alias, or after the `|` of a constructor that has one above the `|`: §2.2, §11.5.
- A line of `=` or of `-` directly under another line of a doc block refused as the heading it makes, `[shallow-heading]`, where one written `#` or `##` is. It built, and the heading stood among the page's own sections. A `---` meant as a rule is refused so too, under a list among others, and an empty line above it is what to write: §2.2, §11.4.
- `ern doc` heading a function named `module_info` or `record_info` by its name, where it wrote `Leaf.module_info$`, and `:doc` and `:browse` finding its documentation, where they found none: §11.2, §11.4.
- `ern doc` of a `.erc` that another build of `ern` wrote, and whose documentation it cannot read, naming that build, `compiled by ern 0.16.1, and this is ern 0.17.0; ern build compiles it again`. It said `the documentation chunk is of another compiler version` and no more: §11, §11.2.
- `ern build` of a single file with `--build-root` naming that file refused, `one.ern: file already exists`, where it ended in an internal error: §11.
- An alias written `alias Callback = (Int) -> Int` or `type Callback = (Int) -> Int` helped with ``a type alias is written `type alias Callback = ...` ``, and the unknown escape `\(` with ``a hole is written `\{...}` ``. A missing `;` before `Io.println(x)` is refused as ``the name `Io` cannot follow an expression``, where it said `the type name`: §11.5.
- A fault's trace giving each frame its line where a `match` that is not in tail position goes on past a guard that calls a function, `Main.work:7`, where it wrote a second `Main.work` with none: §5.9, Appendix E.21.
- The shell taking another line after `<<x:size`, after `fn Stack` and after a field's name under its doc block, where the next line may finish each, where it refused the input: §11.2.
- The Emacs mode laying out a buffer that holds a field given by its own name, `seen = seen`, as `ern format` does, `=seen`, and one that holds a doc example whose lines the layout breaks or joins. It left the whole buffer as typed, `The formatter changed more than white space`: §11.6.
- The Emacs mode reading a line of block comments alone as no code, as it reads a line of `//`. It moved the line after one to column zero, under a `=`, a `then`, an `else` or a clause's `->`: §11.6.
- The Emacs mode painting and listing as a declaration's name only what Appendix A declares, not `fn Stack.push` or `let Stack.empty`, which the parser refuses: §4.5, Appendix A.
- `ern` refusing to start in a working directory the host cannot name or enter, as one removed or closed to the user, `ern: the working directory cannot be read`, where the host failed as it booted. `ern --help` and `ern --version` answer there: §11.
- `ern` finding its own tree whatever `CDPATH` holds, where one that held a directory with a `bin` of its own led it there. The program's environment keeps `CDPATH`: §11, Appendix E.23.
- `make install` making every directory of the installation readable by every user, whatever the mask it runs under, where a mask of `077` closed `bin`, `lib` and `share` to the others. It finds the checkout whatever `CDPATH` holds: §11, `README.md`.
- An unknown type written unqualified whose name is also a namespace's, as `Order` is of `Shop.Order`, helped with the type to write. It had the nearest name's help alone, `Ordering` for `Order`. In `shop/cart.ern` the help is ``write `Shop.Order`; Order here is the namespace Shop.Order``. Where only `shop/order.ern` exports an `Order`, it is ``write `Order.Order`; Order here is the namespace Shop.Order`` under `use Shop.Order`. A type kept private is refused as a private name, `Shop.Order is a type Shop keeps private`. The nearest name's help names a `use`'s last segment that reaches a type: §11.5.
- An unknown type written unqualified that one module the file names exports helped with the type to write, ``write `Shapes.Shape` ``, as an unknown constructor is. It had no such help. Each is written in its shortest form, `Forms.Round` under `use Lib.Forms`, where a constructor was written whole: §4.2, §11.5.
- An `Int` where a `Float` is wanted, or as the other operand of one, helped with the conversion, ``write `Int.toFloat(n)` ``, and an integer literal with the `Float` it is, ``write `1.0` ``. Neither had a help: §3.1, §11.5.
- A constructor's named field given a value of another type helped as a positional one is, ``write `Int.toString(n)` `` and ``write `Process.fromAddress(a)` ``. It had no help: §11.5.
- `let x = send(self(), 1)` refused with no help, where the help told of a spawned function's mailbox type and the program spawns nothing: §6.2.
- The refusal of `Peer.service` at a message type that is not known whole quoting the type, ``and here it is `a` ``: §3.11.
- A `use` of a type or a constructor that its module keeps private helped with what names it once it is exported, `` `export type Priv` in Libsodium.Box exports it, and `use Libsodium.Box` then names it `Box.Priv` ``. The help gave the export alone, and the same `use` was then refused again: §4.2, §11.5.
- A name at the prompt that a module not yet loaded gives answered with that module's `:load` in two more places: `use Game.Board` where the loaded `Game` exports a type `Board`, and `Order` in a type under `use Shop.Order`. The first was told that no `use` names a type, and the second that the nearest name is `Ordering`: §11.2, §11.5.
- `use Box` at the prompt under a `use Top.Box` saying that `Box` names `Top.Box` and that `:forget Box` ends that `use`, where it said that `Box` names the root's already: §4.2, §11.5.
- A first segment at the prompt that only a module `:load` refuses would give having no help, where the help wrote a `use` that the prompt then refused: §11.5.
- The refusal of an order of a previous version's type that derives `compare` saying only that a reload replaced the version. It said too to hold the value in a type that declares `compare`: §11.2.
- A module that writes a `use`'s last segment in a type depending on the module that exports what the segment names there. That module is a source or a compiled form on the load path. It is compiled first, and its change compiles the dependent again: §11.1.
- The shell printing a type that a `use` of the session's reaches as the `use`'s last segment, `w : Window` under `use Epx.Window`. Under `use Game.Unit` it prints the prelude's type with `Prelude.`, `Io.println : (String) -> Prelude.Unit`: §11.2, §11.5.

### The library

- `Tcp.connect` and `connectTls` answering `Left(Timeout)` at their time while the host still looks the name up, where a connect given a second waited 16 seconds for a name server that did not answer: Appendix E.0, E.18.
- `Tcp.connectTls` given `Verified(caFile)` taking a chain that leads to an authority's certificate in the file, one whose basic constraints say that it is, and refusing a chain that leads to any other. A far end whose own certificate the file holds is taken as before: Appendix E.18.
- A socket on which many reads or writes wait taking each at the same cost, 40,000 writes in 0.2 s, where they took 6.9 s: §10, Appendix E.18.
- `Fs.rename` of a directory onto anything but a directory answering `Left(NotAFile)`, where it answered `Left(NotFound)`, and of anything else onto a directory, where it answered `Left(Other("illegal operation on a directory"))`, or `Left(NotFound)` where the directory's path ends in `/`: Appendix E.17.
- `Os.read` answering what a program writes to standard error while its standard output is always ready, as `yes` makes it, where the error was not read for as long as output came: Appendix E.23.
- `Os.start` at a limit of processes answering `Left(AtLimit("resource temporarily unavailable"))`, where it answered `Left(Other("Resource temporarily unavailable"))`, the host's words. Each other error that Erlang names is written as every other function writes it too: Appendix E.1, E.23.
- A change of the terminal's size told every subscriber where a process subscribes just after it, where those subscribed before were not told: §12.1, Appendix E.16.
- `Terminal.subscribe` in a program that reads its standard input as lines faulting with `the terminal is already read as lines`, where the terminal's mode could not be set too and it answered that: §12.1.
- `Peer.spawn`, `Peer.compute` and the functions beside them answering `Left(NotLoaded(text))` where the peer already holds the function, and the module that one of its foreign functions calls lacks that function there, or is a file the peer's host refuses. The process was started, and it faulted at the call, a compute's caller with it: §8.7, Appendix E.27.
- `Peer.spawn`, `Peer.compute` and the functions beside them given 0 or less sending the peer nothing, where the function could run there though its caller was answered `Left(Timeout)`. `Peer.utilization` given so asks the peer nothing. A name not listed is answered `Left(NotListed)`, as before: Appendix E.0, E.27.
- `Code.load` of an empty path, and of a path with a `/` after a file's name, `leaf.erc/`, answering `Left(NotFound)`, as `Code.hashes` and `Fs.read` do. The first answered `Left(Invalid)`, and the second loaded the file: Appendix E.28.
- `Code.load` from several processes at once made one load at a time, so that a module two loads reach has its bindings evaluated once and both answer `Right(Unit)`. A load asked for meanwhile waits, `Calling` with no callee, and so does one asked for during a session's `:load` or `:reload` or a program's start. Two loads at once evaluated a module's bindings twice, or one answered `Left(Other("this node could not load Util: the host did not load it, not_purged"))`: Appendix E.28, E.21, §11.2.
- `Code.load` that a binding asks for made at once, within the load or the start that evaluates the binding, and settling with it: where that load fails, what the load within loaded is undone and every process its evaluation started is killed. The load around it passes over a module the load within evaluated. A load within evaluated such a module's bindings twice, and kept what it loaded where the load around it failed. A load within of a module whose bindings are being evaluated, or of one that depends on such a module, answers `Left(NotLoaded("the bindings of Base are being evaluated"))` and loads nothing, where it evaluated those bindings again without end: Appendix E.28, E.1.
- A binding that waits for the `Code.load` of a process it started waiting for itself, since that load waits for the load or the start that evaluates the binding to end. `ern run` finds the deadlock, and the load around the binding answers `Left(Other("Outer.loaded:1 faulted: deadlock"))`. The process's load was made at once: Appendix E.28, §8.6.
- `Peer.compute` of a process killed or ended with the peer's program answering `Left(Other("the process was killed"))` or `Left(Other("the process ended with its program"))`, where it answered `"Killed"` or `"ProgramEnd"`: Appendix E.27.
- `NotLoaded(text)` naming the peer that lacked what it names, `the binding M.limit has no value on the peer b`, where it gave the peer's own words, `has no value here`. The peer's line keeps `here`: Appendix E.1, E.27.
- `FaultReport`'s `callee` of a callee that had ended before the call `Ended("<process.84>")`, as `Io.show` writes the process, where it was `None`: Appendix E.21.
- `Code.docBlocks(path)` answering the doc blocks of a compiled module, each by what it documents and each line with its number in the source, `DocBlock(name = "Leaf.word", lines = [#(1, "A leaf.")])`. A `.erc` records its doc lines' numbers for it, and one an earlier `ern` wrote answers `Left(Invalid)`: Appendix E.28, §2.2, §11.1.
- `Io.Error` gaining `NotEmpty`, `NameTooLong`, `BadFile(text)` and `AtLimit(text)`, which `Io.errorText` writes `directory not empty`, `file name too long` and the text. A match on `Io.Error` that names each constructor names these four too: Appendix E.1.
- `Fs.remove` of a directory that is not empty, and `Fs.rename` of a directory onto one, answering `Left(NotEmpty)`, where each answered `Left(Exists)`: Appendix E.17.
- A path with a name longer than the host holds, or longer as a whole, answered by `Fs`, `Code.load` and `Os.start` with `Left(NameTooLong)`, where it was `Left(Other("file name too long"))`: Appendix E.1, E.17, E.23, E.28.
- `Fs.write`, `append`, `makeFile` and `copy` of a path that ends in a separator and that nothing has the name of, and `makeFile` of one whose name a file has, answering `Left(NotAFile)`, where they answered `Left(Other("illegal operation on a directory"))`: Appendix E.17.
- `Tcp.listenTls` and `Tcp.connectTls` answering `Left(BadFile(text))` for a file they cannot read or refuse, and so the first read or write of an accepted socket whose handshake fails over the listener's own file, where each answered `Left(Other(text))` with the same text. Every other failed handshake answers `Left(Other(text))` as before: Appendix E.18.
- `Os.start`, `Os.run` and `Os.startTerminal` answering `Left(BadFile(text))` for a working directory the program cannot be started in, where they answered `Left(Other(text))` with the same text: Appendix E.23.
- A request at the limit of open files answering `Left(AtLimit("too many open files"))`, and one at a full table of processes or of ports `Left(AtLimit("error:system_limit"))`, in `Fs`, `Tcp`, `Os`, `Terminal`, `Peer` and `Code`, where each answered `Left(Other(text))` with the same text. At a full table of ports the text was the host's, `a system limit was hit, probably not enough ports`: §12, §12.5, Appendix E.1.
- `Terminal.subscribe` at the limit of open files answering `Left(AtLimit("too many open files"))`, where it faulted: §12, Appendix E.16.
- A program's first look-up of a host's name at the limit of open files or of ports answering `Left(AtLimit(text))`, as every other operation there does, where the host ended the program with status 1. A node's dial of a peer listed by name fails with the limit too: §12, §12.5, Appendix E.18.
- `Tcp.listenTls` given a certificate's file whose certificate does not decode answering `Left(BadFile("cert.pem: no certificate"))`, where it listened and each handshake failed: Appendix E.18.
- `Fs.copy` of a file that not every user may read making the copy where no other user can open it before its permission bits are set, where it was made with the mask's bits for a moment: Appendix E.17.
- `Int.pow` of a power past the host's largest integer but one bit, `Int.pow(2, 2097152)`, answering it, where it faulted at the host's limit of an integer's size, squaring the base once more than it needed. A large power takes about two fifths of the time, 24 ms for `Int.pow(3, 1100000)` where it took 61 ms: Appendix E.8.
- A search of a `String` finding a line feed that follows a carriage return, at the pair's index, `String.indexOf("a\r\nb", "\n")` is `Some(1)`, where it found none. So `String.split(text, "\n")` of a text from Windows cuts it into lines that each keep their `\r`, and `String.stripSuffix(line, "\n")` takes the line feed. A carriage return is still not found in the pair, nor `"\n\n"` across two: Appendix E.5.
- A search of a `String` stepping the graphemes only near each place its part stands, from the nearest ASCII character before it, where it stepped every grapheme before the match. `String.contains` of a part at the end of 10,000 characters takes 0.4 µs where it took 540 µs, and `indexOf` 4.4 µs, adding the host's count of the graphemes before the match. On a long text with no ASCII character near a match a search takes about a fifth longer than it did, and `indexOf` and `lastIndexOf` twice as long: Appendix E.5.
- `String.toFloat` of a text with a point taking a third of the time at 10 characters, 0.2 µs where it took 0.7, since it looks for the exponent only in a text with no point: Appendix E.5.
- `Char.isFormat(char)`, `true` for a format character, Unicode's category Cf, a bidirectional control, the zero-width joiner U+200D or the byte-order mark U+FEFF among them: Appendix E.6.
- `Test.faultsWith(run, check)`, which passes where `run` faults with a cause that `check` passes, `fn(cause) = String.startsWith(cause, "no route to ")`, and fails naming what came otherwise. Its process's fault is reported nowhere, as `Test.faults`'s is, and a cause `check` refuses shows its trace under the case's line: Appendix E.24.
- `Uri.parse` and `Uri.parseAuthority` answering `None` for a text with more than a port after an IPv6 address's `]`, `http://[::1]8080/`, where the host was `::1]8080` and `Uri.toString` of the answer faulted: Appendix G.12.
- `Markdown.parse` continuing a block quote or a list item on a line that does not mark it only where its last open block is a paragraph, as CommonMark has it. A fenced block, an HTML block, a table and a quote whose underlined heading had ended took the line in: Appendix G.2.
- `Markdown.parse` reading `- - -` after a list of `-` items as a thematic break that ends the list, and an item that begins with a blank line as ending at a blank line, as CommonMark does. The first was read as items nested in an item, and the second took in the text after the blank line: Appendix G.2.
- `Markdown.parse` reading a link's destination and title by CommonMark's rule: a title in parentheses, `\"` in a title, `\)` and every other escaped punctuation in a destination, and spaces, tabs and a line's end around both. Each such link was text or kept its backslashes. A destination whose parentheses do not balance, `b(c`, makes no link, where it made one: Appendix G.2.
- `Markdown.parse` keeping the spaces and tabs at the ends of a link's text, `[ a ]`, as CommonMark does, where it dropped them: Appendix G.2.
- `Markdown.parse` reading as an autolink only a URI with a scheme or an email address, the address's link `mailto:` and the address, where any `<...>` with a `:` or an `@` and no space was a link, `Map<K:V>` among them: Appendix G.2.
- `Markdown.parse` reading a tag alone on its line as CommonMark writes a tag. `<div style="color: red">`, whose attribute holds a `:`, begins an HTML block, where it was a paragraph. `</div x>` and `<a b=>`, which are no tags, are a paragraph, where each began an HTML block: Appendix G.2.
- `Markdown.parse` keeping, in a blank line of a list item's code block or HTML block, the spaces past the item's indentation, as CommonMark does, where it dropped them: Appendix G.2.
- `Markdown.parse` beginning a table in a block quote or a list item only where the delimiter row continues the quote or the item, as GitHub does. `| - |` under `> | h |` is the paragraph's text, where the two were a table: Appendix G.2.
- `Markdown.parse` passing over a byte-order mark at the start of the text, as `Json.parse` does, and reading a carriage return before a CR LF as a line's end of its own: Appendix G.2.
- `Markdown.parse` reading in time that grows with the text, quotes and lists nested to any depth, and blank lines in an item and after such lists, among them, `>` repeated 16,000 times in 5 ms where it took 34 s. A table's rows gain at most 524,288 empty cells together, and a line whose row would need more begins none: Appendix G.2.
- `Markdown.render` and `Markdown.roff` writing a link to an email address once, `<joe@x.org>` and `[joe@x.org](mailto:joe@x.org)` as `joe@x.org`, where each had the address and `(mailto:joe@x.org)` after it: Appendix G.2.
- `Markdown.render` with styles keeping the bold on after strong emphasis inside strong emphasis, where the inner bold turned it off for the rest of the outer: Appendix G.2.
- `Markdown.render` and `Markdown.roff` laying out in time that grows with the document, emphasis, images, lists and quotes nested to any depth, 64,000 bytes of `>` rendered in 12 ms where it took 5 s: Appendix G.2.
- `Markdown.render` leaving out a quote's bar and an item's indentation where it would leave the row no column, so that quotes nested past the width are laid out at the columns left. Such a row had every bar, past the width: Appendix G.2.

### The guides

- `examples/shout.ern` logging the limit of open files, `Io.AtLimit`, waiting a second and accepting again, where it ended with status 1. It ends so for any other error of its accept: Appendix E.18, `examples/shout.ern`.
- `examples/snake.ern` placing its apples from the clock's time, or from the seed the command line gives, `ern run snake.erc 42`, where every game placed the same apples: Appendix E.13, `examples/snake.ern`.
- `examples/interpreter.ern` writing `error: ` before each mistake of a line, `error: unexpected end of input`, as it wrote one before an evaluation's: §7.1, `examples/interpreter.ern`.
- The site's shell panel keeping in view what was being read as it opens, closes and moves, and a page's scroll across back, forward and a reload, where each could put the page at its top. A window narrowed and widened again gives back the layout the visitor chose: §11.2, `site/`.
- The site's shell taking a session whose stop is not answered in 5 seconds as lost, so that Restart starts a new one, where the panel said running and Restart did nothing. A paste waiting for a session that ends is dropped, where the next session was sent it twice. One made while a session stops goes to the next session, where it was lost, and a Stop pressed after a Restart starts none: §11.2, `site/`.
- The site loading whole a page that does not answer in 5 seconds, and a move of the history to a page that must load whole, where the page stayed or the address and the page parted. The bar says that the shell is loading while its scripts load: §11.2, `site/`.
- The site's panel handle dragged by the main button alone, a drag ending however its pointer is let go; the sidebar beside the panel below kept within the page's column; and a page printed with the panel open printing as with it closed: §11.2, `site/`.
- The deployment guide's shell attaching to a service's node as the service's user, from a directory of that user's own, where the superuser made a directory for the operator: `guide/deployment.md`.
- ernest-lang.org's deployment steps attaching the shell as `httpd`, from `ops` in its home, with no `ern` of the operator's. OTP's source archive is checked against its digest before it is unpacked, and the shell's image names its base by its digest. The certificate's hook writes the two files as `httpd`: `guide/deployment.md`, `site/deploy/README.md`.

## 0.16.1, 2026-12-25

Ernest 0.16.1 is a patch of 0.16.0, for what the first projects met. A fault's line names its process as `Io.show` writes it, so that the processes of one spawn site are told apart. A package's manual page names the package and its version, and `ern install` names the packages installed. `ern build` says which release a manifest's `ernest` should name.

A program's module that hides a library is refused where a module from `--load-path` uses that library, in a build, a run, a test and the shell. The compiler helps with a conversion, a `use` and `List.flatten`. `Io.show` escapes each format character, U+200B and U+FEFF among them. `Markdown.parse` begins a table under a paragraph's line, as GitHub does. A TLS file holding a block the host cannot decode is refused in words.

A program written for 0.16.0 is built again, since `ern run`, `ern test`, `ern shell` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.16.1 and one of 0.16.0 connect, as two patches of one minor do. A program's module at a library module's namespace takes another name where a module from `--load-path` uses that library. A root package's `ernest` names at least the release that each named package's `ernest` names. A package installed from a directory has each file beneath its top readable by every user. A peer whose name in `ernest.conf` holds a format character takes another name.

A match on `Left(Invalid)` from `Fs`, `Code.load` or `Os.start` for a name too long becomes one on `Left(Other("file name too long"))`. A test of `Io.show`'s text of a string holding a format character, U+200D in an emoji among them, expects its escape. `Json.RepeatedMember`'s `at` and `errorText` name the name's second appearance. `Markdown.parse` answers a table under a paragraph's line where it answered the paragraph. `ern install` with no argument writes a line on standard error with status 0. A test of a fault's line expects the process before its spawn site, `the process <process.84> of Counter.worker:23 faulted`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.16.0 is the report's diff, `git diff v0.16.0 v0.16.1 -- report/`.

What changed:

### The toolchain and the shell

- A fault's line, `ern run`'s and the shell's, naming the process as `Io.show` writes it before its spawn site, `the process <process.84> of Counter.worker:23 faulted: division by zero`, so that the processes of one spawn site are told apart and the faults of one restarting process show one number, where it read `the process of Counter.worker:23 faulted: division by zero`: §11.2.
- The shell, `ern unpack`, `ern install` and `ern uninstall` writing the host's reason for a file as `Io.errorText` writes it, as every other job does, `file name too long` for a name longer than the host holds, `invalid argument` for a path the host cannot take and `timed out` for a file call past its time, where they wrote `the path is not one the host can take` for the first two and `the file system did not answer` for the third: §11.2, Appendix E.1.
- An unknown `X.toT`, where the namespace `T` exports `fromX`, helped with that conversion, ``help: the conversion from Option to Either is `Either.fromOption` ``, as an unknown `T.fromX` is helped toward `X.toT`, where it had no help or the nearest name's: §11.5.
- An unknown type that is a `use`'s last segment, where the `use`'s target also names a type, `Window` under `use Epx.Window`, helped with ``help: write `Epx.Window`; the `use` names the module``, where it had no help or the nearest name's, `Ordering` for `Order`. The help is given only where the module or the `use`'s target names something else of `Epx`: §11.5.
- A help that writes a `use` naming the module and no name under it, ``write `use Shop.Order`, and `Order` then names it``, where it named the name written, `Order.parse`. It writes no `use` the writer cannot reach, and at the prompt it writes the `:load` first where `:load` would load the module: §11.5.
- A package written for an earlier `ern` whose module does not compile, its line ending with what the program can do, `; name a later release of epx`, where it named nothing to do. An installed package's line ends `; install a later release of http`: §11.9.
- A package's manual page naming the package and its version in its footer, `epx 0.7.0`, where it named Ernest's release, `Ernest 0.16.0`. `ern doc --man` reads the root package's `VERSION` for it, and a named package's `.erc` names its own, `leaf 1.2.0`. A page whose footer would differ is written again, and `ern install` names the version installed: §11.4, §11.9.
- A program's module that hides a library refused where a module from `--load-path` depends on the library's, where `ern build` passed or said `module cycle: Crypto, Leaf`. The refusal names that module, `crypto.ern: Crypto hides the library Crypto, which the module Leaf names; give crypto another name`. `ern run`, `ern test` and the shell refuse such a module so, whatever it exports, where they said `build Leaf again`, which no build mends, or ran it where it exported the library's functions. A run names the first module it takes that depends on the library's, where it could name a package it did not take: §11.1, §11.2.
- `ern install` with no argument naming each installed package and its version in its last line, `ern install: epx 0.7.0 and libsodium 0.2.0 are installed`, where no job named them: §11.9.
- An unknown `List.flatten` or `List.concat` helped with ``help: `List.flatMap(xss, fn(xs) = xs)` joins a list of lists, and `xs <> ys` two lists``, where a job had no help and the shell named `:browse List`: §11.5.
- `ern build` refusing a root package's `ernest` earlier than the latest a named package's names, where it built with no word. One line names the first package of that release, `ern build: package.conf: written for ern from 0.15.0, and matrix 0.4.0 from 0.16.0; write "ernest": "0.16.0"`: §11.9.
- A module found nowhere at or under the namespace of an installed package that the project does not name refused with its cause, where the refusal ended `on the load path`. It ends `; matrix 0.4.0 is installed, and a package reads only what package.conf names`, in `ern build`, `ern doc`, `ern run`, `ern test` and the shell: §11.9, §11.5, §11.2.
- A manifest larger than 1 MiB refused as one fault, `ern build: package.conf: larger than 1 MiB`, by `ern format` too, where a job read it whole. A package's `VERSION` longer than 4 KiB is not of its form, and `ern unpack` and `ern install` read no more of an archive's, where they held it whole: §11.9.
- `ern install dir` refusing a file beneath its top that not every user may read, and a directory it copies that not every user may read and enter, where it published each. The line is `ern install: /home/ada/src/epx/priv/key.pem may not be read by every user`, and a directory's `ern install: /home/ada/src/epx/priv may not be read and entered by every user`: §11.9.
- `ern install dir` refusing a `VERSION` it cannot read, or one neither a directory nor a regular file, in one line, `ern install: /home/ada/src/epx/VERSION: permission denied`, where it also said the file was not of its form: §11.9.
- A module's refusals of first segments found nowhere listing the source root and the load path once, where each refusal listed them. Beside a load path of 1,000 modules, 250 such refusals take 0.28 s, where they took 11.7 s: §11.5.
- A `foreign fn` whose module's name holds a control character or one above U+00FF, or only spaces and soft hyphens, refused at its string as `malformed-implementation`, where `ern build` ended in an internal error. The help is ``the host takes a module's name of Latin-1 characters, and no control character``, or ``the host takes a module's name with a visible character``: §8.4.
- A peer's name in `ernest.conf` holding a format character, U+200B or U+FEFF among them, refused, where only a bidirectional control was, so that a printed process shows the whole name. The line is `ernest.conf: a peer's name holds a format character or a separator: "sto\u200Bre"`: §12.5.
- The shell's `:load`, `:browse`, `:doc` and `:forget` writing a control character or a bidirectional control in the name typed in Ernest's escape, `no documentation for a\u{1B}b`, where each wrote it as it stood: §11, §11.2.

### The library

- A path with a name longer than the host holds, or longer as a whole, answered by `Fs`, `Code.load` and `Os.start` with `Left(Other("file name too long"))`, the host's words, where it was `Left(Invalid)`, and the text `Os.start` and `Tcp.listenTls` answer for such a directory or file ending `file name too long`, where it ended `invalid argument`: Appendix E.1, E.17, E.18, E.23, E.28.
- `Tcp.listenTls` given a key's file whose `ENCRYPTED PRIVATE KEY` block holds no encrypted key answering `Left(Other("key.pem: not a key"))`, where it answered the host's raise, which named no file and could hold the key. A certificate's file holding such a block after its certificate answers `cert.pem: no certificate`: Appendix E.18.
- `Tcp.connectTls` given a file of certificates that holds such a block after its certificate answering `Left(Other("ca.pem: no certificate"))` before the dial, where it answered the host's term, which could hold the key. So does any file of certificates whose text the host cannot decode: Appendix E.18.
- `Json.RepeatedMember`'s `at` placed at the `"` that opens the name's second appearance, and `errorText` writing `the member "port" named again at line 4, column 3`, where both named the object's `{`. A repeat at a text's top level read `named twice in the object at line 1, column 1`: Appendix G.6.
- `List.flatMap`'s page joining a list of lists, `List.flatMap([[1], [2, 3]], fn(xs) = xs)`: `List`'s manual page, §11.4.
- `Markdown.parse` beginning a table at a paragraph's line that a delimiter row follows, the paragraph ending before it, as GitHub draws it, where the table's lines were the paragraph's text. `Markdown.located` gives the table that line's number: Appendix G.2.
- `Io.show` writing each format character, Unicode's category Cf, as its escape, `"a\u{FEFF}b"`, where it wrote U+FEFF, U+200B and U+00AD as themselves, which the eye does not see. `Json.errorText` writes one so, `unexpected '\u{FEFF}' at line 1, column 1`. A path or a value a job's line quotes escapes one too, `a\xEF\xBB\xBFb.ern` and `"\uFEFF"`, and `illegal character` names one by its code point, `illegal character U+FEFF`. The shell's own lines, and a path or a word that `ern unpack`, `ern install` and `ern uninstall` write, hold one that is no bidirectional control as before: §2.1, §11, Appendix E.1.

### The guides

- The style guide saying that an exported declaration's doc example counts only its own sites for a `use`, since it is a module of its own: `guide/style.md`.
- The language guide's §8.7 giving `Bytes.slice`'s arguments, whose third is an end index and not a length, and its §9.2 saying that `ern test` and `ern shell` take `--load-path`, `--libs-dir` and `--package-dir` as `ern run` does: `guide/language.md`.

## 0.16.0, 2026-12-23

Ernest 0.16.0 is the release of `use`. `use Libsodium.SecretBox` before a module's first declaration lets `SecretBox.seal` name `Libsodium.SecretBox.seal` throughout the module, and a `use` at the prompt does the same for the session. `type`, `export`, `abstract` and `foreign` are reserved again, seventeen words in all, and no line break in a module decides what code means. A module's documentation is written `//!`. A `foreign fn` names a host function as Erlang writes it, `'Elixir.String':'valid?'/1` among them.

A TLS listener that cannot read or decode its key or certificate says so in words, where its answer or the host's report could hold the key. The compiler and the shell help with habits brought from other languages, `import`, `pub`, `Nil` and `xs[0]` among them. The site gains a page of packages and a page for each example. Three examples are new: the dining philosophers, the Mandelbrot set computed on peers, and a store sharded over peers that never saw its code.

A program written for 0.15.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote, and `ern build` and `ern doc` a dependency that another build wrote. A node of 0.16.0 and one of 0.15.0 do not connect, as two minor releases never do. A variable, a parameter, a field or a function named `type`, `export`, `abstract` or `foreign` takes another name, `kind` for `type`. A module's doc block is written `//!` where it was `///`, since a `///` block first in its file now documents the first declaration, and is refused where it holds a heading of level two.

A match on `Json.UnexpectedByte(=byte, =at)` becomes one on `Json.UnexpectedCharacter(=char, =at)`, and a `Json.RepeatedMember(name = n)` that a program builds takes the object's position too, `Json.RepeatedMember(name = n, at = p)`. `Io.errorText(Io.NotFound)` reads `no such file or directory`, where it read `not found`. A doc example whose body follows a `fn` or a `let` may take a `;` between them, as `ern test` says where it does. Its modules are formatted again, since `ern format` lays a few forms out anew, a block that opens a call's arguments among them. `ern format --check` now writes what it finds on standard error.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.15.0 is the report's diff, `git diff v0.15.0 v0.16.0 -- report/`.

What changed:

### The language and the report

- `use Libsodium.SecretBox` before a module's first declaration, the target's last segment then naming it throughout the module, `SecretBox.seal` for `Libsodium.SecretBox.seal`, where a module that no namespace around the writer holds was named whole at every site; a `use` that shortens nothing, `use-shortens-nothing`, one whose target is a type, an alias or a constructor, `use-of-declaration`, one whose target another module keeps private, `private-name`, one under `Ernest`, `toolchain-namespace`, and two of one last segment, `duplicate-use`, refused; under a `use` the whole name refused as longer than its shortest form, with the help ``write `SecretBox.seal` ``; and `import`, `open` and `alias` before a nested module's name refused with the help that writes the `use`, ``there is no `import`: write `use Libsodium.SecretBox`, and `SecretBox` then names it``, where `import` and `open` said only that there is none: §4.2, §11.5, Appendix A, Appendix I.
- The helps of a `use`: a target that names a type, an alias or a constructor helped with the name that names it there, ``write `use Libsodium.SecretBox`, and `SecretBox.Key` then names it``, or `` `Box.Key` names it`` under a `use` that gives it; a target whose first segment is another `use`'s last with ``write `use Net.Http.Client` ``; a name unknown under a target with the nearest name the target exports before the way to the module the `use` hides, ``the nearest name Libsodium.Box exports is `Box.opened`; write `Top.Box.open` to reach Top.Box``; and a first segment found nowhere that one module reaches as its last with ``write `use Shop.Order`, and `Order.parse` then names it``: §4.2, §11.5.
- A lowercase name after a module's `use`, `use shop.order`, given the help ``a `use` names a module, whose name begins with an uppercase letter, as in `use Shop.Order` ``, where it had the help of Gleam's `use`, and a string after `use` at the prompt, `use "main.ern"`, the help ``a module is loaded with `:load`, as in `:load Main` ``: §4.2, §11.5.
- `type`, `export`, `abstract` and `foreign` reserved again, seventeen words in all, so that none names a variable, a parameter, a field or a function, a field `type` among them, which takes another name such as `kind`, where each was a name wherever no declaration began: §2.4.
- No line break deciding what code means: the token after a `.` read on any line, `config.` and then `port` selecting `config.port`, where one on a later line was refused, and `type`, `abstract`, `foreign` or `export` after an expression beginning a declaration wherever it stands, where it did only as the first token of its line: §2.1, Appendix A.
- The helps of a closing `.`, a misplaced `use`, a missing `|` and a declaration's word in a block chosen by the tokens, so that `match x { 1 -> 10 2 -> 20 }` on one line has the help of a missing `|`, where it had the help for a call there and the one for clauses on two lines, and a type name after a `.` that follows a call, `Io.println("a").` and then `Io.println("b")`, has the closing `.`'s: §11.5.
- A module's documentation written `//!`, on lines before its first `use` and declaration, and the `///` lines before a declaration one doc block across the blank lines and comments among them, so that a `///` block first in a file documents the first declaration, where a blank line after it gave it to the module and a blank line between a doc block and its declaration was refused; a `//!` anywhere else refused as `detached-doc-block`: §2.2.
- A `//!` in an input at the prompt or a doc example refused with the help ``an input and an example have no module doc block; a comment is written `//` ``; a `///` block first in its file, refused before a `use` or for a heading of level two, given the help ``a module's doc block is written with `//!` ``; and a doc block after `export`, `abstract` or `foreign`, or inside a doc example's declarations or body, refused as `detached-doc-block`, where it was refused as an unexpected token: §2.2, §11.4, §11.5.
- A `foreign fn`'s implementation naming its module and function as Erlang writes an atom, bare or between single quotes with Erlang's escapes, `'Elixir.String':'valid?'/1` and `erlang:'div'/2`, where a name Erlang quotes was refused as `malformed-implementation` however it was written; white space taken only inside quotes, as part of the name; an operator bare only where `erlang` exports it, `erlang:+/2`, where any one to three operator characters were taken, `erlang:+++/2` among them; and the help of `malformed-implementation` saying how each is written, ``write the host's module and function and the arity 1, as `module:function/1`, each as Erlang writes an atom``: §8.4.

### The toolchain and the shell

- The shell reading a `use` at the prompt, which names its target in that input's declarations and in every later input, a later `use` of its last segment replacing it; `:bindings` listing the session's `use`s; `:forget SecretBox` forgetting one, and the `:forget` of every declaration forgetting them too, and `:forget` of a name under which the session holds nothing refused as `the session holds nothing under the name Box`, where it said `the session declares no Box`; `:browse`, `:doc` and completion reading a first segment through them; and `:browse Net`, where `Net` is no module's namespace, listing the modules in scope under it, where it answered `no module Net is in scope`: §11.2.
- Under the session's `use`s, a name the shell writes, in a type, the lines of `:browse` given a name, `:doc`'s heading and declaration and the call's brief, written in the session's names, `Box.open` under `use Libsodium.Box`; `:browse` alone leaving out a module a `use` hides; a `use` of a module not in scope refused as `no module Greet is in scope`, with the `:load` that puts it there; that `:load` given before the help of a module a `use` hides, and the help under an input's own `use` a module's, ``drop the `use` to reach the root's Box``; and `:load Box.Sub` under `use Libsodium.Box` ending `; :load takes a name whole, :load Libsodium.Box.Sub`: §11.2.
- `ern format` writing a module's `use`s one to a line, in the order written, with no blank line among them and one after the last, and a private declaration's doc example that writes a `use` refused as ``a `use` stands in no example of a private declaration``, with the help ``an example of a private declaration has its module's `use`s``: §11.6, §11.2.
- The Emacs mode painting `use` as a word before its target, on its line or the next, and as a name elsewhere, `let use = 1`, and keeping in its column the line after a `let` whose value follows a block comment, and the line after an operator that a block comment and then a line comment follow, where a reindent moved each: §2.4, §11.6.
- `ern test` reading a doc example by its tokens, its `use`s and declarations and then its body, which begins at the first statement that begins no declaration, where a blank line ended its declarations; a body that opens with `(` or `-` straight after a `fn` or a `let` takes a `;` after it, an example with no body is refused with the help ``write the body after the declarations, and end a `fn` or a `let` before it with `;` ``, an unfinished body is refused at its own end, a `let` before the body that binds a pattern or binds with `<-` is refused with the help ``end the `let` with `;`, and the example's body begins at it``, and an example that begins `use =` or `use !` has the help that token has at the prompt: §11.2, §11.5.
- A doc example's failed line writing the diagnostic's help after its message and `; ` wherever it has one, where it wrote one only to qualify a name the module exports: §11.2.
- A call given an argument whose callee is a call that answers `Unit`, the shape a missing `;` makes before a line that opens with `(`, and an operator's mismatch where its left operand is of type `Unit`, given the help ``statements are separated by `;` ``, and a field selected of an expression of type `Unit` the help ``nothing ends with `.`, and statements are separated by `;` ``: §11.5.
- Helps for another language's habits: `pub` before a declaration, ``a declaration is exported with `export`, as `export fn` ``, and at the prompt ``there is no `pub`, and a declaration at the prompt is written without it``; `export opaque type`; `type Msg { ... }`; `use Shop.Order as O`; `use Shop.Order.{parse}`; `let #(x, y) = p` at a module's top level; `xs[0]`; a comprehension, `[f(x) || x <- xs]`; `Nil`, ``there is no `Nil`: the value that says nothing is `Unit`, and an empty list is `[]` ``; `panic`, ``a fault is written `fault("...")` ``; an `Address` where a `Process` is expected, ``write `Process.fromAddress(asker)` ``; and `fn(x) -> x`'s help written ``as in `fn(x) : Int = x + 1` ``, where it read as the fix: §11.5.
- A `receive` whose message type is not determined, in an input at the prompt or a doc example's body, naming no function and given the annotation's help, and a requirement no variable can name given the prompt's help in an example's body too, where each named `$input` or the function the example is compiled into: §4.8, §4.9.
- `ern format` taking out the blank lines among a doc block's lines, which now join one block, setting a comment above a doc block one blank line apart from it and one between a doc block and what it documents with no blank line, and laying out a doc example as `ern test` reads one, its `use`s, its declarations and then its body, where it left an example with declarations and a body as written: §11.6, §11.2.
- `ern format` keeping a first item that opens a brace on its bracket's line where the items after it fit after its closing brace, `spawnMonitored(fn() = {`, the block's lines a step in from the statement, then `}, fn(down) = Ended(down))`, where it laid the bracket one item a line and the block a step in from the column after the parenthesis: §11.6.
- The Emacs mode and the site's code painting `type`, `export`, `abstract` and `foreign` as reserved words wherever they stand, and `//!` as a doc comment: §2.4, §2.2.
- `ern install` and `ern uninstall` ending the line of an installed package written for a later release than the running `ern` with the command that removes it, `ern install: leaf 1.0.0 is written for ern from 0.15.0, and this is ern 0.14.2; ern uninstall leaf`, but for the package the job entered, where the line named no way out: §11.9.
- `ern format` started in a directory whose manifest names a later release than the running `ern` refusing it, as the other jobs do, `ern format: package.conf: written for ern from 0.17.0, and this is ern 0.16.0`, whatever paths it is given, where it laid the modules out in the older `ern`'s layout; it reads nothing else of the manifest: §11.9.
- `ern format --check` saying each module not in the layout on standard error with the command that lays it out, `ern format: src/main.ern: not in the layout; ern format src/main.ern lays it out`, and writing nothing to standard output, where it wrote the module's path alone there: §11.6.
- Each message that says a module depends on another saying that it names it, `no module Util, which Main names, on the load path` and `Main is not compiled, since it names Util, which failed`, where each said `which Main uses` and `since it uses Util`, which now read as a `use`; and a build that misses a module only another module's interface names saying `which A names` of that module, where it named the module being built: §11.1, §11.2.
- A qualified name that names nothing under a module, `App.Modles.User.one()` for `App.Models`, refused as the unknown name it is, where the build took the module before it, `App`, for a dependency and said `module cycle: App, App.Handler` and compiled nothing, or that the module was not compiled, since it named one that failed: §11.1, §4.2.
- A named package linked as `lib/leaf` at another version than its entry's refused with the edit that builds it, `the entry for leaf says 1.2.0, and lib/leaf holds 1.3.0; change the entry to 1.3.0 to build the link`, where it named `ern unpack`, which refuses while the link stands: §11.9.
- A compiled module at a named package's namespace, found under a root that only a `--load-path` adds, refused with leaving the option out first, `leave out --load-path /home/ada/src/epx/build, give epx another name, or start the job in a directory that holds a package.conf`, where it named only a rename: §11.9.
- `ern install` given a word that begins with `https://` or `http://`, the scheme in either case, refused as it was given with what to do, `ern install: https://example.org/epx/epx-0.3.0.tar.gz: ern install reads no network; download the archive and name the file`, where it was taken for a path, `https:/example.org/epx/epx-0.3.0.tar.gz: no such file or directory`: §11.9.
- The host's warning of a module whose `on_load` function failed written unless it repeats the last one written of that module, and, where the function raised, the host's report of the process that ran it not written, but where the function raised beneath as many frames as the host keeps, where a run wrote each at the unit's load and at every call: §11, §12.3.
- An attach that no connection answers saying `ern shell: the peer foo is unreachable, or refused this node's key or its floor`, where it named the key alone, though a node on another floor refuses the shell too: §11.2, §12.5.
- A program in a directory `matrix` or `matrix-demo` finding the `priv` of the package `matrix`, where `code:priv_dir(matrix)` answered a `priv` beside the program: a load path directory not named `ebin` gives up its name to an `ebin` that has it, and the root package's own `ebin` to a named package's; and a program's application `json`, `time` or `uri`, each a name of the toolchain's libraries, finding its own `priv`, where Ernest's own tree was looked in: §11.2, §11.9.
- `ern run`, `ern test` and `ern shell` refusing an application that an option, `--libs-dir` or a `--load-path` directory named `ebin`, and a named package both hold, `ern run: erl/epx, under --libs-dir, and the named package lib/epx both hold the application epx, and the host loads one`, where the option's was loaded in the package's place without a word: §11.9.
- `Enter` taking another line after an input whose last token is a `.`, `q.` and `Io.`, as after `1 +`, where it ran the input and the input was refused: §11.2.
- A `let` with `<-` at the prompt giving a spawned function's mailbox type that nothing fixed `Never`, as a `let` with `=` does, `let far <- Peer.spawn("foo", fn() = Unit, 2000)` among them, where it was refused as not determined or as `crossing-type-variable`: §11.2, §6.2.
- A `let` at the prompt whose pattern is not a name, or that has `<-`, refused where its syntax error stands, `let #(x, y) = #(1 2)` at the `2`, where it was refused at the pattern or at the `<-`: §11.2, §11.5.
- `ern test` of a directory heading a module's run by its file's path too, between parentheses after its name, where another `.erc` under the directory holds a module of that name, `Board (build/board.erc)`, where two runs of one name were headed alike: §11.2.
- `ern config --peer-dir` given a peer whose name is listed already saying what to do, `a/ernest.conf: a peer is named "foo" already; edit its entry there, or remove it and list foo again`: §11.3.

### The library

- `Json.UnexpectedCharacter(char : Char, at : Position)`, the whole character the text holds where it cannot stand, where it was `Json.UnexpectedByte(byte : Int, at : Position)`, the character's first byte, and `Json.errorText` writing it as `Io.show` writes a `Char`, `unexpected '“' at line 1, column 2` and `unexpected '<' at line 1, column 1`, where it wrote ``unexpected `<` `` for printable ASCII and `byte 0xE2` for any other byte: Appendix G.6.
- A number the host cannot hold quoted by `Json.parse` as the text writes it, ``unexpected `1e999` at line 1, column 2``, where it was the host's spelling, `1.0e999`: Appendix G.6.
- `Json.errorText` cutting a sequence or a member's name longer than 40 code points to its first 40 and `…`, where it wrote each whole, so that a far end's million digits made a line of a million characters: Appendix G.6.
- `Json.parse` quoting a high surrogate's escape alone where an escape that is no low one's follows it, ``unexpected `\ud800` at line 1, column 2`` for `"\ud800\u0041"`, where it quoted the two, `\ud800\u0041`: Appendix G.6.
- `Json.RepeatedMember(name : String, at : Position)`, the position of the `{` of the object that names the member twice, `the member "p" named twice in the object at line 1, column 23`, where it had no position: Appendix G.6.
- `Json.parse` passing over a byte-order mark at the text's start and counting positions from the character after it, where it refused the text as `unexpected byte 0xEF at line 1, column 1`: Appendix G.6.
- `NotLoaded`'s text writing a host module and function as the host writes them, quoted where the host quotes an atom, `the module 'Elixir.Foo', which M.f calls, is not here` and `has no function 'valid?'/1 here`, as a fault's cause names them, where it wrote each bare: Appendix E.27.
- `Fs.readAt` and `Fs.statOpen` given an address of the caller's own and 0 milliseconds faulting with `callee is the caller`, as `Address.call`, `Tcp` and `Os` do, where they answered `Left(Timeout)`: §6.6.
- `Io.errorText(Io.NotFound)` reading `no such file or directory`, the host's own words and those of the toolchain's refusals, where it read `not found`, which for a file written into a missing directory said that the file had to be there: Appendix E.1.
- A TLS listener whose certificate or key file the host reads again and then cannot read or refuses failing each handshake with what `listenTls` answers for the file, `Left(Other("key.pem: permission denied"))`, a key encrypted with a password and a key of a kind the host does not take among them, `key.pem: not a key`, a read or write of the socket `accept` answered answering it, where each answered `Left(Closed)`, and a key's file never with the host's term, which could hold the key: Appendix E.18.
- The host's reports of its process of a TLS connection not written where a reread key or certificate the host cannot decode ends the process as it begins, where a run wrote them on standard error, an X25519 key's holding the whole key, and the `accept` waiting answering the socket, where it never answered: §11, Appendix E.18.
- The first read or write given after a socket's handshake has failed, where none waited on it, answering the handshake's failure, `Left(Other(text))`, and later ones `Left(Closed)`, where it answered `Left(Closed)` whenever the socket had learned of the failure first: Appendix E.18.
- `listenTls` given a key's file whose key does not decode answering `key.pem: not a key`, where it answered the host's word, `key.pem: wrong_password`; and given a file whose text the host's decoder raises at, a block that says it is encrypted and is not among them, answering `key.pem: not a key` or `cert.pem: no certificate`, where it answered the raise, which held the key and named no file: Appendix E.18.
- `listenTls` writing a file's name that holds a letter beyond ASCII as it was given in the answer for a file the host refuses, `clé.key: not one key`, where it wrote each byte of the name as a letter, `clÃ©.key`: Appendix E.18.
- `listenTls`'s answer for a file it cannot read, and `Os.start`'s for a working directory it cannot enter, writing `Io.errorText`'s words, `cert.pem: no such file or directory` and `build: the wrong kind of file`, where each wrote the constructor, `cert.pem: NotFound`: Appendix E.18, Appendix E.23.
- `Peer.utilization`'s answer held by the node that asked, as a telling is, with the interval the answer carries, before the call answers, so that a `Peer.computeAnywhere` right after asking each peer can pick one, where only a telling was held and a pick made at once could find none and answer `Left(Unreachable)`: Appendix E.27, §12.6.

### The guides

- The language guide's §7.1 teaching `use`, its `main.ern` naming `Shop.Order` through one, and the style guide's rule that a file writes a `use` for a nested module it names at more than one site, and one it names once whole: `guide/language.md`, `guide/style.md`.
- Ernest code on the site linking a qualified name through its block's own `use`s, `SecretBox.seal` under `use Libsodium.SecretBox` to the declaration of `Libsodium.SecretBox.seal`: §4.2, `site/`.
- The language guide naming seventeen reserved words and five read by position, saying that a field for JSON's `type` takes another name, writing a module's documentation `//!`, and saying where a doc example's body begins: `guide/language.md`, `guide/style.md`.
- The language guide's §9.6 saying how a package is worked on beside its program: its checkout linked as `lib/leaf`, its entry the checkout's version with no `url` or `sha256`, and the program's build writing the checkout's `build`: `guide/language.md`.
- The language guide's §9.6 saying how a package is released: its version committed and tagged, its archive made from the tag by `git archive` under the package's own name, since `ern unpack` refuses the archive GitHub makes of a tag, and never replaced once it is published: `guide/language.md`.
- The site's page of projects becomes Packages, at `/packages/` and in the header, where it was reached from the footer: each package with its version, the least Ernest it is written for, the packages it needs, the platform of its compiled C, its license, a link to its archive and a button that copies its entry of `package.conf`, with the steps that take a package into a project and those that begin one of your own; the packages' module pages under `/packages/` too; and the homepage leading to Install after the tour, the guide and the examples: §11.9, `site/packages.md`.
- The site on a phone showing a page's title first, its contents list folded until it is tapped, and no page wider than the screen; and a module's long name breaking after a dot, in the lists of modules and in its page's title: §11.4, `site/`.
- The homepage's session showing a send the compiler refuses, `send(far, "five")`, with the shell's refusal, and Try it standing under the opening's text, where it stood under the session; and the carets under what a diagnostic refuses painted in every session and console on the site: §11.5, `site/`.
- The argument for Ernest in six claims: the check of foreign code part of the mailbox's claim, a distribution that needs no trusted network, a deadlock found fourth, a restart that keeps the address fifth, with its cost, and little else, seventeen reserved words and generic code that names what it needs; and saying that no load of a module ends a process, that the shell is an Ernest program whose code crosses to a node of another patch release, and where the soundness argument stands: `guide/why.md`.
- The site's page of the shell saying how the shell is written, with a link to its code, and the footer saying that Ernest programs build and serve the site: §11.2, `site/`.
- Three examples, `philosophers`, the dining philosophers, which end in the deadlock's report on every run, `mandelbrot`, the Mandelbrot set with its rows computed on peers, and `sharded_store`, a store whose shards `Peer.spawnMonitored` starts on peers that never saw its code; `services`' `main` told of the store's restart by a restart monitor, at which it asks the new run what it holds, and of the store's end past its group's limit, at which it says so and ends with status 1; `remote_counter`, `mandelbrot` and `sharded_store` built into `build/` and run from there, `ern run build/mandelbrot.erc`, since a node refuses a root that holds the builds of `upgrade/`, where each was built beside its source; `snake` cutting its status line to its board's width, so that a narrow terminal keeps the board whole; and `lease_broker` gone, its deadlock now `philosophers`' and its restart monitor `services`': `examples/`, `guide/language.md`, §5.4, §6.5.
- The examples on the site: a list at `/examples/`, from `examples/README.md`, and a page for each program, its module's doc block as its text, each run shown as a console, and then its code, where a link written for GitHub to a program now leads; the homepage's Examples door, "Show me programs.", in the Report door's place, and the footer's link; and a link around code underlined below it, so that `file_sync.ern` keeps its underscore: §2.2, `site/`.
- The process that reads standard input for another in the language guide's §5.5, the one that reads a socket in the language guide's §8.8, and `sharded_store`'s, each handing a read by `Address.callForever`, which the other answers once it has taken the read, so that the input waits in its stream and a message waits behind one read at most, where each sent its reads with `send` and a file piped in stood whole in the mailbox: `guide/language.md`, `examples/sharded_store.ern`.

## 0.15.0, 2026-12-20

Ernest 0.15.0 is the release of error codes. Every diagnostic names its code after its place, `main.ern:4:5: [no-equality] ...`, from the 156 the report's Appendix I lists, and a doc example that ends in `// refused: no-equality` expects the toolchain to refuse it with that code, which `ern test` checks. A block's local `fn`s are inferred a group at a time, as a module's definitions are, so a local function may be used at two types. A call to the caller's own process faults at once, where it waited. `Tcp.readLine` reads a socket a line at a time within a limit, and `Json.errorText` writes a `Json.Error` in words.

A program written for 0.14.2 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote, and `ern build` and `ern doc` now refuse a dependency that another build wrote. A node of 0.15.0 and one of 0.14.2 do not connect, as two minor releases never do. A local `fn` whose uses alone gave its parameter a type takes an annotation, as a top-level one does, and a local `fn` that spawns a local function with no mailbox type, used above its declaration, is refused at the send, as at the top level. `Address.call` and `Address.callForever` to the caller's own process fault with `callee is the caller`, where they waited.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.14.2 is the report's diff, `git diff v0.14.2 v0.15.0 -- report/`.

What changed:

### The language and the report

- A block's local `fn`s inferred a group at a time, as a module's definitions are, each group before the first `let` or expression that names one of its `fn`s, at any depth, where each was inferred where it stood with the `fn`s it names below it of one type: `fn both() = #(same(1), same("x")); fn same(x) = x` builds, and so does a starter written above the loop it spawns, where each was refused; a local `fn` whose uses alone gave its parameter a type, `let a = twice(1); fn twice(x) = x + x`, is refused as at the top level, `` annotate the parameter, `x : ...` ``; and a block of 2,000 local `fn`s each naming the next is checked in 63 ms, where one of 400 took 4.4 s: §5.4, §3.9.
- A local `fn` that spawns a local function with no mailbox type, used above it, `let a = start(); send(a, 5)`, refused at the `send` as at the top level, where it built, and a call refused so, at the top level as in a block, gains the help ``give the spawned function its mailbox type with `receiving`, the type of the messages it takes``: §5.4, §6.2.
- A process killed while its native code runs stated to end when that code returns, and a long native call to hold its scheduler until then, killed or not, where the report said that a killed process runs until the runtime interrupts it and nothing of native code: §12.
- `Address.call` and `Address.callForever` to the caller's own process, by `self()` or an address adapted onto it, faulting the caller with `callee is the caller` before the request is made, and a wrap's call to the process it delivers to faulting that process, where `callForever` waited for ever, past any restart a supervisor asked for, and `call` waited out its time and answered `None`, the request left in the caller's mailbox: §6.6.
- Two `fn` declarations of one name in a row whose counts of parameters differ refused as two declarations of one name, `value f is declared twice`, where they were refused as one function written in two clauses, with a help to write one clause whose body is a `match`: §4.5.

### The toolchain and the shell

- A `.erc` whose records are not of the kinds a build writes taken for one another build wrote, refused by `ern build`, `ern doc`, `ern run`, `ern test` and the shell in that build's words, compiled again where it is a source's own, passed over by a node started with `--config-dir`, and answered `Left(Invalid)` by `Code.load`, where each job ended with status 70 and `Code.load` faulted its caller: §11, §11.1, §8.7, Appendix E.28.
- Every diagnostic's first line naming its error code in brackets after its place, `main.ern:4:5: [no-equality] ...`, at the prompt as in a build, and a doc example that does not compile failing with the code, `Stock.changed example 1: failed: 4:5: [reserved-word] ...`, where the line named the place and the message alone; the report's new Appendix I lists the codes: §11.5, §11.2, Appendix I.
- A doc example whose last line is `// refused: c` passing as `refused` where its first diagnostic has the error code `c`, and failing where it compiles, `expected the refusal no-equality, and it compiled`, or where it is refused with another code, so that an example can show a refusal a type promises, where every example that did not compile failed: §11.2.
- A doc example's last line read without the spaces and tabs it ends with, so that `// => 2` followed by a space expects `2`, where `// => v` and `// refused: c` took them as part of the value or the code: §11.2.
- `ern build` and `ern doc` of a directory under which no `.ern` stands saying so, `ern build: src holds no .ern`, with status 0, and `ern format` and `ern format --check` saying it too, and `ern doc` making no `_index.md` and no doc root there, where all three said nothing and `ern doc` wrote an empty `_index.md`; a build's cleanup still removes the `.erc` of a source that is gone, after the line: §11.1, §11.4, §11.6.
- `ern build` and `ern doc` refusing a dependency whose `.erc` another build of `ern` wrote, `no module Greet, which Main uses: lp/greet.erc: compiled by ern 0.14.2, and this is ern 0.15.0; compile Greet first`, with status 1, where they read its interface and went on, and `ern run` then refused the dependency however often the program was built; the refusal ends `; ern build builds it`, or `; ern install builds it` in the installation, where the dependency is a named package's; `--verbose` writes no `read` line for a module it refuses; and `ern doc` of a directory compiling a module whose `.erc` another build wrote, where it read it: §11, §11.1, §11.4.

- A package's `ebin` and `priv` stated to stand as they were built, with no job checking that the host can load them, so that a call into a NIF built for another machine faults as §12.3 says, where the report said nothing of which machines a package's native code serves; the guide's §9.6 says that such a package names them in its README: §11.9.
- A `:` between a bitstring segment's specifiers, `<<head:size(31):bytes, last>>`, refused with the help ``specifiers are joined by `-`, as `size(31)-bytes` ``, every specifier of the segment as written, where each part after the `:` is a whole specifier, and where it had none in a pattern and the help of a module's function in an expression; any other token after a segment's specifiers refused with no help, where it had the help of a token after the segment's value, `a call is written ...` for `<<x:bytes y>>`; and an unknown `Int.parse`, `Int.fromString` or `Int.ofString`, or any `T.fromX` or `T.ofX` where `X` exports `toT`, refused with the help ``the conversion from String to Int is `String.toInt` ``, where it had none, and `String.fromInt` the nearest name, `String.fromList`: §11.5.
- `ern install` of a package's directory copying every regular file at its top whose name begins with no dot and that every user may read, but one named `build`, its `LICENSE` and `THIRD_PARTY_LICENSES` among them, beside `src`, `ebin` and `priv`, and passing over a link or any other directory there, an `ebin` or a `priv` that is a regular file refused as no directory, where it was installed as a file, where it copied `package.conf`, `VERSION`, `src`, `ebin` and `priv` alone, and the install of the package's archive kept the notices the directory's left behind; a `package.conf` there that is a directory refused before anything is copied, `ern install: epx/package.conf: is no regular file`, where it was copied and refused at the build's read under the installation's path: §11.9, §11.

### The library

- `Tcp.readLine(socket, limit, ms)` and `Tcp.readLineForever(socket, limit)`, the bytes through the next line feed as they arrived, a line longer than `limit` in parts of `limit` bytes and the last bytes before a close as a line, where a program joined `Tcp.read`'s pieces and found each line feed itself: Appendix E.18.
- `Json.errorText(error)`, a `Json.Error` in words, ``unexpected `<` at line 1, column 1``, and `the member "port" named twice`, the name written as `Io.show` writes it, which stand after a program's own as `Io.errorText`'s do: Appendix G.6.
- `Os.run` keeping no process of its own while it waits, the program owned by its caller as `start`'s is and killed at the caller's restart or death as before, where `Process.live` listed a process of `Os.run`'s beside the program's; a program whose start crosses the caller's restart belongs to the new run, as `start`'s does, and runs on until the caller next restarts or the program ends: Appendix E.23, E.21.

## 0.14.2, 2026-12-15

Ernest 0.14.2 is a patch of 0.14.1, for jobs and functions whose cost grew faster than their input. A build reads the standard library once, and a directory's build, `ern doc` and the shell's `:load` hold one module's parse at a time, so a build of 2,002 modules peaks at 235 MB, where it peaked at 1,044 MB. `ern test` over a directory loads each module once, so a tree of 497 modules tests in 30 s, where it took 48 s.

A long literal of constants is one value, and `ern format` lays out a long line and a long chain of one operator in time linear in them. `Markdown.parse` and the joins and leaves of a `Supervisor` group take time linear in their input, where it grew with the square. `String.words`, `Io.show`, a failing `Test.equal` and `Map`'s and `Set`'s searches make no list of their input first, and `List`'s builders hold no frame for each element. The site shows the manual pages of Ernest's four projects.

A program written for 0.14.1 builds and runs as before once it is built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.14.2 and one of 0.14.1 connect, as two patches of one minor do. `Markdown.parse` closes emphasis at the nearest run of as many of the same mark still open, and reads a code span, an autolink and a link's text before emphasis, as CommonMark 0.31 does, so a text with a stray mark may render otherwise. `ern install` and `ern uninstall` no longer put their change back for an installed package that does not build and does not use the one changed: the job says that package's line, then that the change was made, and its status is 1. `ern uninstall` also keeps the package out where the build refuses.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.14.1 is the report's diff, `git diff v0.14.1 v0.14.2 -- report/`.

What changed:

### The toolchain and the shell

- A build reading the standard library's files once and checking every module against one prelude environment, where it read all 27 files about five times a module and built the environment again for each module it checked: a build of 100 modules that compiles nothing takes 0.29 s, where it took 0.42 s, and one that compiles them 0.58 s, where it took 1.04 s: §11.1.
- The shell listing only the bytes it shows of a `Bytes` value, where it listed every byte before it cut them to its length: a value of 10 MB at the prompt takes the shell 124 MB, where it took 2.2 GB: §11.2.
- The shell editing and painting once the characters that arrive together from a terminal that brackets no paste, where it edited and painted the whole input at each of them: a paste of 10,000 characters at such a terminal takes 0.1 s, where it took 235 s, and one of 100,000 takes 0.9 s: §11.2.
- A directory's build, `ern doc` of a directory and the shell's load of many sources holding one module's parse at a time, where they held every module's parse until they ended: a build of 2,002 modules peaks at 235 MB, where it peaked at 1,044 MB, and `ern doc` of them at 401 MB, where it took 977 MB; a fresh build and `ern doc` of a large tree take 3 to 18% longer, the host's collector's: §11.1, §11.2, §11.4.
- `ern test` over a directory reading, checking and loading each module once, where each module's run read and loaded again every module it reaches, and `--verbose` saying each module once, as it is read: a tree of 497 modules tests in 30 s, where it took 48 s, and one of 2,002 in 522 s, where it did not end in half an hour; `ern run` of a module that reaches 1,992 others starts in 3.4 s, where it took 4.4 s: §11.2.
- A list or a tuple literal of more than 256 constants compiled as the one value it is, where it was built an element at a time, which the host's compiler folds in time that grows with the square of the elements: a list of 10,000 integers in a function builds in 0.47 s, where it took 8.1 s, and one of 30,000 in 0.68 s, where it took 56 s: §11.1.
- `ern format` laying out a line in time that grows with its length, where it cut each token's text by a walk from the line's start, in time that grew with the line's square: a function on one line of 437 KB is laid out in 0.59 s, where it took 25 s, and a module declaring a type of 16,000 constructors, which its page lays out on one line, builds in 0.66 s, where it took 8.0 s: §11.1, §11.6.
- The checks that a `match` covers its type and that no clause of a `match` or a `receive` is redundant taking time that grows with the clauses, where each clause was judged against every clause before it, each constructor of the type against every clause, and a redundant clause's cover found by judging every run of clauses from the first: a `match` with a clause for each of 16,000 constructors builds in 4.1 s, where it took 14.1 s, one of 16,000 integers in 1.6 s, where it took 5.6 s, and one of 16,000 constructors then `_` is refused in 0.9 s, where it took 75 s: §5.9.
- `ern test` checking a module's doc examples in one environment, seeded once with the interfaces of the modules it reaches in time that grows with them, where each example seeded it again and each interface's namespace was found by a walk of those before it: the 21 hubs of a tree of 2,002 modules, each reaching about 1,560, test in 8.1 s, where they took 16 s, and a module of 50,000 lines and 1,099 examples in 9.2 s, where it took 18 s: §11.2.
- `ern format` and `ern build` walking a long chain of one operator once, where they walked it again at each operand: 32,000 operands of `|>` or `+` lay out in under 0.8 s, where they took 25 s, and a chain of 32,000 `<>` of strings builds in 1.3 s, where it took 3.7 s: §11.1, §11.6.
- `ern install` and `ern uninstall` making their change beside an installed package that does not build and does not use the package changed, saying that package's line and then that the change was made, where they put the change back, so that one package written for an earlier release blocked every install and uninstall of the others; and `ern uninstall` keeping the package out where the build refuses the packages left, saying the build's refusals and then that the package was uninstalled, where it put the package back: §11.9.
- `ern install` of a version too early for an installed package saying what stays, `ern install: foo 0.1.0 needs epx from 0.3.0, and the installed epx 0.3.0 stays`, where it said that the version it had just taken out again is installed: §11.9.
- The shell's `:load` reading each module's compiled form and source once, and the standard library's hash once a job, where it decoded a form's interface up to ten times, read a source up to four times and hashed the library's 27 interfaces at each module it took: a module that reaches 1,561 others loads from its compiled forms in 13.5 s, where it took 20.6 s, and one that reaches 422 in 3.4 s, where it took 5.6 s; a source saved while a load reads it is compiled and recorded from one read: §11.2.
- The shell's print of a `String`, a fault's cause and a case's line under `ern test` written by one walk of the text that takes each run needing no escape whole, where each made a list of every character first: with `Test.equal`'s search below, `ern test` of a failing `Test.equal` of two strings of 10 MB takes 0.85 s and 214 MB, where it took 6.5 to 7.0 s and 5.5 to 5.9 GB: §11.2.
- `ern test`, as a case ends, and the shell's `:load` and `:reload` and `Code.load`, as a load is refused, killing the processes it started together, so that none faults with `callee was killed` for a callee the kill took before it, where such a fault was written, ahead of the case's line or the load's answer where it came first: §11.2, Appendix E.28.

### The library

- `Markdown.parse` reading a paragraph's inlines in one pass over its bytes, where it searched to the paragraph's end again from each run of marks, bracket and backtick run that nothing closed: 100 KB of emphasis marks that nothing closes takes 40 ms, where it took 44 s. An ordinary document takes longer: one of 230 KB parses in 60 ms, where it took 32 ms: Appendix G.2.
- `Markdown.parse` closing emphasis at the nearest run of as many of the same mark still open, where it closed the first, so a stray mark no longer takes the emphasis after it; and reading an escaped mark as text, a code span, an autolink and a link's text before emphasis, and no link inside a link, as CommonMark 0.31 has them: Appendix G.2.
- `Markdown.parse` reading a line's indentation and marks by code point, as CommonMark 0.31 does, where it read them by grapheme, and a space and a combining mark after it are one grapheme: a line of the two alone is a paragraph of the mark, where `parse` faulted, and a combining mark after a quote's `>`, a heading's space, a list's marker or a table's `|` no longer hides the mark: Appendix G.2.
- A child joining or leaving a `Supervisor` group at a cost that does not grow with the children in it, where each join was checked against every child and placed by a walk from the oldest, and each leave walked them all: 32,000 children joining one `OneForOne` group, then stopped with it, take 0.72 s, where they took 12.6 s, and 32,000 ending on their own 0.38 s, where they took 12 s: Appendix E.22.
- `String.words` walking the text's graphemes once, each word a part of the text, and `String.toAsciiLower` and `toAsciiUpper` walking its code points, where each made a list of every grapheme or code point first: of 10 MB of English words, `words` takes 1.3 s and 651 MB, where it took 1.7 s and 4,065 MB, `toAsciiLower` 0.2 s and 124 MB, where it took 0.8 s and 1,495 MB, and `toAsciiUpper` 0.4 s and 122 MB, where it took 4.6 s and 3,600 MB; on a short text the two cases take longer, `toAsciiLower` of 10 letters 0.37 µs, where it took 0.16 µs: Appendix E.5.
- A failing `Test.equal` counting graphemes only in the bytes its two texts begin with alike, where it made a list of every grapheme of both texts to find where they part: for two strings of 10 MB, finding where they part takes 17 ms, where it took 2.3 s: Appendix E.24.
- `List.repeat`, `range`, `partition`, `splitWhile` and `tryMap` looping onto an accumulator as the host's `lists` functions do, where each recursed in the body with a frame for each element: at 10 million elements each peaks within 1.1 times the host's counterpart, where they took 1.5 to 5 times, and `tryMap` takes 0.86 s and 1.1 GB, where it took 4.3 s and 5.4 GB; and a raise within the function that `partition`, `splitWhile` or `tryMap` calls no longer reads a frame for each element before it: Appendix E.2.
- `Map.any`, `all` and `find`, and `Set`'s, walking the entries with the host's iterator and stopping at their answer, and `Map.forEach`, `Set.fold` and `Set.forEach` walking with the host's `maps:foreach/2` and `sets:fold/3`, where each made a list of every entry first: of 10 million entries, a search answered by the first entry takes 10 µs, where it took 74 to 88 ms, and holds no list of them, and `Map.forEach` takes 142 ms, where it took 169; `Set.fold` and `Set.forEach` take what the host's `sets:fold/3` does, 292 and 346 ms, where they took 158 and 151: Appendix E.3, E.4.
- `Io.show` of a `String` or of `Bytes` walking its binary and appending to its answer, each run of text needing no escape taken whole, where it made a list of every character or byte first: under `ern run`, 10 MB of text shows in 0.41 s and 124 MB, where it took 1.2 s and 2.3 GB, and 10 MB of bytes in 0.58 s and 154 MB, where they took 1.5 s and 3.6 GB: §9.4, Appendix E.1.

### The guides

- The socket server's line reader searching only the piece just read, where it searched every byte it held at each piece: a line of 1 MB sent in pieces of 1 KB takes 36 ms, where it took 12.6 s; `examples/shout.ern` reads its lines the same way: the guide's §8.8.
- The manual pages of ernest-epx, ernest-http, ernest-httpd and ernest-matrix on the site, each project's under `/projects/<project>/`, written from the release `site/package.conf` names, and linked as Manual pages from its line of Projects; a project's page holds no HTML block, and a link on any page leaves the site only where it begins `https://`, `http://` or `mailto:`, the generator refusing any other: §11.4, `site/`.

## 0.14.1, 2026-12-14

Ernest 0.14.1 is a patch of 0.14.0, for what the first programs on 0.14.0 met. Its errors name their cause where they named another: a type whose field has an error keeps its constructors, a misspelled type or constructor gets the nearest name, a fill from a namespace that does not exist says so, and a compiled form from another build names that build. `Test.reaches` keeps one trace session for the node, so a wait costs about 80 µs where it cost 2 ms, and a process it leaves idle reads `Receiving`. `ern unpack` makes `lib` where there is none. `ern unpack` and `ern install` inflate an archive a piece at a time, so one that holds 400 MB unpacks within 103 MB where it took 2 GB, and a program's input, `Uri`'s decoding, `Markdown.parse` and the shell's screen hold a fraction of what they held.

A program written for 0.14.0 builds and runs as before once it is built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.14.1 and one of 0.14.0 connect, as two patches of one minor do. A `--libs-dir` that names an application's own directory, `--libs-dir erl/epx`, added nothing and is now refused, naming the directory above it, `--libs-dir erl`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.14.0 is the report's diff, `git diff v0.14.0 v0.14.1 -- report/`.

What changed:

### The language and the report

- A doc block's text being its lines joined by line feeds, each line the text after its `///` without one space directly after it and without a carriage return at its end, where it was unstated: §2.2.
- A foreign function's native code, which the host loads from a shared library, holding its caller's scheduler until it returns, unless its shared library marks the function as a long native call, so that other processes, their alarms and the program's end may wait for it, where §10 said that no process prevents others from running: §10, §12, and `guide/language.md` §9.2 for a signal's end.
- A process's full collection run also when the binaries it refers to outside its heap pass a bound the host keeps, where §10 named the old generation's growth and a count of the others alone: §10.

### The toolchain and the shell

- A constructor's or a field's doc block written whole within its item of `ern doc`'s page and manual page, where each block after its first, a paragraph, a list or a code block, stood outside the list: §11.4.
- A package whose module does not compile, and whose `ernest` names an earlier release than the running `ern`'s, named so in a line of its own, `ern install: http 0.1.0 is written for ern 0.13.0, and this is ern 0.14.0`, and `ern install`'s and `ern uninstall`'s last lines saying `and the installed http 0.1.0 stays`, where neither named the release and a line at one version read as a contradiction: §11.9.
- A build's errors written before the lines of the modules they left uncompiled, where the two stood in the order the build met them: §11.1.
- `ern doc src-dir` making its doc root where every module fails, and ending with the modules' errors alone, where it ended with the refusal of `_index.md`'s write: §11.4.
- The refusal of a module found nowhere, by a job that read no root package of its own, naming `--load-path` with the build of the package the file stands in where the module stands there, `and --load-path http-0.2.0/build finds Http`, and `--package-dir` only where a package its manifest names holds the module, where it named `--package-dir`, which did not find the package's own module; and naming neither where every user may write the directory that holds the manifest and it has the sticky bit, where another user could have put there what it names: §11.2.
- A page `ern doc` writes of a package's module names the package in its since lines, `Since http 0.1.0.`, where it wrote `Since 0.1.0.` as Ernest's own pages do, and the shell's `Shift-Tab` brief follows: §11.4, §11.2's **Documentation**.
- A path a help or a refusal writes into a command is written with `./` before it where it begins with `-`, `--package-dir ./-work/app`, which the command then reads as a path and not an option, and `--package-dir`'s clause names the package a file stands in: §11.7, §11.2.
- `ern unpack` makes `lib` where the manifest names a package and there is none, so that the download its refusal names runs; and refuses a `lib` that is a link, `ern unpack: lib is a link, which ern unpack does not follow`, or is there and no directory, before it locks or writes anything, where it unpacked through the link, outside the project: §11.9.
- `ern unpack` and `ern install` inflating an archive a piece at a time, writing each file as they inflate it and holding none whole but its `VERSION`, and `ern install dir` copying each file of a package's directory, where each held every file in memory: an archive of 388 KB that holds 400 MB of zeros unpacks within 103 MB, where it took 2 GB: §11.9.
- The shell showing a program's write without a copy of it where no character of the last write waits, so that a 100 MB write costs the shell 110 MB, where it cost 200: §11.2.
- A `--libs-dir` under which no directory holds `ebin` refused, `ern run: no directory under erl/epx holds ebin, which --libs-dir names`, with `; --libs-dir takes the directory that holds the application: --libs-dir erl` after it where the directory holds `ebin` itself, where it added nothing and the program faulted at its first foreign call: §11.2.
- A prefix `-` on a type without `negate` refused as negation, `negation is not defined on Distance`, with ``help: `fn Distance.negate` declares it`` for a type the module or the session declares, where it was refused as `` `-` is not defined on Distance `` though the type might define `-`: §11.5.
- A refusal of a value bound to its node that names a foreign type another module keeps private saying so, `a value of the foreign type Matrix.HostMatrix, which Matrix keeps private`, where it named a type no page has; and the type named as §11.5 names one, plain where the module or the session declares it, where it was written `M.Own`, and at the prompt `$Input1_1.Own`: §11.5.
- A type whose field's type has an error keeping its constructors and their fields, the field left open, so that `kind.nmae` is refused as `Kind has no field nmae` and a use draws no error of its own from that field, where each use was refused as `Kind has no field name` or `unknown constructor Kind`; and a field declared twice reported alone, where its type's uses drew the same lines: §11.5.
- A fill's namespace found nowhere refused as a qualified name's is, `R(..Lst)` with `no module Lst under the source root or on the load path` and ``help: the nearest name is `List` ``, where it was refused as `` `R(..Lst)` lacks reverse: Lst has no reverse ``: §11.5.
- An unknown type or constructor written unqualified helped with the nearest of those in scope, the module's, the session's or the prelude's, `unknown type Optional` with ``help: the nearest name is `Option` ``, where it had no help: §11.5.
- A compiled form another build of `ern` wrote refused naming the build it records and what mends it, `ern run: build/app.erc: compiled by ern 0.14.0, and this is ern 0.14.1; ern build compiles it again`, or `another build of ern 0.14.0` where the two versions agree, and `another build of ern` where the form records no version or one that is not three numbers, where it named neither; `ern test`, `ern shell` given a file, `ern doc`, a build's refusal of a dependency and the shell's `:load` name it the same way, a form of another format among them, where `:load` loaded a form with no source beside it: §11, §11.2, and §11.2's **Loading and reloading**.

### The library

- `Test.reaches`'s page shows a wait for a process not yet spawned, through its spawner, and says what a held process is in its terms, `Process.Suspended`: Appendix E.24.
- A `Process.status` read, or a second `Test.reaches` given 0 ms, just after `Test.reaches` has passed on idle processes, shows each `Receiving`, where the wait's end signaled every process of the node and a read at times showed one `Running`, and a wait costs about 80 µs, where it cost 2 ms: Appendix E.24.
- `Uri.percentDecode` and `Uri.parseQuery` reading their text once from each `%`, `&` and `+` to the next, where they split it into a list of every part first: 100 MB of `%41` decodes within 230 MB, where it took 7 GB, and a value of 10 MB of `+` within 122 MB, where it took 3.4 GB: Appendix G.12.
- `Os.write` and `Os.run`'s input given the program's helper 64 KiB at a time, each once it has taken the last, where each was given whole: a program given 100 MB in one write runs within 204 MB, where it took 403, and its helper within 2 MB, where it took 66: Appendix E.23.
- `Markdown.parse` and `Markdown.located` letting each line go once its block is read, each gathering its own answer alone, where both held every line and both answers until the text ended: 10 MB of text parses within 513 MB, where it took 755: Appendix G.2.

### The guides

- When a type alias is taken, where it stands and what its comment says, the bar the standard library's aliases meet, where the style guide named none: `guide/style.md`.
- An installed package's page shown by `man` where the installation's `bin` is on `PATH`, and by `man -M` and the prefix's `share/man` otherwise, where the guide promised it everywhere: `guide/language.md`, §9.6.

## 0.14.0, 2026-12-13

Ernest 0.14.0 is the release of three changes to types, and of tests that wait on what they mean. Another module's abstract type has equality only where its declaration derives it, a type may have no constructor, and a type alias names its expansion. `Test.reaches` and `Test.ends` wait on what the host reports, where `Test.until` ran its check again, and `ern test` ends every process a case started as the case ends. A restart ends each listener, socket, open file and program that its run opened and gave to no other process. Only thirteen words are reserved, so a record may have a field named `type`. `Optional` is `Option`. `ern install` installs each package's manual pages, and `Uri` reads a query's pairs. The report stands in five files by concept, and the report, the module pages and the guides are rewritten one rule to a sentence.

A program written for 0.13.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.14.0 and one of 0.13.0 do not connect, as two minor releases never do. Ernest 0.14.0 runs on Erlang/OTP 29, and on Linux a node started with `--config-dir` needs a kernel of 5.3 or later. It is tested on Linux; on macOS the same steps are expected to work, and nothing there is verified.

A top-level `let` whose initializer is no value is no longer generalized where its type holds an abstract type another module declares, so one whose type keeps a variable nothing fixes takes an annotation. With `abstract type Dim(n) = Dim(Int)` and `fn dim(size : Int) : Dim(n)` in the module `Dim`, another module's `let d = Dim.dim(3)` is refused, ``the type of d, Dim.Dim(a), is not determined, and a top-level `let` whose initializer is no value is not generalized where its type holds the abstract type Dim.Dim``, with the help ``annotate it, `let d : Dim.Dim(...) = ...` ``, where `d` was a `Dim.Dim(n)` for every `n`.

So is `let start = #(Random.seed(7), [])`, an abstract type with no parameter stopping the reading too. A name is a value, and `let e = Stack.empty` is generalized as before. The same refusal names an alarm `the abstract type Clock.Alarm`, where it named its representation, `the foreign type Foreign.Term`.

Outside its module an abstract type is without equality unless its declaration ends in `derives equality` or `derives compare`. With `export abstract type Stack(a) = Stack(List(a))` in `stack.ern`, another module's `a == b` on two stacks is refused, `` `==` is not defined on Stack.Stack(Int), an abstract type that derives no equality ``, with the help ``end Stack's declaration in stack.ern with `derives equality` ``, and so are `!=`, `Test.equal`, `List.contains`, a `Map` keyed by stacks and a type that holds one, where each compared the representation. The declaration that ends in `derives equality` builds them as before. `OrderedSet.Set`, `OrderedMap.Map`, `Clock.Alarm`, `Random.Seed` and `Peer.Service` derive it, so a program that compares one is unchanged.

At the prompt, in line mode and in a startup file, `type T` is a whole input, a type with no constructor, and no longer waits for a line that opens with `=`. The line `= A | B` after it is refused, ``expected an expression instead of `=` ``, with the help ``an input ends with its line; write the `=` at the end of the line before it``, where the two lines declared a type of two constructors. A source file reads them as one declaration, as before.

`type Word = String` is refused as before, and its help writes the alias and the wrapper, ``a name for String is written `type alias Word = String`, and a new type that holds one `type Word = Word(String)` ``, where it said there are no type aliases. A dependent that names a private type no exported declaration names, or its constructor, is refused as private, `Plain.Hidden is a type Plain keeps private`, where the type was unknown. `alias` stays an identifier everywhere but after `type`, so no program stops building.

A fill's namespace that names nothing is refused where every field is given beside it, `Ops(..Nope, =compare, toString = Int.toString)` with ``no module Nope under the source root or on the load path``, where it built, and so is one that writes the module's own type qualified, `..Main.Rank` in `main.ern`.

`Test.until` is gone, and a test that ran its check again until it passed waits on what the check means. `Test.reaches(processes, check, ms)` waits until the statuses of the processes pass `check`. `Test.ends(process, ms)` waits until the process has ended and each `Down` of its end has been placed, so a message the test then sends to a watcher arrives after the watcher's `Down`.

`ern test` kills every process a case started as the case ends. A later case that used a server an earlier case started finds none, so a server the cases share is started by a top-level `let`. A process that faulted after its case had ended failed the run, and is now killed before it can.

`Regex.replace` takes the text it writes at every match, and `Regex.replace(text, pattern, fn(found) = ...)` is refused, `the argument does not fit Regex.replace: expected String, found (a) -> String`. Written `Regex.replaceWith`, the call builds as before.

`type`, `export`, `abstract` or `foreign` after an expression on the expression's line is refused, `fn g() : Int = 2 type U = B` with `` the name `type` cannot follow an expression ``, where it began the next declaration. On a line of its own, as `ern format` writes it, the declaration builds as before.

`Optional` is `Option`, and `Either.toOptional` and `Either.fromOptional` are `Either.toOption` and `Either.fromOption`; `Some` and `None` stay. `Optional.map(o, f)` is refused, `no module Optional under the source root or on the load path`, with ``help: the nearest name is `Option` ``, and a type written `Optional(Int)` is refused as `unknown type Optional`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.13.0 is the report's diff, `git diff --color-moved v0.13.0 v0.14.0 -- report/`, which colors the lines that only moved, into `runtime.md` and `shell.md` among them, apart from the rest.

What changed:

### The language and the report

- A top-level `let` whose initializer is no value not generalized where its type holds an abstract type a module other than its own declares, whose fields are not read: §4.4, §4.6.
- A zero from foreign code being `0.0` where a check reads it as a `Float`, and the foreign side's promise where none does, at a type variable among them: §3.1.
- Foreign code promising to test for equality no value at a type variable without the equality constraint: §4.7.
- A bound type being or holding what §3.10 says a type holds, so that a foreign type that is only an argument of a declared type and stands in no field does not bind it, and a type that holds a resource's message type bound as the glossary has it: §3.11.
- The host's class and reason following `raised` in the cause of a foreign function that raises, `raised error:badarg`: §12.3.
- A node being any running runtime, a run without `--config-dir` among them, and each rule of a node with a configuration directory alone saying so, where a run without one was no node: §8.3.
- Another module's abstract type without equality unless its declaration ends in `derives equality` or `derives compare`, and a type that holds one without it, at `==`, `!=` and the equality constraint, where each compared the representation: §3.10, §4.4.
- `derives equality` on an abstract type, which gives it no member, refused on a type that is not abstract and over a field no other module could compare: §3.5, §4.4.
- A `type` declaration without `=`, a type with no constructor and no value, `type Quiet` and `type Void(a, b)`, which has no selector, derives nothing and takes no `abstract`: §3.5, §4.3, §4.4, Appendix A.
- A type alias, `type alias Pair(a) = #(a, a)`, a name for its expansion, which every rule reads, with no hash, no member and no constructor; a type recursive through one as through its expansion: §3.12, §3.9, §4.5, Appendix A, Appendix H.
- A private alias standing in an exported declaration's type, an exported type's fields and an exported alias's body as its expansion: §4.2.
- The prelude's `Never` declared, `type Never`, where it was built in, and the rules that rested on its having no value holding of every type with no constructor: a `receive` in a body receiving one refused, a call of a name whose result is one known never to return, and the foreign boundary taking no value of one and passing an address at one that foreign code was never given: §3.7, §5.2, §6.8, §8.4, §9.3.
- `type`, `export`, `abstract`, `foreign` and `receiving` read at their places, as `alias`, `needs` and `derives` are, and identifiers everywhere else, so that a record may have a field `type` and a hole may hold `\{type}`, where each was reserved; thirteen words reserved: §2.4.
- A `.` that ends a line refused, the token after it standing on the same line, in a selection and a qualified name alike, so that a function ended with `.` has the help for it where the next line begins a declaration: Appendix A, §11.5.
- The five principles naming no form and no exception, principles 2 to 5 each weighed with the others, and a rule holding as its section states it: §0.
- `==` giving the equality constraint only to the variables its type holds, so that a function generic in `m` compares `Peer.Service(m)` values, `List.contains(list, service)` among them, and a type whose parameter no field holds compares at a function type: §3.10.
- A block's local `fn`s that name one another ending together, as a top-level group does, so that one that spawns the other, which sends, builds and runs: §3.9, §6.2.
- A definition's requirements supplied in the order the report states, its statements in order, a call's before its arguments' and an operator's after its operands', `compare(a, b)` a call: §3.10, §4.9.
- The report stating what the code does in some sixty places where it was silent or promised more, among them a `Process` foreign code gives that names a check's process, an address given back on another node, what an adapted address's function asks for, a removed peer's last frames and a fault standing in a test's entry process: §3 to §8, §11, §12, Appendix E, Appendix G.
- The report's ninety sentences past 70 words written as lists or cut at their own joints, their words kept, and the report stating what the code does in six more places: the third help for a type not determined, the order of the subscribers a program's end names, `:browse`'s order, the stream of `the node foo ended`, a heading in `Markdown.render`'s `Plain`, and a certificate out of its dates failing `Tcp.Verified`'s check: §4.8, §11.2, Appendix E.18, Appendix G.2.
- `String.padStart` and `padEnd` said to come out short only where copies of the pad join each other or the string into one grapheme, and the grammar's later tokens named by the paragraphs after its list too: Appendix A, Appendix E.5.
- A `Process` foreign code gives that names a check's process taken to the process behind the check on the check's node, so that `Io.show`, `==`, `Process.status`, `monitor` and `kill` name the target, where each named the check: §8.4.
- A function value foreign code gave, given back to it and called with an argument that does not match, named in the cause by the host's name for it, `an argument of erlang:abs/1 from foreign code does not match Int`, where it was named by a binding that held it or one equal to it, `Main.given`, and otherwise by the boundary's wrapper: §8.4.
- The program's own process, whose address foreign code was never given, a bad value where a foreign function gives it back as `Address(a)` at a variable of its result that no parameter's type names, where it passed and the caller chose the type of what it sent there: §8.4.
- A watcher that calls the process it watches and reads a `Restarted` after the answer unable to tell which run answered, and the answer sent before any restart it has not read of where no `Restarted` waits: §6.9.
- A restart ending each listener, socket, open file and running program its process opened during the run that ends and gave to no other process, the new run beginning once each has ended, so that a server listens on its port again in the function that runs again, where each lived on with no address that reached it: §6.9, Appendix E.17, E.18, E.23.
- `type`, `export`, `abstract` or `foreign` after an expression beginning a declaration only as the first token of its line at a module's top level, and refused as a name after an expression anywhere else, `let y = f export` as `let y = f count` is: §2.1, Appendix A.
- `abstract` before an alias derived by Appendix A, which §11.5 refuses: Appendix A.
- The form's version 5, every definition's hash moving with it, since `==` at a type whose parameter no field holds changed what a definition hashes to: Appendix H.
- The report stating what the code does in nine more places: the checker reporting the first error of each definition and a block's later errors, a wait in `Peer.find`, `Peer.spawn`, `Peer.spawnMonitored` or `Peer.utilization` waited out at an asked restart, a `Process` read where it crosses the boundary, two values `Foreign.term` took compared as the runtime's terms, `Fs.setMode` setting the file's times, `Test.reaches` answering at its first ask whatever its time, `Regex.replaceWith` faulting before `f` is first called, the packages `ern install` names after a failed build, and a read made in a wrap lost with the wrap's message where its recipient restarts while it waits, an adapted address's function sending its result on: §4.4, §6.9, §8.4, §11.5, §11.9, Appendix E.17, E.24, G.13.
- The report's toolchain in three files by concept, `runtime.md` holding §10, §12 and Appendices C and H, `shell.md` the shell's parts of §11.2, and `toolchain.md` the rest of §11, no section's number changed: §10, §11, §12.

### The toolchain and the shell

- A refusal that names a type whose parameter stands in no value position, of `..` or of an operator on it, written where the compiler failed: §11.5.
- `ern install` writing the manual page of each module of the installed packages into the installation's `share/man/man3`, where `man Ernest.Epx` finds it, `ern uninstall` and `make uninstall` removing a package's pages, a `share/man/man3` the job cannot write refused before it writes anything, as the installation's package is, and a page the job cannot write refused after the package's line with `ern install: epx 0.3.0 is installed; ern install writes its pages`, or `ern uninstall: epx 0.3.0 is uninstalled; ern install writes the pages`: §11.9.
- A module found nowhere with no namespace near refused once in a module or an input at the prompt, at its first use, where it was refused at each use: §11.5.
- Three refusals and the help of `--config-dir` naming the flag where they said a node, `; a node started with --config-dir reads every module of its load path`, `a node started with --config-dir needs pidfd_open`, `--attach needs --config-dir, which lists the peer it names`, and `the run's key and peers`: §8.7, §11.2, §11.7, §12.5.
- Each job that reads the root package's manifest, `ern unpack`, `ern doc`, `ern run`, `ern test` and `ern shell` with `ern build`, refusing an `ern` of a release earlier than the manifest's `ernest` with that line alone, `ern unpack: package.conf: written for ern from 0.15.0, and this is ern 0.14.0`, where `ern build` alone refused it, after the manifest's other refusals: §11.9.
- The installation's package held to no such test, so that `ern install` with no argument, after an earlier release is installed over a later one, builds the installed packages, which it refused: §11.9.
- An abstract type's line in `ern doc` and `:browse` ending in its `derives`, `abstract type Stack(a) derives equality`, where the line of one that derives `compare` did not say so: §11.2, §11.4.
- A type declared again at the prompt with its hash unchanged taking the later declaration's `abstract` and `derives equality`, so that after `abstract type V = V(Int)` and then `type V = V(Int)` the constructor `V(1)` builds, where it was refused: §11.2.
- `derives show` refused as `` `derives` names compare or equality, not the name `show` ``, where it said `compare and nothing else`, and two words after `derives` joined by a comma, `derives compare, equality`, as `` `derives` names one of compare and equality ``, where it said `expected a declaration`: §3.5.
- `:browse Prelude`, `:doc` and the prelude's page writing a built-in type as §9.1 and §9.2 list it, `Int`, `Address(m)` and `Map(k=, v)`, where they wrote `type Int`, and `Never` whole, `type Never`: §11.2, §11.4.
- An input that opens with `=`, at the prompt, in line mode and in a startup file, refused with the help ``an input ends with its line; write the `=` at the end of the line before it``: §11.2.
- A type with no constructor named as a value or as a pattern refused as an unknown constructor with a help, ``Quiet is a type with no constructor; a type of one value is declared `type Quiet = Quiet` `` for the module's or the session's, and `Never is a type with no constructor, and has no value` for any other: §3.5, §11.5.
- The help for two types of a recursive group that take different numbers of parameters writing ``declare `type Forest(a) = ...` ``, where it wrote ``declare `type Forest(a)` ``, which now declares a type of its own: §3.9.
- A printed type writing an alias as its expansion, in a diagnostic, at the prompt and in `ern doc`, and an alias's own declaration whole there, `type alias Pair(a) = #(a, a)`: §11.2, §11.4, §11.5.
- The refusals of an alias, each at its place: one that names itself, `the alias Tree names itself`, a parameter its body does not name, `abstract` on one, `derives` after its body, a member of one, one named as a value, and one as a qualified name's first segment or a fill's namespace, `Money is an alias, which is no namespace`, each with the help that writes the fix, ``write `Int.toString` ``, or before a member's name the member's own, ``write `compare(m, m)` ``: §11.5.
- A private alias, a private type that no exported declaration names, and that type's constructor, named by a dependent or at the prompt, refused as private, `Plain.Mat3 is an alias Plain keeps private`, where the type and the constructor were unknown: §11.5.
- The help of a private `foreign type` that another module or the prompt names, or a field selected of a value of one, writing `` `export foreign type Handle` in Plain exports it ``, where it wrote `` `export type Handle` ``, which declares a type with no constructor: §11.5.
- The help of a constructor named as a type, `type Word = String`, writing the alias and the wrapper, and its rename naming `an alias` for an alias: §3.1.
- A type written with another number of arguments than it takes named plain where the module or the session declares it, `Forest takes 0 type arguments, not 1`, where it was named qualified, and at the prompt by an internal name: §11.5.
- The help for a type variable that is no parameter, in a type's fields or an alias's body, writing ``help: `type Box(a) = ...` declares it``, where it wrote `` `type Box(a)` ``, which now declares a type of its own, and the error standing at the variable: §3.9, §11.5.
- At the prompt, `type alias P = Int` a whole input and `type alias P` none; an alias printed with `type alias` and its name, by `:bindings`, `:browse` and completion; and a reload compiling again an alias of the session whose expansion names a type it changes and a declaration that names an alias whose body it changes or that it compiles again: §11.2.
- `ern format` laying out an alias's body after its `=` as a `let`'s: §11.6.
- `ern test` killing every process a case started, directly or through one it started, as the case's process ends, before the case's line, so that a later case meets none of them, a later deadlock is found where a server a case left listening had hidden it and the run waited for ever, and a fault of a case's processes never counts, its line naming the case alone where `, which had ended` marked one that counted: §11.2, §11.8.
- A refused load killing a process its evaluation's chain was spawning as the refusal came, which could run on: §11.2, Appendix E.28.
- An input that begins with `type`, `export`, `abstract` or `foreign` read as an expression where the word ends the input or the next token can continue an expression that begins with a name, `type` by itself a name that `Enter` runs where it waited for a line, and as a declaration otherwise: §11.2.
- `ern unpack`, and `ern install` of an archive, writing a member whose own name begins with a dot, `ebin/.gitignore`, where `ern install dir` passes it over, said by the report: §11.9.
- `ern unpack`, and `ern install` of an archive, unpacking an archive whose directory's name begins with `/` before one of its files, where the job faulted in the host's `erl_tar`: §11.9.
- `ern install` and `ern uninstall` leaving a current package's build and manual pages as they stand, where each run gave every installed package's `.erc` files the current second and wrote their pages again: §11.4, §11.9.
- `ern run`, `ern test` and `ern shell` given a file, and `ern test` given a directory, started outside any package, ending the refusal of a module found nowhere with what they read and `--package-dir` with the directory above the file that holds `package.conf`, `; started outside any package, ern run read the installation's package, and --package-dir app reads the one app/build/app.erc stands in`, the directory written as a word a shell reads back: §11.2, §11.7.
- A `:load` or a `:reload` that comes while another session's runs, and a session's start or end beside one, going on as that one ends, in the order they came, where each waited up to 8 s more: §11.2.
- A fill's namespace resolved where every field is given beside it, so that `..Nope` is refused as a module found nowhere and `..Main.Rank` in `main.ern` as the module's own type written qualified, and at the prompt a module not loaded with the help ``:load Geo puts it in scope``: §4.2, §5.6.
- `ern test` writing its count and running its doc examples where a fault an initializer's wrap leaves stands in its entry process as the tests end, the fault counted outside a case, where it ended at the fault's line: §11.2.
- A session's own process told to no subscriber of faults, and its `Os.exit` faulting on a node the session is attached to, where it ended the shell there: §11.2, Appendix E.21, E.23.
- A private `compare` or `negate` of the module of a type's name, named qualified beside the type's exported member, refused as private, `Main.Stack.compare is a function Main.Stack keeps private`, where it was refused as naming the member: §4.2, §11.5.
- A member declared at arguments of its own, supplied at a type that holds a signature's variable, refused at the call or at the field of a `derives compare`, `total needs Vec(b).+ : (Vec(b), Vec(b)) -> Vec(b), and the member's type is (Vec(Int), Vec(Int)) -> Vec(Int)`, where the whole declaration was refused as `type variable b in the annotation is used as Int`: §3.5, §4.9.
- Four helps made true: a top-level `let` whose annotation writes the variable left told ``write a type in place of a, `let b : #(Int, (...) -> ...) = ...` ``, a lambda's parameter annotated with the variable told ``declare a `fn` with `needs b.compare` ``, a local `fn` told to annotate its signature only where no name around it holds the variable, and a help's form leaving out an effect variable that is not process-only with its `receiving`, `` `g : () -> List(...)` ``: §4.6, §4.9.
- Inside a type's own module, a `toString` declared after its use giving the helps one declared before gives, ``write `toString(m)` ``: §11.5.
- `:reload` failing a loaded module whose source it cannot read as `:load` fails it, `greet.ern: permission denied`, and reloading nothing, where it said `no source has changed`: §11.2.
- A field or a derived `compare` of a previous version's private type refused as private, `Epx$1.Msg.compare is a member Epx$1 keeps private`, with the help ``Epx$1.Msg is of a previous version of Epx, which a reload replaced`` alone, where the help also said `` `export type Msg` in Epx$1 exports it `` and the compare was refused as `Epx$1.Msg has no compare`: §11.2, §11.5.
- At the prompt the help naming a module that hides a library's left out where another compiled form of it now stands first on the load path, which it named in place of the one loaded: §4.2.
- `type = 1` and `type ! 5` at the prompt, and `export`, `abstract` or `foreign` before `=` or `!`, keeping the declaration's refusal with the help for assignment or for a send that the token has after a name: §11.2.
- `ern test`'s entry process named `the tests of Ini` in a fault's line, a kill's line and a `Down`'s site, where it was `Ini.$tests`: §11.2.
- An attach that no connection answers saying `ern shell: the peer foo is unreachable, or refused this node's key`, since a peer that refuses the shell's key is answered as one nothing answers: §11.2.
- `ern install` and `ern uninstall` refusing an installation on a file system mounted read-only with the host's reason alone, `ern install: /usr/local/lib/ernest/build/package: read-only file system`, where they said `permission denied` and who may write there: §11.9.
- A number past the host's range in `ernest.conf` or `package.conf`, `1e400`, refused as `holds a number too large for the host to read`, where it was `is not JSON`, the manifest held to its `ernest` all the same: §11.9, §12.5.
- A path that holds a character the job escapes, a tab among them, written into no help's command, the help or its clause left out, where the command held the escape inside its quotes, `ern config --config-dir 'tab\x09x' makes it`: §11.7.
- A function that receives, given where the module's own annotation of a parameter, a constructor's field, a `let` or a result fixed one that receives nothing, refused with the help that writes that annotation to take it, ``help: `f : (Int) -> Int receiving e` and `: Int receiving e` in twice's declaration let it take a function that receives``, where it had no help: §11.5.
- `ern unpack`, and `ern install` of an archive, unpacking no member under the archive's `build`, which `ern build` writes from `src`, so that a compiled module or a `.beam` an archive carried there no longer runs in place of the source or hides another package's module: §11.9.
- A type of the session that `:reload` compiles again staying abstract or not, and deriving `equality` or not, as the session last declared it, where it took its first declaration's again: §11.2.
- `:load counter.ern`, `:load ./counter.ern`, `:load net/http_client` and `:load Counter.ern` refused with the help that writes the `:load` of the module whose source stands there, `` `:load Counter` loads counter.ern``: §11.2.
- Helps for habits of other languages, each where there was none or one that misled: `True` and `False` ``a Bool is written `true` or `false` ``, `todo` ``a fault is written `fault("...")` ``, `Process.send` ``a send is written `send(address, message)` ``, `List.length` ``List has no length: `List.size` counts``, `erlang:node()` naming the `foreign fn` that declares a function of Erlang's, `let assert` ``use `match` for a pattern that can fail``, a name after `use` writing a callback as a lambda, and a `<-` after a block's statement writing `let n <- o`: §11.5.
- `type`, `export`, `abstract` or `foreign` beginning a declaration in a block refused with the help ``a block declares a `fn` or a `let`, and `type` stands at the module's top level``, where it had the help for a call: §11.5.
- `Down(_)` refused with the help ``write `Down()` to match any Down``, where the help wrote every field by name: §5.10.
- A statement whose type has no constructor refused with the help ``a function that never returns has a type variable for its result, `: a`, as `fault` has``, where its help discarded a value: §11.5.
- The help for `abstract` on an alias the module keeps private writing `` `export abstract type Mat3 = Mat3(...)` ``, where it wrote a private abstract type, which is refused: §11.5.
- The entry process collecting once before the entry point, so that a node's server that waits from the start holds about 2.9 KB, where it held what the bindings' evaluation dropped, up to 115 KB: `guide/deployment.md`, §5.
- The Emacs mode putting a head's `=` that follows the head's line comment in the head's column, as `ern format` does: §11.6.

### The library

- `Uri.parseQuery` and `Uri.queryToString`, a query's name and value pairs read and written as the URL Standard's `application/x-www-form-urlencoded` has them: Appendix G.12.
- `OrderedSet.Set`, `OrderedMap.Map`, `Clock.Alarm`, `Random.Seed` and `Peer.Service` deriving equality, so that another module compares each as before: Appendix E.13, E.15, E.25, E.26, E.27.
- `Process.runEach(list, f)`, `f` run on each element in a process of its own, all at once, and what each ended with answered in the list's order once every one has ended, as `Process.run` answers it: Appendix E.21.
- The module pages said plainer, one rule to a sentence, and fourteen places where a page said other than its section saying what the section says, such as `Test.equal` counting graphemes and a fault's trace being cut at twelve lines: Appendix E, Appendix G.
- The module pages rewritten where a first reader read twice and where a sentence passed 35 words, and twenty-eight more places where a page said other than its section mended: Appendix E, Appendix G.
- `Tcp.listen`, `listenTls`, `connect` and `connectTls` answering `Left(Invalid)` for a link-local IPv6 address, `fe80::1`, before a socket's process starts, where each answered by the host system's own refusal, `connectTls` with `Left(Other(text))`: Appendix E.18.
- A connection the host hands an accept while the listener ends by a kill, a fault or its owner's death is closed, where its socket lived on with no address that reached it: Appendix E.18.
- `Markdown.parse` reading an emphasis mark beside a tab as text, so that the tab is kept, where the mark opened emphasis that lost it: Appendix G.2.
- `Code.load` and the shell's `:load` failing where a fault stands in the evaluator once every binding has its value, as the last binding's fault, where they answered `Right(Unit)`, and a fault that comes to the evaluator once the load has answered ending it, reported at the site of the last binding evaluated, where it stood in its mailbox: Appendix E.28.
- A subscription to faults or to the program's end made in an adapted address's function ending with the process kept for the address, where its target is on another node: §6.5, Appendix E.21, E.23.
- A spawn or a compute that calls a foreign function whose module the peer's host refused to load answering `NotLoaded("the module p_other, which Main.other calls, is here and the host refused it")`, and the peer's line saying so, where both said the module is not here: §8.7, Appendix E.1.
- `Test.reaches`, a wait until the statuses of processes pass a check, asked again only once the host stops running one of them, and `Test.ends`, a wait until a process has ended and each `Down` of its end has been placed, the caller `Calling` while either waits; `Test.until` gone: Appendix E.21, E.24, §12.9.
- A socket that ends while the host holds its bytes sending them by at most two processes, which wait on the host: `close` answers as the host comes to hold none, where it answered at the socket's next look up to a second later, and over TLS the far end reads the record that ends the connection and the close straight after the last byte, where it read them at that look: Appendix E.18.
- `Regex.replace(text, pattern, new)` writing `new` at every match as it stands, as `String.replace` writes its own, and the function of the match `Regex.replaceWith(text, pattern, f)`, where `replace` took the function: Appendix G.13.
- `Option.forEach(option, f)` and `Either.forEach(either, f)`, `f` called for its effect on the value of a `Some` or a `Right`, and not at all for `None` or a `Left`: Appendix E.0, E.10, E.11.
- `Optional` renamed `Option`, the name Standard ML, OCaml and Gleam give the type, its module `option.ern`, and `Either.toOptional` and `Either.fromOptional` renamed `Either.toOption` and `Either.fromOption`, each `since 0.14.0`: Appendix E.10, E.11.

### The guides

- A first service on two nodes, a process offered and found, before the store that keeps its count across a stop grows from it: `guide/language.md`, §8.2.
- The word counter and the work spread over the peers waiting on `Process.runEach`, and the library that waits asking every server at once for the first answer: `guide/language.md`, §4.5, §5.6, §8.1.
- The thirteen reserved words, and the words of a declaration and a type that are names everywhere else: `guide/language.md`, §2.2.
- Why Ernest and the questions said plainer, an answer giving its claim, its evidence and its cost and pointing once at the rest, and the wait of a call ending at its callee's restart too: `guide/why.md`, `guide/faq.md`.
- The guide, the deployment guide and the tour said plainer, one rule to a sentence with fewer citations, and eight places saying what the report says, such as a compute's process killed at its caller's restart too and a bare node ended by an `Os.exit`: `guide/language.md`, `guide/deployment.md`, `tour/README.md`.
- Why Ernest, the questions, the guide, the deployment guide, the tour, the README and the site's pages rewritten where a first reader read twice, no sentence past 35 words: `guide/`, `tour/README.md`, `README.md`, `site/`.
- The lease broker's client asking the broker's new run what it holds when it reads a `Restarted`, so that it keeps a lease the new run lent and drops one the old run lent, whichever run answered: `examples/lease_broker.ern`, §6.9.
- The guide and the deployment guide saying what the report says in ten places, such as `Test.capture` taking what every process the test started wrote and a bare node ending at an `Os.exit` too, and a library frame's line naming the release's source: `guide/language.md`, `guide/deployment.md`.
- A test that asks a server what it did with a worker's `Down` waiting with `Test.ends` before it asks, where it asked again with `Test.until`: `guide/language.md`, §7.1.

## 0.13.0, 2026-12-06

Ernest 0.13.0 is the release in which a fault no `receive` reaches is no longer lost, and a package is installed once. A fault that stands in a mailbox is met at a `receive` or as its process's function returns. `ern install` installs a package for every directory, and `Http` is a package now, `http`. About thirty slips of another language's spelling are answered with Ernest's, and a call that never returns is refused where it is given as a value. A file is read through one open, the `Forever` forms answer `Left(Closed)` where they faulted, a call's wait costs the same however many messages wait, and `Regex` matches a text by the host's `re`.

A program written for 0.12.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.13.0 and one of 0.12.0 do not connect, as two minor releases never do. Ernest 0.13.0 runs on Erlang/OTP 29, and on Linux a node needs a kernel of 5.3 or later. It is tested on Linux; on macOS the same steps are expected to work, and nothing there is verified.

`Http` is no longer a library of the toolchain's: it is the package `http`, which a program installs once as the package's README says, and its code is unchanged. `Fs.readRange` is gone: a file read in ranges is opened once by `Fs.open`, read by `Fs.readAt` and closed by `Fs.close`, so that a file renamed over it between two reads is not mixed into what is read. `monitorService` is `monitorRestarts`, `Os.environment` is `Os.getEnv`, and `Uri.encode` and `Uri.decode` are `Uri.percentEncode` and `Uri.percentDecode`, each answering as it did. A compiled module at a named package's namespace found under another root of the load path is refused, `ern run: /home/ada/src/leaf/build/leaf.erc: Leaf is the package leaf's, which package.conf names; give leaf another name`, where it was passed over.

A fault that stood in a mailbox is met at a `receive`, or as the process's function returns, where a sleep, a call's wait or a load's met it too, so a process that comes to no `receive` meets it only as it returns, a `monitor` whose wrap faults among its uses. A `compare` that the module of a type's name exports is no longer taken as the order of a type that declares none, so `compare` and `<` on that type are refused where they ran that function. A lambda that a block's `let` binds has its requirements supplied before it is generalized, so a member declared at one instance of its type is refused where the lambda applies it at another, where the program built and faulted, and a lambda whose `show` or requirement rests on a local that a later statement fixes is refused.

`Tcp.acceptForever`, `Tcp.readForever` and `Os.readForever` answer `Left(Closed)` on a listener, a socket or a program that had ended or ends while they wait, however it ended, where they faulted with `callee was killed`, `callee had ended`, `callee was closed` or the callee's fault, so a loop that calls one again at each `Left` now spins where the fault ended it. An accept whose caller has ended takes no connection, where it took the next one and closed it. `Markdown.parse` reads a tag's and a declaration's first letter as an ASCII letter, as CommonMark does, so `<Ωx>` alone on its line is a paragraph where it was a `Raw` block.

These answers changed. A process waiting in one of the three `Forever` functions when the entry process returns is answered and runs on until the program's end ends it, and a caller of `Address.callForever` on a socket, a listener or an open file that the program closes while it waits faults with `callee returned without answering`. A read or an accept whose caller restarted while it waited, a supervisor's child restarted with a sibling among them, is dropped, where it took the next piece or the next connection for no one, and so is a read of standard input whose caller ended or restarted while it waited. An end of standard input that comes with the bytes before it is the next read's, where on a terminal that read waited for more. `Process.owned` lists each resource once, and none that the process only reads or accepts on.

`Tcp.listen`, `Tcp.listenTls`, `Tcp.connect` and `Tcp.connectTls` answer `Left(Invalid)`, with no lookup, for a host whose last label is digits alone, `999.1.1.1` or `192.0.2.08`, where they looked it up. An empty `workingDirectory` given to `Os.start`, `Os.startTerminal` or `Os.run` answers `Left(NotFound)`, as an empty path does in `Fs`, where it answered `Left(Invalid)`.

A call's wait and a sleep's no longer grow with the messages waiting, and a supervised child whose function runs a `restarting` of its own no longer loses its supervisor's ask at that function's fault, which hung its group. A process restarted while it waits in `Os.run` no longer leaves the program running, which no process could read or end. A node whose program has ended answers a peer's find, spawn and compute with `Unreachable` at once, where it answered once its output was flushed. What arrives unread as a socket ends is dropped before the host's socket closes, and over TLS the reset at that bound comes up to 5 seconds late, where it came up to 10. `String.lines`, `endsWith` and `stripSuffix` cost a fraction of what they did, `lines` about the host's split.

A value of a foreign type is written as the host writes its term, on one line, where it was `<foreign>`, and at the prompt the host cuts it at the session's `length`. An `Other(text)` that holds the host's description stands on one line, so a handshake that fails reads `...Fatal - Bad Certificate selfsigned_peer` where the reason stood on a second line. Under `Test.capture`, `Io.log` writes no time, so a test of a log line passes where standard error is a file or a pipe as it does at a terminal. A failed `Test.equal` whose two values `Io.show` writes the same, two values of an abstract type outside its module among them, says `expected <abstract>, got another value written the same`, where it said `expected <abstract>, got <abstract>`.

These texts of a job changed. About thirty slips of another language's spelling, Erlang's first, have a help that names Ernest's, as do five names the library writes otherwise, `String.take` and a bare `show` among them, and a name that begins one to three names a module exports is told of them. A call that never returns is refused where it is given as an argument, an operand, an element or a field's value, so `spawn(tick(0))` is told to write `spawn(fn() = tick(0))`, and `Optional.withDefault(o, fault("none"))`, which faulted whatever `o` held, is refused. A call given where its lambda was meant is told to write the lambda wherever the lambda fits, for its effect error and for a mismatch too, so `Process.run(serve(0))` reads ``write `Process.run(fn() = serve(0))` ``.

A field selected of a value whose type another module keeps private, and a record update's path through one, are refused, `Epx.Msg is a type Epx keeps private, and its fields are its module's alone`, where each ended the compiler; a path through another module's abstract type says `Random.Seed is abstract, and its fields are its module's alone`, where it named the type's constructor or counted its constructors. A fill of a field named as a member, `Ops(..Int)` or `Ops(..Coin)` with a field `compare`, is refused with one text whose help adds `=compare` beside the namespace, where it was told to write `compare` or that the type had no `compare`.

A top-level `let` that holds a negated number literal beside a function is generalized, `let t = #(fn(x) = x, -1)`, where it was refused or had its function's effect written as none, and a help that names a parameter writes one that is a pattern whole, `` `#(a, b) : ...` ``, where it wrote a name inside it. `()` where a pattern stands, and a `,` after an expression or a pattern in parentheses, `(a, b)`, have a help that writes `Unit` and the tuple.

A constructor pattern that holds more than one pattern naming no field is refused by the constructor's fields, `Down has named fields` or `None takes no fields`, where it said `a constructor has exactly one positional field`. The help of a requirement that no signature can name names the lambda's parameter to annotate, ``annotate the parameter, `xs : List(...)` ``, or the variable of the enclosing signature, where it said `annotate the value where it is bound`. A `receive` with an `after` alone has a help that writes the `after`'s time as written where it is a field's selection, `Clock.sleep(config.wait)`, where it wrote `...`.

`ern test` names a module's own example `module Shapes.Circle example 1`, where it named it as the type's. `ern doc --man` writes every page in the doc root's `man3`, where `man -M` found none. `ern doc` removes no manual page, where it removed the page of a module whose source is gone, which now stays until it is removed. A member's page, its doc example's case and `:doc` name it by its form, `compare(Int, Int)`, where they named `Int.compare`, and `:browse` names each run of members by their operands' type. `:browse`, `:doc` and `ern doc` name each parameter of `OrderedMap`'s and `OrderedSet`'s functions, where they wrote `_` for a map or a set, and `adapted`'s second parameter `convert`, where they named it `wrap`. At the prompt, the keys typed after a `C-c` that abandons a line stand on the new prompt.

`ern doc`, `:browse`, `:doc` and `Shift-Tab`'s signature name a parameter written as a pattern by the name its `as` gives the whole, `Set(list) as set : Set(a)` as `set : Set(a)`, where they wrote `_` or its type alone, and a call short of such a parameter names it in its help, where it said that there is no partial application. `:doc` and `Shift-Tab`'s signature write a parameter written as a pattern with no `as` as `_ : Plan`, as its page does, where they wrote its type alone.

`ern format` writes a head's result type on a line of its own, a step in, where it does not fit beside the parameters' closing parenthesis, so `ern format --check` names a module laid out by 0.12.0 that holds such a head. It measures each line of a doc block's example with the indentation and the `/// ` before it, so `--check` names a module whose example 0.12.0 laid out past 100 columns so measured.

`ern config` that creates a directory says so on standard error, `created n`, and `ern unpack` that replaces a link at a package's name says `removed the link lib/epx` there, with `--verbose` or without, where each wrote nothing, so a script that reads its standard error reads that line. `ern doc` given a file refuses `--doc-root`, and given a `.erc` refuses `--source-root`, `--build-root` and `--load-path`, where it took each and did nothing with it, so a script that gives it one drops it. `ern doc` of a directory writes its listing of the modules as `_index.md`, where it wrote `index.md`, and documents a root module `Index` as `index.md`, where it refused it. A doc root an earlier release wrote keeps its `index.md` until it is removed, and a link or a script that names the listing names `_index.md`.

`ern shell --attach` refuses a file, `--main`, `--load-path`, `--libs-dir` and `--package-dir` with `is not taken with --attach`, where it said `is not given with --attach`. A `--config-dir` of `ern run`, `ern shell` or `ern test` that names nothing is refused with `; ern config --config-dir nodir makes it` after its text. A host's term in a cause or an `Other(text)` writes text beyond ASCII as text, `{<<"åäö"/utf8>>}`, where it wrote `{<<"Ã¥Ã¤Ã¶">>}`. A given `.erc` at a named package's namespace is refused as `ern run: build/epx.erc: Epx is the package epx's, which package.conf names; give epx another name`, where it said `build/epx.erc holds Epx, the package epx's, which package.conf names`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.12.0 is the report's diff, `git diff v0.12.0 v0.13.0 -- report/`.

What changed:

### The language and the report

- The three cases in which a second spelling may enter: §0.
- The fourteen characters a refusal escapes refused wherever they stand in a source, and a literal as Ernest writes it writing each as `\u{...}`: §2.1.
- A character that begins no token, `§` among them, and a `#` that no `(` follows refused outside a comment, a doc block, a literal and an interpolation: §2.1.
- A hole in a string, `"count is \{count}"`, holding a name or a field of a `String`, a `Char`, an `Int`, a `Float`, a `Bool` or a `Path`: §2.5.
- A type's fields having no selectors outside the module that keeps it private, and no path reaching such a type or an abstract one: §3.5, §5.6.
- A `derives compare` over a field whose type has its `compare` at other arguments than the field's refused at the field: §3.5.
- A tuple ordered by the language's `compare` where each component is, holding its components for an equality, and a known type at a requirement: §3.10, §4.9.
- The module of a type's name declaring a `compare` or a `negate` beside the type's member: §4.2.
- A child module that names its parent's type in a signature depending on its parent, so that the parent naming any of its declarations makes a cycle: §4.2.
- A negated number literal a value, and a value, a constant or a lambda in parentheses that value, constant or lambda: §4.6.
- A prelude type's members declared with the type's name, and what a member whose declaration writes arguments of its own is used at: §4.8, §4.9.
- A requirement in a lambda that a block's `let` binds supplied before the lambda is generalized, as a local `fn`'s is, so a member declared at one instance of its type is no longer applied at another, and a lambda whose `show` or requirement rests on a local fixed later refused: §4.8, §4.9.
- A call that never returns refused where it is given as an argument, a callee, an operand, an element, a field's value or a base: §5.2.
- A fill taking no field from a member: §5.6.
- A pattern in parentheses, and a pattern a diagnostic writes holding the parentheses it needs and no others: §5.10, §11.5, Appendix A.
- A fault that stands in a mailbox met at the `receive` that reaches it or as its process's function returns, and a call's wait and a sleep's cost the same whatever waits: §6.3, §10.
- A fault the runtime gives the entry process ending it at once, under a `restarting` too, and a fault's trace and time those of where it arose: §6.9, §7.3, Appendix E.21.
- A call on a resource the program closes faulting with `callee returned without answering`: §6.6.
- A process waiting in a `Forever` function as the entry process returns running on until the program's end: §8.6.
- A node whose program has ended answering a peer at once, and telling no peer how busy it is: §8.7, Appendix E.27.
- A node keeping its connections through its output's flush and stopping once it is over, and a termination during its stop ending the node at once: §8.7.
- `monitorRestarts` and the restart monitor in place of `monitorService` and the service monitor: §6.9, §8.7, §9.3, §9.5, Appendix E.21.

### The toolchain and the shell

- The fourteen characters escaped in a fault's cause, at the prompt and in a value quoted from `ernest.conf` or a manifest: §11.
- The host's report of a foreign function's module whose file it refuses written, which holds its reason, `module name in object code is p_real`, at the unit's load, at each call and as the call's cause is worded, none written of a `.erc` whose code the host will not load, and a report the emulator makes as the job ends perhaps unwritten: §11, §12.3.
- A source a `.erc` records that is gone written as one `which is not there`: §11.1, §11.2.
- A foreign value cut at the prompt, a module's own example named `module` and a member's by its heading, one `C-c` ending the running input and abandoning the line, what a line `C-c` abandons shows, and a line typed while an input runs drawn with no prompt: §11.2.
- `Enter` running an input whose last token is a `.`: §11.2.
- `ern shell --attach` refusing a file, `--main`, `--load-path`, `--libs-dir` and `--package-dir` with `is not taken with --attach`: §11.2.
- A host's term in a cause or an `Other(text)` written as `~0tp` writes it, text beyond ASCII as text: §11.2.
- A fault's line naming the peer whose compute started its process, `spawned by the peer desk`, as it names a spawn's: §11.2.
- `ern test` writing a case whose process returns with a fault standing `faulted`, the shell reporting such a process, and `ern run`'s status 0 only where no fault stands: §11.2, §11.8.
- `:browse` writing each type as its page's code block writes it, whole, with its constructors and their fields, but for its own name, which is the session's: §11.2.
- `ern config` saying a creation, `created n`, and its refusal of `--listen` for a directory that exists naming the file to edit: §11.3.
- `ern doc` refusing `--doc-root` given a file, and `--source-root`, `--build-root` and `--load-path` given a `.erc`: §11.4, §11.7.
- Every manual page in the doc root's `man3`, and a member headed by its form: §11.2, §11.4.
- `ern doc` removing no manual page, and a doc root holding the documents of one source root, a run removing the document of a module of another: §11.4.
- The listing of a directory's documents named `_index.md`, and a root module `Index` documented as any other: §11.4.
- A parameter written as a pattern named by its `as` in a signature and in the help of a call short of it, and `:doc` and `Shift-Tab` writing one with no `as` as its page does: §11.2, §11.4, §11.5.
- The helps of a first slip, of `String.take`, `Bytes.take`, `List.takeWhile`, `List.dropWhile` and a bare `show`, the lambda's help wherever the lambda fits, and the refusals of a field of a private type and of a fill of a member: §5.6, §11.5.
- The helps of a value wanted as a `String`, of a `Reply` called, of a request without its `Reply`, of a call short of arguments naming what it lacks, of a module found nowhere naming the nearest name, of a type with no order, of a private foreign function or derived `compare`, and of an unknown escape naming the raw string: §11.5.
- The help of a recursive group whose types take different numbers of parameters, naming the declaration to write: §3.9.
- The help of a requirement no signature can name naming the lambda's parameter to annotate, the variable of the enclosing signature, or at the prompt a known type: §4.9.
- The help of a `receive` with an `after` alone writing a time that is a field's selection as written: §6.3.
- The helps of a clause without its `|`, of a `<>` in a pattern, of `p.0`, of a constructor written in lowercase, of a value still in its `Either` or its `Optional`, of `List.sort` given a second argument and of a request whose only field is its `Reply`: §11.5.
- A hole's help writing its type's `toString`, the left operand of `<>` beside a `String` having that help, and a reserved word in a hole told so: §2.5, §11.5.
- A doc example that does not compile saying its line and column: §11.2.
- `:processes` writing a comma before the bytes, `Counter.serve receiving, 3120 bytes`: §11.2.
- A path in a command a help gives, or after an option a refusal names, written as a shell word, `ern config --config-dir 'no such dir'` and `--source-root 'My Projects'`: §11.1, §11.7.
- A `--config-dir` of `ern run`, `ern shell` or `ern test` that names nothing refused with the `ern config` that makes it: §11.7.
- The help of an `import` or an `open` written after an operator, `1 + import List`, and a nearest name's help offering no namespace of the session's, `$Input1_1`: §11.5.
- `ern format` writing a field given or matched by its own name as a pun, and a head's result type on a line of its own where it does not fit beside its parameters: §11.6.
- `ern format` measuring each line of a doc block's example with its indentation and `/// `, and counting no comment that ends a line in its width: §11.6.
- A package installed once by `ern install`, used in any directory with no manifest: §11.9.
- `ern install` with no argument saying that no package is installed, its copy of a directory passing over a name that begins with a dot, a run's refusal of a module of a package not built ending as the build's, and a build removing a stale `.erc` at a named package's namespace: §11.9.
- A compiled module at a named package's namespace under another root of the load path refused, and each refusal at a named package's namespace ending `give leaf another name`: §11.2, §11.9.
- `ern unpack` saying a link it removes, `removed the link lib/epx`, an entry it refuses stopping no other, and its lines said before its refusals: §11.9.
- A read of standard input whose caller ended or restarted dropped: §12.1.
- A peer's name holding none of the fourteen characters, and a node whose carrier cannot start saying `the node did not start`: §12.5.
- A member's qualified name in a form, and the form's version: Appendix H.

### The library

- A declaration's own `since` later than its module's: Appendix E.0.
- A foreign value written as its term, an `Other(text)` on one line, and a log line under `Test.capture` with no time: Appendix E.1, Appendix E.24.
- `Io.log`, a line to standard error with the time first where the job's lines carry one, and `Io.errorText`, an `Io.Error` in words: Appendix E.1.
- `String.lines` splitting by the bytes, and `endsWith` and `stripSuffix` reading from the text's end: Appendix E.5.
- `Char.isAsciiLetter`: Appendix E.6.
- `Fs.open`, `Fs.readAt`, `Fs.statOpen` and `Fs.close` in place of `Fs.readRange`, and `Fs.sync`: Appendix E.17.
- An empty path answering `Left(NotFound)` in each function of `Fs`, and an empty `workingDirectory` in `Os.start`, `Os.startTerminal` and `Os.run`, where it answered `Left(Invalid)`: Appendix E.17, Appendix E.23.
- The `Forever` forms answering `Left(Closed)`, a read or an accept whose caller ended or restarted dropped, and `Os.run` killing its program at its caller's restart: Appendix E.18, Appendix E.23.
- `Os.run` answering `Left(Other("error:system_limit"))` at a full table of processes, where it faulted its caller: §12.5, Appendix E.23.
- `Tcp.listenTls` refusing a key that is not the certificate's, and what arrives unread as a socket ends: Appendix E.18.
- A listener over TLS serving a certificate and a key written over its files within 2 minutes, with no restart: Appendix E.18.
- `Tcp.write` answering as the host's send does, its milliseconds able to wait on the far end's taking of its own bytes, the watermarks counting the bytes of TLS's records, and a write of no bytes sending nothing: Appendix E.18.
- A host text whose last label is digits alone, `999.1.1.1`, answering `Left(Invalid)` from `Tcp.listen`, `listenTls`, `connect` and `connectTls`, where it was looked up: Appendix E.18.
- A socket's buffer for receiving grown by the kernel to match the rate at which the program reads, and kept at its start by a program that reads slower than the far end writes, where it was said to grow as the socket is read: Appendix E.18.
- `Process.owned` listing each resource once: Appendix E.21.
- `Process.status`'s `queued` counting a standing fault and a restart asked for, and its `memory` leaving out a waiting message's binary: Appendix E.21.
- The frame a compute's caller adds joining a run it continues, so a function written on the compute's line and its caller have one line: Appendix E.21.
- A supervised child's `restarting` keeping its supervisor's ask: Appendix E.22.
- `Os.getEnv` in place of `Os.environment`: Appendix E.23.
- `Os.workingDirectory` naming no symbolic link, whichever path reached the directory: Appendix E.23.
- A started program killed with its helper on Linux where the helper is killed from outside the run: Appendix E.23.
- `Fs` looking at a path before it opens it, `Invalid` answered before any other, and an open file, a socket or a program started for a caller that restarted before the answer living on: Appendix E.17, Appendix E.18, Appendix E.23.
- `Os.run` killing the process it keeps, either still listed as it answers: Appendix E.23.
- `Test.equal`'s failure where the two texts are the same, `got another value written the same`: Appendix E.24.
- `Code.running` taking a `fn` whose result is a type variable found nowhere else in its type, a loop's: Appendix E.28.
- `Http` leaving the toolchain's libraries for the package `http`: Appendix G, Appendix G.11.
- `Json.format` and `Json.encode` writing U+007F to U+009F and §2.1's other refused characters as themselves: Appendix G.6.
- `Markdown.located`, a tag's first letter an ASCII letter, and `parse` taking time that grows with a list's items and not with their square: Appendix G.2.
- `Markdown.text`, the inlines' plain text: Appendix G.2.
- `Uri.percentEncode` and `Uri.percentDecode` in place of `Uri.encode` and `Uri.decode`: Appendix G.12.
- `Regex`, a library over the host's `re`, whose pattern matches code points, an empty match stepping past a CR LF as the host does: Appendix G.13.

### The guides

- A name or a field joined to a string literal written in a hole, a chain of `<>` that joins a literal to a name one interpolation, and a long string's split: `guide/style.md`.
- What an address given to foreign code costs, and two ways to give one that ends: `guide/language.md`, §8.5.

## 0.12.0, 2026-11-29

Ernest 0.12.0 is the release of what a first program meets, and of a server's edges. A mistake a first program makes is answered with what to write: an unknown qualified name with the nearest name its namespace exports, and an `=` after an expression, a `->` after a function's parameters, an `after` outside its clause and the name `import` each with a help line. `Tcp` reads a host one way, as `Tcp.ipAddress` reads an address. A fault sent to a listener, a socket or a started program ends it, a close answers once its bytes are with the kernel, and a foreign module that does not load is named in the fault.

A program written for 0.11.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.12.0 and one of 0.11.0 do not connect, as two minor releases never do. Ernest 0.12.0 runs on Erlang/OTP 29, and on Linux a node needs a kernel of 5.3 or later. It is tested on Linux; on macOS the same steps are expected to work, and nothing there is verified.

No name and no type of the library changed, and the language refuses nothing it accepted.

These answers changed. `Tcp.listen`, `Tcp.listenTls`, `Tcp.connect` and `Tcp.connectTls` answer `Left(Invalid)`, with no lookup, for a host that `Tcp.ipAddress` does not read and that the host's own reader of addresses takes for one, `127.1`, `0177.0.0.1`, `0x7f.0.0.1`, `127.0.0.010` or `0`, or that holds `:` or `%`, `::1%1`: such a text was read as an address, or looked up.

A fault sent to a listener, a socket or a started program, by a fault in an adapted address's function or by a message foreign code sent it that fails its check, ends it as a `kill` does, with the reason `Fault(cause)`, where the fault stood unread and the resource lived on; a process waiting in `Tcp.acceptForever`, `Tcp.readForever` or `Os.readForever` on it faults with the fault's cause.

`Tcp.close` over TCP answers once its bytes are with the kernel, where it answered up to a second later, and a close or a kill of a socket whose TLS handshake failed answers at once, where it took 5 seconds. A foreign call into a module that the load path holds and the host cannot load faults with `foreign function m:f/n: m's on_load function failed` or `foreign function m:f/n: the host cannot load m.beam`, where it faulted with `raised error:undef`.

On a node, an `Os.exit` that an adapted address's function calls once the end's wait is over gives the node its status, where the node ended with 0. A fault in the wrap of a `monitor` that such a function made, its target on another node, is the target's, where it ended the process kept for the address or was lost.

These texts of a job changed. An operator, a `compare`, a prefix `-` or a requirement that resolves to another module's member declared without `export` is refused as `Bank.Money.+ is a member Bank keeps private`, with the help that names `export fn Money.+`, where it was told that the type has no such member; so is a `derives compare` over one. A name under `Prelude` that names nothing is `unknown name Prelude.sned`, `unknown type` or `unknown constructor`, where it was `the prelude declares no sned`.

A `->` after a function's parameters is ``a function's result type follows `:` and its body `=`, not `->` ``, where it was ``a function's result is annotated with `:`, not `->` ``. `#(x = 1, y = 2)` and `if c then x = 1 else x` are refused at the `=`, with ``expected `,` or `)` instead of `=` `` and ``expected `else` instead of `=` ``, where the first was a tuple of one component and the second an `if` without an `else`.

A `receive` guard that orders a type variable of the function's signature is refused as §6.3 has it, where it was told that the operand type is not determined. A qualified name of the module's own that it does not declare is `unknown type` alone, where a second error told it to write the name bare. The help of an operand bound by a pattern is `annotate the value where it is bound`, and the first of two `after` clauses has no help.

At the prompt, `:browse` writes a parameter given as a pattern as `_ : T`, as `ern doc` does; an unknown name under a loaded module is no longer answered with the `:load` of the module above it; `#(1` and Enter takes another line; and two errors of one input or command are parted by an empty line.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.11.0 is the report's diff, `git diff v0.11.0 v0.12.0 -- report/`.

What changed:

### The language and the report

- A member taking `export` as a function does, a derived member exported with its type, and where an operator and a requirement find a member: §4.2, §4.8.
- The help of an operator whose operand type nothing fixes reading its right operand, and the `let` form for a local a `let` binds by its name: §4.8.
- What an adapted address's function opens, spawns or asks of the runtime, the process a node keeps for the address, and a fault that process meets: §6.5.
- A fault in an adapted address's function ending a resource's process, and reaching a foreign process as an exit signal or a message: §6.5, §8.4.
- A wrap's fault and a delivery's reaching a recipient with no wait of Ernest's, and a wait in a function the runtime applies: §6.9, §7.4.
- The process a fault is for: §7.3, Appendix F.
- A termination that cuts short an end taking the status of an `Os.exit` since the end began, and the host's interrupt ending the program by its signal: §8.6, §11.8.

### The toolchain and the shell

- The nearest name a namespace exports as the help of an unknown qualified name, type or constructor, a name under `Prelude` among them, and `:browse`'s line at the prompt where none is near: §11.5.
- The help of an `=` after an expression and after a call's argument, of a `->` after a function's parameters, of a refused `after`, and of the name `import`: §11.5.
- The help that names `Process.run` at a top-level `let`, a `receive`'s help there, the help that writes the lambda for a call given whole to `spawn`, and the block that discards a lambda's value where `Unit` is expected: §11.5.
- The refusal of a member its module does not export, a `derives` over one among its uses: §11.5, §4.2.
- An empty line after each error but an input's last at the prompt: §11.5.
- The `:load` that answers an unknown name, for the longest module the session has not loaded: §11.2.
- The host's reports of a failed `on_load` function written: §11.
- When a foreign module's `on_load` function runs, and the causes of a module the host cannot load: §12.3.
- The form's version moving with the release in which what a definition hashes to changed: Appendix H.

### The library

- A host read as `Tcp.ipAddress` reads an address, and the texts the four that open a socket refuse: Appendix E.18.
- `Tcp.ipAddress` answering `None` for a decimal number with a leading zero: Appendix E.18.
- A fault ending a listener, a socket and a started program, and what a call waiting on one answers: Appendix E.18, Appendix E.23.
- When a close answers, the closer's looks, and the host's wait after its own alert: Appendix E.18.
- A fault met at a `Clock.sleep`: Appendix E.15.
- `Http.target` reading an absolute form's and a `CONNECT` request's authority as written: Appendix G.11.
- Which libraries the toolchain holds, any other being a package: Appendix G.
- The draw of `Peer.computeAnywhere` named beside the generator among the choices a section states whole: Appendix E.0.

### The guides

- Erlang's forms beside Ernest's, a table: `guide/language.md`, §10.
- An exported member, and an abstract value shown outside its module: `guide/language.md`, §7.2.

## 0.11.0, 2026-11-26

Ernest 0.11.0 is the release of packages, and of the language, the library and the toolchain held against each other. A package is a directory with a manifest, `package.conf`, which names the packages its modules use, and `ern unpack` puts each under `lib` from its archive. In the library a function that subscribes says so in its name, one that waits without a limit is named `Forever`, and a socket, a listener or a started program that has ended answers `Left(Closed)`. `Bool` has an order. Foreign code's messages are checked at the type their address crossed at. A fault's line names its process, and a deadlock's report and `:processes` say who waits on whom. The shell edits an input of several lines, and every job says a refusal in one form. With it come the sentences of the report that were silent.

A program written for 0.10.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.11.0 and one of 0.10.0 do not connect, as two minor releases never do. Ernest 0.11.0 runs on Erlang/OTP 29, and on Linux a node needs a kernel of 5.3 or later. It is tested on Linux; on macOS the same steps are expected to work, and nothing there is verified.

These names of the library changed. `Peer.computeAt(name, f, ms)` is `Peer.compute(name, f, ms)`, and what was `Peer.compute(f, ms)` is `Peer.computeAnywhere(f, ms)`. `Process.faults` is `Process.subscribeFaults`, `Os.termination` is `Os.subscribeTermination`, `Reply.process` is `Process.fromReply`, `List.span` is `List.splitWhile`, `OrderedSet.min` and `OrderedSet.max` are `OrderedSet.minimum` and `OrderedSet.maximum`, and `Ets.owned` is `Ets.ownedCount`.

These types changed. `Random.nextInt` and `Random.nextFloat` answer the seed first, `#(Seed, Int)` and `#(Seed, Float)`, and `nextInt` draws from 0 to below its second argument, so `Random.nextInt(seed, 5)` is written `Random.nextInt(seed, 6)`; a bound below 1 faults. `Int.toStringBase` answers a `String`, and faults for a base outside 2 to 36. A command's `environment` is an `Os.Environment`: `Os.Inherited(variables)` where it was a list, or `Os.Only(variables)` for those variables alone. A pattern writes `Io.NotLoaded(_)` for `Io.NotLoaded` and `Process.Calling()` for `Process.Calling`. A `match` that covers `Process.Activity` names `Suspended`, and one that covers `Json.Error` names `RepeatedMember`. A `FaultReport`'s `callee` is an `Optional(Process.Callee)`, `Faulted(site)` or `Ended(site)`.

These answers changed. `Bytes.toHex` writes lower-case letters. `Io.show` writes a process as `<process.84>` and an address as `<address.84>`. `Json.parse` answers `RepeatedMember` for an object that names a member twice, where it kept the last. A function of `Tcp` or `Os` that answers an `Either` answers `Left(Closed)` for a socket, a listener or a started program whose process has ended, where it faulted its caller. `Http.writeRequest` and `Http.writeResponse` answer `Left(Protocol(Malformed))` for a header's value that holds a carriage return, a line feed or U+0000, where they faulted. `Tcp.close` answers once the socket's bytes are with the kernel or dropped, where it answered as it was called. `Os.run` given 0 milliseconds answers `Left(Timeout)` and starts nothing, where it started the program.

A failed read of standard input faults the process that asked, where it faulted the entry process. Foreign code gives and takes a `Set` as a set of Erlang's `sets` in its version 2, with no `{set, S}` around it, and a foreign function whose module the host lacks faults with `foreign function m:f/n: no module m on the load path`.

The language refuses three things it accepted. A name twice among a function's parameters, `fn f(x : Int, x : Int)`, is refused. A module at the namespace of a library's module that another library's module uses, a program's `time.ern` beside `Http`, is refused where it is compiled or loaded, and at a node's start whether or not the program uses `Http`: the module is renamed. A spawn or a compute on a peer whose function receives a socket's, a listener's or a started program's messages is refused, the three message types being bound to their node.

These options and texts of a job changed. `--main` takes the function's name alone, `--main check`, and refuses `--main Tools.check`. A refusal of a command line ends by naming `ern <job> --help`, and the job's usage is not written after it. A path that names nothing is `no such file or directory`, where it was `no such file` or `no such directory`. A fault's line reads `the process of Counter.worker:23 faulted: division by zero`, where it began with the site; the entry process's line is as it was. `ern test` writes a last line that counts its cases, `14 cases, 2 failed`, and refuses a module whose source has changed since it was compiled. `ern build file.ern` fails where a module the file uses has a source changed since its `.erc` was compiled. `ern build` writes each `removed build/old.erc` without `--verbose` too.

`ern config --config-dir dir` on a directory that exists prints its public key and exits with status 0, where it failed. Under `--libs-dir` an application is its directory's name up to its first `-`, so `foo-bar` and `foo-1.0` are one application, and the two together are refused. `ern build`, `ern doc`, `ern run`, `ern test` and `ern shell` started in a directory that holds a `package.conf` read it as a manifest, and a job that walks a directory passes over a `lib` beside one.

A node's `ernest.conf` holds no `public-key` and no `utilization`, and a node refuses a file that holds either, `the file has the unknown field public-key`: remove both fields. The node's key is `private-key.pem`'s, and `ern config --config-dir dir` prints its public key for another node's configuration to list. A node measures how busy it is by its run queue, and a program that wants another measure sets it with `Peer.setUtilization`.

A script that points inside an installation finds another tree than 0.9.0's. The toolchain's modules stand under `lib/ernest/build`, `build/toolchain/<part>/ebin`, `build/shared/ebin`, `build/nodes/ebin` and `build/runtime/ebin`, where they stood under `lib/ernest/erl/<part>/ebin`, and the helper that runs a program is `lib/ernest/build/runtime/priv/ern_exec`. The standard library, the shell and the libraries stand under `lib/ernest/build` as before. Since 0.10.0 the build's own modules moved from `build/toolchain/cli/ebin` to `build/toolchain/builder/ebin`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.10.0 is the report's diff, `git diff v0.10.0 v0.11.0 -- report/`.

What changed:

### The language and the report

- Principle 1 overriding where a rule would make what is written mean other than predicted, and what principles 2, 3 and 5 say of a second way, of what a call supplies unwritten and of a constructor a covering `match` names: §0.
- The toolchain held to principles 1 to 3, and a rule of Ernest's own holding at the host's limits: §0.
- A wait of the runtime's own on a party outside the program ending without that party: §0.
- `Bool` ordered, `false` before `true`, in `<`, in a derived `compare` and in a `receive` guard: §3.10, §3.5, §6.3, §9.6.
- A type of several constructors taking a type's name for one of them, and the help where a type's one constructor is named as a type: §3.1.
- `==` on a value of an abstract type outside its module, and what makes a type hold a function, an address or a reply: §3.10, §4.4.
- A socket's, a listener's and a started program's message types bound to their node, and a peer's mailbox type, result type and captured types read at their definition's end: §3.11, §3.9.
- A program's module that hides a library's module another module uses refused, the root one namespace, and the help where a module hides the one a name meant: §4.2, §11.1.
- A name appearing once among a function's parameters: §4.5.
- A top-level binding generalized where its initializer is a tuple, a list, a record update or a fill of values: §4.6.
- What foreign code promises of a function it was given and of a value at a type variable: §4.7, §8.4.
- The helps of a requirement's errors, of a mark written where none is, of an operand whose type nothing fixes and of a `receive` with an `after` alone: §4.9, §4.7, §4.8, §6.3.
- An operations record stated with the fill that makes it: §5.6.
- A guard read neither for redundancy nor for coverage, and the patterns a `match` that does not cover its type is told it lacks: §5.9.
- A `send`, a call and a `Down` to another node waiting where 1 MB waits to be sent there, and what a death and a node's end do with what is not yet placed: §6.2, §6.6, §8.7.
- An adapted address keeping nothing alive on the node that made it, and a fault in its function passing a message sent before it: §6.5.
- A process found through `Code.running` of the function it runs, and what an exported function `Code.running` takes grants: §6.5, §6.10.
- No `Restarted` after the `Down` of a death, two deaths' `Down`s in no order, and a `demonitor` ending the monitors whichever function asked for them: §6.9.
- A fault's cause stated with its rule, a failed read of standard input faulting the process that asked, and what a function answers for an argument outside its domain: §7.4, §12.1.
- What foreign code sends to an address checked at the type the address crossed at, in a process of the check's own, and what a function that crossed returns to foreign code crossing as an argument does: §8.4, §6.4.
- A deadlock found within 100 milliseconds or a second, `Process.run`, `Test.faults` and `Code.load` among its waits, and none found while a shell holds the terminal: §8.6.
- A termination ending the end's flush of pending output: §8.6, §12.4.
- A node that stops in order: what its peers are told, what reaches it meanwhile, and a `Down` its end drops read as `Unreachable`: §8.7, §6.9.
- A top-level function's qualified name in its hash, the hash of the type an address crossed at, and the form's version 3: §8.7, Appendix H.
- What enters the prelude, `Io.debug` the standard library's, and `<>` on a list the runtime's own: §9, §9.4, §9.6.
- What the runtime adds where it keeps a promise the host does not make, the cost of a raise, of a fault, of a record update and of foreign code's checks, and which process pays: §10, §12.9.
- The glossary's terms of a package, of foreign code, of a wrap and of a process a session started: Appendix F.

### The toolchain and the shell

- A package, its manifest `package.conf`, the root package and its named packages under `lib`, their place on the load path, their namespaces, what `ern build` holds them to, and what a version promises from 1.0.0: §11.9.
- `ern unpack`, which puts each named package under `lib` from its archive, checked against its `sha256`: §11.9, §11.
- `--package-dir` of `ern run`, `ern test` and `ern shell`: §11.9, §11.7.
- A refusal written after its job's name, one cause one text in every job, and a refusal of a command line's form naming the job's `--help`: §11.
- A path that names nothing refused as `no such file or directory`, and a name that reaches no regular file never opened as one: §11, §11.7.
- A path of the command line made absolute and resolved once, and a control character in a refusal written as its escape: §11, §11.5.
- What a job trusts, holding what it reads to no owner and no mode but for three tests: §11, §12.5.
- The host started without `ERL_OTP29_FLAGS`, `ERL_ROOTDIR` and `ERL_MAX_PORTS` too, and what it logs written with its time: §11.
- A single-file build compiling the source it is given and no other, and failing where a module it uses has a source changed since its `.erc` was compiled: §11.1.
- A stale `.erc`'s removal said with `--verbose` or without, the advice where a `.erc` holds another namespace, and a file whose name does not end in `.ern`: §11.1.
- A file refused for a taken segment of its namespace, by the first such segment and the part of its path to rename: §11.1, §4.2.
- `--main` taking the function's name alone: §8.1, §11.2, §11.7.
- `ern test` refusing a module whose source has changed since it was compiled, counting its cases on its last line, and naming the case that started a process that faults: §11.2, §11.8.
- A fault's line naming `the process of` its spawn site, the callee where the cause says how it ended, and the peer of a callee on another node: §11.2, §6.6.
- `ern run --verbose` saying how many processes the end ended, and `--verbose` naming the manifest and each named package a job read: §11.2, §11.1.
- An application under `--libs-dir` named up to its first `-`, and where the host finds an application's `priv`: §11.2.
- The runner's section in seventeen numbered parts, `ern reload` and `ern stop` the last: §11.2.
- `:keys`, `:browse` alone, and `:processes` saying each call's callee, whether a time ends it and its age, and each cycle of calls without limit: §11.2.
- An input of several lines edited by its lines, `Home`, `End`, `Delete` and `C-g`, the history's walk and its search, and an input taller than the screen: §11.2.
- What `:load` and `:reload` answer, a line for each module and each failure once, the interrupt killing the evaluator that runs, and a source that appears for a module loaded compiled: §11.2.
- A shell given a file saying which of its modules' sources have changed, and where it finds a source without `--source-root`: §11.2.
- `Os.exit` on a shell's own node, and a killed input's waiting frame: §11.2, Appendix E.23.
- The history's and the startup files' refusals, each with its text, held to a mode and no owner: §11.2.
- `ern reload` and `ern stop` refusing an `ernest.pid` that is not their user's own or is a link: §11.2, §12.5.
- `ern config` printing the public key of a directory that exists, and changing nothing there: §11.3, §11.7.
- `--doc-root` of `ern doc`, a module that fails stopping no other, a parameter written as a pattern shown as `_`, and a module `Index` refused where its document would be the listing: §11.4, §11.7.
- How a diagnostic prints a name, and the code it writes with each name in its shortest resolving form: §11.5.
- A parse error naming the token it found by its kind, the errors that end a module's check, and the helps at `++`, at a private name and at a lambda that receives: §11.5.
- `--verbose` of `ern format`, and a file it cannot read left as it is: §11.6, §11.7.
- A comment that ends its line before a bracket's first item putting that item on a line of its own: §11.6.
- `ern test` ending by the signal that cut short a run's end: §11.8.
- `public-key` and `utilization` gone from `ernest.conf`, and a certificate made from the key where the directory holds none: §12.5, Appendix C.
- A node's refusals of a mode, each with the `chmod` that mends it, of a link at `ernest.pid`, and of a Linux without `pidfd_open`: §12.5.
- A reload refused where the key or `listen` changed, each with its text, and a removed peer served until the host has closed its connection: §12.5, §8.7.

### The library

- The names held against each other: `Process.subscribeFaults`, `Os.subscribeTermination`, `Process.fromReply`, `List.splitWhile`, `OrderedSet.minimum` and `maximum`, `Ets.ownedCount`, and `Peer.compute` on a named peer beside `Peer.computeAnywhere`: Appendix E.2, E.21, E.23, E.25, E.27, Appendix G.1, §9.5.
- A function that waits on what is outside the runtime taking the milliseconds that bound its wait, or named `Forever` and taking none: Appendix E.0 shape rule 8.
- What makes a module the standard library's, a choice stated whole only where the language, the toolchain or the host makes it, the two names kept beside a composition, and the shape rules holding in every library: Appendix E.0.
- `NotLoaded(text)`, and the constructors of `Io.Error` that each system module answers: Appendix E.1, §8.7.
- `Io.show` writing a process as `<process.84>`, with its peer's name where it is of another node, and `Io.debug` listed with its module: Appendix E.1.
- `List.findIndex`, `List.minimum`, `List.maximum`, `List.tryForEach`, and the order in which a list's functions call theirs: Appendix E.2.
- `String.toAsciiLower` and `toAsciiUpper`, `Char`'s too, and `Char.isMark`, `isNumber`, `isPunctuation`, `isSymbol`, `isSeparator` and `isControl`: Appendix E.5, E.6.
- `Int.toStringBase` answering a `String` and faulting for a base outside 2 to 36: Appendix E.8.
- `Random.nextInt` and `nextFloat` answering the seed first, `nextInt` below its bound, and the generator's draws stated: Appendix E.13.
- `Path.from`, and `parent` and `name` of `Path("")`: Appendix E.14.
- `Terminal.width` over the tables of Unicode 17.0: Appendix E.16, §10.
- A file copied onto itself keeping its content, `Fs.remove` answering `Left(Exists)` for a directory that is not empty, and `Fs.makeTempDir`'s directory holding nothing as its path is answered: Appendix E.17.
- `Tcp.acceptForever`, `Tcp.readForever` and `Os.readForever`: Appendix E.18, E.23.
- A socket, a listener or a started program that has ended answering `Left(Closed)`, and a `Forever` form faulting: Appendix E.18, E.23, §7.4.
- `Tcp.close` answering once the socket's bytes are with the kernel or dropped, and `Tcp.closeListener` and `Os.closeInput` once the close is made: Appendix E.18, E.23.
- `Tcp.read` answering one piece, what an unread socket holds, a failed write losing what had arrived, and `accept` at the limit of open files: Appendix E.18.
- `Tcp.ipAddress`, the form of the host `Tcp.remote` answers, and a renegotiation over TLS 1.2 refused: Appendix E.18.
- `Bytes.splitOnce`, and `Bytes.toHex` in lower case: Appendix E.20.
- `Process.Calling` with its callee, whether a time ends its wait and its moment, `Suspended`, `Process.peer`, and `status` of a process the runtime did not start: Appendix E.21.
- A `FaultReport`'s `callee` a `Callee`, `Faulted` or `Ended`, a cut trace's last line, and what the host says of a raise on a trace's first: Appendix E.21, §12.3.
- A supervisor's child that waits to run again, and a group no process runs: Appendix E.22.
- `Os.Environment`, `Inherited` or `Only`, as a command's `environment`: Appendix E.23.
- A started program killed by the host's kill signal with its process group, what a write that timed out leaves, an echo under a terminal, and `resize` on a program whose process has ended: Appendix E.23.
- `Test.faults` carrying the trace of another fault beneath its case's line: Appendix E.24.
- `OrderedMap.minimum` and `maximum`: Appendix E.26.
- A telling opening no connection, and a find, a spawn, a compute and a utilization waiting as a `send` waits: Appendix E.27.
- `Code.load` answering `Left(NotAFile)` for a named pipe, a device or a socket, and `Left(Invalid)` for a module at a named package's namespace and for one that hides a library's: Appendix E.28.
- A library written elsewhere used as a package, and the four libraries the toolchain's own jobs call: Appendix G.
- `Markdown.parse` answering no empty block, and `roff` one line at least: Appendix G.2.
- `Ansi.clearRow`, and `Utilization.cpu` answering `None` where the host's service does not answer in time: Appendix G.3, G.4.
- `Json.RepeatedMember`, an object that names a member twice an error: Appendix G.6.
- `Crypto.sha256` and `Crypto.bitXor`: Appendix G.9.
- `Http.filePath`, `Http.elements`, a target's path and query percent-encoded as it is read, the chunked coding's lines, and `Protocol(Malformed)` from a write: Appendix G.11.
- `Http.reason` by IANA's registry, `Http.date` faulting outside the years 0 to 9999, and a header's name compared in ASCII case: Appendix G.11.
- `Uri.encode` and `Uri.toString`: Appendix G.12.

### The runtime

- A `Set` crossing to foreign code as a set of `sets` in its version 2 with nothing around it, a `Process` as its pid, and how foreign code sends to an address and calls a function: §12.2.
- A foreign function whose module or function the host lacks faulting with a cause of its own, and a return's mismatch naming the part that fails: §12.3, §8.4.
- A deadlock's report naming each group's callee, and the faulting process's: §12.4.
- A frame of a process that waits in a `receive` naming the `receive`'s own line: Appendix E.21.
- `Escape` delivered after 50 milliseconds, a paste ended after 200, a paste bracketed only where standard output is the terminal too, and `C-c` delivered as `Interrupt`: §12.1.
- A loss run once the host has closed the connection, and a node's end telling one peer after another: §12.6, §10, §8.7.
- The run queue the one measure of how busy a node is: §12.8, Appendix E.27.

## 0.10.0, 2026-11-10

Ernest 0.10.0 is the release of what building and running ernest-httpd taught. A node lives at the host's limits, of processes, of ports and of open files, each request past a limit answered with the host's refusal. A qualified name resolves from the writer's namespace outward and is written in its shortest form. `kill` takes a `Process`. `Process.run` answers a worker's value or the reason it ended, and `Test.capture` what a run wrote. A program is started with its environment and its working directory, and sent a signal. Text is read from bytes that are not all UTF-8. `libs/uri` reads a URI reference, and `Http` reads a target and cookies and writes to a socket. A listener takes the largest backlog the host keeps. What the host logs goes to standard error. With it come the sentences of the report that were silent, and what was decided before the release.

A program written for 0.9.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.10.0 and one of 0.9.0 do not connect, as two minor releases never do. `kill` takes a `Process` and `Process.kill` went, so a site that holds an address writes `kill(Process.fromAddress(worker))`. A qualified name is written in its shortest resolving form from its module's place: one written longer is refused, and its help writes the short one. No segment of a module's namespace is a taken one at any depth, so a module at `fides/io.ern` is renamed. `Os.Command` has `environment` and `workingDirectory`, so a command written whole names them, and `Os.command(program, arguments)` writes one with the defaults, updated with `..` for a field it sets.

`Http.ReadError` is `SocketError`. A pipe into a parenthesized pipe is a value applied, `x |> (a |> f)` being `f(a)(x)`, so a program that meant `f(x, a)` writes `x |> f(a)`. An `or` inside a pattern is refused, and the clause's alternatives are written out whole. A `receive` in the function given to `Test.faults`, where nothing fixed its mailbox type, is refused as a spawned function's is. `Terminal.subscribe` answers `Left(Other(text))` where the terminal's mode cannot be set, and a request of `Fs`, `Tcp`, `Os` or `Terminal` at a full table of processes answers `Left(Other("error:system_limit"))`. A job the hangup ends exits with 129, and one whose standard output or standard error can no longer be written with 141.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.9.0 is the report's diff, `git diff v0.9.0 v0.10.0 -- report/`.

What changed:

### The language and the report

- A qualified name resolved from the writer's namespace outward, written in its shortest resolving form, and no segment of a module namespace a taken one at any depth: §4.2, §11.1, §11.5, Appendix F.
- `kill` taking a `Process`, and a `Process` the identity `kill` ends: §6.5, §6.9, §9.5, Appendix E.21.
- A pipe's right-hand side, and a lambda, an `if` or a pipe in parentheses a value applied: §5.7, §5.1, Appendix H.
- An `or` standing between a clause's whole patterns: §5.10, §11.5.
- A restart going on without a wrap the runtime has no room to apply: §6.9.
- A request a rule refuses faulting its process, a failure no request stands behind faulting the entry process, and a failure in the runtime faulting with the host's class and reason: §7.4.
- A refused load's values taken back, and a read of one faulting: §7.4, §11.2, Appendix E.28.
- The shell's code crossing to the node it attaches to as a program's does, and a top-level binding staying the node's: §4.6, §8.7, §11.2, §12.7.
- A value reclaimed in two generations, a waiting process collected where the host lets go a value it references, and what a `kill`, a wrap's delivery and a raise cost: §10.
- A wait of the node's own on what the host does not signal a time the report states: §0.
- A use site's qualified name in its shortest resolving form, and the root tie by the load path: §4.2.
- A patch release's floor stated once: §8.7, §12.5.
- The report's glossary: `authority`, `interrupt`, `percent-encoding`, `termination`, `URI reference`, and `segment` with TCP's: Appendix F.

### The toolchain and the shell

- A word of the command line that is not UTF-8 refused, and a `.erc` whose code the host will not load no compiled module, compiled again by a build and refused by a run: §11, §11.1, §11.2, Appendix E.28.
- What the host logs as a warning or worse written on standard error, and which of its reports are not written: §11, §11.2, §12.1.
- The cases a module is recompiled in, a qualified name that would resolve elsewhere among them: §11.1.
- `--verbose` of `ern run` and `ern test`: §11.2.
- An example's declarations the longest run of its first paragraphs that parses: §11.2.
- A node holding the shell of its own build from its start, and the shell's start line: §11.2.
- A load or an arrival past the host's limits ending the node with status 1: §11.2, §11.8.
- A reloaded module's two versions, and a peer finding a definition in the latest version whose bindings have their values: §11.2.
- `:processes` listing each process's memory: §11.2, Appendix E.21.
- The help lines for a name written longer than its shortest form, and for a root module a nearer one hides: §11.5.
- A type name printed plain where it is the module's own or the prelude's: §11.5.
- The formatter's rules for a line opening with a bracket or `else`, and for an item that opens a brace: §11.6.
- The statuses: the hangup's 129, a stream that is gone's 141, the shell's and an attached shell's: §11.8.
- The runtime's schedulers, the limit of open files, and what a run loads at its start: §12.
- Keys the host can no longer read ending the program by the hangup's signal, a subscription claiming the terminal as it is made and giving the claim back where it is refused, and the host's log handler writing through the job's standard output: §12.1.
- `limits` in `ernest.conf`, the node's limits of processes and ports, what a full table answers, a node that dials from a full table, the carrier's acceptor at the limit of open files, and what a node says: §12.5, Appendix C.
- The cookie on the node's command line: §12.5.
- A code frame carrying the host's module and function of each foreign declaration: §12.7.
- A `Segment`'s form, and a pipe's callee the right-hand side's head: Appendix H.

### The library

- `String.stripPrefix`, `String.stripSuffix`, `String.drop`, `Bytes.drop`: Appendix E.5, E.20.
- `String.fromUtf8Lossy` and `String.fromUtf8Piece`: Appendix E.5.
- `Process.run`, `Process.status`'s `memory`, `Process.live`'s processes, a waiting frame's line, and what `Process.faults` delivers: Appendix E.21.
- `Test.capture`, and `Test.faults` running its function as `Process.run` does, marked: Appendix E.24.
- `Os.command`, `Os.signal`, `Os.Command`'s `environment` and `workingDirectory`, a program found in the environment it starts with, a write after an exit no read has taken, and an empty `workingDirectory` `Invalid`: Appendix E.23.
- `Fs.makeTempDir`: Appendix E.17.
- `Json.encode`, and `format`'s order of an object's members: Appendix G.6.
- `libs/uri`, `Uri.parse`, `Uri.parseAuthority` and `Uri.decode`: Appendix G.12.
- `Http.target`, `Http.cookies`, `Http.cookie`, `Http.chunk`, `Http.writeRequest`, `Http.writeResponse`, `Http.writeChunk`, `Http.http11`, `Http.defaultLimits`, `SocketError`, and a head read on from the line under way: Appendix G.11, E.0 shape rule 11.
- `Code.running` finding the processes of a definition of `f`'s name whose mailbox type is `f`'s, on any version: Appendix E.28.
- `Code.load` answering `Left(Invalid)` for a `.erc` the host will not load: Appendix E.28.
- A listener's backlog, and what the kernel does past it: Appendix E.18.
- A socket's end at a full table, the host's TLS loaded as the host loads it, and a run's first request over TLS at a full table: Appendix E.18.
- `Float.atan2` at the origin: Appendix E.9.
- `Terminal.subscribe` where the host cannot serve it: Appendix E.16, §12.1.
- `Foreign.atom` past the host's atoms: Appendix E.12.
- `Supervisor`'s restart limit counted as `restarting` counts: Appendix E.22.
- A value the host gives once as the program starts a value, `Os.arguments`: Appendix E.0 shape rule 2.
- `Other(text)` holding a file of the host's own as the host writes it: Appendix E.1, E.18.
- The eleventh shape rule, a library's error that wraps `Io.Error`: Appendix E.0.

### The runtime

- A program's process group killed as the host reports its exit, before its outputs end: Appendix E.23.
- A restart ending the captures its run began, as the caller's end does, and a capture written back at the run's end: Appendix E.24, §8.6.
- A `receive` without an `after` the host's own, its waiting frame naming the last call before the wait: Appendix E.21.
- A socket's closer made with the socket, the gateway's worker as the connection opens, and a peer's restart waited for in the worker: §12.5, Appendix E.18.
- A stream that can no longer be written ending the program, by the hangup's signal where it was a terminal: §12.1, §11.8.

## 0.9.0, 2026-11-03

Ernest 0.9.0 is the release of the first program built against an installed Ernest by a repository of its own: ernest-httpd, which serves ernest-lang.org over TLS, and what it asked of Ernest on its way, TLS in `Tcp`, a program under a pseudo-terminal in `Os`, and four libraries, `base64`, `crypto`, `time` and `http`. With it come a constructor shown with its module's name, a read given no time that has run out as it begins, and sentences of the report where it was silent.

A program written for 0.8.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.9.0 and one of 0.8.0 do not connect, as two minor releases never do. `Io.show` writes a constructor outside the prelude with its module's name, `Io.Timeout` for what was `Timeout`, so a program that reads `show`'s text, or a test that compares against it, sees the name. `Tcp.read` and `Os.read` given no time answer `Left(Timeout)` whatever has arrived, as every wait does; a poll gives them a millisecond.

`Json.parse`'s `UnexpectedByte` and `UnexpectedSequence` carry where they begin, `at = Position(line, column)`, and the sequence is a `String`. `Http.render` is `Http.renderResponse`, `Time.civil` is `Time.toCivil`, and `Time.weekday` takes a `Civil`. A module named `ernest.ern`, or under `ernest/`, is refused, the namespace being the toolchain's own. A clause whose guard is the literal `false` is refused as a redundant clause.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.8.0 is the report's diff, `git diff v0.8.0 v0.9.0 -- report/`.

What changed:

### The language and the report

- `Ernest` a taken namespace, the shell standing under it as `Ernest.Shell`: §4.2, §11.1, §12.7.
- A clause whose guard is the literal `false` redundant: §5.9.
- The caller of `Os.exit` neither told nor waited for, a termination once the end has begun cutting the wait short, and a program under a terminal counting as a computation: §8.6.
- A value reclaimed by its process's collection, in the host's two generations: §10.
- An archive's version text naming its commit: §11.7.
- A listener's family, and a node's: §12.5, Appendix E.18.
- The toolchain's own units listed, and an attach refused by a node that could not load them: §11.2, §12.7.

### The toolchain and the shell

- An IPv4-mapped `listen` refused by `ern config` and the node: §12.5.
- `ernest.pid` made for its owner alone, and `ern stop` and `ern reload` checking the directory as the node does: §12.5.
- The shell's modules under `src/shell/ernest/`, `Ernest.Shell`: §11.2.

### The library

- `Tcp.listenTls` and `Tcp.connectTls`, one socket over TLS or not, `Verified(caFile)` and `Unverified`: Appendix E.18.
- `Os.startTerminal`, `Os.resize`, `closeInput` as a hangup, a program's process living on after its exit, `Os.user`, `Os.exit`'s caller: Appendix E.23.
- `Tcp.write` as the host's send, the endpoints of a closed connection, a read or an accept whose caller ended: Appendix E.18.
- `libs/base64`, `libs/crypto`, `libs/time` and `libs/http`: Appendix G.8 to G.11.
- `Json`'s errors carrying a `Position`, a broken literal or escape named at the byte that breaks it, and a too-long number found in one pass: Appendix G.6.
- `Io.show` writing a constructor outside the prelude with its module's name: Appendix E.1.
- A read given no time having run out as it begins, in `Tcp` and `Os` as everywhere: Appendix E.0 shape rule 8, E.18.
- `Fs.setMode`, a path through a file, a loop of links and a long name: Appendix E.17.
- `Io.writeError`, `Terminal.width`, `Supervisor.child`, `Random.nextFloat`'s bounds: Appendix E.1, E.19, E.21, E.12.
- `Path.join` writing its segments as given: Appendix E.14.
- `Http`'s response readers reading a fold and a body to the close as RFC 9112 has a client read them, its renderers faulting on a value that would break the message, a status of three digits, one empty line before a request skipped: Appendix G.11.

### The runtime

- A program's process group killed when the program is reaped, a pinned certificate taken sent alone or at a chain's end, and a CA file read before the dial: Appendix E.23, E.18.
- A fault's trace keeping its callers' frames, which the host's type pass had cut: §7.3, Appendix E.21.
- `ernest.pid` made for its owner alone, and a termination once the end has begun cutting the wait short: §12.5, §8.6.
- `resize` answering `Closed` after the exit or the hangup: Appendix E.23.
- A load's evaluator counting a running program and an open connection only: Appendix E.28.

## 0.8.0, 2026-11-01

Ernest 0.8.0 is the release of the pun: a field given or matched by the variable of its own name is written once, `Desk(=local)`. With it come a `receive` that always receives, with `Clock.sleep` as the one wait for a time, an alarm that can be canceled, a `receive` guard that reads a field, and a doc example run at its own mailbox type.

A program written for 0.7.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.8.0 and one of 0.7.0 do not connect, as two minor releases never do. A `receive` with an `after` clause alone is refused and is written `Clock.sleep(ms)`; a function that waited so receives nothing now, and a `receiving e` written on it is refused. `Clock.alarm` and `Clock.alarmAt` answer an `Alarm`, so a site that drops it writes `let _ =`. A request whose only field is its reply is declared positional and passed to `Address.call` bare, which the style asks for and the style test holds, as it holds the pun.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.7.0 is the report's diff, `git diff v0.7.0 v0.8.0 -- report/`.

What changed:

### The language and the report

- The pun, `=f` for `f = f`, in a construction, an update, a fill and a pattern: §5.6, §5.10, Appendix A.
- Principle 2's sentence admitting a field paired with the name that gives or binds it: §0.
- A `receive` always receives, `Clock.sleep` the one wait for a time, a `Never` body sleeping: §3.9, §4.6, §6.3, §6.8, Appendix A.
- A guard reading a field selected from a variable in scope or a top-level `let`: §6.3.
- `Alarm` bound to its node, with the runtime's equality, a resource: §3.10, §3.11.
- A restart and a foreign fault reaching a sleep and a load's wait: §6.9, §8.4.
- A wait in a function the runtime applies being the applying process's own: §6.5, §6.9.
- A sleep's cost growing with the messages waiting: §10.
- What a load's undoing kills having ended before the load answers: Appendix E.28.
- Appendix D written whole, with `made`, `owned` and `contains`: Appendix D.

### The toolchain and the shell

- A doc example running at the mailbox type of its function, and shape rule 6's one test for one that stays compiled: §11.2, Appendix E.0.
- The help for a `receive` with an `after` clause alone naming `Clock.sleep`: §6.3, §11.5.
- The shell's line at a binding's end naming the site alone: §11.2.
- The style test refusing `f = f` and a one-field request with a named reply: `guide/style.md`.

### The library

- `Clock.sleep`: Appendix E.15.
- `Clock.Alarm` and `Clock.cancel`, `alarm` and `alarmAt` answering an `Alarm`: Appendix E.15.
- `Utilization.schedulers` receiving nothing: Appendix G.4.
- `Receiving` covering a process in `Clock.sleep`: Appendix E.21.
- Nine examples of the library showing their values, the clock's among them: Appendix E.0.

### The runtime

- `Clock.sleep` holding the timed mark, a restart asked for and a fault in the mailbox reaching it: §6.9, Appendix E.15.
- An alarm canceled by any process of its node, and ending with its setter's restart: Appendix E.15.

## 0.7.0, 2026-10-31

Ernest 0.7.0 is the release of a shell attached to a running node: `ern shell --config-dir dir --attach name` runs each input on a listed peer, lists its processes and loads and reloads its modules, while the operator's machine keeps the terminal and the files. It also brings the report pared to the language, with the runtime's mechanism a chapter of its own.

A program written for 0.6.0 changes these things. Its modules are built again, since `ern run`, `ern test` and `Code.load` refuse a compiled form another build of `ern` wrote. A node of 0.7.0 and one of 0.6.0 do not connect, as two minor releases never do; a configuration directory 0.6.0 made serves as it is, but `ern config` now writes a `listen` only with `--listen`, so a directory that peers must reach is made with it.

`ern test` exits with status 1 where a process faulted during the run, a service binding starting under it as under `ern run`. A node whose carrier cannot start ends as a job that cannot start, with status 1 and no fault. In a shell, `Os.exit` faults a process an input started, a site carries its session's namespace, `let p <- e` is taken at the prompt, and `:quit` leaves an attached shell with its node running on. `restarting` called in a function the runtime applies faults, and a foreign function typed by its callback receives through it alone. Four library functions are new, each marked `since 0.7.0`.

Until 1.0 a release may refuse a program the previous release accepted. The report of this release is what holds. What changed since 0.6.0 is the report's diff, `git diff v0.6.0 v0.7.0 -- report/`.

What changed:

### The language and the report

- The runtime's mechanism in chapter 12, §10 in `toolchain.md`: §10, §12.
- The `Peer` functions' contracts under E.27: Appendix E.27.
- §12.1's keys and §12.3's causes binding every runtime: §12.
- A restart in a function the runtime applies refused: §6.9, §7.4.
- A foreign function typed by its callback receiving through it alone: §4.7.
- A deadlock while a load's evaluator waits faulting the evaluator: §8.6.
- A session's namespace carrying its number, and on a node the node's key: Appendix H.
- An address the permission to send, a `Process` what `Process.kill` ends: §6.5.

### The toolchain and the shell

- The attached shell, `ern shell --attach name`: §11.2 *The attached shell*, §11.7, §11.8.
- The attach waiting twice a dial's time: §11.2.
- Sessions numbered, a site carrying its session's namespace: §11.2 *Faults*, *Startup and history*.
- A reload said at every session's prompt: §11.2 *The attached shell*.
- `:quit` leaving every shell, `:detach` none: §11.2 *Commands*.
- `:processes` with each process's activity: §11.2 *Commands*.
- A binding input's process living while its name is in scope, and what it owned said at its end: §11.2 *Inputs*.
- `let p <- e` at the prompt, and `it` after a `Left`: §11.2 *Inputs*.
- A prompt's binding read on the session's node: §11.2 *Inputs*.
- An expression's input one unit, an input's cost flat in the session: §11.2 *Inputs*.
- A load evaluating in an evaluator that ends with its work: §11.2 *Loading and reloading*.
- A compiled form taken by `:load` judged by its source's digest: §11.2 *Loading and reloading*.
- `:doc` documenting the code the node loaded: §11.2 *Commands*.
- `Os.exit` by session, and from the shell's own code ending the shell: §11.2, Appendix E.23.
- `ern config` without `--listen` writing no `listen`: §11.3.
- A carrier that cannot start refusing the job, an end of the program with its subscribers told: §12.5, §8.6, §11.8.
- The protocol's version moving at a release whose frames differ: §12.5.
- `ern test` red where a process faulted, and a service binding started under it: §11.2, §11.8.
- `ern run` and `ern test` refusing a compiled form another build wrote: §11.2.
- A private function or binding refused as private: §11.5.
- A field read in a `receive` guard answered with a help naming the `let` before the `receive`: §6.3.
- A block's `let` whose initializer names its own name reported as a cycle: §4.6.
- A standard library shim called as the host's function at the call site: §11.1.
- Each initializer a function of its own, and the build's cost linear in its functions: §11.1.

### The library

- `Process.kill`: Appendix E.21.
- `Process.owned` and `Ets.owned`: Appendix E.21, G.1.
- `Test.until`, yielding between its runs: Appendix E.24, E.0 shape rule 8.
- `Code.load` evaluating in an evaluator, the load undone where its caller ends while it waits: Appendix E.28.
- `Process.live` and `Process.faults` leaving sessions' own processes, evaluators and a process that has ended out: Appendix E.21.
- A shim's raise traced from the caller's line: Appendix E.21.
- `Peer.compute` never drawing an attached shell's own node: Appendix E.27.

### The runtime

- A session's screen, a write going to its writer's session: §12.1.
- The toolchain's own units loaded from the node's tree, the frame saying whose a unit is: §12.6, §12.7.
- An attached shell's own node telling no utilization and saying nothing of its session's node: §12.5, E.27.
- A detached session's units that declare a function kept for the node's life: §11.2 *What a node holds*.
- An attached shell's last lines on rows of their own, and a shell's end losing none: §11.2.
