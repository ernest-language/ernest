# Ernest Report: The Standard Library

For Ernest 1.1.0.

This file holds the report's Appendices D, E and G. §0 to §9 and Appendices A, B and F are in [`language.md`](language.md), and §10, §12 and Appendices C and H in [`runtime.md`](runtime.md). §11 and Appendix I are in [`toolchain.md`](toolchain.md), but for §11.2's parts from **The shell** to **Signatures**, **Startup and history** and **The attached shell**, which are in [`shell.md`](shell.md). The five files are one report. It is normative, but Appendix G is informative apart from its list of libraries, and where a gloss of Appendix F and the section it names differ, the section holds. Where the prose and Appendix A differ, Appendix A holds; where Appendix A is ambiguous, §0 decides.

**Contents**
<!-- contents -->
- [Appendix D. A Foreign Library](#appendix-d-a-foreign-library)
- [Appendix E. Standard Library](#appendix-e-standard-library)
- [Appendix G. Libraries](#appendix-g-libraries)
<!-- /contents -->

## Appendix D. A Foreign Library

This appendix writes out the toolchain's library `libs/ets` (Appendix G.1), over Erlang's `ets`, tables of type `set`, with a shorter documentation than the library's own. The library is outside the standard library. A raw binding the library does not export is module-local, unqualified; the library is ordinary Ernest over its raw bindings. The values `ets` returns match the ABI of §12.2 without an Erlang-side wrapper: `true` and `false` are `Bool` on both sides, and `[{K, V}]` is `List(#(k, v))`. A host answer that is not always of one Ernest type, `ets:info/2`'s count or `undefined`, is bound at `Foreign.Term` and read with E.12's conversions. An API that answers Erlang's `{ok, V} | {error, R}` needs an Erlang helper that rewrites the answer, as E.12 says; the `ets` calls below do not use that convention.

The runtime keeps the tables each process made, and two bindings name functions of the runtime's own: `made` tells the runtime of each table `new` makes, and `ownedCount` counts those a process still owns (Appendix G.1; E.28 for the evaluator a table keeps alive). The report states none of the runtime's functions; they are the toolchain's own, bound here and nowhere else.

```ernest
// ets.ern  (namespace Ets)

/// A key-value table stored in the runtime's ETS backend, keyed
/// by a value of type k with values of type v. A table lives
/// until Ets.close is called on it, or until the process that
/// created it dies.
export foreign type Table(k=, v)

/// A fresh empty table. The table is owned by the current
/// process and is destroyed when that process dies.
export fn new() : Table(k, v) =
    made(rawNew(Foreign.atom("ernest"), [Foreign.atom("set"), Foreign.atom("public")]))

foreign fn rawNew(name : Foreign.Term, options : List(Foreign.Term)) : Table(k, v) =
    "ets:new/2"

// The table, told to the runtime, which keeps it among the tables
// the calling process made; it answers the table.
foreign fn made(table : Table(k, v)) : Table(k, v) =
    "ern_rt:made_table/1"

/// How many tables the process made that it still owns; 0 once
/// it has ended, and for a process on another node.
export foreign fn ownedCount(process : Process) : Int =
    "ern_rt:owned_tables/1"

/// Insert or replace the entry for key.
export fn put(table : Table(k, v), key : k, value : v) : Unit = {
    let _ = rawInsert(table, #(key, value));
    Unit
}

foreign fn rawInsert(table : Table(k, v), entry : #(k, v)) : Bool =
    "ets:insert/2"

/// The value for key, or None if absent.
export fn get(table : Table(k, v), key : k) : Option(v) =
    match rawLookup(table, key) {
        [#(_, value)] -> Some(value)
      | _ -> None
    }

foreign fn rawLookup(table : Table(k, v), key : k) : List(#(k, v)) =
    "ets:lookup/2"

/// True if key is present in table.
export foreign fn contains(table : Table(k, v), key : k) : Bool =
    "ets:member/2"

/// Remove key. A key not present is not an error.
export fn remove(table : Table(k, v), key : k) : Unit = {
    let _ = rawDelete(table, key);
    Unit
}

foreign fn rawDelete(table : Table(k, v), key : k) : Bool =
    "ets:delete/2"

/// The number of entries in the table.
export fn size(table : Table(k, v)) : Int =
    match Foreign.toInt(rawInfo(table, Foreign.atom("size"))) {
        Some(count) -> count
      | None -> fault("the table has ended")
    }

foreign fn rawInfo(table : Table(k, v), item : Foreign.Term) : Foreign.Term =
    "ets:info/2"

/// Remove all entries, leaving the table empty.
export fn clear(table : Table(k, v)) : Unit = {
    let _ = rawDeleteAllObjects(table);
    Unit
}

foreign fn rawDeleteAllObjects(table : Table(k, v)) : Bool =
    "ets:delete_all_objects/1"

/// Close the table, deleting it. All subsequent operations on it fault.
export fn close(table : Table(k, v)) : Unit = {
    let _ = rawDeleteTable(table);
    Unit
}

foreign fn rawDeleteTable(table : Table(k, v)) : Bool =
    "ets:delete/1"

/// All key-value pairs currently in the table, in unspecified order.
export foreign fn toList(table : Table(k, v)) : List(#(k, v)) =
    "ets:tab2list/1"
```

```ernest
export fn main() : Unit = {
    let table = Ets.new();
    Ets.put(table, "a", 1);
    Ets.put(table, "b", 2);
    match Ets.get(table, "a") {
        Some(value) -> Io.println(Int.toString(value))
      | None -> Io.println("missing")
    };
    Ets.close(table)
}
```

`Ets.Table(k, v)` has type parameters the implementation never sees: `Ets.put(table, "a", 1)` fixes `table` to `Ets.Table(String, Int)`, and a `put` with other types on the next line is a type error. Keys are compared as the runtime compares its terms. No operation names a mailbox type (E.0 shape rule 5). A table is state that every process on the node holding it reads and writes. Every operation on a table that has ended faults: `size` with `Fault("the table has ended")`, and every other as a foreign function that raises does (§12.3).

## Appendix E. Standard Library

A function enters this appendix by E.0's rules before it enters the standard library's source root (§4.2). The listing that follows is what E.0 has admitted, the modules that ship with the compiler, written as ordinary Ernest files under that root. A listing gives each function's type as §11.5 prints it, its inferred restrictions of §3.9 marked, and the marks are part of its contract: `List.contains : (List(a=), a=) -> Bool` takes elements that `==` compares. A module's own types are written there without its namespace. `Peer.spawn`, `Peer.spawnMonitored`, `Peer.compute`, `Peer.computeAnywhere` and `Code.running` are no values, and their listing lines carry the comment `a primitive, called where it is named (§3.11)`.

The standard library is on the load path by default (§11.2). The prelude in §9 is what the language itself requires. Everything else here is written in Ernest on top of the language and prelude, except the shims that E.0's first rule admits.

### Appendix E.0. Rules

Four *admission rules* decide whether a function is in: rules 1 to 3 each admit a function, and rule 4 refuses one they would admit. A module is the standard library's where its functions are the runtime's or the host's to do and every program may call them. It is a library's where it is over a published specification or a policy, where it shares memory between processes (§10), or where it reads what runs only where a configuration names it. A type enters Appendix E where rule 1 makes it the runtime's, or where a rule of §3 to §11 names it; any other type, with its structure's vocabulary, is a library's. `OrderedSet`, `OrderedMap` and `Random` enter by name.

1. Its value is the host's: the operation reads or writes what the host owns, or is work a host function does exactly. What the host owns is a representation the runtime owns, a table of the host's, its path syntax, Unicode's tables or the floating-point library's, or a process of the runtime's (§8.2, E.21). A type the language's syntax builds and takes apart, a list, a tuple, a bitstring or a declared type's value, is the language's, and a type only a module's functions take apart, a `String`, a `Map` or a `Set`, is the runtime's.

   Each module's section names its *primitives*. A primitive is a shim: a `foreign fn` over the host, or a request to a system process. In a system module, a function that reaches its process is a primitive. A system module's function reaches its process only where the process holds what it answers, an alarm or a request in flight; what the host answers without a process, the time, a size, a table, is read without one.

   Where a function of the host does exactly an operation's work, the operation is a primitive, a shim of that function. Exactly is by the host function's own documentation: its edge cases, its errors, and the order it calls a function it is given in, where the operation states one.

   Where a host function almost does the work, differing in an index's base, the order of its arguments, a failure it raises where the operation answers `None`, or the like, the operation is Ernest that closes the difference around a primitive that is the host function exactly. The operation is a primitive of its own, the difference closed in the host's language, only in two cases. The first is where that Ernest measurably costs. The second is where Ernest cannot close the difference: a failure the host raises that Ernest cannot foresee short of doing the host function's work, as an invalid text, or a term of the host's that no Ernest type describes. A host function almost does the work where one difference of these kinds, closed once, makes it exact; one that differs at several of the operation's edges does not do the work.

   An operation on a value the language owns that a host function almost does is instead Ernest alone: `List.take` is Ernest. The exception is where, on input a program meets, that Ernest costs more than three times the host function, or grows where the host function does not: `List.sort` closes the difference around the host's sort.

   A form is chosen for speed where this rule says so, and nowhere else.

   Where no host function does the work, the operation is Ernest over the module's primitives. An operation that Ernest writes as the host's own operators applied once, a comparison, a negation or a literal, compiles to what the host's function does, and is no shim: `Int.abs` is `if int < 0 then -int else int`.

   A primitive calls the functions it is given as the host's function does, and no other Ernest function.

   The rule decides how an operation is carried out, never what a value is: where a value's identity, lifetime, or failure is the program's concern, it is a process (§8.2), and no shim stands in for one.
2. It follows from the type's structure, and each kind of type has a vocabulary. The kinds below, a container, a sequence, text, a set, a map, have their vocabulary here; a type of another kind, a path, a filesystem, lists its own in its section.

   A container provides the container operations of the vocabulary below, or says in its section which it lacks and what stands in its place. Text and octets are containers read through `toList`, and provide the container operations their sections list.

   A sequence adds order and position: `reverse`, `sort`, `minimum`, `maximum`, `take`, `drop`, `takeLast`, `dropLast`, `last`, `removeAt`, `splitWhile`, `partition`, `unique`, `indexed`, `findIndex`, `repeat`, `zip`, `unzip`, `flatMap`, `range`, `mapFold` for a step that carries a value through, and `tryMap`, `tryFold` and `tryForEach` for a step that can fail.

   Text adds `startsWith`, `endsWith`, `stripPrefix`, `stripSuffix`, `indexOf`, `lastIndexOf`, `replace`, `slice`, `drop`, `padStart`, `padEnd`, `repeat`, `split`, `splitOnce`, `join`, `lines`, `words`, `trim`, `trimStart`, `trimEnd`, `toLower`, `toUpper`, `toAsciiLower`, `toAsciiUpper`, and a `Char` `isUpper`, `isLower`, `toUpper`, `toLower`, `toAsciiLower`, `toAsciiUpper`. Text has, over the whole, each case mapping its `Char` has.

   A set adds `union`, `intersection`, `difference`, and `isSubset`. A map adds `keys`, `values`, `update`, `merge` and `mergeWith`.

   `remove` takes the key `get` takes, and on a set its element. A sequence's removal by index is `removeAt`, which takes the index `get` takes. A removal by value is the program's, over `filter` or a loop.

   A predicate over a type of two constructors comes with the other constructor's, `isSome` with `isNone`; an operation on a stream of text comes with its line form and its bytes form, `print` with `println` and `write`, `readLine` with `read`. A started program is read in pieces of bytes and has no line form. A division that faults on a zero divisor comes with its `Option` form in its type's module, `Int.div` beside `/`.

   A conversion to text has its inverse where the text form is unambiguous and the type has no other way in; a `Char` has `String.toList` and needs none.

   Two names answer what a composition of others answers, but for the case E.21 states of the second, and are kept, each for its section's reason: `toString` of a number or a `Bool` beside `Io.show` (§2.5), and `Process.current()` beside `Process.fromAddress(self())` (E.21). `Map.contains`, which rule 4 admits though a composition equals it, is no such name. Neither is a function that equals a more general one at one argument, as `Int.toString` equals `Int.toStringBase` at base 10.

   A type that enters by rule 3 still gets its structure's vocabulary, not only the functions the program wrote. A published specification, a date, a pattern language, a format, a protocol, is a library's and no module's vocabulary. The exception is the one text form of a time the toolchain's own lines write (§11.2), which E.15 states as E.9 states `Float.toString`'s.
3. It is a general operation of the type, and its definition is the obvious one: `List.foldRight`, `Float.sqrt`.

   No policy is buried in it: a choice its result depends on is an argument, or its section states it whole. `Supervisor.group` takes its strategy and its limit as arguments, and E.13 states its generator whole, as E.9 states the text form of `Float.toString`. A choice is stated whole only where the language, the toolchain or the host makes the same choice: a literal's form, a line's time, the temporary directory. Any other is an argument, or a library's, but for E.13's generator, E.27's draw and E.1's words for an error, each kept by name.

   A function whose result depends on a choice the library would be making for the program, a format, a locale, a tolerance, is refused whatever asks for it, and so is a function whose definition chooses for the program what the file system does with a link.

   A constant of the type enters as an operation does.
4. It is not a composition: a function whose body is calls of functions already here and the language's operators, with no case of its own, is a composition whatever its length; one with a case of its own, `Int.div`, `Os.run`, is not.

   A composition outside rule 2's vocabulary, shape rule 2's operations, and shape rule 3's conversions is not added: `List.concat` is `List.flatMap(xs, fn(x) = x)`, `List.sum` is `List.foldLeft(xs, 0, fn(sum, x) = sum + x)`.

   The vocabulary is admitted whole, whether or not one of its functions composes others: `Map.contains` is in, though it is `isSome` of `get`. `Io.debug` is kept alone, by name.

   An operations record and a function over one are the program's (§5.6): no module declares one.

Eleven *shape rules* give a function its shape. The shape rules hold in every library; the admission rules in the standard library alone.

1. The subject comes first, callbacks last but for shape rule 8's milliseconds, an accumulator between them: `x |> f(a)` is `f(x, a)`. A time that is the operation's own subject, an alarm's or a sleep's, comes first; one that bounds a wait comes last (shape rule 8). No second name for a function, no argument-order variants. A function that needs a type's member declares the requirement (§4.9) and takes no function of the member's shape: `List.sort(list)` under `needs a.compare`, and `List.sortBy(list, key)` for an order by a key.
2. Each kind of type has one verb per operation that it has. A type alone of its kind names its own. A module whose operations serve two kinds names the second's with the kind, `closeListener`, `statOpen`, `nextFloat`.

   The container operations are `empty`, `size`, `isEmpty`, `contains`, `get` for lookup by index or key, `put` for insertion, `remove`, `map`, `filter`, `filterMap`, `fold`, `forEach`, `any`, `all`, `find`, `fromList`, and `toList`. A container with an order folds by `foldLeft`, in that order, in place of `fold`. The sum-type operations are `withDefault`, `map`, `andThen`, and `forEach`.

   A predicate is `isX`. `empty` is a value. So is what the host gives once as the program starts and that no argument selects from, `Os.arguments`. A function that makes something which belongs to a process and ends, as G.1's table does, is `new`. A function that starts a process to run what the caller names, a program or a policy, and answers its address is `start`; a resource a protocol opens is named by the protocol's act, `listen`, `accept` and `connect`; one that opens a file and keeps it open is `open`; one that makes an entry of the file system is `make`. A function that builds a value of a record type from the fields a caller must give, the rest their defaults, is named by the type in lower case, `Os.command`.

   On a type read through `toList`, `String` and `Bytes`, `contains` takes a run of its own type and finds it anywhere, the empty run being in every value, and `size` counts the units its section names.

   What a process asks to be told ends as §6.9 says. `demonitor` ends the monitors on a process and `Clock.cancel` an alarm. A subscription has no such function. A process holds one of each kind, to the terminal, to faults and to the program's end. The next call of the same function replaces the subscription, and that call's wrap is applied from then on. A subscription ends when its process dies or restarts (§6.9).

   A verb not in this list names an operation none of these does.
3. A conversion is named by the other type and exists once. Where one type is built from the other, or the other is its encoding as a spelling of its own content, UTF-8 or hexadecimal text, both directions are that type's module's, `fromX` and `toX`: `String.fromList` and `String.toList`, `Map.fromList`, `Either.fromOption`, `String.fromUtf8`, `Bytes.fromHex`. An encoding a program meets on a wire by a specification, base64, is a library's by admission rule 2. Every other conversion is its argument's module's `toX`: `String.toInt`, `Int.toString`. When one conversion has several policies, the policy is the name: `Float.round`, `Float.floor`, `Float.ceil`, `Float.truncate`. A conversion of any value into a foreign type is named for what it makes, `Foreign.term`, as a function that makes a particular host term is, `Foreign.atom`.
4. A function answers and faults as §7.1 and §7.4 say.
5. A function's type names a mailbox as §6.1 and §4.7 say.
6. A module is documented as a section 3 manual page, in CommonMark (§2.2), written for the programmer about to use the module. A doc block says what holds and gives no reason for the design. It states a fact before it cites the report for it. Under `See also`, a declaration or a module is named in backticks and not linked.
   - **The module.** Its doc block opens with one sentence that says what the module is, which the manual page's NAME line and the shell show alone (§11.4, §11.2).

     Paragraphs follow, each on one matter, in this order and where each applies: when a program uses the module, and what it uses where another serves better; what a program does before it can use it; and what a caller must know before the first call, one behavior a paragraph.

     Then come the section `## Examples`, with the module's central examples, each under a line that says what it shows, and `## See also` when there is something to see. It ends with the line `since v`, the toolchain version in which the module appeared.
   - **A declaration.** Every exported declaration has a doc block. Its first sentence says what the declaration does or answers, and in it what the type does not say, such as which occurrence `replace` replaces, the order `toList` produces, or the range `nextInt` draws from; the shell shows that sentence alone (§11.2).

     Sentences follow, one rule each, for what else a caller needs: what an edge of its arguments gives, an empty list, an absent key or a count past the end; that a list it answers is never empty, an `Option` never `None` or an `Either` never a `Left`, where that holds whatever it is given or for the arguments it names; what it leaves as it was; and a cost its name does not suggest.

     Then come up to three sections, headed `### Errors`, `### Examples` and `### See also`. An `Errors` section says what the caller did and the cause the fault carries; it comes when the declaration faults, and not otherwise (shape rule 4). An `Examples` section follows, with one example for an exported `type`; an abstract type's examples cover its members. `See also` comes when there is something to see.

     A declaration has the module's `since` unless its doc block ends with a later `since` of its own. Its own `since` is the release in which its name appeared, and a later change of its type leaves it as it was. The name and the type are the heading and the code block `ern doc` renders (§11.4), a member's heading its form.
   - **Examples.** Every exported function but an operator is called by at least one example on the module's page, in the module's examples or its own, and an example that would repeat another is left out.

     An example shows the ordinary call, and an edge the text states where a line shows it. An example is an expression. Where the call needs a declaration, a `fn` that `Code.running` names (Appendix E.28), declarations may stand before the expression, as in a module. The page shows the block as written.

     An example that shows a value ends in its `// => v` line and the lines `v` goes on over, and one that shows a program the toolchain refuses in its `// refused: c` line (§11.2); what the example itself prints comes before its `// =>` line and is not part of `v`.

     An example that does not end where the page's examples run, or whose value there differs from run to run, has no `// =>` line and is only compiled (§11.2): one whose value holds an address, a `Process` or a value of a foreign type, or depends on the program's arguments, environment, input or terminal, on a file outside the example's own directory, or on a socket another program answers. One whose value holds a value of an abstract type the example's module cannot see into, which `Io.show` writes `<abstract>` (E.1), has none either.
7. A type or an alias a module exports is listed in its section as its functions are, `abstract type Seed derives equality` in E.13, and is named for what it is within the module, never for the module. A prelude operation a module provides is listed in §9 and not in the module's section.
8. A function that waits on what is outside the runtime, a far end, a peer, a file's device, a started program, takes the milliseconds that bound that wait, last, and answers `Left(Timeout)` when they pass. The rule leaves out a function that reads or writes the program's standard streams or the terminal (§12.1). A function named `Forever` takes no milliseconds. A wait for what a process of the runtime's own answers by itself takes none. `Tcp.close` takes no milliseconds (E.18).

   `Timeout` is `Io.Error`'s, and a function that answers it answers `Either(Io.Error, a)` or a library's error that wraps it (shape rule 11). A call, whose one failure is no answer, answers `None` (§6.6).

   `Address.callForever`, `Tcp.acceptForever`, `Tcp.readForever`, `Tcp.readLineForever`, `Os.readForever`, `Process.run`, `Process.runEach`, `Test.faults`, `Test.faultsWith` and `Code.load` are the waits on another party without a limit: a function named `Forever` says so in its name, `Process.run` and `Process.runEach` wait as direct calls of their `f` would (E.21), `Test.faults` and `Test.faultsWith` wait as `Process.run` does (E.24), and `Code.load` waits for a load made before it and for the bindings it evaluates (E.28). A write, a connect and a request of a file have no such form. `Tcp.listen` and `Tcp.listenTls` look up a name they are given for a host without a limit, and `Tcp.listenTls`, `Tcp.connectTls`, `Code.load`, `Code.hashes` and `Code.docBlocks` read their files without one.

   A function that delivers later takes a function from the message to the caller's mailbox type and delivers to the caller, as `monitor` does (§6.9). A time is as §7.4 says. A wait given 0 has run out as it begins: the host is given nothing, and the function answers `Left(Timeout)` before any other answer, or a call `None` (§6.6). A function whose section orders its answers otherwise answers as its section says.
9. An exported function takes no `Bool` that chooses between two behaviors. It takes a type whose constructors name them: `render(doc, Plain)`, not `render(doc, false)`. A `Bool` that is the value operated on, as in `Bool.toString`, is not such a choice.
10. A name is the word a reader who knows the operation and not Ernest predicts from the thing named, `toCodePoint`, `removeAt`, `width`: not a word the design used on its way to the thing, and not one that a name beside it in the module makes mean something else. Where the languages §0 gives the reader agree on a word or a shape, `map` and `filter`, Ernest takes it, and departs only where its section states the departure.
11. A library's error that wraps `Io.Error` is the error of every operation of the library's protocol on the system module's resource, reading and writing alike: a library that speaks HTTP over `Tcp` puts its `writeResponse` beside its `readRequest`, and a program over it writes its response with it and not with `Tcp.write`.

### Appendix E.1. `io.ern` (namespace `Io`)

Output to standard output and standard error, and input from standard input, through the module's system references `stdout`, `stderr`, and `stdin` (§8.2). `Io.show` is the prelude's, §9.4; this module provides it, and `Io.debug`. The primitives are `print`, `println`, `printError`, `printlnError`, `log`, `readLine`, `read`, `write`, and `writeError`, which reach the module's processes, and `show`, which reads a value's representation in the runtime (E.0 rule 1).

`Error` is the error of every system module. `NotATerminal` is a standard stream that is no terminal, standard input for `Terminal.subscribe` and standard output for `Terminal.size`, or a terminal `Terminal.size` finds with no rows or no columns (Appendix E.16), or a running program `Os.resize` is given that `Os.start` started under no terminal (Appendix E.23).

`Truncated` is a read's, of a connection over TLS that ended without the far end's closing alert (E.18).

`NotAFile` is one of three paths: a path that names something the function does not work on (E.17, E.28), as a directory for `Fs.read`, or anything but a directory for `Fs.list`; a path that ends in a separator where a file is to be made; or a path that `Fs.rename` may not replace with what its first path names. `Exists` is a path that names something where nothing may stand. `NotEmpty` is a directory that is not empty where only an empty one may be removed or replaced. `NameTooLong` is a path with a name longer than the host holds, or longer as a whole.

`BadFile(text)` is a file or a directory a call was given beside its subject and that the host cannot use: a socket's file of certificates or of a key (E.18), or the directory a program is to run in (E.23). `text` is its name and what is wrong, on one line, the name written in a job's own escape, `\xHH` (§11): `a\x0Ab: no such file or directory`.

`NotUtf8(bytes)` is text that is not UTF-8, a name or a link's target among them, its bytes as they came. `Invalid(text)` is an argument the host cannot take whole: one that holds U+0000, a port out of range, a mode with bits the host does not write, or a time it cannot hold among them. `text` names the argument and says what is wrong with it, on one line, `the port 70000 is not from 0 to 65535`.

A program's argument is named by its place, `argument 2 holds U+0000`, and so is a variable's name that is refused, `the name of variable 1 holds =`. A variable's value is named by the variable's name, `the value of the variable "HOME" holds U+0000`. The argument, the refused name and the value are not written. A host that is refused and holds `/` or `@` is not written either: `the host is written as a URL; give its name alone`. Any other argument that is a text or a path is written as `Io.show` writes a string, `the path "a\u{0}b" holds U+0000`. A text of `Code` in the words of `ern run` writes its path as the job does (Appendix E.28). Where the host alone knows what is wrong, `text` is `invalid argument`. Where several arguments are so, `text` names one of them.

`NotListed`, `Unreachable`, `NotOffered` and `OtherType` are a find's, a spawn's, a compute's and a utilization's on a peer (Appendix E.27):

- `NotListed`, the service's name has no peers in this node's configuration, or the name is no peer's;
- `Unreachable`, no connection could be opened, the peer's handshake refused it, it was lost while waiting, the request reached the peer once its program's processes had died (§8.7) or between two runs of `ern test` (§11.2), or `Peer.computeAnywhere` held no utilization to use;
- `NotOffered`, the peer offers nothing under the service's name;
- `OtherType`, what it offers has another message type.

`NotLoaded(text)` is a spawn's and a compute's on a peer, and `Code.load`'s for a module whose bindings, or those of one it depends on, are being evaluated (Appendix E.28). On a peer it says that a binding the function's reach names has no value there, or that a module a foreign declaration of its reach calls, or the function in it, is not there or the peer's host refused it (§8.7). `text` then names the peer as this node's configuration does, a compute's by `Peer.computeAnywhere` too:

- `the binding M.limit has no value on the peer b`;
- `the module tpkhelp, which M.seven calls, is not on the peer b`;
- `the module tpkhelp, which M.seven calls, is on the peer b and its host refused it`;
- `the module tpkhelp, which M.seven calls, has no function seven/0 on the peer b`.

The peer's own line has `here` in the peer's place, and `the host` for its host (§12.5).

`text` writes a host module and function as the host writes them, an atom quoted where the host quotes one, `the module 'Elixir.Foo', which M.f calls, is not on the peer b`, as a cause does (§12.3).

`Other(text)` holds the host's description of its reason, `"address already in use"`. Where the host has no description, it holds the reason as the host writes it. For a file of the host's own, `Other(text)` holds the term as the host writes it (E.18). A line feed in the host's description, with the white space around it, is one space. On a peer, `Other(text)` says how a compute's process ended before it answered (Appendix E.27), and a peer's reason for a reach it could not compile or load (§8.7).

`AtLimit(text)` is a request that one of the host's limits leaves no room for, and that may succeed once something is given back. `text` is the limit in the host's words, as `too many open files` (§12) and `resource temporarily unavailable`, or `error:system_limit` for a full table of processes or of ports (§12.5). Where `resource temporarily unavailable` comes of no limit, but of a file that would have kept the caller waiting, the constructor is `Other` (Appendix E.17).

`log(text)` writes `text` and a line feed to standard error in one write, as `printlnError` does, with the time first where the job's own lines carry one (§11.2) and no capture of its caller's chain runs (E.24): `2026-09-27T14:22:11.836Z a shell started`. The time is written once, before the text, whatever line feeds the text holds. The text is written as given, a control character and a line feed among it. It writes no level and no name, and standard output has no such form.

`errorText(error)` is the error in words: `no such file or directory`, `permission denied`, `connection refused`, `closed`, `truncated`, `timed out`, `not a terminal`, `the wrong kind of file`, `already exists`, `directory not empty`, `file name too long`, `not UTF-8`, `not listed`, `unreachable`, `not offered` and `offered at another type`, for the sixteen constructors that hold no text, `NotUtf8` without its bytes among them, in their order below. For `BadFile(text)`, `Invalid(text)`, `NotLoaded(text)`, `AtLimit(text)` and `Other(text)` it is `text`.

A module's functions answer these constructors and no other: `Fs`'s `NotFound`, `Denied`, `Closed`, `Timeout`, `NotAFile`, `Exists`, `NotEmpty`, `NameTooLong`, `NotUtf8`, `Invalid`, `AtLimit` and `Other`; `Tcp`'s `Denied`, `Refused`, `Closed`, `Truncated`, `Timeout`, `BadFile`, `Invalid`, `AtLimit` and `Other`; `Os`'s `NotFound`, `Denied`, `Closed`, `Timeout`, `NotATerminal`, `NameTooLong`, `BadFile`, `Invalid`, `AtLimit` and `Other`; `Terminal`'s `NotATerminal`, `AtLimit` and `Other`; `Peer`'s `Timeout`, `NotListed`, `Unreachable`, `NotOffered`, `OtherType`, `NotLoaded`, `AtLimit` and `Other`; and `Code`'s `NotFound`, `Denied`, `NotAFile`, `NameTooLong`, `Invalid`, `NotLoaded`, `AtLimit` and `Other`.

```
type Error = NotFound | Denied | Refused | Closed | Truncated | Timeout | NotATerminal | NotAFile
           | Exists | NotEmpty | NameTooLong | BadFile(String) | NotUtf8(Bytes) | Invalid(String)
           | NotListed | Unreachable | NotOffered | OtherType | NotLoaded(String)
           | AtLimit(String) | Other(String)
Io.print : (String) -> Unit
Io.println : (String) -> Unit // appends "\n"
Io.printError : (String) -> Unit // to standard error
Io.printlnError : (String) -> Unit // appends "\n"
Io.readLine : () -> Option(String) // the next line without its line feed and one carriage return before it; None at end of input
Io.read : () -> Option(Bytes) // what has arrived, at least one byte; None at end of input
Io.write : (Bytes) -> Unit // the bytes to standard output, as they are
Io.writeError : (Bytes) -> Unit // the bytes to standard error, as they are
Io.debug : (a) -> a needs a.show // prints Io.show's text and a line feed to standard error, then returns the value
Io.errorText : (Error) -> String // the error in words, NotUtf8 without its bytes
Io.log : (String) -> Unit // the text and "\n" to standard error, the time first where the job's lines carry one and no capture runs (§11.2, E.24)
```

`Io.show` writes each value as its literal or construction is written: a negative number with `-` before it, `-1`, a `Char` as `$a`, `Bytes` as `<<104, 105>>`, a named constructor with its fields in their declared order (§3.5), `Main.Snap(dir = "x", seen = 2)`. A `String` is written between double quotes, a double quote in it as `\"`, and a quote after a `Char`'s `$` as itself, `$'`. In either, a backslash is written `\\`, and a tab, a line feed and a carriage return `\t`, `\n` and `\r`. A space is written `$\s` as a `Char`.

Each other character §2.1 refuses in source, and each format character (§2.1), is written `\u{...}`, its digits uppercase with no leading zero: `"\u{1B}"`, `"a\u{FEFF}b"`. A `Map` prints as `Map.fromList` of its pairs, a `Set` as `Set.fromList` of its elements, in an order the values fix: ascending where the keys or the elements are `Int`, `Float`, `Char`, `String`, or `Bool`. A function prints as `<function>`, and a `Reply` as `<reply>`.

A `Process` prints as `<process.84>`, where the number is the host's for the process on its node (E.21). An address prints as the process behind it does, `<address.84>`. A process of another node prints its peer's name before the number, `<process.store.84>`, the name as this node's configuration lists it (§8.3), written as it stands there. A process of a node the configuration does not list prints the node's key's digest for the name (§12.5). One of a node that is no node of Ernest's, which only foreign code gives, prints for the name the part after `@` of the host's name for that node, its dots left out, `<process.examplecom.84>`.

`Io.show` writes a value by the type at which the name is used, as a callee or an argument; its requirement, `needs a.show` (§9.4), is supplied there as any requirement is (§4.9). The type at which `Io.show` is used must be known there whole, not only determined as §4.8 asks of an operand, and so must the type of every `show` a requirement is supplied with, `Io.debug`'s among them. The exception is a type variable that a requirement in force names `show` for: there the call writes the value as the type the variable is instantiated to. Under `needs a.show`, `a`, `List(a)` and `Option(#(a, Int))` are each written. An effect variable in the type is no matter.

A `show` supplied at a type that holds a type variable of the signature, one that the requirement does not name, is reported as a call that needs its `show` (§4.9). A `show` supplied at any other type that is not known whole is reported with the request to annotate it.

A constructor of the prelude's is written by its name alone, `Some`, `Down`. Any other is written by its whole name (§4.2), `Fs.File`, `Io.Timeout`: `Fs.Entry(path = Path("p"), modified = 0, size = 3, kind = Fs.File, mode = 420, user = 1000)`. The exception is a constructor of a type a shell session declares, which is written by its name alone as its type prints (§11.2). What `show` writes of a constructor is code in each module where §4.2 resolves the written name to that constructor, the constructor's own module among them. A value of an abstract type outside its module is written as `<abstract>`.

A value of a foreign type is written as the host writes its term on one line, as `~0tp` of the host's `io_lib:format/2` writes it: `{matrix,2,2,<<0,1,0,2>>}`. A value whose type is a type variable, which only foreign code gives, is written so too. A control character, a format character or a line or a paragraph separator (§2.1) that the host writes as itself is written as Ernest's escape for it (§2.5). An Ernest value the term holds stands in it as the host's term for it (§12.2): `Foreign.term(Some("x"))` is written `{'Some',<<"x">>}`. The host's printable range is Latin-1, so a binary of text beyond it is written as its bytes, `Foreign.term("日本")` as `<<230,151,165,230,156,172>>`.

### Appendix E.2. `list.ern` (namespace `List`)

`[]` is `empty` and `::` is `put`, so neither is a function; `fromList` and `toList` are the identity and are not provided. A list's `size` is the count Standard ML, OCaml and Erlang name `length`. `contains` and `unique` require equality on `a` (§3.10). `sort` orders by the element type's `compare` and `sortBy` by the key's (§3.10), each stable, equal elements in their order. `minimumBy` and `maximumBy` compare the keys by the key type's `compare`, which they need (§4.9), and call `key` once for each element, in order. `mapFold` departs from Erlang's `lists:mapfoldl`, which answers the list first: it answers `#(acc, list)`, and its step `#(acc, element)`, the accumulator first as in `foldLeft`'s step.

`map`, `filter`, `filterMap`, `partition`, `forEach`, `flatMap`, `any`, `all`, `find`, `findIndex` and `splitWhile` call their function on the elements in the list's order, once each, and `any`, `all`, `find`, `findIndex` and `splitWhile` on none after the one that decides.

The primitives are `size`, `reverse`, `unique`, `unzip`, and a function of the host's beneath `sort`, private to the module, around which `sort` keeps a stability the host's sort does not promise (E.0 rule 1). The rest is Ernest.

```
List.size : (List(a)) -> Int
List.isEmpty : (List(a)) -> Bool
List.contains : (List(a=), a=) -> Bool
List.get : (List(a), Int) -> Option(a) // by index from 0; None for a negative index or one at or past the end
List.removeAt : (List(a), Int) -> List(a) // without the element at the index from 0; the list as it was for a negative index or one at or past the end
List.map : (List(a), (a) -> b receiving e) -> List(b) receiving e
List.filter : (List(a), (a) -> Bool receiving e) -> List(a) receiving e
List.filterMap : (List(a), (a) -> Option(b) receiving e) -> List(b) receiving e
List.foldLeft : (List(a), b, (b, a) -> b receiving e) -> b receiving e
List.foldRight : (List(a), b, (b, a) -> b receiving e) -> b receiving e // from the right
List.mapFold : (List(a), b, (b, a) -> #(b, c) receiving e) -> #(b, List(c)) receiving e // each element in order, the accumulator threaded through and answered first
List.forEach : (List(a), (a) -> Unit receiving e) -> Unit receiving e
List.any : (List(a), (a) -> Bool receiving e) -> Bool receiving e
List.all : (List(a), (a) -> Bool receiving e) -> Bool receiving e
List.find : (List(a), (a) -> Bool receiving e) -> Option(a) receiving e // the first that satisfies
List.findIndex : (List(a), (a) -> Bool receiving e) -> Option(Int) receiving e // the index of the first that satisfies, from 0
List.last : (List(a)) -> Option(a)
List.take : (List(a), Int) -> List(a) // the first n, or all when there are fewer; n below 0 is 0
List.drop : (List(a), Int) -> List(a) // all but the first n; n below 0 is 0
List.takeLast : (List(a), Int) -> List(a) // the last n, or all when there are fewer; n below 0 is 0
List.dropLast : (List(a), Int) -> List(a) // all but the last n; n below 0 is 0
List.splitWhile : (List(a), (a) -> Bool receiving e) -> #(List(a), List(a)) receiving e // the longest prefix that satisfies, and the rest
List.partition : (List(a), (a) -> Bool receiving e) -> #(List(a), List(a)) receiving e // those that satisfy and those that do not, each in order
List.unique : (List(a=)) -> List(a=) // the first occurrence of each, in order
List.indexed : (List(a)) -> List(#(Int, a)) // each element with its index from 0
List.repeat : (a, Int) -> List(a) // n copies; n below 0 is 0
List.reverse : (List(a)) -> List(a)
List.sort : (List(a)) -> List(a) needs a.compare
List.sortBy : (List(a), (a) -> k receiving e) -> List(a) receiving e needs k.compare // calls the key once for each element, in order
List.minimum : (List(a)) -> Option(a) needs a.compare // the first of those that are least; None for the empty list
List.maximum : (List(a)) -> Option(a) needs a.compare // the first of those that are greatest; None for the empty list
List.minimumBy : (List(a), (a) -> k receiving e) -> Option(a) receiving e needs k.compare // the first of those whose key is least; None for the empty list
List.maximumBy : (List(a), (a) -> k receiving e) -> Option(a) receiving e needs k.compare // the first of those whose key is greatest; None for the empty list
List.zip : (List(a), List(b)) -> List(#(a, b)) // to the shorter length
List.unzip : (List(#(a, b))) -> #(List(a), List(b))
List.flatMap : (List(a), (a) -> List(b) receiving e) -> List(b) receiving e
List.range : (Int, Int) -> List(Int) // from the first to the second inclusive; empty when the first is greater
List.tryMap : (List(a), (a) -> Either(e, b) receiving x) -> Either(e, List(b)) receiving x // the first Left ends it
List.tryFold : (List(a), b, (b, a) -> Either(e, b) receiving x) -> Either(e, b) receiving x // the first Left ends it
List.tryForEach : (List(a), (a) -> Either(e, Unit) receiving x) -> Either(e, Unit) receiving x // the first Left ends it
```

### Appendix E.3. `map.ern` (namespace `Map`)

Requires equality on `k` (§3.10). The order of `keys`, `values`, `toList`, `fold`, `forEach`, and `find` is unspecified, and so is the order in which `map`, `filter`, `filterMap`, `any`, `all`, and `mergeWith` meet the entries. `any`, `all` and `find` call their function on each entry once at most, and on none after the one that decides. The primitives are `empty`, `size`, `get`, `put`, `remove`, `map`, `filter`, `forEach`, `merge`, `mergeWith`, `fromList`, `toList`, `keys`, `values`, and those private to the module beneath `fold` and `find` (E.0 rule 1); the rest is Ernest over them.

```
Map.empty : Map(k=, v)
Map.size : (Map(k=, v)) -> Int
Map.isEmpty : (Map(k=, v)) -> Bool
Map.contains : (Map(k=, v), k=) -> Bool
Map.get : (Map(k=, v), k=) -> Option(v)
Map.put : (Map(k=, v), k=, v) -> Map(k=, v) // replaces an entry with that key
Map.remove : (Map(k=, v), k=) -> Map(k=, v) // a key not present is not an error
Map.update : (Map(k=, v), k=, (Option(v)) -> v receiving e) -> Map(k=, v) receiving e // the entry, present or not, replaced by the function's value
Map.map : (Map(k=, v), (k=, v) -> w receiving e) -> Map(k=, w) receiving e
Map.filter : (Map(k=, v), (k=, v) -> Bool receiving e) -> Map(k=, v) receiving e
Map.filterMap : (Map(k=, v), (k=, v) -> Option(w) receiving e) -> Map(k=, w) receiving e
Map.fold : (Map(k=, v), b, (b, k=, v) -> b receiving e) -> b receiving e
Map.forEach : (Map(k=, v), (k=, v) -> Unit receiving e) -> Unit receiving e
Map.any : (Map(k=, v), (k=, v) -> Bool receiving e) -> Bool receiving e
Map.all : (Map(k=, v), (k=, v) -> Bool receiving e) -> Bool receiving e
Map.find : (Map(k=, v), (k=, v) -> Bool receiving e) -> Option(#(k=, v)) receiving e // some entry that satisfies
Map.merge : (Map(k=, v), Map(k=, v)) -> Map(k=, v) // the second wins for a shared key
Map.mergeWith : (Map(k=, v), Map(k=, v), (k=, v, v) -> v receiving e) -> Map(k=, v) receiving e // for a shared key, the function of the key, the first's value and the second's
Map.fromList : (List(#(k=, v))) -> Map(k=, v) // a later pair wins
Map.toList : (Map(k=, v)) -> List(#(k=, v))
Map.keys : (Map(k=, v)) -> List(k=)
Map.values : (Map(k=, v)) -> List(v)
```

### Appendix E.4. `set.ern` (namespace `Set`)

Requires equality on `a` (§3.10). A set has no `get`; membership is `contains`. The order of `toList`, `fold`, `forEach`, and `find` is unspecified, and so is the order in which `map`, `filter`, `filterMap`, `any`, and `all` meet the elements. `any`, `all` and `find` call their function on each element once at most, and on none after the one that decides. The primitives are `empty`, `size`, `contains`, `put`, `remove`, `map`, `filter`, `fromList`, `toList`, `union`, `intersection`, `difference`, `isSubset`, and those private to the module beneath `fold` and `find` (E.0 rule 1); the rest is Ernest over them.

```
Set.empty : Set(a=)
Set.size : (Set(a=)) -> Int
Set.isEmpty : (Set(a=)) -> Bool
Set.contains : (Set(a=), a=) -> Bool
Set.put : (Set(a=), a=) -> Set(a=) // an element already present is not an error
Set.remove : (Set(a=), a=) -> Set(a=) // an element not present is not an error
Set.map : (Set(a=), (a=) -> b= receiving e) -> Set(b=) receiving e // requires equality on b
Set.filter : (Set(a=), (a=) -> Bool receiving e) -> Set(a=) receiving e
Set.filterMap : (Set(a=), (a=) -> Option(b=) receiving e) -> Set(b=) receiving e // requires equality on b
Set.fold : (Set(a=), b, (b, a=) -> b receiving e) -> b receiving e
Set.forEach : (Set(a=), (a=) -> Unit receiving e) -> Unit receiving e
Set.any : (Set(a=), (a=) -> Bool receiving e) -> Bool receiving e
Set.all : (Set(a=), (a=) -> Bool receiving e) -> Bool receiving e
Set.find : (Set(a=), (a=) -> Bool receiving e) -> Option(a=) receiving e // some element that satisfies
Set.fromList : (List(a=)) -> Set(a=)
Set.toList : (Set(a=)) -> List(a=)
Set.union : (Set(a=), Set(a=)) -> Set(a=)
Set.intersection : (Set(a=), Set(a=)) -> Set(a=)
Set.difference : (Set(a=), Set(a=)) -> Set(a=) // the elements of the first not in the second
Set.isSubset : (Set(a=), Set(a=)) -> Bool // every element of the first is in the second
```

### Appendix E.5. `string.ern` (namespace `String`)

A `String` is a container read through `toList`: of the container operations it provides `size`, `isEmpty`, `contains`, `fromList`, and `toList`, and the rest go through `toList`. `size`, `slice`, `drop`, `indexOf`, `lastIndexOf`, `padStart`, and `padEnd` count and index in graphemes, extended grapheme clusters, each what a reader sees as one letter, and `graphemes` gives them in order. Where copies of the pad join each other or the string into one grapheme, as copies of a combining mark do, the answer of `padStart` or `padEnd` has fewer graphemes than asked. `toList` answers and `fromList` takes `Char`s, one scalar value each, so a string holding a combining mark has more `Char`s than graphemes. `String` and `Bytes` (E.20) have no `take`: `slice(string, 0, n)` is the first `n` graphemes, or octets.

A search for a second string, `contains`, `indexOf`, `lastIndexOf`, `startsWith`, `endsWith`, `stripPrefix`, `stripSuffix`, `replace`, `split` and `splitOnce`, finds it only where its graphemes are whole graphemes of the first: `"/"` is not in `"/\u{301}"`, whose one grapheme is the separator with the combining mark, and `String.contains("e\u{301}", "e")` is `false`. The line feed of a carriage return and line feed, which are one grapheme, is the exception: a match may begin at it, as the host's may, and the search answers the grapheme's index. `String.split("a\r\nb", "\n")` is `["a\r", "b"]`, and `String.indexOf("a\r\nb", "\n")` is `Some(1)`. The carriage return is not found in the pair, and `lines` ends a line at both. Text a protocol frames by bytes is searched as `Bytes` (E.20), and a code point is found through `toList`: `List.contains(String.toList("\r\n"), $\r)` is `true`.

The primitives are `size`, `graphemes`, `indexOf`, `lastIndexOf`, `drop`, `words`, `toLower` and `toUpper`, which need Unicode's tables, the conversions `toFloat`, `toList`, `fromList` and `toUtf8`, and functions of the host's beneath `repeat`, `join`, `lines`, and `toIntBase`.

Four that need Unicode's tables are private to the module: the slice `slice` makes once it has clipped its two indexes; the last grapheme, found from the string's end, which `trimEnd` takes off; the string before a byte's offset where a grapheme begins there, by which `stripSuffix` finds where its suffix begins; and the pair of strings around a part's first occurrence, the one before it and the one after. So is what the host's decoder finds in bytes, beneath the three conversions that read bytes that may not all be UTF-8 (E.0 rule 1). `toIntBase` answers the host's raise as `None`, as `toFloat` does for a number past the finite range (§10). The rest is Ernest over them.

Whitespace, which `trim`, `trimStart`, and `trimEnd` remove at the ends and `words` splits at, is a grapheme whose first code point `Char.isSpace` is `true` for (E.6). `toLower` and `toUpper` use Unicode's full case mapping without the rules that depend on a language or a context: `String.toUpper("ß")` is `"SS"`. `toAsciiLower` changes the letters `A` to `Z` alone, and `toAsciiUpper` the letters `a` to `z`; every other code point stays as written: `String.toAsciiLower("ÅB")` is `"Åb"`. `String.compare` orders by code point.

`fromUtf8Lossy` reads bytes that may not all be UTF-8, showing each byte that begins no character as one U+FFFD: `String.fromUtf8Lossy(<<104, 255, 105>>)` is `"h\u{FFFD}i"`. A character cut short, by the bytes' end or by a byte that cannot continue it, is one U+FFFD a byte: `String.fromUtf8Lossy(<<104, 226, 130>>)` is `"h\u{FFFD}\u{FFFD}"`.

`fromUtf8Piece` reads a stream, whose pieces may cut a character. It answers the text of one piece, as `fromUtf8Lossy` shows it, and the bytes of a character the piece ends inside, which the reader puts before the next piece: `String.fromUtf8Piece(<<104, 226, 130>>)` is `#("h", <<226, 130>>)`. Those bytes are at most three. They wait wherever a byte's form asks for more than the piece holds, even where no character can follow: `String.fromUtf8Piece(<<245>>)` is `#("", <<245>>)`. Where the stream ends, `fromUtf8Lossy` shows what is left.

```
String.size : (String) -> Int // graphemes
String.graphemes : (String) -> List(String) // the graphemes in order, each a String
String.isEmpty : (String) -> Bool
String.contains : (String, String) -> Bool // substring; an empty second is always there
String.indexOf : (String, String) -> Option(Int) // where the second begins, None where it is not there; an empty second is 0
String.lastIndexOf : (String, String) -> Option(Int) // where the second begins last, None where it is not there; an empty second is the first's size
String.startsWith : (String, String) -> Bool // true for an empty second
String.endsWith : (String, String) -> Bool // true for an empty second
String.stripPrefix : (String, String) -> Option(String) // the text after the prefix, None where it does not begin with it
String.stripSuffix : (String, String) -> Option(String) // the text before the suffix, None where it does not end with it
String.replace : (String, String, String) -> String // every occurrence of the second by the third; an empty second changes nothing
String.slice : (String, Int, Int) -> String // the graphemes from the first index up to the second, an end index and not a length, not including it, clipped to the string: an index below 0 is 0, one past the size is the size, and a second at or below the first gives ""
String.drop : (String, Int) -> String // all but the first n graphemes; n below 0 is 0
String.padStart : (String, Int, String) -> String // the third's copies in front until the size is the second, the last cut to fit; an empty third adds none
String.padEnd : (String, Int, String) -> String // the third's copies at the end, as padStart puts them in front
String.repeat : (String, Int) -> String // n times; n below 0 is 0
String.trim : (String) -> String // without leading and trailing whitespace
String.trimStart : (String) -> String // without leading whitespace
String.trimEnd : (String) -> String // without trailing whitespace
String.toLower : (String) -> String
String.toUpper : (String) -> String
String.toAsciiLower : (String) -> String // the letters A to Z in lower case, every other code point as written
String.toAsciiUpper : (String) -> String // the letters a to z in upper case, every other code point as written
String.lines : (String) -> List(String) // at each line feed and each carriage return with a line feed; a line's end at the end adds no empty line, and "" has no lines
String.words : (String) -> List(String) // the parts between runs of whitespace, none empty
String.split : (String, String) -> List(String) // at each occurrence of the second, one part at least; an empty second gives the first alone
String.splitOnce : (String, String) -> Option(#(String, String)) // the parts before and after the second's first occurrence; None where it is not there, and for an empty second
String.join : (List(String), String) -> String // the second between the parts
String.toInt : (String) -> Option(Int) // the digits 0 to 9, with an optional leading -; None for an integer the host cannot hold
String.toIntBase : (String, Int) -> Option(Int) // in that base, 2 to 36, its digits and letters in either case, with an optional leading -; None outside, and for an integer the host cannot hold
String.toBool : (String) -> Option(Bool) // "true" or "false"; None for anything else
String.toFloat : (String) -> Option(Float) // §2.5's float without _, with an optional leading -; None for anything else and beyond the finite range of §3.1; below the smallest subnormal, the nearest Float, 0.0 included
String.toList : (String) -> List(Char)
String.fromList : (List(Char)) -> String
String.toUtf8 : (String) -> Bytes
String.fromUtf8 : (Bytes) -> Option(String) // None when the bytes are not UTF-8
String.fromUtf8Lossy : (Bytes) -> String
String.fromUtf8Piece : (Bytes) -> #(String, Bytes) // a piece's text, and the bytes of a character it ends inside
```

### Appendix E.6. `char.ern` (namespace `Char`)

The predicates use the Unicode properties of the code point: `isDigit` is general category Nd, `isAlpha` is category L, `isSpace` is White_Space, `isUpper` is Lu, `isLower` is Ll, `isMark` is M, `isNumber` is N, `isPunctuation` is P, `isSymbol` is S, `isSeparator` is Z, `isControl` is Cc, and `isFormat` is Cf. `isAsciiDigit` is the digits `0` to `9` alone, those `String.toInt` reads (E.5), and `isAsciiLetter` the letters `A` to `Z` and `a` to `z` alone. `toAsciiLower` changes the letters `A` to `Z` alone, and `toAsciiUpper` the letters `a` to `z`. `Char.compare` orders by code point. The primitives are the predicates `isAlpha`, `isControl`, `isDigit`, `isFormat`, `isLower`, `isMark`, `isNumber`, `isPunctuation`, `isSeparator`, `isSpace`, `isSymbol`, and `isUpper`, `toUpper`, `toLower`, `toString`, `toCodePoint`, and the conversion `fromCodePoint` makes once it has checked its code point, which is private to the module (E.0 rule 1); the rest is Ernest over them.

```
Char.isDigit : (Char) -> Bool
Char.isAsciiDigit : (Char) -> Bool // one of the digits 0 to 9, those String.toInt reads (E.5)
Char.digitValue : (Char, Int) -> Option(Int) // its value as a digit in the base, 2 to 36: 0 to 9, then a letter in either case 10 to 35, as Int.toStringBase writes them; None for no digit of the base, or a base outside 2 to 36
Char.isAlpha : (Char) -> Bool
Char.isAsciiLetter : (Char) -> Bool // one of the letters A to Z and a to z
Char.isSpace : (Char) -> Bool
Char.isUpper : (Char) -> Bool
Char.isLower : (Char) -> Bool
Char.isMark : (Char) -> Bool // a combining mark, category M
Char.isNumber : (Char) -> Bool // a number, category N: a decimal digit, a letter number or another number
Char.isPunctuation : (Char) -> Bool
Char.isSymbol : (Char) -> Bool
Char.isSeparator : (Char) -> Bool // a space, line or paragraph separator, category Z
Char.isControl : (Char) -> Bool // a control character, category Cc
Char.isFormat : (Char) -> Bool // a format character, category Cf, a bidirectional control and the zero-width joiner among them
Char.toUpper : (Char) -> Char // itself when it has no single upper-case form
Char.toLower : (Char) -> Char // itself when it has no single lower-case form
Char.toAsciiLower : (Char) -> Char // the lower-case letter of one of A to Z, itself otherwise
Char.toAsciiUpper : (Char) -> Char // the upper-case letter of one of a to z, itself otherwise
Char.toString : (Char) -> String // the string of that one character
Char.toCodePoint : (Char) -> Int // the code point
Char.fromCodePoint : (Int) -> Option(Char) // None outside U+0000 to U+10FFFF or for a surrogate
```

### Appendix E.7. `bool.ern` (namespace `Bool`)

The module is Ernest (E.0 rule 1).

```
Bool.toString : (Bool) -> String // "true" or "false"
```

### Appendix E.8. `int.ern` (namespace `Int`)

The primitives are `bitAnd`, `bitOr`, `bitXor`, `bitNot`, `toString`, and four private to the module: the two shifts that `shiftLeft` and `shiftRight` make once they have corrected the count, the writing in a base that `toStringBase` makes once it has checked the base, and the conversion that `toFloat` makes once it has compared its integer against the bound (E.0 rule 1). The rest is Ernest over them.

```
Int.abs : (Int) -> Int
Int.min : (Int, Int) -> Int
Int.max : (Int, Int) -> Int
Int.div : (Int, Int) -> Option(Int) // a / b, None where b is 0
Int.rem : (Int, Int) -> Option(Int) // a % b, with the sign of a, None where b is 0
Int.bitAnd : (Int, Int) -> Int
Int.bitOr : (Int, Int) -> Int
Int.bitXor : (Int, Int) -> Int
Int.bitNot : (Int) -> Int
Int.shiftLeft : (Int, Int) -> Int // times two to the power of the second; a second below 0 is 0; a result beyond the host's integers faults with Fault("error:system_limit") (§7.4)
Int.shiftRight : (Int, Int) -> Int // arithmetic, sign-preserving; a second below 0 is 0
Int.pow : (Int, Int) -> Option(Int) // exact; None for a negative exponent; Int.pow(0, 0) is Some(1); a result beyond the host's integers faults with Fault("error:system_limit") (§7.4)
Int.toString : (Int) -> String // its decimal digits, with - before a negative
Int.toStringBase : (Int, Int) -> String // in that base, 2 to 36, with upper-case letters; a base outside faults with Fault("a base is from 2 to 36") (§7.4)
Int.toFloat : (Int) -> Float // faults where it rounds to no finite Float, §3.1
```

### Appendix E.9. `float.ern` (namespace `Float`)

The module holds the operations of the type itself. The primitives are `toString`, `div`, `truncate`, `floor`, `ceil`, and the functions of the host's floating-point library beneath `sqrt`, `pow`, `exp`, `log`, `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, and `atan2` (E.0 rule 1). `div` is the host's `/` with its raise answered as `None`. `toString` lays out again, in the host's language, the shortest form the host's `float_to_binary` gives with `short`, as `Io.show` lays out a `Float` (E.1).

`Float.toString` gives the shortest digits that read back as the same value. From 0.0001 to below 1.0e16 in magnitude, and at `0.0`, it writes them plain, with at least one digit after the point: `0.001`, `123.0`. Beyond, it writes one digit, the point, at least one more digit, and the exponent: `1.0e16`, `1.5e-7`. The exponent's sign is written only when it is negative.

`Float.toStringDecimals(float, count)` writes the value with `count` digits after the point, never an exponent: `0.67` for `0.6666666666666666` at 2, and `1.0e16` at 1 as `10000000000000000.0`. The value it rounds is the exact one the `Float` holds, to the nearest, a tie to the even digit, as `Float.round` does: `0.125` at 2 is `0.12`, and `1.45` at 1 is `1.4`, since the `Float` is below `1.45`. At 0 it writes no point. A result of zeros alone has no `-`.

```
Float.abs : (Float) -> Float
Float.min : (Float, Float) -> Float
Float.max : (Float, Float) -> Float
Float.div : (Float, Float) -> Option(Float) // a / b, None where / would fault
Float.toString : (Float) -> String // the shortest digits that read back as the same value
Float.toStringDecimals : (Float, Int) -> String // with that count of digits after the point; a count below 0 is 0
Float.round : (Float) -> Int // to the nearest, ties to even
Float.truncate : (Float) -> Int // toward zero
Float.floor : (Float) -> Int
Float.ceil : (Float) -> Int
Float.sqrt : (Float) -> Option(Float) // None below zero
Float.pow : (Float, Float) -> Option(Float) // None for a negative base with a fractional exponent, and for zero to a negative power; faults beyond the finite range
Float.exp : (Float) -> Float // faults beyond the finite range
Float.log : (Float) -> Option(Float) // the natural logarithm; None at zero and below
Float.pi : Float // the ratio of a circle's circumference to its diameter, the nearest Float to it
Float.sin : (Float) -> Float // radians, as the other trigonometric functions
Float.cos : (Float) -> Float
Float.tan : (Float) -> Float
Float.asin : (Float) -> Option(Float) // None outside -1.0 to 1.0
Float.acos : (Float) -> Option(Float) // None outside -1.0 to 1.0
Float.atan : (Float) -> Float
Float.atan2 : (Float, Float) -> Float // the angle of the point #(x, y), the y first; 0.0 at the origin
```

### Appendix E.10. `option.ern` (namespace `Option`)

The module is Ernest (E.0 rule 1).

```
Option.isSome : (Option(a)) -> Bool
Option.isNone : (Option(a)) -> Bool
Option.withDefault : (Option(a), a) -> a
Option.map : (Option(a), (a) -> b receiving e) -> Option(b) receiving e
Option.andThen : (Option(a), (a) -> Option(b) receiving e) -> Option(b) receiving e
Option.forEach : (Option(a), (a) -> Unit receiving e) -> Unit receiving e
```

### Appendix E.11. `either.ern` (namespace `Either`)

The module is Ernest (E.0 rule 1). `Either` has no `Ok` and no `Error`: `Left(e)` is a failure and `Right(a)` a result (§7.1).

```
Either.isLeft : (Either(e, a)) -> Bool
Either.isRight : (Either(e, a)) -> Bool
Either.withDefault : (Either(e, a), a) -> a
Either.map : (Either(e, a), (a) -> b receiving x) -> Either(e, b) receiving x
Either.mapLeft : (Either(e, a), (e) -> b receiving x) -> Either(b, a) receiving x
Either.andThen : (Either(e, a), (a) -> Either(e, b) receiving x) -> Either(e, b) receiving x
Either.forEach : (Either(e, a), (a) -> Unit receiving x) -> Unit receiving x
Either.toOption : (Either(e, a)) -> Option(a)
Either.fromOption : (Option(a), e) -> Either(e, a)
```

### Appendix E.12. `foreign.ern` (namespace `Foreign`)

`Term` is the foreign type of any value of the runtime (§3.8). Its functions are primitives (E.0 rule 1). `term` gives its value as the runtime holds it, the form in which a foreign function receives an argument of the value's type (§8.4). It gives the value by the type at which the name is used, as a callee or an argument. That type is known whole once its definition is inferred (§4.8), as `Io.show`'s is (E.1). On a type variable, and on a type that contains one, it is a type error, and no requirement names it.

`atom` makes the Erlang atom of a text, for a shim over an Erlang function that takes one. An atom is never freed while the node lives, and a node holds at most a number of atoms its host fixes. An `atom` past that number ends the node, as a load past it does (§11.2). A text longer than 255 characters makes no atom, and `atom` faults as a foreign function that raises does (§12.3).

An Erlang function that answers `{ok, V}` or `{error, R}` needs an Erlang helper that rewrites the answer to `Either`'s encoding, `{'Right', V}` or `{'Left', R}` (§12.2).

```
foreign type Term
Foreign.term : (a) -> Term // the value as it crosses into foreign code, at the use's type (§8.4)
Foreign.toInt : (Term) -> Option(Int)
Foreign.toFloat : (Term) -> Option(Float)
Foreign.toString : (Term) -> Option(String) // a binary alone; a list of characters is None, and so is a binary that is not UTF-8
Foreign.toBytes : (Term) -> Option(Bytes) // any binary
Foreign.toBool : (Term) -> Option(Bool)
Foreign.toList : (Term) -> Option(List(Term))
Foreign.atom : (String) -> Term // the Erlang atom of the text
```

### Appendix E.13. `random.ern` (namespace `Random`)

The generator is SplitMix64, written in Ernest over `Int`'s bit operations, and `seed` keeps the low 64 bits of its argument as its state. `Seed` is an abstract type made by `seed`: a seed is a value like any other and crosses nodes, and the same seed gives the same sequence everywhere.

A draw is the generator's next 64 bits, read as a number from 0. `nextInt` takes `k` draws, the least `k` of 1 or more for which 2^(64k) is the bound or above, and reads them as one number, the first draw its highest 64 bits. Where that number is below the largest multiple of the bound that is at most 2^(64k), `nextInt` answers its remainder by the bound; otherwise it drops those draws and takes `k` more the same way. `nextFloat` takes one draw and answers the sum of the number its highest 52 bits write and 0.5, divided by 2^52.

```
abstract type Seed derives equality
Random.seed : (Int) -> Seed // numbers equal in their low 64 bits name the same sequence
Random.nextInt : (Seed, Int) -> #(Seed, Int) // the seed after it, and a number uniform from 0 to below the second, the bound; a bound below 1 faults with Fault("a bound is 1 or above") (§7.4)
Random.nextFloat : (Seed) -> #(Seed, Float) // the seed after it, and a number uniform above 0.0 and below 1.0
```

### Appendix E.14. `path.ern` (namespace `Path`)

`Path` is `Path(String)`, §9.3, in the runtime's syntax. A path's separator is `/`. A path is read by its code points, as the runtime reads it, and not by graphemes: a separator or a `.` is one though a combining mark follows it, so `Path.name(Path("a/\u{301}b"))` is `Some("\u{301}b")`.

`<>` joins the segments of both, `split` then `join`: `Path("a//b") <> Path("c")` is `Path("a/b/c")`. An absolute second is the result, as it was written. `join` writes each segment as given, one separator between them and none after a first segment that ends in one, so a root first stays a root. A segment that holds a separator, or is empty, is written as it is, and the path reads as the segments its text holds. So `join(["/x", "etc"])` is `Path("/x/etc")`, `join(["root", "/x"])` is `Path("root//x")`, `join(["/", "etc"])` is `Path("/etc")`, `join(["", "x"])` is `Path("/x")`, absolute, and `join(["a/", "b"])` is `Path("a/b")`.

The primitive is the text between each occurrence of a separator or a `.`, private to the module (E.0 rule 1); the rest is Ernest over it, `String` and `Bytes`. `under` and `from` read the path's text alone: a link under the root that leads out of it is the file system's (E.17).

```
Path.join : (List(String)) -> Path // the segments as a path, a root first staying a root and one separator between the others; the inverse of split for segments that are neither empty nor hold a separator
Path.split : (Path) -> List(String) // the segments, none empty; an absolute path's first is the root
Path.parent : (Path) -> Option(Path) // None for a bare name, the root or `Path("")`
Path.name : (Path) -> Option(String) // the last segment, None for the root, which has none, and for `Path("")`
Path.extension : (Path) -> Option(String) // after the last "." of the name, without it; the dots that begin the name begin none
Path.withExtension : (Path, String) -> Path // replaced or added, the rest as written; an empty one leaves the dot; the empty path, the root, "." and ".." are left as they are; an extension that holds a separator is written as it is, and the path reads as the segments its text holds
Path.withoutExtension : (Path) -> Path // removed, the rest as written; the root, "." and ".." are left as they are
Path.under : (Path, Path) -> Option(Path) // the second under the first, where it is relative and each segment names an entry: None for an absolute or empty path, or one with a "." or ".." segment
Path.from : (Path, Path) -> Option(Path) // the first from the second, the path under places there: None where the first does not begin with the second's segments, is the second itself, or has a "." or ".." segment after them
Path.isAbsolute : (Path) -> Bool
Path.toString : (Path) -> String // its text as written
```

### Appendix E.15. `clock.ern` (namespace `Clock`)

Over the clock's system reference (§8.2). The primitives are `alarm`, `alarmAt` and `cancel`, which reach the clock's process, `sleep`, the runtime's wait for a time, `now`, `monotonic` and `monotonicMicros`, which read the host's clock and its monotonic clock, and a private one beneath `toString`, which writes a time as the host writes one (E.0 rule 1).

`toString` writes an epoch time in RFC 3339, in UTC to the millisecond, `2026-10-24T09:21:03.512Z`, as the runtime's own lines write theirs (§11.2, E.0 rule 2). A year before 0 is written with its sign before its four digits, `-0001-12-31T23:59:59.999Z`. A time outside the years -9999 to 9999 is beyond the host's limit and faults (§7.4): one before the year -9999 with `Fault("the time is before the year -9999")`, and one past the year 9999 with `Fault("the time is past the year 9999")`.

A time, a duration and a monotonic reading are each an `Int`, of milliseconds but for `Clock.monotonicMicros`, told apart by the function that gives or takes them. Times are milliseconds since the epoch, by the host's clock, which may be set while the program runs. `monotonic` is milliseconds since a moment the runtime chose, and never goes back; `monotonicMicros` is the same clock in microseconds. The difference of two readings of `monotonic` is the time the host ran between them: where the host's monotonic clock stops while the machine is suspended, that time is left out. The difference of two `now`s is not that time when the clock is set between them.

`sleep(ms)` waits `ms` milliseconds, counted as `monotonic` does, and takes no message, the mailbox being as it was. A restart asked for (§6.9) reaches the wait as it reaches a `receive`. The sleep's time is corrected as §7.4 says. It is the one wait for a time alone (§6.3, §6.8).

An alarm after milliseconds counts them as `monotonic` does, and setting the clock does not move it. An alarm at a time fires when the clock reaches the time, though the clock is set before it fires: a clock set past the time fires it once the host reports the change, and a clock set back delays it. An alarm fires once.

`alarm` and `alarmAt` answer the alarm as an `Alarm`, an abstract type whose representation is a foreign type, bound to its node (§3.11), on which `==` is the runtime's (§3.10). `cancel(alarm)` ends an alarm that has neither fired nor ended and answers `true`, and the alarm's message never comes. It answers `false` and leaves the alarm where its message has come or is on its way, or the alarm had ended. A fired alarm's message is delivered as any alarm's is (§6.9). Any process of the node that holds the alarm may cancel it. A restart of the process that set an alarm cancels it, and one that fires after its process has ended delivers nothing (§6.9).

```
abstract type Alarm derives equality // an alarm set, until it fires, is canceled or its process ends
Clock.now : () -> Int
Clock.monotonic : () -> Int
Clock.monotonicMicros : () -> Int
Clock.sleep : (Int) -> Unit
Clock.alarm : (Int, (Int) -> m) -> Alarm receiving m // after the milliseconds, wrap(time) in the caller's mailbox, time the time it fired
Clock.alarmAt : (Int, (Int) -> m) -> Alarm receiving m // at the time, wrap(time) in the caller's mailbox, time the time it fired
Clock.cancel : (Alarm) -> Bool
Clock.toString : (Int) -> String // RFC 3339, UTC, to the millisecond; faults outside the years -9999 to 9999
```

### Appendix E.16. `terminal.ern` (namespace `Terminal`)

Over the terminal's system reference (§8.2). The primitives are `subscribe`, which reaches the terminal's process, and `size`, which reads the host's size of the terminal without it (E.0 rule 1).

`width` is Ernest over a table built from the East Asian Width, emoji, and general category data of Unicode 17.0, the version the host's grapheme segmentation follows. It counts a grapheme by its first code point that is no combining mark, format character, or control: two for one East Asian Wide or Fullwidth or of emoji presentation, or an extended pictographic one followed by U+FE0F, and one for any other. A grapheme only of combining marks, format characters, and controls takes none, a tab among them, whose width is the caller's. An escape sequence takes none: `ESC [` to its final byte, or `ESC` and the byte after it.

The terminal speaks ECMA-48: `subscribe` decodes its keys from it, and `width` reads its sequences in a string; the library `Ansi` writes them (Appendix G.3). `Event` names what the runtime decodes whole, a character, the four arrows, `Escape`, the interrupt, a paste and a resize; every other sequence arrives as `Escape` and its characters, from which a program names the rest.

```
type Size = Size(rows : Int, columns : Int)
type Event =
    Key(Char) | ArrowUp | ArrowDown | ArrowLeft | ArrowRight | Escape | Interrupt
  | Pasted(String) | Resized(Size)
Terminal.subscribe : ((Event) -> m) -> Either(Io.Error, Unit) receiving m // every key pressed and every resize from now on, wrapped, in the caller's mailbox; held as E.0 shape rule 2 says; Left(NotATerminal) where standard input is not a terminal, among its refusals (§12.1)
Terminal.size : () -> Either(Io.Error, Size) // the terminal's size now; Left(NotATerminal) where standard output is not a terminal or the terminal has no rows or no columns
Terminal.width : (String) -> Int // the columns the text takes at a terminal: an escape sequence none, a wide or emoji grapheme two, a grapheme only of combining marks, format characters and controls none
```

### Appendix E.17. `fs.ern` (namespace `Fs`)

Over the file system's system reference (§8.2). Every function is a primitive (E.0 rule 1): `readAt` and `statOpen` reach the process of the open file they are given, each through a call private to the module, `close` ends the process behind the address, one of another kind where an adapted address reaches one (below), and waits for its end, and every other function reaches the file system's process. A call of `readAt` or `statOpen` ends its wait by a time of its own; `close` takes no time, and its wait is not limited (E.21).

A request the table of processes leaves no room to serve answers as §12.5 says. A `Left(Timeout)` does not undo the request: a write, a rename or a removal that answered it may still take place. `rename` keeps the host's promise, `rename(2)`'s: a file at the second path is replaced, and a reader of that path sees the old file or the new, whole, and never a part, within one file system. A `rename` of a directory onto one that is empty replaces it, and onto one that is not answers `Left(NotEmpty)`. A `rename` of a directory onto anything else, or of anything else onto a directory, answers `Left(NotAFile)`. Each call of a function that takes a path opens its path anew: a `stat` and a `read` of one path are each of the file the path names at that call.

A relative path names a file under the working directory, `Os.workingDirectory` (Appendix E.23). A path that holds U+0000 names no file, and each function answers `Left(Invalid(text))` for it, before any other answer but that of a wait given 0. An empty path names no file, and each function answers `Left(NotFound)` for it. A time is as E.0 shape rule 8 says. `read`, `open`, `write`, and `copy` work on regular files: a path that names anything else, a directory, a named pipe, a device, or a socket, answers `Left(NotAFile)`. `append` works on a regular file and on a device, a terminal among them, and answers `Left(NotAFile)` for a directory, a named pipe, or a socket. `list` works on a directory, and answers `Left(NotAFile)` for a path that names anything else.

`read`, `open`, `write`, `append`, `copy` and `sync` look at what a path names before they open the file, and look again at what they have opened. Where another process has changed the path between the two looks, and it names what the function does not work on, the answer is `Left(NotAFile)`. A terminal they open does not become the program's controlling terminal.

No function waits for another process to open a named pipe, to read a terminal, or to give up a lease on a file, which a file server takes on Linux. The answer is `Left(Other("resource temporarily unavailable"))` for:

- an open that another process's lease forbids, where the kernel then asks the holder to give the lease up;
- a read of a file of the kernel's, as one under `/sys`, that has nothing to give yet;
- an `append` to a terminal that has no room for all the bytes, or that another process, one of the program's own among them, writes to at that moment. The terminal has then taken the first of the bytes, or none, and the answer does not say which. A long `append` may answer so on any terminal. `Io.println` writes to the program's own terminal and waits for it (§12.1).

A path that names anything but a directory by a segment before its last, or by its last followed by a separator, leads to nothing: `index.html/x`, `index.html/x/y` and `index.html/` where `index.html` is a regular file. Each function answers `Left(NotFound)` for it, as for a path that names nothing. So does a path through a loop of links, as a link that leads nowhere is answered. The functions that make an entry are the exception where a separator ends the path, `index.html/`: there `makeDir`, `makeSymlink` and `makeHardLink` answer `Left(Exists)`, and `makeFile` answers `Left(NotAFile)`. `write`, `append`, `makeFile` and `copy` answer `Left(NotAFile)` too for such a path whose name nothing has, `new.html/`.

A path with a name longer than the host holds, or longer as a whole than the host holds, is `Left(NameTooLong)`. `setMode` answers `Left(Invalid(text))` for a mode it cannot take before it looks at its path. Where a call is wrong in two ways this section does not order, it answers for the one the host meets first.

The path `write` and `append` take, and the second path of `copy`, may name nothing, and the file is then created. A file is created with the permission bits the host's mask leaves of `0o666`. A file that `copy` creates is created with the bits the mask leaves of the source's bits below `0o1000`. In a directory with a default access list, the list takes the mask's place.

`write` empties the file it writes over before it writes the bytes. A write that fails after that leaves the beginning of the new bytes, or no bytes, and nothing of the old. A write that answered `Left(Timeout)` may still be under way, and until it is done the file may hold the same. A program that must keep the old file until the new one is whole writes another beside it and renames it over the first.

A file `copy` writes over keeps its own permission bits. A `copy` of a file onto itself, by one path or by two, leaves the file as it is, and answers `Right(Unit)` where the program may read it and may write it. What a copy that fails leaves at its second path is unspecified.

A function follows the symbolic links of the paths it is given, with these exceptions for a link that a path's last segment names. `remove`, `rename` and `readLink` act on the link itself. `makeHardLink` answers `Left(NotAFile)` where its second path names a link. `makeSymlink`, `makeHardLink`, `makeFile` and `makeDir` answer `Left(Exists)` where the path they make names a link that leads nowhere. `list` describes each entry as it is, a link as a `Link`. Each `Other` in an answer here is `Io.Error`'s, which says why, and not `Kind`'s, which is a kind of entry.

`sync(path, ms)` answers once the host has written to the disk what `path` names holds, as the host's sync of the path opened anew does: a regular file's bytes, or a directory's entries, a file made in it, renamed into it or removed from it among them. It answers `Left(NotAFile)` for a path that names anything else. No other function waits for the disk: what one has done may be lost with the machine's power until a `sync` has answered. `sync` promises no more than the disk keeps.

`makeSymlink`, `makeHardLink` and `makeFile` answer `Left(Exists)` where the path they make names something. `readLink` answers `Right(None)` for a path that names anything but a link, and `Left(NotUtf8(target))` for a link whose target is not UTF-8. `makeHardLink` makes a second name for a regular file: a second path that names anything else, a link among them, answers `Left(NotAFile)`. It looks at that path once, before it makes the name, so where another process changes the path after the look, the new name is one for what the path names as it is made. `makeDir` alone of the functions that make an entry answers `Right(Unit)` where its path names a directory.

`makeTempDir` makes a directory in the host's directory for temporary files, the one `TMPDIR` names where `Os.getEnv` reads it set and not empty (Appendix E.23), and `/tmp` where it does not. `makeTempDir` faults its caller where `TMPDIR` is not UTF-8, as `Os.getEnv` does (Appendix E.23). The directory's name is `ern-` and sixteen lowercase hexadecimal digits drawn at random, drawn again where an entry has that name. It is made as `makeDir` makes a directory, and its path, the temporary directory's path joined with its name, is answered once its mode is set to `0o700`, and it holds nothing then. It stays until the program removes it. A directory that another wrote into as it was made is left with its entry, and a new name is drawn.

`open(path, ms)` opens for reading the file the path names at that call and answers the address of an *open file*, a process that holds it. An open file is a process: its address can be sent like any other, and its process killed and monitored. It is bound to its node (§3.11). It is a foreign process (§8.4) but no system process, so `Process.live`, `Process.status` and `Process.subscribeFaults` include it. An `open` that answered `Left(Timeout)` holds nothing: a file the host opens after it is closed at once.

`readAt` and `statOpen` read the file `open` opened, whatever its path names later: a file renamed over or removed is read as the file it was. Where the host can no longer reach the file, one on another machine removed there, they answer the host's error (Appendix E.1), and the open file lives on. An open file is no copy of its file: a file written in place while it is open, by `write`, by `append` or by a `copy` onto it, is read as it is at each read. No function writes through an open file.

An open file keeps no position: each `readAt` names its offset. Its requests, `readAt`'s and `statOpen`'s, are made one at a time, in the order they came, and a request's milliseconds run while it waits behind another. A request that answered `Left(Timeout)` is still made by the host, unless it was given 0, and so is a request whose caller has ended or restarted (§6.9). Each is made in its turn, and a later one waits behind them.

`statOpen` answers the open file's entry as it is when its turn comes. The file may hold more or fewer bytes than the entry's `size` at a later read, and a file of the host's that states no size, `/proc/cpuinfo`, has `size` 0 and bytes to read.

The site of an open file is `Fs.open` (§6.9), with no line. It is owned by the process that called `open`, and no function makes another its owner. It lives until `close`, until it is killed, until a fault ends it (§6.5), until its owner dies, until a restart of its owner kills it as §6.9 says, or until the program ends. The death of the owner kills the open file once a read that the host is making for the file has returned (§6.9). Its file is one of those the run holds open (§12) until the host closes it: as the open file ends or a moment after, or, where the host is making a read then, when that read returns.

An open file may open after the process that asked for it has restarted. No process then holds its address, and it lives until a restart of its owner kills it (§6.9) or it ends another way.

`close` answers `Unit` once the open file has ended, behind no read, and at once where it had ended already. It does not wait for the host to close the file. On an open file that has ended, however it ended, or that ends while a call waits on it, `readAt` and `statOpen` answer `Left(Closed)`, but one given 0 (E.0 shape rule 8). Through an adapted address with a process of the program's behind it (§6.5), they answer `Left(Closed)` where that process ends and `Left(Timeout)` at once where it restarts. Through such an address, `close` ends that process as it ends an open file, and answers `Unit` once the process has ended.

```
type Kind = File | Directory | Link | Device | Other // Device: a terminal, a disk, `/dev/null`; Other: a named pipe or a socket
type Entry = Entry(path : Path, modified : Int, size : Int, kind : Kind, mode : Int, user : Int) // modified in milliseconds since the epoch, as Clock.now, read to the second and so a multiple of 1000, a time before the year 1902 or past the year 9999 read as the first second of 1902 or the last of 9999, as the host reads it; size in bytes; mode the permission bits, 0 to 0o7777 as the host holds them, of which setMode takes all but 0o1000; user the host's number for the user the file belongs to, as Os.user is the program's
abstract type FileMsg // what an open file takes
Fs.read : (Path, Int) -> Either(Io.Error, Bytes) // the whole file, however large
Fs.open : (Path, Int) -> Either(Io.Error, Address(FileMsg)) // a regular file, opened for reading
Fs.readAt : (Address(FileMsg), Int, Int, Int) -> Either(Io.Error, Bytes) // offset, count: up to count bytes from the offset, fewer at the end of the file and none past it, however large either is; an offset or a count below 0 is 0
Fs.statOpen : (Address(FileMsg), Int) -> Either(Io.Error, Entry) // the open file as it is now, its path the one open was given
Fs.close : (Address(FileMsg)) -> Unit
Fs.write : (Path, Bytes, Int) -> Either(Io.Error, Unit) // creates or writes over
Fs.append : (Path, Bytes, Int) -> Either(Io.Error, Unit) // creates or extends a file, or writes to a device
Fs.list : (Path, Int) -> Either(Io.Error, List(Entry)) // the entries of a directory but `.` and `..`, in unspecified order, each entry's path the directory's path joined with the entry's name, each described as it is; a name that is not UTF-8 answers `Left(NotUtf8(name))`, the first such in the order of their bytes (§12.1), and an entry gone before it is described is left out
Fs.stat : (Path, Int) -> Either(Io.Error, Entry) // what the path leads to, its links followed
Fs.makeDir : (Path, Int) -> Either(Io.Error, Unit) // with its missing parents; an existing directory is not an error
Fs.remove : (Path, Int) -> Either(Io.Error, Unit) // a file, a link, or an empty directory; Left(NotEmpty) for a directory that is not empty
Fs.rename : (Path, Path, Int) -> Either(Io.Error, Unit) // the first to the second; replaces, whole or not at all
Fs.copy : (Path, Path, Int) -> Either(Io.Error, Unit) // a file, the first to the second; writes over
Fs.makeSymlink : (Path, Path, Int) -> Either(Io.Error, Unit) // a symbolic link at the first path to the second, which may name nothing
Fs.makeHardLink : (Path, Path, Int) -> Either(Io.Error, Unit) // a hard link at the first path to the regular file the second names, a second name for it
Fs.readLink : (Path, Int) -> Either(Io.Error, Option(Path)) // the path a symbolic link holds, as it was written
Fs.makeFile : (Path, Bytes, Int) -> Either(Io.Error, Unit) // a new file, or none where the path names something
Fs.makeTempDir : (Int) -> Either(Io.Error, Path)
Fs.setModified : (Path, Int, Int) -> Either(Io.Error, Unit) // the modification time, in milliseconds since the epoch, kept to the second; Left(Invalid(text)) for one past the host's 64-bit seconds, and one past the file system's range kept as the file system keeps it
Fs.setMode : (Path, Int, Int) -> Either(Io.Error, Unit) // the permission bits, as the host writes them, 0o600; setting them sets the file's access and modification times to the second of the call; a mode outside 0 to 0o7777, or with the bit 0o1000, which the host does not write, is Left(Invalid(text))
Fs.sync : (Path, Int) -> Either(Io.Error, Unit) // a regular file's bytes or a directory's entries on the disk before it answers
```

### Appendix E.18. `tcp.ern` (namespace `Tcp`)

Over TCP's system reference (§8.2). The primitives are `listen`, `listenTls`, `connect` and `connectTls`, which reach TCP's process, and `accept`, `acceptForever`, `read`, `readForever`, `readLine`, `readLineForever`, `write`, `port`, `remote`, `local`, `close` and `closeListener`, which reach the process of the listener or the socket they are given, each through a call private to the module, `ipAddressText`, and two beneath `ipAddress` and the reading of a host (E.0 rule 1).

A call of `connect`, `connectTls`, `accept`, `read`, `readLine` or `write` has no time of its own: its request carries the time its callee answers within, and `Process.status` reads its wait as limited (E.21); one of `acceptForever`, `readForever`, `readLineForever`, `port`, `remote`, `local`, `close` or `closeListener` takes no time, and its wait is not limited. `close` and `closeListener` answer `Unit` once their callee has ended, and at once where it has ended already, and on a socket as `close` says (below). `give` is Ernest over the prelude's sends.

A *read* is a call of `read`, `readForever`, `readLine` or `readLineForever`, and a *line read* is a call of `readLine` or `readLineForever`. A socket takes its reads in turn, in the order they came: a read waits while an earlier read waits. A read's milliseconds count from its call, its wait for its turn among them, and the host takes nothing for a read whose time passes before its turn.

A socket is a process: its address can be sent like any other, and its process killed and monitored. A socket and a listener are bound to their node (§3.11). Sockets and listeners are foreign processes (§8.4) but not system processes, so `Process.live`, `Process.status` and `Process.subscribeFaults` include them.

`listenTls` and `connectTls` open a listener and a socket over TLS, by the host's `ssl`, and answer the addresses `listen` and `connect` answer: one set of functions accepts, reads, writes, gives and closes, over TLS or not. `listenTls` takes the server's certificate and its key, each a file in PEM, the certificate's file holding its chain after it. It reads each as `Fs.read` reads one (E.17). For a file it cannot read or refuses, it answers `Left(BadFile(text))`, the file's name and what is wrong on one line:

- for one it cannot read, `Io.errorText` of the answer `Fs` gives for the path (E.17, E.1), `cert.pem: no such file or directory`, `cert.pem: permission denied` or `cert.pem: the wrong kind of file`;
- for one it refuses, `cert.pem: no certificate`, `key.pem: not one key`, `key.pem: not a key` or `key.pem: not the certificate's key`.

Where `listenTls` cannot read or refuses each of the two files, the answer names one of them.

A key is found not to be the certificate's where the key of the file's first certificate does not verify a signature made with the key that is checked. The check costs that signature and its verification, once at each `listenTls` (§10). A key the host cannot sign with, and a certificate whose key it cannot verify by, are not checked. Where such a key and certificate are not a pair, each handshake fails.

Each handshake reads the two files again, in the same way, as it begins: a listener serves a pair written over its files from the next handshake on, with no restart. A pair so read is not checked, and one that is not one fails the handshake. Where a file cannot be read or is refused, the handshake fails as it begins, and the far end reads the connection's close. It fails then with what `listenTls` answers for the file, `Left(BadFile("key.pem: permission denied"))` among them, and no other failed handshake answers `BadFile`; where both files are wrong, the answer names one of them.

A socket `accept` answers on such a listener is accepted before its handshake, which runs in the socket's own process:

- the first read or `write` waits for it within its own milliseconds, a `Left(Timeout)` leaving the handshake under way;
- a handshake that fails closes the connection. The read or write that waits answers `Left(BadFile(text))` for the listener's own file and otherwise `Left(Other(text))`, the host's reason. Where none waits, the first read or write given after the failure answers so. Later ones answer `Left(Closed)`;
- a handshake the far end closes before it is done answers `Left(Closed)`.

A `readForever` or a `readLineForever` waits for the handshake without a limit. `remote` and `local` do not wait for it. A handshake that fails over the listener's own file fails as it begins. `remote` may then answer `Left(Closed)`, and the first read says why.

`connectTls` answers once its handshake is done, within its milliseconds, or the `Left` the handshake failed with, `Other(text)`; a handshake the far end closes before it is done answers `Left(Closed)`; a file of certificates it cannot read or refuses answers as `listenTls`'s files do, read before the dial as `Fs.read` reads one (E.17).

A run's first `listenTls` or `connectTls` starts the host's TLS, whose modules the host loads each at its first call (§12). Where the host cannot start it, the call answers `Left(Other(text))`, the host's reason, and a later call tries again.

At the limit of open files (§12) `accept` answers `Left(AtLimit("too many open files"))` at once, whether or not a connection waits; a connection that comes meanwhile waits in the listener's backlog for a later `accept`.

At the limit of open files (§12) the host gives a file of its own that it could not read as one not found, `Other("{ssl,{\"no such file or directory\",\"ssl.app\"}}")`. A handshake that cannot open the listener's files there fails with `Left(BadFile("cert.pem: too many open files"))`. One that needs code the host has not loaded fails there too. On a socket `accept` answered, it fails as one the far end closes, and the read or write that waits answers `Left(Closed)`. In `connectTls` it fails with the host's reason, `Left(Other("undef"))`. At a full table of processes (§12.5) the host's start may end the run, with status 1 where the host ends itself and 70 where it ends a process of its own that `ern` needs (§11.8). Or the start may never answer, its milliseconds notwithstanding, and hold every later request that reaches TCP's process.

With `Verified(caFile)` the far end's certificate gets two checks, and the handshake fails where either check does. The first is against the certificates in the file, which is in PEM: it passes where the certificate's chain leads to an authority's certificate the file holds, or where the file holds the far end's own certificate, self-signed or not. The second is that the certificate names `host`: by a name it gives, one it gives by a wildcard among them, as the host's match for HTTPS takes one, or, where `host` is an address, by an address it gives. An authority's certificate is one whose basic constraints say that it is. The first check fails where the far end's certificate, a certificate of its chain, or the one in the file that the chain leads to is expired or not yet valid.

Each connect under `Verified` makes both checks, and resumes no session of an earlier connect.

With `Unverified` the far end's certificate is not checked. A name is sent to the far end as the server name; an address is not. The versions and the ciphers are the host's own, TLS 1.2 and 1.3.

A renegotiation that a client asks for over TLS 1.2 is refused, and the connection goes on unless the client ends it, so a connection's parameters are its handshake's over both versions.

`ipAddress(text)` is the bytes of the address a text writes, as the host reads one: 4 for an IPv4 address written as four decimal numbers, and 16 for an IPv6 address in any of its forms and either case of its letters. It answers `None` for another text, a host's name, a number with a sign, a decimal number with a leading zero, `192.0.2.07`, and an address with a zone among them. It reads what `remote` and `local` write.

`ipAddressText(bytes)` is the text of an address of 4 or 16 bytes, as `remote` and `local` write one, and `None` for any other count of bytes. `ipAddress` reads it back as the same bytes. An IPv6 address is written in lower case and without a zone. The longest run of two zero groups or more, the first of two as long, is written `::`. The last 32 bits are dotted in an IPv4-mapped address, `::ffff:192.0.2.1`, and in one whose first 96 bits are zero, `::192.0.2.1`, but for `::` and `::1`.

The host's process of a connection over TLS hibernates after a millisecond's wait, by the host's own `hibernate_after`.

The site of a listener is `Tcp.listen` or `Tcp.listenTls`, and of a socket `Tcp.accept`, `Tcp.acceptForever`, `Tcp.connect` or `Tcp.connectTls`, the function that opened it (§6.9), with no line. It is owned by the process that opened it, the caller of `listen`, `listenTls`, `accept`, `acceptForever`, `connect` or `connectTls`, and `give(socket, process)` makes another a socket's owner. A give to the socket's own owner changes nothing. A socket lives until `Tcp.close`, until it is killed, until a fault ends it (§6.5), until its owner dies, until a restart of its owner kills it as §6.9 says, or until the program ends. A socket opened for or given to a process that has ended is killed at once.

A listener or a socket may open after the process that asked for it has restarted. No process then holds its address, and it lives until a restart of its owner ends it (§6.9) or it ends another way.

After its connection closes, from either end or by a failure, `remote` and `local` answer `Left(Closed)`. Each read then answers `Left(Closed)` or `Left(Truncated)` once what had arrived is read, as below.

A listener lives until `Tcp.closeListener`, until it is killed, until a fault ends it (§6.5), until its owner dies, until a restart of its owner closes it as §6.9 says, or until the program ends. Closing it answers an `accept` waiting on it with `Left(Closed)`. A listener takes a port where connections that an earlier listener accepted are still closing, the host's `SO_REUSEADDR`. A name is looked up, its IPv4 address before its IPv6 one. A listener takes connections of its address's family alone, `"::"` IPv6's and never an IPv4 connection as `::ffff:a.b.c.d`. So a listener on `"0.0.0.0"` and one on `"::"` stand on one port together, and a program that serves both families opens both. A listen on an IPv4-mapped address, `::ffff:a.b.c.d`, answers `Left(Invalid(text))`.

A listener holds the connections the program has not yet accepted, and as many still being opened, up to the largest backlog the host keeps, 65535, which the kernel lowers to its own limit, Linux's `net.core.somaxconn`, 4096 by default.

`close` and `closeListener` answer each read, write or accept the socket or the listener has taken and holds waiting with `Left(Closed)` and end its process; the bytes of a write so answered may have been taken, and are then sent as below. `closeListener` answers once the listener has ended and its host socket has closed, and at once on a listener that has ended already. `kill` ends a socket or a listener as it ends any process, and a listener's host socket closes either way.

`close` answers once the socket's bytes and, over TLS, the record that ends the connection, TLS's `close_notify` alert, are with the kernel, or the bytes are dropped, as below. Where the socket had ended already, by another close, a kill, a fault or its owner's death, or its handshake over TLS has not ended, it answers at once, and where the socket so ends while the close waits in its mailbox, it answers as the socket ends. It takes no milliseconds: the bound below ends its wait, at most 3 minutes, and 5 seconds more over TLS. `Process.status` reads that wait as not limited all the same (E.21).

However a socket ends, by `close`, by `kill`, by a fault, by its owner's death or by the program's end, the bytes the host holds for it are sent while the far end takes them, until the runtime stops. At most two processes, made as the socket ends, send them, once the process that did the socket's writes has ended. What the host holds is what it has taken of the socket's writes and the kernel's buffer for sending has had no room for. Once the host holds none, the host's socket closes, its TCP socket for the connection, and what the kernel's buffer holds is sent on the kernel's time. Where the host still holds bytes 5 seconds after the end or after it last gave the kernel any, or 3 minutes after the end, they are dropped with what the kernel's buffer holds, and the connection is reset.

As a socket ends, what has arrived and the program has not read is dropped, over TCP just before the host's socket closes and over TLS as the host takes the record that ends the connection, and bytes so dropped reset nothing. The drop reads what the kernel's buffer for receiving holds until it holds none, or until the bytes dropped reach the buffer's size as the drop began (below), and waits for no more. Bytes of the far end's that the drop leaves or that arrive after it reset the connection, and what the kernel's buffer for sending still held for the far end is then dropped, though the far end would take it. Where the runtime stops before the host's socket has closed, nothing is dropped first, and bytes not read reset the connection. Over TLS the record that ends the connection may then not be written.

A program whose far end may have sent bytes it has not read reads them before it closes, until a read answers that the connection has closed or a time of its own has passed. Over TLS a far end that has read the record that ends the connection has read every byte, and what it sends after, its own closing record among it, arrives after the host's socket has closed and resets the connection, which costs it nothing.

A far end that takes the bytes the host holds for the socket reads the connection's close straight after the last of them, over TLS with the record that ends the connection. A `close` answers as the host's socket closes.

A socket has no end of its sending side alone. A far end that reads to the connection's end waits until the program closes the socket, however long the program goes on reading. A far end that is told the length of what it is sent, or is sent it in parts whose last is marked, does not wait.

Where the table of processes has no room for a process made as the socket ends (§12.5), the socket closes with a linger of no time: what the far end has not taken is dropped, and the connection reset.

Over TLS the host holds the record that ends the connection as it holds the socket's bytes, under the same bound. Over TLS the reset at the bound or at a full table comes up to 5 seconds later than over TCP, the host's `ssl` first waiting to write the record that ends the connection. A socket over TLS that ends before its handshake has ended has sent nothing of its program's, and the host ends the connection with an alert. After a fatal alert of its own the host closes a connection over TLS at once, what has arrived dropped first as above.

On a socket or a listener that has ended, however it ended, or that ends while a call waits on it or in its mailbox, a function that answers an `Either` answers `Left(Closed)`; `close`, `give` and `closeListener` do nothing.

`Tcp.read` is the host's receive: it answers one piece as the host hands it over, and no more where more has arrived. Where, at a `Tcp.read`'s turn, the socket's process holds bytes no read has taken, what a read that timed out left or what followed a line read's line, the read answers them all without a wait. A piece's ends are the host's: a write may arrive in several pieces, and several writes in one. Over TCP a piece is at most 9216 bytes, the host's buffer for the socket. Over TLS a piece is what is held by the TLS records that the next 9216 bytes of the connection complete. Where those bytes complete no record, the read goes on waiting. A TLS record holds at most 16384 bytes, so a piece is fewer than 25600 bytes.

`readLine(socket, limit, ms)` answers the bytes through the next line feed, byte 10, as they arrived, a carriage return before it among them. A line read answers at most `limit` bytes, the line feed counted: where `limit` bytes come before a line feed, it answers those, and the rest of the line is the next read's. A limit below 1 answers `Left(Invalid(text))`, whatever the state of the socket. Where the connection has closed after bytes with no line feed, a line read answers those bytes.

A line read takes pieces from the host until its line has ended or reached its limit, and each byte is searched for a line feed at most once. The bytes after its line wait in the socket's process for the next read.

The host takes pieces from the kernel only for a read: at most one for a `read` or a `readForever`, none where the socket's process holds bytes, and for a line read as many as its line needs. Over TLS it takes what the handshake needs, and then one piece ahead of the reads, which the host's process of the connection holds. Once the run's first `listenTls` or `connectTls` has started the host's TLS, the host takes one piece ahead too on a connection of its `ssl` that foreign code opens (§8.4).

What the far end has written beyond what the host has taken waits in the kernel's buffer for receiving, and once that is full in the far end's buffer for sending. On Linux the buffer for receiving starts at the second number of `net.ipv4.tcp_rmem`, 131072 bytes by default, and the kernel grows it to match the rate at which the program reads, to the third at most, 6291456 by default. A program that reads slower than the far end writes can keep it at the second. A far end's buffer for sending on Linux grows to the third number of its `net.ipv4.tcp_wmem` at most, 4194304 by default. Once both are full, a far end written in Ernest holds its writes, and holds them back, as below.

What had arrived before the far end closed is read before a read answers `Left(Closed)` or `Left(Truncated)`, unless a write is answered `Left(Closed)` first. Such a write closes the host's socket, and what had arrived and the socket had not taken is lost, over TLS the piece the host takes ahead among it. What the socket's process holds is still read: what a read that timed out left (below), and what followed a line read's line. A connection the far end closes has closed once the host learns of it: when it has taken what arrived before the close, or as a write fails. Until then a write answers `Right(Unit)`, though a far end that reads no more takes none of its bytes.

Over TCP a reset by the far end is read as its close is, and a read cannot tell the two apart: it answers `Left(Closed)` for both. What had arrived before the reset is read first. Over TLS the host drops at a reset what it has not handed to the socket, so what arrived just before one may be lost.

Over TLS, once the handshake is done and while the socket lives, a read answers `Left(Closed)` only where the far end has ended the connection with its `close_notify` alert and every byte it sent before the alert has been read. After any other end of the connection, each read answers `Left(Truncated)` once the bytes the socket holds are read: after a close or a reset without the alert, after a fatal alert, and after a write that was answered `Left(Closed)` before the socket had learned of the far end's alert.

Whoever controls the network between the two ends can end a connection and cannot forge the alert. `Left(Truncated)` does not say that bytes are missing: a far end may send every byte and no alert, and a reset that follows an alert may lose the alert. `write`, `remote` and `local` answer `Left(Closed)` however the connection ended. Over TCP nothing tells a connection that was cut from one that was closed, and a program that must know that it has every byte frames what is sent.

`Tcp.write` is the host's send: it answers `Right(Unit)` when the host's send answers, at most the milliseconds it is given, and what the host takes, holds and holds back is what the socket does, with nothing of Ernest's between. A socket's writes are given to the host one at a time, in the order they came, by a process of the socket's own, so a write that waits holds up no read of the socket.

The host takes a write whole, whatever its size, and holds what the kernel's buffer for sending has no room for. A write given while the host holds nothing is answered at once. One given while it holds earlier bytes is taken too, and where those and its own are 8192 bytes or more, the host's high watermark, it is answered only once the host holds 4096 or fewer, its low one. Over TLS the host counts the bytes of the records it writes, each holding at most 16384 of a write's bytes and the bytes TLS adds. So a write's milliseconds may wait on the far end's taking of the write's own bytes.

A `Left(Timeout)` does not undo the write, but for a write given 0, which the host is never given (below). The bytes of any other may still be sent, after those written before: the host has taken them, or the write waits in the socket for its turn, and a program cannot tell which. One that waits is given to the host in its turn, whether or not its caller lives, unless the connection closes or the socket ends first, and is then never sent. What the host has taken at the socket's end is sent as above. Nothing bounds what a program writes so but the program (§10), and `Process.status` may leave such bytes out of the socket's `memory` (E.21). Once the host's send has answered every write the socket holds, the socket holds none of their bytes.

A write after the connection has closed, from either end or by a failure, answers `Left(Closed)`, and one the host refuses for another reason answers `Left(Other(text))`, the host's reason. A write of no bytes answers as any write does and sends nothing, over TLS no record.

`acceptForever(listener)`, `readForever(socket)` and `readLineForever(socket, limit)` are `accept`, `read` and `readLine` without a time: each waits without a limit, and answers as its twin does, but for `Left(Timeout)`.

A read, a write, an accept or a connect given 0 answers `Left(Timeout)` before any other answer, whatever the state of its socket or its listener, the host given nothing (E.0 shape rule 8). A port outside 0 to 65535, a host that holds a character outside U+0021 to U+007E and a path that holds U+0000, which name none, answer `Left(Invalid(text))`. A host's name in another script is given in its ASCII form, `xn--rksmrgs-5wao1o.se`. A request the table of processes leaves no room to serve, but a run's first over TLS (above), answers as §12.5 says.

`listen`, `listenTls`, `connect` and `connectTls` read the text they are given for a host as `ipAddress` reads an address, and look up any other text as a name. A text that `ipAddress` does not read and that the host's own reader of addresses takes for one is not looked up and answers `Left(Invalid(text))`: an IPv4 address written in fewer than four numbers, `127.1`, in octal, which a leading zero writes, `0177.0.0.1` and `127.0.0.010`, or in hexadecimal, `0x7f.0.0.1`, and an address with a `+` or a zone among them.

Any other text that `ipAddress` does not read answers `Left(Invalid(text))` too where it holds `:` or `%`, `::1%1` among them, or where its last label is a number. A label is a number where it is the digits `0` to `9` alone, or `0x` or `0X` followed by hexadecimal digits alone or by nothing. `192.0.2.08`, `999.1.1.1`, `1.2.3.4.5` and `10.0x0` are such texts. A text's labels are what its `.` separate, and its last label is the last of them that is not empty. An IPv6 address in `fe80::/10`, a link-local one, answers `Left(Invalid(text))` too.

A read, an accept, or a connect that times out has taken nothing. The host still takes the next piece to arrive, which waits in the socket's process for the next read, as do the pieces a line read took from the host. A connection that arrives later waits in the listener's backlog for the next accept, and a connect's connection that completes later is closed. A read or an accept whose caller has ended or restarted (§6.9) before it is answered is dropped the same way, and a restart drops the one its process waits in before the new run begins. A piece or a line answered before the socket learns of its caller's end or restart is dropped with the answer (§6.2), and is no later read's.

A connection the host hands an accept as it is dropped is closed, or its socket is opened for the accept's caller (above). A connection the host hands an accept while the listener ends by a kill, a fault or its owner's death is closed. A connect whose caller restarts runs on. There are no options.

```
abstract type ListenerMsg // what a listener takes
abstract type SocketMsg // what a socket takes
type Endpoint = Endpoint(host : String, port : Int)
type Verification = Verified(Path) | Unverified // whether connectTls checks the far end's certificate, against the file's certificates and the host's name
Tcp.listen : (String, Int) -> Either(Io.Error, Address(ListenerMsg)) // host, port: the interface the host's name or address names, `"127.0.0.1"` the loopback alone and `"0.0.0.0"` or `"::"` every one of its family; port 0 asks the system for a free one
Tcp.port : (Address(ListenerMsg)) -> Either(Io.Error, Int) // the port it listens on
Tcp.accept : (Address(ListenerMsg), Int) -> Either(Io.Error, Address(SocketMsg))
Tcp.acceptForever : (Address(ListenerMsg)) -> Either(Io.Error, Address(SocketMsg)) // accept without a limit
Tcp.connect : (String, Int, Int) -> Either(Io.Error, Address(SocketMsg)) // host, port; Left(Refused) where the far end refuses the connection
Tcp.listenTls : (String, Int, Path, Path) -> Either(Io.Error, Address(ListenerMsg)) // host, port, the certificate's file and the key's, in PEM; Left(BadFile(text)) where it cannot read or refuses either
Tcp.connectTls : (String, Int, Verification, Int) -> Either(Io.Error, Address(SocketMsg)) // host, port, the check of the far end's certificate; answers once the handshake is done
Tcp.read : (Address(SocketMsg), Int) -> Either(Io.Error, Bytes) // what the socket's process holds, or one piece of what has arrived: at least one byte; Left(Truncated) over TLS where the connection ended without the far end's closing alert
Tcp.readForever : (Address(SocketMsg)) -> Either(Io.Error, Bytes) // read without a limit
Tcp.readLine : (Address(SocketMsg), Int, Int) -> Either(Io.Error, Bytes) // socket, the longest line, ms: the bytes through the next line feed
Tcp.readLineForever : (Address(SocketMsg), Int) -> Either(Io.Error, Bytes) // readLine without a time
Tcp.write : (Address(SocketMsg), Bytes, Int) -> Either(Io.Error, Unit)
Tcp.close : (Address(SocketMsg)) -> Unit
Tcp.give : (Address(SocketMsg), Process) -> Unit // makes the process the socket's owner
Tcp.closeListener : (Address(ListenerMsg)) -> Unit // stops listening
Tcp.remote : (Address(SocketMsg)) -> Either(Io.Error, Endpoint) // the connection's far end, its host the address as `ipAddressText` writes one
Tcp.local : (Address(SocketMsg)) -> Either(Io.Error, Endpoint) // the connection's near end
Tcp.ipAddress : (String) -> Option(Bytes) // the bytes of the address the text writes, 4 or 16; None for another text
Tcp.ipAddressText : (Bytes) -> Option(String) // the text of an address of 4 or 16 bytes, as remote writes one; None for another count
```

### Appendix E.19. Unused

### Appendix E.20. `bytes.ern` (namespace `Bytes`)

A `Bytes` is a container read through `toList`, which gives each octet as an `Int` from 0 to 255: of the container operations it provides `size`, `isEmpty`, `contains`, `get`, `fromList`, and `toList`, and the rest go through `toList`. `<<...>>` builds and matches a `Bytes` at the bit level (§5.11), so there is no constructor here.

The primitives are `size`, `toList` and `fromHex`, and functions of the host's beneath `fromList`, `toHex`, `indexOf`, `splitOnce`, `split`, `replace`, `repeat`, and `join`, private to the module (E.0 rule 1); the rest is written over them and with the bit syntax, `get` and `slice` among them. `fromHex` answers the host's raise as `None` (§10). `toHex` writes lower case, and `Int.toStringBase` upper (E.8). Of the functions `String` has for text, `Bytes` has `slice`, `drop`, `indexOf`, `lastIndexOf`, `startsWith`, `endsWith`, `split`, `splitOnce`, `replace`, `join` and `repeat`, for octets, under the same names.

A part of a `Bytes`, as `slice` or `split` answers or a pattern binds (§5.11), keeps the whole in memory as long as the part is held. The host copies a part that is short, and such a part keeps nothing else in memory. A `Bytes` built from others, as `<<...>>` or `<>` builds one, may hold more memory than its octets, and more still once a longer one is built from it. `Bytes.repeat(bytes, 1)` answers the octets of either in memory of their own. A part of a `String` keeps the whole in the same way, and a `String` built from others, as an interpolation builds one, may hold more in the same way. `String.repeat(text, 1)` copies either.

```
Bytes.size : (Bytes) -> Int // octets
Bytes.isEmpty : (Bytes) -> Bool
Bytes.get : (Bytes, Int) -> Option(Int) // the octet at the index from 0
Bytes.slice : (Bytes, Int, Int) -> Bytes // the octets from the first index up to the second, an end index and not a length, not including it, clipped: an index below 0 is 0, one past the size is the size, and a second at or below the first gives none
Bytes.drop : (Bytes, Int) -> Bytes // all but the first n octets; n below 0 is 0
Bytes.toList : (Bytes) -> List(Int)
Bytes.fromList : (List(Int)) -> Option(Bytes) // None when a value is outside 0 to 255
Bytes.contains : (Bytes, Bytes) -> Bool // an empty second is always there
Bytes.indexOf : (Bytes, Bytes) -> Option(Int) // where the second first begins, None where it is not there; an empty second is 0
Bytes.lastIndexOf : (Bytes, Bytes) -> Option(Int) // where the second last begins, None where it is not there; an empty second is the size
Bytes.startsWith : (Bytes, Bytes) -> Bool // true for an empty second
Bytes.endsWith : (Bytes, Bytes) -> Bool // true for an empty second
Bytes.split : (Bytes, Bytes) -> List(Bytes) // at each occurrence of the second, one part at least; an empty second gives the first alone
Bytes.splitOnce : (Bytes, Bytes) -> Option(#(Bytes, Bytes)) // the parts before and after the second's first occurrence; None where it is not there, and for an empty second
Bytes.replace : (Bytes, Bytes, Bytes) -> Bytes // every occurrence of the second by the third; an empty second changes nothing
Bytes.join : (List(Bytes), Bytes) -> Bytes // the second between the parts
Bytes.repeat : (Bytes, Int) -> Bytes // n times; n below 0 is 0
Bytes.toHex : (Bytes) -> String // two hexadecimal digits an octet, with lower-case letters
Bytes.fromHex : (String) -> Option(Bytes) // two digits an octet, in either case; None for an odd count or another character
```

### Appendix E.21. `process.ern` (namespace `Process`)

`Process` is the prelude's (§9.1), and this module provides its operations. The primitives are (E.0 rule 1):

- `current`, the host's own identity of the running process, of a wrap's recipient (§6.9), or, in an adapted address's function, of the process that owns what the function opens (§6.5);
- `fromAddress`, `status`, `live` and `owned`, which read the runtime's record of its processes;
- `fromReply`, which reads the caller's process a `Reply` carries (§12.2);
- `peer`, which reads the node a process is on and the runtime's record of its peers;
- a private one beneath `subscribeFaults`, which reaches the runtime's report of faults;
- a private one beneath `spawnOwned`, `run` and `runEach`: the site the compiler passes each, where its call is written, as it passes a spawn its own (§6.9);
- two private ones that spawn at that site, an owned process beneath `spawnOwned` and a monitored one beneath `run` and `runEach`.

A `Process` is the identity of a process (§6.5). It has equality and no ordering, exact as §3.10 says, and nothing can be sent to it; `monitor` and `kill` take one (§6.9). Across nodes a `Process` names its node. `Process.current()` is the short form of `Process.fromAddress(self())`. The exception is in an adapted address's function that a check applies for a target on another node (§6.5, §8.4): there `self()` is the check's address, which `fromAddress` takes through the check to the target, and `current()` is the check's process.

`status` is a snapshot of a live process, which may have changed when it is read. It answers `None` for a process that has ended (§6.9), for one on another node, for one the runtime did not start (§8.4), and for one of the runtime's own, which applies a wrap or an adapted function or evaluates a load's bindings (§6.5, §6.9, E.28).

A process is `Calling` while it waits for a call's answer, for a load's turn or its evaluator (E.28), for a peer's answer to a compute, a find, a spawn or a utilization (E.27), or, as it restarts, for the wraps that tell its restart monitors and for the other nodes' answers (§6.9, §8.7). Its `callee` is the process behind the address called, as `fromAddress` gives it, and is `None` where the wait is on a system process (§8.2), on a load's turn or its evaluator, or on a peer's answer (E.27), and in a restart's wait.

`limited` is `true` where a time ends the wait: for `Address.call`, a wait on a peer, and each request of the library's that takes a time (E.0 shape rule 8), `Tcp.read`'s among them. It is `true` for a restart's wait too, though no time ends its wait for a wrap that does not finish (§6.9, §8.7). It is `false` for `Address.callForever`, a request of the library's that takes no time, `Io.readLine`'s among them, `Process.run`, `Process.runEach` and a load. `since` is the moment the call was made, where §6.6 starts its clock, or the moment the wait for a load's turn, its evaluator or a peer's answer, or a restart's wait, began, in milliseconds as `Clock.monotonic` counts them (E.15). A process that waits in `Test.reaches` or `Test.ends` is `Calling` (E.24), with no `callee`, `limited` `true`, and `since` the moment of its call.

A process that waits is `Running` while the host works in it. The host works in every process of a node for a moment when code is let go there (§11.2).

A process is `Suspended` while the host holds it: in a `send` to another node, or in a call or a wait on a peer that waits as a `send` waits (§6.6, §8.7, E.27); or while the runtime carries out a `kill` of it (§6.9). A process the host holds is `Suspended` whatever it waited for.

Its `queued` is what waits in its mailbox as the host counts it, a fault that stands there (§6.3) and a restart asked for (§6.9) among the messages.

Its `memory` is the bytes the process holds as the host counts them: its stack, its heap and its mailbox, and each binary it references, whole, however small the part it uses. A binary of a message waiting in its mailbox may be left out until the message is taken. A binary is counted for each reference and in each process that holds one, so the memories of a node's processes can add up to more than the node holds. A process that waits still counts what it dropped, until it runs again or the host collects it (§10). A binary that code holds, a constant's (§4.6) or a shell's binding's (§11.2), is not counted. A socket's `memory` counts the process that does its writes too (E.18), and not the host's processes of a connection over TLS. A running program's counts the process that does its writes too (E.23).

`live` answers the processes a program spawned, with the entry process and the process `run` or `runEach` keeps while it waits (below), and the listeners, sockets, running programs and open files a system module opened (Appendix E.17, E.18, E.23), that have not ended. No process of the runtime's own, its evaluators among them (E.28), and no system process is among them. In a shell, and on a node a shell is attached to, each session's own processes are excepted too (§11.2).

`spawnOwned(f)` starts a process as `spawn(f)` does (§6.2) and answers its address. The caller owns the process. The process is killed, as `kill` kills it (§6.9), once the caller has died, by the return of the caller's function too, and at a restart of the caller as §6.9 says. The end of the process does nothing to the caller, and the process cannot be given to another. A `monitor` after `spawnOwned` can come after the process has ended, and its `Down` then gives the reason `Unknown` (§6.9).

Where the process waits in a call of the caller as the caller dies, it is killed or faults with the call (§6.6), whichever comes first. One that a wrap (§6.9) or an adapted address's function (§6.5) starts for a process that has ended is killed before it runs `f`.

The process and whatever else the caller owns end in no order. A read of the caller's socket in the process may answer `Left(Closed)` first, and the process then runs on until it is killed.

The process's site is where `spawnOwned` is written, as a spawn's is (§6.9). Its mailbox type is `f`'s, read as §6.2 reads a spawned function's, with `spawnOwned` in the spawn's place: `Never` where it is unfixed.

`peer` names the peer the process is on, by its name as the configuration lists it (§8.3), as `spawnedBy` names one. It answers `None` for a process of this node, and for one of a node the configuration does not list.

`run(f)` runs `f()` in a process of its own and answers `Right(v)`, `v` the value `f` returned, or `Left(reason)`, the `Reason` the process ended with otherwise (§6.9): `Fault(cause)` where `f` faulted, or where a fault stood as it returned (§6.3), its value dropped, and `Killed` where a `kill` ended it. The caller waits for the end without a limit, as a direct call of `f` would (E.0 shape rule 8), and receives nothing: the answer reaches it as a call's does (§6.6).

The process's site is where `run` is written, as a spawn's is (§6.9), and its mailbox type is `f`'s, read as §6.2 reads a spawned function's, with `run` in the spawn's place: `Never` where it is unfixed. It owns what `f` opens, which its end closes (§6.9), and it is killed where the caller ends or restarts while it waits. `owned` does not list it among the caller's. A fault in `f` is the process's own, reported as any fault is (§7.3, §11.2); the caller reads it in the answer.

While it waits, `run` keeps a process of the library's own beside the one that runs `f`, which `live` lists and whose site is the spawn's line in `run`'s body in the library's source. That process is the caller's `callee`. Where it ends first, killed or faulted at a spawn beyond the process table's limit (§7.4), the caller faults as a `callForever` of it does (§6.6), and a process already running `f` runs on though the caller ends. The trace of a fault in `f` holds the library's frame beneath `f`'s, as `List.forEach`'s stands in a trace through it. `run` runs `f` on the caller's node.

`runEach(list, f)` runs `f(x)` for each element `x` of `list`, each in a process of its own, all at once and in no order among them. Once every one has ended it answers what each ended with, as `run` answers it, in the order of `list`. `runEach([], f)` answers `[]` and starts no process. The caller waits and receives nothing, as at `run`. Each process is as `run`'s, on the caller's node, its site where `runEach` is written. While it waits, `runEach` keeps one process of the library's own beside them, which is as `run`'s, its site the spawn's line in `runEach`'s body.

`subscribeFaults(wrap)` delivers `wrap(report)` to the caller for every fault of every process the runtime started, as E.0 shape rule 8 says of a function that delivers later. Excepted are the faults of the system processes, of the runtime's own, of each session's own (§11.2), and of those `Test.faults` and `Test.faultsWith` started (§6.9, E.24). The reports come through a process made with the subscription, which applies its wrap to each in turn, as the terminal delivers its keys (§12.1); a wrap that does not finish delays that subscriber's reports and no other's. A subscription the table leaves no room for faults its caller, as a spawn beyond the limit does (§7.4). A subscription to faults is held and ends as E.0 shape rule 2 says. A subscription to faults is no source that can deliver under §8.6.

In a `FaultReport`, `restarted` is `true` where the process restarts after the fault (§6.9). `spawnedBy` names the peer whose spawn started the process (§8.7), by its name as the configuration lists it; it is `None` where no peer did, and where the configuration lists the peer no more. `cause` is the cause `Down` gives (§6.9).

`callee` names the process's callee by its site (§6.9): `Faulted(site = "Ledger.start:6")` where a call carried the callee's fault to the process (§6.6), and `Ended(site = "Ledger.start:6")` where the cause says how the callee ended, `callee was killed`. A callee has no site where it is a process of another node, one the runtime did not start (§6.9), or one that had ended before the call. An ended callee with no site is named as `Io.show` writes it, `Ended(site = "<process.84>")`. `callee` is `None` where neither holds and where a callee whose fault the call carried has no site. `peer` is the name of the peer whose fault a compute, or a call of a callee on that peer, carried to the process (§6.6, §8.7), and is `None` where neither carried one. `time` is the moment the fault arose, in milliseconds since the epoch as `Clock.now` counts them (E.15).

`trace` is the host's stack where the fault arose, at the moment it did (§7.3), the innermost first, a frame a line, a run of identical lines one line. A trace of more than twelve lines is cut to three parts: its nine innermost lines; a line that counts the kept frames left out (§10), `... 6 more frames`, and `... 1 more frame` for one; and its three outermost lines. Where the host kept as many frames as it keeps of a stack (§10), so that the outermost may be lost, the cut trace is its twelve innermost lines and the line that counts. The frames beneath the outermost frame of Ernest code are left out and not counted, and a stack that holds none gives an empty trace.

The frame a compute's caller adds beneath the trace that crossed (§8.7) joins a run it continues: a function written on the compute's line and its caller have one line. A trace is empty for a process the host ended, which met no fault (§6.9). A fault a system process gives the entry process, keys that are not UTF-8 among them (§12.1), carries the entry process's stack as the fault finds it.

A frame of the runtime's, or of a function the compiler adds to a unit beside its definitions', which is neither Ernest code nor the host's, is left out, and the twelve are counted without it. The exception is a fault whose cause names a host error, a failure in the runtime by the host's class and reason or a foreign function's raise (§12.3): its trace keeps such frames above the outermost frame of Ernest code.

Where the host proved that a function's call of another function of the same module cannot return, it compiled that call as the function's last, and it leaves out the function's frame. A process faulted as it waits in `Address.callForever` shows first the program's frame that called it, and a division by zero shows the host's `erlang:'div'/2` above the program's frame. A raise in a foreign function of the standard library's, called by its name, shows the host's function above the frame of the program's that called it, as a division by zero does, and no frame of the library's between them (§11.1).

A frame of a process that waits in a `receive` names the `receive`'s own line. The *waiting frame* of a process is the innermost frame of Ernest code in its stack that is of no module of the standard library's and of no library of Appendix G, and the innermost frame where the stack shows no such one. A bad message's fault, which arose in no function (§8.4), carries the stack of the process that meets it, where it meets it (§6.3), none at its function's return, and has that moment for its `time`.

A frame of Ernest code is written as a spawn site is (§6.9), the name of the top-level declaration the code is written in and the frame's line, `Counter.worker:23`, for a lambda or a local function as for the declaration's own body. A frame of the host's, and a kept frame of the runtime's, is the function as the host writes it, an atom quoted where the host quotes one, then its line, `lists:nth/2:213`, without a line where the host has none. A frame or a site in a module of the standard library or of a library of Appendix G, `Process.run:459`, names a line of the release's source, which an installation does not hold and the repository holds at the release's tag (§11.7).

Where a trace's cause names a host error and the host says anything of the raise, the trace's first line holds it after its frame, `erlang:binary_to_integer/1, argument 1: not a textual representation of an integer`: each argument the host describes, `argument 1:` and its words, in the arguments' order, then what the host says of no argument, each after `, `.

```
type Status = Status(site : String, queued : Int, activity : Activity, memory : Int)
type Activity = Running | Receiving | Calling(callee : Option(Process), limited : Bool, since : Int) | Suspended // Receiving in a `receive` or in `Clock.sleep`, Calling for a call's answer, a load's evaluator, a peer's answer, a restart's watchers or a wait in `Test` (§6.9, E.24, E.27, E.28), Suspended while the host holds it
type FaultReport = FaultReport(process : Process, site : String, cause : String, restarted : Bool, trace : String, spawnedBy : Option(String), callee : Option(Callee), peer : Option(String), time : Int)
type Callee = Faulted(site : String) | Ended(site : String)
Process.fromAddress : (Address(m)) -> Process // the process behind the address, through every adapted address and every check (§8.4)
Process.fromReply : (Reply(a)) -> Process // the caller's process, with which the callee may monitor it; no address (§6.6)
Process.current : () -> Process // the running process, a wrap's recipient, or in an adapted address's function the process §6.5 names
Process.status : (Process) -> Option(Status) // its spawn site (§6.9), what waits in its mailbox, its activity and the bytes it holds
Process.live : () -> List(Process) // in unspecified order
Process.peer : (Process) -> Option(String)
Process.spawnOwned : (() -> Unit receiving m) -> Address(m) // `spawn`, the process killed when the caller dies or restarts
Process.owned : (Process) -> List(Process) // the processes that end with it: each listener, socket, running program and open file it owns (E.17, E.18, E.23) and each process it started with `spawnOwned` that has not ended, told apart by their sites; none once it has ended
Process.subscribeFaults : ((FaultReport) -> m) -> Unit receiving m // every fault from now on, wrapped, in the caller's mailbox
Process.run : (() -> a receiving m) -> Either(Reason, a) // the value `f` returned in a process of its own, or the reason it ended with otherwise; waits as a call of `f` would
Process.runEach : (List(a), (a) -> b receiving m) -> List(Either(Reason, b)) // `f` on each element, each in a process of its own and all at once; what each ended with, in the list's order
```

### Appendix E.22. `supervisor.ern` (namespace `Supervisor`)

A supervisor restarts a group of processes, its children, together. The primitives are five, each private to the module: the restart a supervisor asks of a child; the order in which the children were spawned; and the three beneath `child`, which are why a restarting function began, the test of whether a process runs on the caller's node, and the test of whether a restarting function already runs in the caller (E.0 rule 1). The rest is Ernest over them and the prelude.

`group(strategy, limit)` spawns the process that keeps the group's children, which a supervisor's restart does not end, and answers the function a supervisor runs. The first process that runs the function is the group's supervisor. Another process that runs it, while the first runs or after it has ended, faults with `Fault("a group runs in one process")`. Where no process runs the function, the process that keeps the children waits until the program ends. `child(supervisor, f)` is the function a child runs. Where that function runs in a process in which a restarting function already runs, a child's among them, it faults with `Fault("a child's function runs in no restarting function")`. The caller spawns the supervisor and each child: a child's site (§6.9) and its place are the caller's, and a service binding names it (§6.5).

A child joins the group when it starts, before `f` runs, and waits until the supervisor has it; a child whose supervisor has ended faults with `Fault("the supervisor has ended")`. A supervisor and its children run on one node: a child whose supervisor is on another node faults with `Fault("a child runs on its supervisor's node")` before it joins. After a fault it runs `f` again in place, as `restarting` does (§6.9), until the group gives up; its supervisor counts the fault before `f` runs again. A child at whose fault the group gives up runs nothing more until the group's end kills it or the supervisor is restarted in place, as below; one whose supervisor has ended by then is killed as the group's end kills the others.

A child joins at any time. A child that returns or is killed leaves the group. So does a child ended by a fault that stood as it returned (§6.3), and the supervisor does not count that fault.

The strategy says what else a child's fault restarts: `OneForOne` nothing, `OneForAll` every other child, and `RestForOne` the children spawned after it, in the order the runtime spawned their processes, whatever order they joined in. Those are restarted as §6.9 says of a restart a supervisor asks for. A child that has not yet begun its first run of `f` is not asked, and one that faults before it takes the restart has restarted by its fault.

The child whose fault restarts them runs `f` again once each of them has restarted or ended; a call to it after its fault is answered by the group restarted whole. A sibling that computes without waiting takes no restart until it waits (§6.9), and the child waits with it. A child that waits so is not asked to restart: it has restarted by its fault. One asked before its supervisor has counted its fault takes the restart, and waits as it would have.

When the children's faults pass `limit`, counted as `restarting` counts them, the supervisor faults with `Fault("supervisor restart limit reached")`. A child's own `restarting` restarts it at each of its faults, the one at which the group gives up among them, after which it waits as above, and each is reported `faulted, restarted` (E.21). The group's verdict is the group's own line, this fault where the limit is reached (§11.2).

A supervisor that is itself a child restarts in place, after its own fault or when its parent asks, and asks each of its children to restart; they keep their order. A child that waits to run `f` again, the one at whose fault the group gave up among them, is not asked, and runs `f` once each child asked has restarted or ended.

When a supervisor dies, killed, faulted, or of a defect of its own, a process the module spawns beside it kills its children in the reverse of the order they were spawned, each once the one before has ended. `kill(Process.fromAddress(sup))` stops a group.

```
type Strategy = OneForOne | OneForAll | RestForOne
abstract type GroupMsg // what a supervisor takes
Supervisor.group : (Strategy, RestartLimit) -> () -> Unit receiving GroupMsg
Supervisor.child : (Address(GroupMsg), () -> Unit receiving m) -> () -> Unit receiving m
```

### Appendix E.23. `os.ern` (namespace `Os`)

Over Os's system reference (§8.2). The primitives are `start` and `startTerminal`, which reach Os's process, `exit`, which ends the program through the host, `subscribeTermination`, which subscribes to the program's end, `arguments`, `user`, `workingDirectory` and `getEnv`, bound from what the host gives at start, and `read`, `readForever`, `write`, `resize`, `signal` and `closeInput`, which reach a running program's process through a call private to the module (E.0 rule 1). A call of `read` or `write` has no time of its own: its request carries the time its callee answers within, and `Process.status` reads its wait as limited (E.21); one of `readForever`, `resize`, `signal` or `closeInput` takes no time, and its wait is not limited. `run` is Ernest over `start`, `closeInput`, `read` and `kill`, `give` Ernest over the prelude's sends, and `command` a construction (§5.6).

`command(program, arguments)` is the command of a program and its arguments alone: empty input, the inherited environment and `Os.workingDirectory`. A command with input, with another environment or in another directory updates it (§5.6): `Os.Command(..Os.command("sh", arguments), environment = Os.Inherited([#("LANG", "C")]))`.

`arguments` is the list of the words after the module on `ern run`'s command line (§11.2), `workingDirectory` is the absolute path of the directory the program was started in, and `user` is the host's number for the user the program runs as, which an entry of `Fs` is compared with (E.17), each bound when the program starts. No segment of `workingDirectory` names a symbolic link, whichever path the program's directory was reached by. Nothing in Ernest changes the working directory. A relative path given to `Fs`, or as a command's `workingDirectory`, is resolved against it; a program's name is resolved against the command's `workingDirectory`. A working directory the host can no longer read as the program starts, one removed since, faults `workingDirectory`'s initializer with `Fault("the working directory cannot be read: r")`, `r` the host's reason, which ends the program before `main` runs (§8.5).

`getEnv(name)` answers the value of the program's environment variable of that name, or `None` where the host has none. The program's environment is the one `ern` was started in (§11). It is read once, when the program starts, and a value is decoded when it is asked for: one that is not UTF-8 faults the caller with `Fault("the environment variable n is not UTF-8")`, `n` its name.

`exit(status)` ends the program as §8.6 ends it, with that status, and does not return; a status outside 0 to 255 faults the caller with `Fault("an exit status is from 0 to 255")`. It faults the caller instead in three places: in a process a session started, in a plain shell as in an attached one (§11.2, §12.1); in any other process on a shell's own node but one of the shell's own; and under `ern test`. There a status `n` from 0 to 255 faults with `Fault("exited with status n")`. From a process of the shell's own it ends the shell with that status, and from a session's own process on the node it attached to it faults as from the session's inputs (§11.2).

`start(command)` starts a program of the host, which leads a process group of its own, and answers its address. A running program is a process, as a `Tcp` socket is: `kill` stops it and `monitor` watches it. Its site is `Os.start` or `Os.startTerminal`, the function that started it, and the site of a program that `run` started is `Os.start` (§6.9). It is bound to its node, as a socket is (§3.11).

The program is found as the host finds a command: a name without `/` in the directories of `PATH` in the environment it starts with, or in the host's default directories where it starts with no `PATH`, and a name with `/` as the path it is; a relative path, the name's or a directory's of `PATH`, is resolved against the command's `workingDirectory`. Each argument reaches the program as it is, with no shell between. The program runs in `workingDirectory`, a relative one resolved against `Os.workingDirectory`. It starts with every signal as the host first gives it, none ignored and none blocked, and on Linux with the ambient capabilities that `ern` was started with. It does not share the runtime's standard input: its standard input is `input`, then what `write` gives it, until `closeInput` ends it.

The program's environment is what the command's `environment` says. `Inherited(variables)` is the Ernest program's whole environment with each of the variables set over it. `Only(variables)` is those variables and no other. The last of two with one name stands, and no variable is unset.

`startTerminal(command, size)` starts the program as `start` does, under a pseudo-terminal of `size` rows and columns, which is its standard input, its standard output and its standard error, the program its session's leader and in its foreground, as a shell a terminal starts is. The terminal begins in the host's ordinary mode, echoing what is written to it and giving the program a line at a time, and the program changes the mode as it would any terminal's. The runtime sets no `TERM`: the command's `environment` gives it, as under `start`. The program's standard output and standard error come merged through the terminal, so `read` answers `Stdout(bytes)` alone and last `Exited(status)`, and a line feed the program writes arrives as a carriage return and a line feed, as the terminal's mode writes it.

An echo comes among what the program writes, so the echo of a line written while the program writes may come in parts around it. The echo of a line the program exits on, writing nothing after it has taken the line, may not arrive.

`resize(program, size)` sets the terminal's size and tells the program's foreground, as a terminal's window resized tells its shell. On a program `start` started it answers `Left(NotATerminal)`, whatever the size. Once the terminal is hung up or the program has exited it answers `Left(Closed)`, as `write` does. A count of rows or columns below 0 or above 65535 is one the host cannot take, and `startTerminal` and `resize` answer `Left(Invalid(text))` for it. On a program whose process has ended `resize` answers `Left(Closed)`, before the others (below). On any other it answers in that order, `NotATerminal`, `Invalid`, `Closed`, the first two without asking the runtime's helper (below).

`closeInput` on such a program hangs the terminal up, as closing a terminal's window does: the program is sent the hangup, input it has not taken is dropped, a write of it answering `Left(Closed)`, output that no read has taken may be lost, nothing more it writes arrives, and `read` answers `Exited(status)` once it has exited. A read of the terminal the program is waiting in ends before the hangup is sent, so a program that exits when its input ends may exit so and never take the hangup.

`read(program, ms)` answers the next piece of what the program wrote, `Stdout(bytes)` or `Stderr(bytes)`, in the order the host delivered them. Where both have bytes waiting, their pieces come in turn. It answers `Exited(status)` last, once the program has exited and every byte written to its standard output and its standard error before the exit has been answered, but for what a hangup dropped (above). The host takes the program's output only while a read waits, so a program that no one reads waits on its output. A status other than 0 is answered as `Exited(status)`, not as a `Left`; a program ended by a signal has 128 plus the signal's number as its status.

When the program exits, the processes still in its process group are killed. A process outside the group, such as a job of a shell under a terminal, may still hold the program's output. `Exited` does not wait for such a process, and what the process writes after the exit arrives before `Exited` or is lost. At the exit the runtime closes its end of the output, whether or not a read waits, and under a terminal it hangs the terminal up. A later write of such a process fails as the host fails a write to a closed pipe or terminal, which may end the process.

A read whose caller has ended or restarted (§6.9) before it is answered is dropped, and what it would have taken is the next read's. A restart drops the read its process waits in before the new run begins. A piece answered before the program's process learns of its caller's end or restart is dropped with the answer (§6.2), and is no later read's.

When `ms` milliseconds pass first, `read` answers `Left(Timeout)`, the program running on, and what it writes meanwhile is the next read's. A read or a write given 0 answers as E.0 shape rule 8 says, whatever the program's state.

`readForever(program)` is `read` without a time: it waits without a limit, and answers as `read` does, but for `Left(Timeout)`. `read` answers two `Left`s, `Left(Timeout)` and, on a program whose process has ended, `Left(Closed)`.

A program ends by its own exit, by a signal `signal` sends that it does not handle, or by `kill`, and has no `close`. A program started under a terminal may close the terminal itself. Where a read of the program waits then, the program may be hung up, by a signal it can handle. A program is killed when its process is killed or a fault ends it (§6.5).

A program's process is owned by the process that called `start`, `startTerminal` or `run`, and `give(program, process)` makes another its owner. A give to its own owner changes nothing. The death of the owner kills the program's process. A restart of the owner kills the program's process as §6.9 says. A program given to a process that has ended is killed at once. A program whose owner has ended before it opens is killed as it opens, and may run briefly first. The processes the program started that are still in its process group are killed with it. A process put in another group, by a shell's job control or by `setsid`, is not killed and may outlive the program and the Ernest program.

A program's process lives on after the program has exited, until it is killed, until a fault ends it, until its owner dies, until a restart of its owner kills it or until the Ernest program ends. Each `read` after the one that answered `Exited(status)` answers `Exited(status)` again.

A program may start after the process that called `start`, `startTerminal` or `run` has restarted. No process then holds the program's address. The program runs on until a restart of its owner kills it (§6.9) or until the program ends another way. Nothing then ends the input of a program that `run` started, and nothing kills it when `ms` passes.

A program is killed by the host's kill signal, which no program handles, sent to the program and to its process group at once, with no signal before it. It is killed so when the Ernest program ends too, however that ends, the runtime's own kill by the host among the ways.

`write(program, bytes, ms)` answers `Right(Unit)` once the program has taken the bytes, and waits while it is behind, at most `ms` milliseconds. A `Left(Timeout)` does not undo the write: its bytes wait, after those written before, until the program takes them or ends, and nothing bounds what waits so. After a write that answered `Left(Timeout)`, a write of no bytes waits for those bytes: it answers `Right(Unit)` once the program has taken all that was written before it. Under a terminal a write is answered once the terminal has taken the bytes, whether or not the program has read them, and in the terminal's ordinary mode a line longer than the terminal holds loses its end.

A write after `closeInput`, once the program has exited, or once no process holds its standard input open, answers `Left(Closed)`, and its bytes are dropped. A write of no bytes sends the program nothing, and may answer `Right(Unit)` where no process holds its standard input open.

On a program whose process has ended, however it ended, or that ends while a call waits on it or in its mailbox, a read, with a time or without, a write, a resize and a signal answer `Left(Closed)`, and `closeInput` does nothing.

`closeInput(program)` answers once the close is made: once the end of the input stands behind the bytes written before, and under a terminal once the terminal is hung up. It answers at once where the input is closed already or the program has exited.

`signal(program, signal)` sends the program the host's signal `signal` names, `Termination` the termination, `Hangup` the hangup and `Interrupt` the interrupt (§8.6), to the program alone and not to the processes it started. What the program does with it is its own, and an Ernest program's is §8.6's. It answers `Right(Unit)` once the signal is sent, and `Left(Closed)` once the program has exited; `read` then answers what the program wrote and `Exited(status)`, as above. `Hangup` sends the signal alone, where `closeInput` on a program under a terminal hangs the terminal up, which drops its input too.

`start` answers `Left(NotFound)` when the program is not found, `Left(Denied)` when it may not be run, `Left(NameTooLong)` for a name longer than the host holds, `Left(AtLimit(text))` when the operating system's limit of processes or of open files leaves no room for it, and `Left(Other(text))`, the host's reason, when it cannot start for another; `startTerminal` answers the same, and `Left(Other(text))` where a terminal cannot be opened or made the program's own, the host's reason.

A name or an argument that holds U+0000 cannot reach a program, and `start` answers `Left(Invalid(text))` for it, as for a variable's name that is empty or holds `=` or U+0000, a variable's value that holds U+0000, and a `workingDirectory` that holds U+0000, before any other answer. A `workingDirectory` that is empty answers `Left(NotFound)`, as an empty path does (Appendix E.17). A `start` or a `startTerminal` that the table of processes leaves no room to serve answers as §12.5 says. A `workingDirectory` the program cannot be started in answers `Left(BadFile(text))` before the program is looked for, as a file `Tcp.listenTls` cannot read does (Appendix E.18). The text is the directory and `Io.errorText` of the answer `Fs` gives for its path (E.17, E.1) on one line, `build: no such file or directory` or `build: the wrong kind of file`.

Where the runtime's helper fails, as the program starts or later, the failure is the runtime's own (§7.4): the caller of `start`, `startTerminal`, `read`, `readForever`, `write`, `resize`, `signal` or `closeInput`, a run's caller among them, faults with `Fault("the runtime's helper ern_exec failed")`. A read or a write given 0, and a resize that answers `NotATerminal` or `Invalid`, answer as they do while the helper runs. A failure as the environment and the user are read ends the program before `main` runs (§8.5).

A helper killed from outside the run fails so. On Linux its program is then killed with it, by the kernel's signal at a parent's death: the program itself and not the processes it started. A program that gains privileges as it starts is not killed so, and runs on. On another system every program whose helper is killed so runs on.

`subscribeTermination(wrap)` subscribes the calling process to the program's end as `Process.subscribeFaults` subscribes to faults (E.21): at the end the runtime delivers `wrap(reply)` to the process, and the end waits as §8.6 says. A subscription is held and ends as E.0 shape rule 2 says, and ends too at its own call of `exit` (§8.6); a process is told once in each run, and a restarted run that subscribes again while the end waits is told as a new one (§8.6). The runtime keeps nothing for a process that is told; what the process keeps, the process keeps itself.

`run(command, ms)` starts the program, ends its input after `input`, and reads it to its end within `ms` milliseconds of the start. It answers the exit status and all the program wrote to its standard output and to its standard error, the `Left` that `start` or a read answered, or `Left(Timeout)` when the milliseconds pass. Where the program started, `run` kills the program's process before it answers. `live` may still list the program's process as `run` answers.

```
type Command = Command(program : String, arguments : List(String), input : Bytes, environment : Environment, workingDirectory : Path)
type Environment = Inherited(List(#(String, String))) | Only(List(#(String, String))) // the variables set over the program's environment, or the variables alone
type Signal = Termination | Hangup | Interrupt // the host's signal, §8.6
type Output = Stdout(Bytes) | Stderr(Bytes) | Exited(Int)
type Finished = Finished(status : Int, stdout : Bytes, stderr : Bytes)
abstract type ProgramMsg // what a running program takes
Os.arguments : List(String)
Os.getEnv : (String) -> Option(String) // the variable's value, None where there is none
Os.workingDirectory : Path
Os.user : Int // the host's number for the user the program runs as
Os.exit : (Int) -> a
Os.subscribeTermination : ((Reply(Unit)) -> m) -> Unit receiving m // the program's end, wrapped, in the caller's mailbox
Os.command : (String, List(String)) -> Command // the program and its arguments, with empty input, the inherited environment and Os.workingDirectory
Os.start : (Command) -> Either(Io.Error, Address(ProgramMsg))
Os.startTerminal : (Command, Terminal.Size) -> Either(Io.Error, Address(ProgramMsg)) // under a pseudo-terminal of the size, in the host's ordinary mode
Os.resize : (Address(ProgramMsg), Terminal.Size) -> Either(Io.Error, Unit) // the terminal's new size, its foreground told; Left(NotATerminal) on a program start started
Os.read : (Address(ProgramMsg), Int) -> Either(Io.Error, Output)
Os.readForever : (Address(ProgramMsg)) -> Either(Io.Error, Output) // read without a limit
Os.write : (Address(ProgramMsg), Bytes, Int) -> Either(Io.Error, Unit)
Os.signal : (Address(ProgramMsg), Signal) -> Either(Io.Error, Unit) // sent to the program alone; Left(Closed) once it has exited
Os.closeInput : (Address(ProgramMsg)) -> Unit
Os.give : (Address(ProgramMsg), Process) -> Unit // makes the process the program's owner
Os.run : (Command, Int) -> Either(Io.Error, Finished)
```

### Appendix E.24. `test.ern` (namespace `Test`)

A top-level `let` of type `Test.Case(m)` is a test, which `ern test` runs in a process whose mailbox type is `m` (§11.2). Its `run` answers `Passed`, or `Failed` with what went wrong. The module declares these two types, `Captured` below, and `equal`, which answers `Passed` where its two arguments are equal, and otherwise `Failed("expected e, got a")`, the expected value and the actual one written as `Io.show` writes them (§9.4).

Over two tuples, or two lists of one length, the failure names the first element that is not equal, by `==`, counted from 1, and then says of its two values what it would say of them alone: `element 4: expected "even", got "odd"`. So a tuple in a list reads `element 2: element 1: expected 4, got 5`. The failure does not write the tuples or the lists whole. Two lists of different lengths are written whole.

Where the two texts written begin with two graphemes or more alike and then differ, the failure says where, `expected "abd", got "abc", differing at character 4`, counting the graphemes of the texts as `Io.show` writes them, a string's quotes among them, from 1 to the first that differs or to the one past the shorter text's end. Where the two texts are the same, as those of two values of an abstract type outside its module are (E.1), the failure is `expected e, got another value written the same`: `expected <abstract>, got another value written the same`, and `element 1: expected <abstract>, got another value written the same` for two lists of one each.

The module's primitives are private to it (E.0 rule 1), and the rest is Ernest over them. Beneath `equal` are two: one finds the element where two values differ and writes its two values, as their type's `show` does (§9.4), and the other finds how many bytes two texts begin with alike. Beneath `faultsWith`, and `faults` through it, are three, which mark the process it runs, take the trace of that process's fault, and give a refused cause's trace to the case. Beneath `capture` are two functions, which begin a capture and end it. Beneath `reaches` are three, which begin a trace of processes, wait for its next answer and end it, and beneath `ends` is a request to a process of the runtime's own.

`faults(run, cause)` answers `Passed` where `run()` faults with `cause`: it runs `run` as `Process.run` runs one (E.21), but marked, and reads the answer. Otherwise it answers `Failed` naming what came instead of the fault: another cause, `expected the fault division by zero, got the fault float arithmetic error`; a return, `expected the fault division by zero, got a return`; or the reason, `expected the fault division by zero, got Killed`. Where another fault came, the case's line carries the trace of the first such fault beneath it, as a case's own fault does (§11.2).

A process `faults` started is marked as the runtime starts it, and its fault reaches no job's report (§11.2) and no subscriber of `Process.subscribeFaults` (E.21); the mark is the runtime's, set by no text of the process's site (§11.2).

`faultsWith(run, check)` runs `run` as `faults` does, marked the same way, and answers `Passed` where `run()` faults with a cause that `check` passes. The caller's process applies `check`. Otherwise it answers `Failed` naming what came, `got the fault division by zero`, `got a return` or `got Killed`. Where `check` refuses a cause, the case's line carries the trace of the first such fault beneath it. Outside `ern test` that trace is written nowhere. A fault of `check` is the caller's, as a fault of any function it calls is.

`reaches(processes, check, ms)` answers `Passed` once `check` passes the statuses of the processes (E.21), one for each element of `processes`, in its order. It asks `check` in the caller's process, first at the call. Where that first ask passes, the answer is `Passed`, though reading the statuses took longer than `ms`. It asks again each time the host stops running one of the processes, but not where the host only worked in it (E.21). It does not ask again either where a process was `Suspended` (E.21) before the host ran it and is `Suspended` after. A process the statuses show `Receiving` or `Calling` was still so when the last of them was read. The wait's own reads never make a process that waits `Running`, though one the host works in for another reason is `Running` (E.21). Several waits may watch one process at once.

Before it asks `check`, it answers `Failed("the caller's own process")` where one of the processes is the caller's, and otherwise `Failed("a process has no status")` where one has none, as one that has ended has none (E.21). Where one comes to have none during the wait, it answers `Failed("a process has no status")` at once. Where `ms` milliseconds pass from the call with no ask of `check` passing, it answers `Failed("got ss")`, `ss` the statuses `check` was last given, as `Io.show` writes them.

`ends(process, ms)` answers `Passed` once the process has ended and every `Down` its end gives a watcher on the caller's node has been placed or dropped (§6.9). A `Down` whose wrap faulted is placed as the fault, and one whose watcher ended or restarted first is dropped. The `Down` of a monitor that gives `Unknown`, made once the process had ended (§6.9), is not waited for. Once `ends` has answered `Passed`, a message the caller sends to a watcher arrives after the watcher's `Down` of that end.

Where `ms` milliseconds pass first, `ends` answers `Failed("the process did not end")` where the process has not ended, and `Failed("a Down was not placed")` where it has. For a process of another node it answers `Failed("a process of another node")` at once, and for the caller's own process `Failed("the caller's own process")`.

Where `ms` is 0 or less, `reaches` asks `check` once and `ends` looks once, at the call: each answers `Passed` where that passes, and otherwise as it would once `ms` had passed. So does `reaches` given no processes. A restart of a process they wait on is not an end (§6.9). The caller is `Calling` while either waits (E.21), but not while `check` runs. Where the caller ends or restarts during a call of either, the wait ends with it, and nothing of it reaches the new run (§6.9).

`capture(run)` runs `run` in the caller's process and answers its value with what was written to standard output and to standard error while it ran, `Captured(stdout, stderr)`, as `Os.run` answers a program's (E.23). It captures what the caller's chain writes. The chain is the process at the head of the caller's spawns and every process that one started, directly or through one it started. The head is a test's own process under `ern test`, the process of an input under a shell (§11.2), and the entry process under `ern run`, where the initializers' spawns are among the processes it started (§8.5). What it captures reaches neither stream nor a shell's live region. A write by any other process, a system process's own or under `ern test` a service's, goes where it would have gone.

Where two captures of one chain run at once, the one begun last takes the chain's writes until it returns. Where the caller ends before `run` returns, what was captured is written where it would have gone, and so is what the chain writes from then on. A restart of the caller (§6.9) ends the captures its run began the same way; a capture begun before a restarting function the caller calls stands.

```
type Case(m) = Case(name : String, run : () -> Result receiving m)
type Result = Passed | Failed(String)
type Captured = Captured(stdout : Bytes, stderr : Bytes)
Test.equal : (a=, a=) -> Result needs a.show // the actual value first, then the expected one
Test.faults : (() -> a receiving m, String) -> Result // the call first, then the cause it faults with
Test.faultsWith : (() -> a receiving m, (String) -> Bool) -> Result // the call first, then what the cause it faults with must pass
Test.reaches : (List(Process), (List(Process.Status)) -> Bool, Int) -> Result // the processes first, then what their statuses must pass, then the milliseconds
Test.ends : (Process, Int) -> Result // the process first, then the milliseconds
Test.capture : (() -> a receiving m) -> #(a, Captured) receiving m // the value, and what the caller's chain wrote while it ran
```

### Appendix E.25. `ordered_set.ern` (namespace `OrderedSet`)

A set in the order of its element type's `compare` (§3.10). `Set(a)` is an abstract type, `OrderedSet.Set(a)` outside the module, and within it hides the prelude's `Set` (§4.2). A set holds its elements and nothing else, so it is data: `==` is structural (§3.10), a set keys a `Map`, and a set is sent as any value is.

A function that needs the order declares `needs a.compare` (§4.9), and a call writes nothing for it: `fromList`, `contains`, `put`, `remove`, `union`, `intersection`, `difference` and `isSubset` need it, `map` and `filterMap` need their result's, `b.compare`, and the rest need none. Two elements the order calls `Equal` are one element, and `put` keeps the one already there. A set has no `get`; membership is `contains`. An order belongs to an element type: a set in another order is a set of another type, `type Descending = Descending(Int)` with its own `compare`, and two sets of different types cannot meet in `union`. The order of `toList`, `foldLeft`, `forEach`, `find`, `minimum` and `maximum`, and the order in which `map`, `filter`, `filterMap`, `any` and `all` meet the elements, is the set's; `minimum` and `maximum` are the set's own operations (E.0 rule 3).

The set is a sorted list, one shape per set: `put`, `contains` and `remove` are linear in the set's size, `fromList` is a stable sort and one pass, `n log n`, `map` and `filterMap` cost that beside the function's, and `union`, `intersection`, `difference` and `isSubset` are linear in the two sizes. Nothing is a primitive: the module is Ernest over `List` (E.0 rule 1).

The program promises that the element type's `compare` is an order (§3.10) that says `Equal` only where `==` holds, where the type has `==`. A `compare` that is no order misorders the set: `contains` may miss an element the set holds, and two elements it calls `Equal` may both stay. One that says `Equal` where `==` does not hold makes `==` on two sets depend on which of two such elements each was given first. A set built under a foreign `compare` whose host code changed is read under the new.

```
abstract type Set(a) derives equality
OrderedSet.empty : Set(a)
OrderedSet.size : (Set(a)) -> Int
OrderedSet.isEmpty : (Set(a)) -> Bool
OrderedSet.contains : (Set(a), a) -> Bool needs a.compare
OrderedSet.put : (Set(a), a) -> Set(a) needs a.compare // an element already there is kept
OrderedSet.remove : (Set(a), a) -> Set(a) needs a.compare // an element not present is not an error
OrderedSet.map : (Set(a), (a) -> b receiving e) -> Set(b) receiving e needs b.compare
OrderedSet.filter : (Set(a), (a) -> Bool receiving e) -> Set(a) receiving e
OrderedSet.filterMap : (Set(a), (a) -> Option(b) receiving e) -> Set(b) receiving e needs b.compare
OrderedSet.foldLeft : (Set(a), b, (b, a) -> b receiving e) -> b receiving e
OrderedSet.forEach : (Set(a), (a) -> Unit receiving e) -> Unit receiving e
OrderedSet.any : (Set(a), (a) -> Bool receiving e) -> Bool receiving e
OrderedSet.all : (Set(a), (a) -> Bool receiving e) -> Bool receiving e
OrderedSet.find : (Set(a), (a) -> Bool receiving e) -> Option(a) receiving e // the first in order that satisfies
OrderedSet.fromList : (List(a)) -> Set(a) needs a.compare
OrderedSet.toList : (Set(a)) -> List(a) // in order
OrderedSet.minimum : (Set(a)) -> Option(a) // the first in order
OrderedSet.maximum : (Set(a)) -> Option(a) // the last in order
OrderedSet.union : (Set(a), Set(a)) -> Set(a) needs a.compare
OrderedSet.intersection : (Set(a), Set(a)) -> Set(a) needs a.compare
OrderedSet.difference : (Set(a), Set(a)) -> Set(a) needs a.compare // the elements of the first not in the second
OrderedSet.isSubset : (Set(a), Set(a)) -> Bool needs a.compare // every element of the first is in the second
```

### Appendix E.26. `ordered_map.ern` (namespace `OrderedMap`)

A map from keys to values in the order of the key type's `compare` (§3.10), with E.0 rule 2's vocabulary for a map. `Map(k, v)` is an abstract type, `OrderedMap.Map(k, v)` outside the module, and within it hides the prelude's `Map` (§4.2); it holds its entries and nothing else, so a map is data as E.25's set is.

A function that needs the order declares `needs k.compare` (§4.9): `fromList`, `contains`, `get`, `put`, `remove`, `update`, `merge` and `mergeWith` need it, and the rest keep the keys and need none. Two keys the order calls `Equal` are one key, and the key the map holds stays: `put`, `update`, `merge` and `mergeWith` replace its value alone, and `fromList`, which puts each pair in turn, keeps the first pair's key with the last pair's value. The order of `keys`, `values`, `toList`, `foldLeft`, `forEach`, `find`, `minimum` and `maximum`, and the order in which `map`, `filter`, `filterMap`, `any`, `all` and `mergeWith` meet the entries, is the keys'.

The map is a sorted list of pairs, one shape per map: `get`, `put`, `remove` and `update` are linear in the map's size, `fromList` is a stable sort and one pass, `n log n`, and `merge` and `mergeWith` are linear in the two sizes. Nothing is a primitive: the module is Ernest over `List` (E.0 rule 1). The key type's `compare` is the program's promise, as E.25 says of the element type's.

```
abstract type Map(k, v) derives equality
OrderedMap.empty : Map(k, v)
OrderedMap.size : (Map(k, v)) -> Int
OrderedMap.isEmpty : (Map(k, v)) -> Bool
OrderedMap.contains : (Map(k, v), k) -> Bool needs k.compare
OrderedMap.get : (Map(k, v), k) -> Option(v) needs k.compare
OrderedMap.put : (Map(k, v), k, v) -> Map(k, v) needs k.compare // replaces the value of an entry with that key
OrderedMap.remove : (Map(k, v), k) -> Map(k, v) needs k.compare // a key not present is not an error
OrderedMap.update : (Map(k, v), k, (Option(v)) -> v receiving e) -> Map(k, v) receiving e needs k.compare // the entry, present or not, replaced by the function's value
OrderedMap.map : (Map(k, v), (k, v) -> w receiving e) -> Map(k, w) receiving e
OrderedMap.filter : (Map(k, v), (k, v) -> Bool receiving e) -> Map(k, v) receiving e
OrderedMap.filterMap : (Map(k, v), (k, v) -> Option(w) receiving e) -> Map(k, w) receiving e
OrderedMap.foldLeft : (Map(k, v), b, (b, k, v) -> b receiving e) -> b receiving e
OrderedMap.forEach : (Map(k, v), (k, v) -> Unit receiving e) -> Unit receiving e
OrderedMap.any : (Map(k, v), (k, v) -> Bool receiving e) -> Bool receiving e
OrderedMap.all : (Map(k, v), (k, v) -> Bool receiving e) -> Bool receiving e
OrderedMap.find : (Map(k, v), (k, v) -> Bool receiving e) -> Option(#(k, v)) receiving e // the first in order that satisfies
OrderedMap.merge : (Map(k, v), Map(k, v)) -> Map(k, v) needs k.compare // the second wins for a shared key
OrderedMap.mergeWith : (Map(k, v), Map(k, v), (k, v, v) -> v receiving e) -> Map(k, v) receiving e needs k.compare // for a shared key, the function of the key, the first's value and the second's
OrderedMap.fromList : (List(#(k, v))) -> Map(k, v) needs k.compare // a later pair's value wins
OrderedMap.toList : (Map(k, v)) -> List(#(k, v)) // in order
OrderedMap.minimum : (Map(k, v)) -> Option(#(k, v)) // the entry of the least key
OrderedMap.maximum : (Map(k, v)) -> Option(#(k, v)) // the entry of the greatest key
OrderedMap.keys : (Map(k, v)) -> List(k) // in order
OrderedMap.values : (Map(k, v)) -> List(v) // in the keys' order
```

### Appendix E.27. `peer.ern` (namespace `Peer`)

Over the runtime's record of the node's peers and of its offers (§8.7). The primitives are eleven of the twelve: `service`, a value the compiler makes, and `offer`, `find`, `spawn`, `spawnMonitored`, `compute`, `computeAnywhere`, `utilization`, `peers`, `utilizations` and `setUtilization`, which act through the runtime (E.0 rule 1); `name` reads a service.

`name(service)` answers the name the service was made with. The types below of `spawn`, `spawnMonitored`, `compute` and `computeAnywhere` are those of their calls (§3.11).

On a node started without `--config-dir` an offer is accepted, and nothing finds it. On such a node `setUtilization` is accepted too, and no peer is told the utilization. `setUtilization` with a value below 0.0 faults its caller with `Fault("a utilization is 0.0 or above")`. The utilization it sets holds until it is set again or the program's run ends, and a run tells the run queue's measure (§12.8) until it sets one.

A find, a spawn, a compute and a utilization answer an `Io.Error` (Appendix E.1), in the order a request meets them: a find `NotListed`, `Unreachable`, `Timeout`, `NotOffered` and `OtherType`, a spawn `NotListed`, `Unreachable`, `Timeout`, `NotLoaded`, `AtLimit` and `Other`, a compute the same, and a utilization `NotListed`, `Unreachable` and `Timeout`. Given 0, each dials nothing and answers `Timeout`, but where it answers `NotListed`, where an initializer asks (§8.7), and where `Peer.computeAnywhere` holds no utilization to use. The last two answer `Unreachable`.

`peers()` answers the names of the peers this node lists, in the configuration's order; the running node is no peer of itself.

**A spawn.** The spawner waits at most `ms` milliseconds, the opening of a connection among them, and the wait ends when the peer answers, when no connection can be opened, when the connection is lost, or when the time runs out, with an `Io.Error` as its answer.

The time bounds how long the peer is waited for. The runtime's own step of making the attempt, a dial's first steps among them, comes beside the time, and ends at the latest where a dial that nothing answers is given up (§8.7). So the answer may come later than `ms` by that step, for a find, a compute and a utilization as for a spawn. Where more waits to be sent to the peer than §8.7 states, each of the four waits as a `send` waits there, before its wait for the peer begins and after that wait has ended, and answers only once it waits so no longer.

A spawn faults for nothing the network or the peer does. A monitored spawn that fails leaves no monitor.

A reply the function captured crosses with it as any value does, and the spawner keeps its own copy. Where the spawn or the compute fails and the process never started, the caller waits as it waits on any reply no process has answered (§6.6), to its deadline or to an answer the spawner gives. Where the time runs out, or the connection is lost while the spawner waits, the process may have started: where the connection lasts, it is killed as soon as its answer arrives (§6.9), and where the connection was lost, a process of `spawn` may run on, and the spawner holds no address of it. A process of `spawnMonitored` runs `f` only after the spawner has its monitor: where the spawn fails, `f` has not run, and a process that started ends.

**A compute.** The caller waits as a spawner waits, at most `ms` milliseconds, and a compute answers `Right(v)`, or an `Io.Error` where no connection can be opened, where the connection is lost, or where the time runs out. The peer runs `f` only where it would start it for a spawn, and otherwise answers `NotLoaded` and says what it lacked, as for a spawn.

A spawn or a compute the peer cannot start, its table of processes full, answers `Left(AtLimit("error:system_limit"))`. A process that ends before it answers, killed or with the peer's program, answers the caller `Left(Other("the process was killed"))` or `Left(Other("the process ended with its program"))`, and an answer the caller's node cannot read answers `Left(Other("the peer's answer could not be read"))`. Where the caller's time runs out, or the caller ends or restarts while it waits, its node tells the peer, which kills the process where it still runs; where the connection was lost, it runs on, as a spawned process may. A fault in `f` once the call is over or the connection lost is the process's own, reported on the peer as any fault is (§7.3).

**A utilization.** `Peer.utilization(name, ms)` asks the peer named `name` how busy it is, and the peer answers a `Float`, the run queue's measure (§12.8) or what `setUtilization` set. The caller waits as it waits for a find, at most `ms` milliseconds, and `utilization` answers `Right(x)`, or an `Io.Error` where no connection can be opened, where the connection is lost, or where the time runs out.

A node that lists peers tells each of them how busy it is, the run queue's measure (§12.8) or what `setUtilization` set, every `utilization-interval` milliseconds of its `ernest.conf` (Appendix C), 5000 where it is left out, and once as the peer connects, the telling carrying its interval. Once its program's processes have died (§8.7), and between two runs of `ern test` (§11.2), it tells none, a peer that connects then among them. A telling and a utilization's answer never wait as a `send` waits (§8.7): where more already waits for the peer than §8.7 states, neither is sent.

A node holds of each peer the last utilization heard, the moment it came and the teller's interval. It holds nothing of a peer not heard from. It does not use a utilization older than two of its teller's intervals. A peer's loss, or its end, drops its utilization (§8.7). The node that asked holds a utilization's answer as it holds a telling, with the interval the answer carries (§12.6), before `Peer.utilization` answers, and holds none that carries no interval. A telling opens no connection, so a node holds the utilization of a peer only once an operation has connected the two. An attached shell's own node (§11.2) tells no peer, so `Peer.computeAnywhere` never picks it.

`Peer.computeAnywhere(f, ms)` draws two of the peers whose utilization the node may use, at random, and runs `f` on the less busy as `Peer.compute` runs it on a named peer. Where there is one such peer, it is taken as it is, and of two equally busy the first drawn is taken. Where no peer is listed `computeAnywhere` answers `NotListed`, and where none has a utilization to use `Unreachable`. `Peer.utilizations()` answers the utilizations the node holds, each peer's name with its utilization and the milliseconds since it came, in the configuration's order. `Peer.utilization` is the fresh reading, and the held ones are what the draw reads.

**An offer and a find.** `Peer.offer(service, address)` lets this node's peers find `address` as the service. The node keeps the address under the service's name and its type's hash for as long as the process lives. A name is held by one address at each message type's hash. A find at a hash the name is not held at, where it is held at another, answers `OtherType`.

An offer answers `Right(Unit)` where it took the service, and `Left(holder)`, the `Process` of the living process whose address is offered as it, where the service is held; a `restarting` loop keeps its address and its offer across its restarts (§6.9). An offer faults the caller with `Fault("a node offers only its own processes")` where the process behind the address, as `Process.fromAddress` gives it (E.21), is not of the running node. Nothing withdraws an offer: it ends with its process.

`Peer.find(service, ms)` asks the peers `services` lists under the service's name, in that order, each given the time left, for what it offers under the name. A peer answers the address where the type's hash is the same, and `OtherType` where it differs, a service at another version of the type. The find passes over `Unreachable`, `NotOffered` and `OtherType`, answers the first address found, and otherwise the last failure met, or `Timeout` where the time ran out; a service whose name `services` does not list answers `NotListed`. Only what a node offers can be found.

```
abstract type Service(m) derives equality // a name, and a message type's hash
Peer.service : (String) -> Service(m) // a service of the name, at the type its definition fixes (§4.8), or the shell's input
Peer.name : (Service(m)) -> String // the name the service was made with
Peer.offer : (Service(m), Address(m)) -> Either(Process, Unit) // the address found as the service while its process lives, or the service's holder
Peer.find : (Service(m), Int) -> Either(Io.Error, Address(m)) // the first address the service's peers offer, within the milliseconds
Peer.spawn : (String, () -> Unit receiving m, Int) -> Either(Io.Error, Address(m)) // a process started on the peer, within the milliseconds; a primitive, called where it is named (§3.11)
Peer.spawnMonitored : (String, () -> Unit receiving m, (Down) -> n, Int) -> Either(Io.Error, Address(m)) receiving n // as spawn, monitored from its start; a primitive, called where it is named (§3.11)
Peer.compute : (String, () -> a receiving m, Int) -> Either(Io.Error, a) // the function's value, run in a process started on the peer, within the milliseconds; a primitive, called where it is named (§3.11)
Peer.computeAnywhere : (() -> a receiving m, Int) -> Either(Io.Error, a) // the function's value, run on the less busy of two peers drawn, within the milliseconds; a primitive, called where it is named (§3.11)
Peer.utilization : (String, Int) -> Either(Io.Error, Float) // how busy the peer is, 1.0 every scheduler busy, within the milliseconds
Peer.peers : () -> List(String) // the names of the peers, in the configuration's order
Peer.utilizations : () -> List(#(String, Float, Int)) // each peer heard from, its utilization and the milliseconds since it came, in the configuration's order
Peer.setUtilization : (Float) -> Unit // the utilization this node tells and answers, 0.0 or above, until set again
```

### Appendix E.28. `code.ern` (namespace `Code`)

A node's code after its start (§8.7, §11.2): a compiled module loaded by the program, a module's definitions by their hashes, its doc blocks, and the processes running a function.

`load(path)` loads the compiled module at `path` and each module it depends on, as `ern run` loads a program (§11.2), and answers `Right(Unit)`. A module it depends on is found under the module's root and then on the node's load path (§11.2), a named package's namespace as §11.9 says. Each definition is verified against its hash and made a unit of the node's, counted as every unit is (§10). A module loaded again, unchanged, makes no unit (§11.2).

`load` answers `Left(Invalid(text))` for a file:

- that is no `.erc` of this `ern`, one another build of `ern` wrote and one whose code the host will not load among them (§11, §11.1);
- that was compiled against another interface than the node holds;
- that is a module of a cycle through the load path (§4.1);
- that holds a module at a named package's namespace or under it, outside that package's build, or at any other namespace in a named package's build (§11.9);
- that holds a module at the namespace of a library's module, its source outside that library's source root (§11.1), where a module of a library or of a named package that the run takes depends on the library's module, the run being a job, a session or a node as §4.2 says;
- that is a directory or a file at a module's path that holds another module (§11.2).

`load`, `hashes` and `docBlocks` answer `Left(NotAFile)` for a path that names a named pipe, a device or a socket, as `Fs.read` does (Appendix E.1), and do not open it. They answer `Left(Other("resource temporarily unavailable"))` where `Fs.read` answers so (Appendix E.17). `hashes` and `docBlocks` answer `Left(Invalid(text))` for a directory, as `load` does. `load` answers `Left(NotFound)` for a path with no file or a module it depends on that the load path lacks, and the host's error for a file the host cannot read (Appendix E.1).

A module it depends on whose file is one that the list above refuses answers `Left(Invalid(text))` as the file given does. A directory, a named pipe, a device or a socket at such a module's path is no file there, and the load path lacks the module. `text` is in the words of `ern run` where it refuses the file (§11.2), `m.erc is not a compiled module`, for `load`, `hashes` and `docBlocks` alike.

`load` evaluates the bindings of the module and of those it depends on that have no value on the node, in §8.5's order, each as a body of mailbox type `Never`, as `ern run` evaluates a program's before `main`. It evaluates them in a process of the runtime's own, its *evaluator*, while the calling process waits. A fault that stands in the evaluator's mailbox once every binding has its value (§6.3) fails the load as a fault of the last binding evaluated does (below).

The evaluator ends once every binding has its value, unless a binding opened what it owns, a listener, a socket, a running program, an open file, a table or a process started with `Process.spawnOwned` (Appendix D, E.17, E.18, E.21, E.23). It then lives on until each process it owns has ended, until the program's end where it has owned a table, or until it is killed, as the entry process lives through a program (§8.5). A program's process counts as ended once the program has exited, and a socket's once its connection has closed. A process it gave away is counted until its end. A fault that comes to it once the load has answered ends it as a fault ends any process (§6.9), and is reported at the site of the last binding evaluated.

`Process.current()` in a binding the evaluator evaluates is the evaluator, as it is the entry process in a binding `ern run` evaluates (Appendix E.21), and the evaluator's site is the binding it evaluates, as the entry process's is (§8.5). A shell's load evaluates in an evaluator the same way (§11.2), and `live` leaves every evaluator out (Appendix E.21).

Where a binding faults:

- nothing is loaded;
- every process the evaluation started on this node is killed as a shell's load kills them and has ended before the load answers, and a process spawned on a peer runs on there (§11.2);
- the evaluator ends;
- a unit the load brought is held by the node as a shell's is (§11.2);
- the load answers `Left(Other(text))`, `text` the fault as §8.5 reports it, or the evaluator's site and `was killed` where it was killed, `K.x:3 was killed`, as a shell's load says it (§11.2);
- every binding the load evaluated is without a value again, and a process that reads one faults as §11.2 says.

It answers `Left(Other(text))` too where the node cannot load the module, `text` the node's reason. A load that would pass one of the host's limits on what it loads ends the node (§11.2).

The calling process is inside foreign code (§8.6) only while the load reads and places the modules; its wait for the evaluator is a wait under §6.9 and §8.6, as a wait for a call's answer is, and the bindings run as Ernest code, in the evaluator. Where the calling process is killed while it waits, or meets at that wait a restart asked for (§6.9), the load ends as where a binding faults, before the caller dies or restarts as it would at any wait.

A node makes one load at a time, a `load` and a session's (§11.2) alike, and a program's start (§8.5) is one in this until its last binding has its value. A `load` asked for meanwhile waits for it to end, as it waits for its evaluator, and those that wait are made in the order they were asked for.

A `load` that a binding asks for while it is evaluated is made at once, within the load or the start that evaluates the binding. A module whose bindings it evaluates is passed over at its turn in the load around it. Such a load settles with the load around it: where that one faults, what it loaded is undone with it, and every process its evaluation started on this node is killed. A process a binding started is any other process here, so a binding that waits for such a process's `load` waits for itself, a deadlock where §8.6 looks for one. A `load` that a binding asks for answers `Left(NotLoaded(text))` for a module whose bindings are being evaluated, or one that depends on such a module, `text` naming it: `the bindings of Base are being evaluated`.

`hashes(path)` answers the definitions the compiled module at `path` holds, each as its qualified name and its hash, a `String` of the digest in lower-case hexadecimal, in the module's order. It answers `Left(Invalid(text))` for a file that is no `.erc` of this `ern`, and `Left(NotFound)` for a path with no file. A file whose code alone the host will not load answers its definitions all the same, which its forms give (§11).

`docBlocks(path)` answers the doc blocks (§2.2) of the compiled module at `path`, in the source's order, a private declaration's among them. A `DocBlock` holds the `name` of what the block documents and its `lines`, each its number in the source and its text as §2.2 reads it. The name is the module's namespace for its `//!` lines, the qualified name of a declaration or a constructor, `Leaf.one`, for a named field its constructor's name and its own, `Leaf.Circle.radius`, and for a member the name its unit lists it by (§11.1), `Geo.Vec.+`. A type's block comes before its constructors'. Where a type and its constructor have one name, that order alone tells their blocks apart. It answers `Left(Invalid(text))` and `Left(NotFound)` as `hashes` does.

`running(f)` is a primitive, called where it is named (§3.11):

- `f` names a top-level `fn` declaration of any arity whose result type is `Unit` or a type variable that stands nowhere else in its type, `receiving m` or without;
- `running(f)` answers the addresses, of type `Address(m)`, of the processes on this node whose stack holds a frame of the definition `f` reaches (Appendix H), or of any definition of `f`'s qualified name whose mailbox type is `f`'s, by the type's hash, on whichever version of its module the node holds. The call reads each process's stack once, each at a moment of its own, so a process that starts during the call, or enters or leaves such a frame during it, may be listed or not. A process listed may have left the frame or ended when the list is read.

A fix in `f`'s body or in a function it calls leaves the processes of its earlier definitions found while its mailbox type stands, and one that changes the mailbox type leaves them out.

`m` is the mailbox type `f` names, known whole where `running` is written, and one that holds a type variable is refused. For an `f` that receives nothing, or that is process-only (§3.9), `m` is `Never`, and the definitions of its name that count are those whose mailbox type is `Never` too, receiving nothing or process-only, whichever each is. A lambda written in `f` and spawned is a process of its own, and is not listed. The host keeps at most the innermost 64 frames of a stack, a count the runtime sets at its start, and keeps consecutive frames that return to one call as one, so a process whose such frame lies beneath the 64 kept is not listed (§10).

All four are primitives: `load`, `hashes` and `docBlocks` read the toolchain's files through the runtime, and `running` reads the host's stacks through the node's code table (E.0 rule 1).

```
type DocBlock = DocBlock(name : String, lines : List(#(Int, String)))

Code.load : (Path) -> Either(Io.Error, Unit) // the compiled module and each module it depends on loaded, their bindings without a value evaluated
Code.hashes : (Path) -> Either(Io.Error, List(#(String, String))) // each definition's qualified name and hash, in the module's order
Code.docBlocks : (Path) -> Either(Io.Error, List(DocBlock)) // each doc block of the module, in the source's order
Code.running : (a) -> List(Address(m)) // a primitive, called where it is named (§3.11): the addresses of the processes on the definition f reaches or on one of f's name and mailbox type, its argument the name of a top-level `fn` of any arity whose result is Unit or a variable that stands nowhere else in its type, receiving m, or without, m its mailbox type, Never where it receives nothing or is process-only
```

## Appendix G. Libraries

Informative, but for its list of libraries, which is what §11.1 and §11.2 put on the load path. These are the libraries this project writes, each a directory that is a source root of its own, whose build stands on the load path of every job (§11.1, §11.2). A program names none of them: `ern build main.ern` compiles a program with `libs/json`, and `ern run main.erc` runs it. A program's module at the namespace of a library's module hides that module (§4.2). An installation keeps each library's compiled modules beneath its prefix in `lib/ernest/build/libs/` and the library's directory name.

A library is listed here where a job of the toolchain's calls it, `Markdown`, `Ansi`, `Ets` and `Crypto`; where it stands on the runtime's own, `Ets` and `Proxy`; or where the host does its work and it gives the host's module its types, `Ets`, `Crypto`, `Json`, `Uri`, `Time`, `Base64`, `Utilization` and `Regex`. Any other library is a package (§11.9).

No library listed here is part of the language or of the standard library. Each stands on the host as E.0 rule 1 has the standard library stand. A package follows Appendix D.

### Appendix G.1. `libs/ets` (namespace `Ets`)

Tables of the runtime, Erlang's `ets` tables of type `set`, which Appendix D writes out with its rules. A table is owned by the process that made it and ends with it. `ownedCount(p)` counts the tables `p` made that have not ended; `Ets.new` is a table's site, as `Tcp.listen` is a listener's (Appendix E.18, §11.2).

```
foreign type Table(k=, v)
Ets.new : () -> Table(k=, v)
Ets.ownedCount : (Process) -> Int // the tables the process made that it still owns; 0 once it has ended, and for a process on another node
Ets.put : (Table(k=, v), k=, v) -> Unit
Ets.get : (Table(k=, v), k=) -> Option(v)
Ets.contains : (Table(k=, v), k=) -> Bool
Ets.remove : (Table(k=, v), k=) -> Unit
Ets.size : (Table(k=, v)) -> Int
Ets.clear : (Table(k=, v)) -> Unit
Ets.close : (Table(k=, v)) -> Unit
Ets.toList : (Table(k=, v)) -> List(#(k=, v))
```

### Appendix G.2. `libs/markdown` (namespace `Markdown`)

CommonMark 0.31 and GitHub's tables, read into blocks and inlines and laid out as text for a terminal or as a manual page. `parse` reads headings, paragraphs, code blocks, block quotes, lists, thematic breaks, and tables, and inside them code spans, emphasis, strong emphasis, links, autolinks among them, images, and hard line breaks. An image is read as a `Link`, its description the link's text and its source the URL.

A byte-order mark at the start of the text is passed over. A line ends in a line feed, a carriage return, or both. A line's end inside a paragraph or a heading, other than a hard line break, is read as a space, in a code span too. The white space this section trims, or allows at a line's end, is spaces and tabs alone, as the specification's is. A tab in a line's indentation, quote marks and list markers reaches to the next multiple of four columns, and one elsewhere, in a code block's content as in text, is kept.

What `parse` does not read is kept as written: an HTML block is a `Raw` block, and inline HTML, an entity, and a link by reference stay in the text. HTML blocks follow a simpler rule than the specification's: one begins with a comment, a declaration, a processing instruction or a CDATA section, whatever follows on the line, or with a tag alone on its line, an opening or a closing one as the specification writes it. Such a tag does not end a paragraph.

A comment runs to the line that holds `-->`, a processing instruction to one that holds `?>`, a CDATA section to one that holds `]]>`, and a declaration to one that holds `>`, its first line among them, and to the end of the input where no line does; a tag runs to a blank line. `parse` answers no empty `Paragraph`, `Items` or `Raw`, and a table has one column at least.

Emphasis follows a simpler rule than the specification's. A run of one or two `*`s or `_`s opens before a character that is not a space, a tab or a line's end, and closes after such a character. A `_` opens nothing after a letter or a digit, and closes nothing before one. A run that may close closes the nearest run of as many of the same mark still open before it, and the runs still open between the two are text. One that finds none opens, where it may. A run that nothing closes is text, and so is a run of three or more. An escaped mark, a code span, an autolink and a link's text are read first, as the specification reads them, and no run in one pairs with a run outside it.

Tables follow a simpler rule than GitHub's specification: a table begins at a line that begins no other block, followed by a delimiter row of as many cells, and both lines hold a `|`. The delimiter row continues each quote and item the line above it stands in. A paragraph's line that such a delimiter row follows begins a table too, as in GitHub's, and the paragraph ends before it. A delimiter cell is one or more `-`s, with a `:` at either end or both. A cell is the text between two `|`s that no backslash escapes, a `|` at the line's start or end bounding none, trimmed and read as inlines, each `\|` in it read as `|`, in a code span too.

A table's rows are its lines to a blank line or one that begins another block; a row with fewer cells than the table has columns gains empty ones, and one with more loses those beyond. The rows of a table gain at most 524288 empty cells together: a line whose row would need more begins none, and the table ends before it. A delimiter cell with no `:` or one at its start aligns its column to the left, one with a `:` at each end to the center, and one with a `:` at its end alone to the right.

`render` lays the blocks out as rows at most `width` columns wide where a word allows, an empty row between two blocks:

- with the terminal's styles (Appendix E.16) when the output is `Styled`, a heading and strong emphasis bold, emphasis in italics and a code span cyan, emphasis within emphasis and strong emphasis within strong emphasis or a heading as the text around them;
- when it is `Plain` a heading with no mark of its own, a code span between single backticks, emphasis between `*`s and strong emphasis between `**`s, whether the source wrote `*` or `_`, strong emphasis within a heading as the text around it.

The rows of a quote and of an item stand after a margin, which is left out where it would leave them no column. Where the margin is left out, an item's bullet or number still stands before the item's first row, and makes that row wider.

`render` lays a table out in columns, each as wide as its widest cell, a row's cells separated by `│`, the headings bold with styles and a row of `─`s under them, each cell to the side its column aligns it to, a hard break in a cell a space, and no row wrapped.

`roff` writes the blocks as a manual page in the roff of man(7), which groff and mandoc render:

- its header and its NAME line from the `Manual`;
- the blocks before its first heading of level 1 under DESCRIPTION;
- a heading of level 1 as a section;
- one of level 2 as a subsection;
- a deeper one as a paragraph in bold;
- its lines filled to the left margin alone and never hyphenated.

It lays out and styles the rest as §11.4 says of a manual page, with a thematic break as a row of asterisks, a table laid out as `render` lays it out, its headings bold and its lines not filled, and a `Raw` block as written. It writes every character roff would change as roff's escape for it, and the rest in UTF-8, which man-db and mandoc read.

`render` and `roff` write the text's characters as they stand, a control character among them, but those `roff` writes an escape for. Each writes a link as its text and its URL in parentheses after it, and as its text alone where the URL is the text, or is `mailto:` and the text.

`roff` writes the header and the NAME line whatever the blocks, so it answers one line at least.

`firstSentence` is the first paragraph's text up to the first period a space follows outside emphasis, code spans, and links, or all of it where there is none, and empty where there is no paragraph.

`located` answers each heading, paragraph, code block, thematic break, HTML block and table, in the order the text holds them, those in a block quote or a list among them. A `Located` holds the block, `line`, the number of its first line, counted from 1, and `within`, the block quotes and the lists' items the block stands in, the outermost first, `[]` for a block in none. Its lines end as this section's do, so a lone carriage return ends one where `String.lines` (Appendix E.5) does not. A code block's first line is its code's, and one with no code has its opening fence's. A code block's lines and an HTML block's stand on consecutive lines from it.

`text` is the inlines' plain text: the characters of a text and of a code span as they stand, what emphasis and strong emphasis hold, a link's text without its URL, and a space for a hard line break.

```
type Inline = Text(String) | CodeSpan(String) | Emphasis(List(Inline)) | Strong(List(Inline))
  | Link(text : List(Inline), url : String) | Break
type Block = Heading(level : Int, text : List(Inline)) | Paragraph(List(Inline))
  | Code(info : String, lines : List(String)) | Quote(List(Block))
  | Items(start : Option(Int), items : List(List(Block))) | Rule | Raw(List(String))
  | Table(columns : List(Column), rows : List(List(List(Inline))))
type Located = Located(line : Int, block : Block, within : List(Container))
type Container = InQuote | InItem
type Column = Column(text : List(Inline), alignment : Alignment)
type Alignment = LeftAligned | Centered | RightAligned
type Output = Plain | Styled
type Manual = Manual(name : String, section : String, summary : List(Inline), source : String,
  title : String)
Markdown.parse : (String) -> List(Block)
Markdown.located : (String) -> List(Located)
Markdown.render : (List(Block), Int, Output) -> List(String)
Markdown.roff : (List(Block), Manual) -> List(String)
Markdown.firstSentence : (List(Block)) -> List(Inline)
Markdown.text : (List(Inline)) -> String
```

### Appendix G.3. `libs/ansi` (namespace `Ansi`)

Text that styles what a program writes to a terminal and moves its cursor, Ernest over ECMA-48, the standard the terminal speaks (Appendix E.16). Each answers its sequences as a string a program writes with `Io.print`. `styled` turns its style off after the text with the code that turns off every style of its kind: `Bold` and `Dim` are one kind, `Italic` one, `Underline` one, and the colors one. A style of another kind around the text stays on; one of the same kind is turned off with it, a color around a color, italics around italics, `Bold` around `Dim`. `libs/markdown` styles its output for a terminal with it.

```
type Color = Black | Red | Green | Yellow | Blue | Magenta | Cyan | White
type Style = Bold | Dim | Italic | Underline | Foreground(Color)
Ansi.styled : (String, Style) -> String // the text in the style
Ansi.up : (Int) -> String // the cursor up that many rows; "" for a number below 1
Ansi.down : (Int) -> String // the cursor down that many rows; "" for a number below 1
Ansi.left : (Int) -> String // the cursor left that many columns; "" for a number below 1
Ansi.right : (Int) -> String // the cursor right that many columns; "" for a number below 1
Ansi.clearRow : String // erases the cursor's row
Ansi.clearBelow : String // erases from the cursor to the end of the screen
Ansi.clearScreen : String // erases the screen and puts the cursor at its top left
```

### Appendix G.4. `libs/utilization` (namespace `Utilization`)

How busy this node is, by the host's measures, each a function of Ernest over the host's (§12.8). `runQueue` answers the processes ready to run and waiting for a scheduler, the running ones left out. The node's own measure counts the running ones too, the one measuring left out (§12.8). `schedulers(window)` answers the fraction of the schedulers' time spent running processes over a window of the next `window` milliseconds, which it waits for, a window below 1 being 1 (§7.4). Both read the runtime and answer in any program. A caller that restarts during its window (§6.9) leaves the host measuring the schedulers' time until the caller ends.

`cpu`, `memory` and `disk` read the host's services `cpu_sup`, `memsup` and `disksup`, which a node starts where its `measures` name `cpu`, `memory` and `disk` (§12.5), and answer `None` where the service does not run, as on a node started without `--config-dir`:

- `cpu` the fraction of the processor's time busy since the calling process's previous call, and at a process's first call, or its first since the service started again, a value the host does not promise, on most systems the fraction since the machine started;
- `memory` the fraction of the machine's memory not available;
- `disk` the fraction used of the fullest of the machine's disks as the service last read them, at its start and every `check-interval` after, half an hour where `measures` gives none (§12.5).

`cpu` answers `None` too where the service does not answer within the host's 5 seconds. Each fraction is from 0.0 to 1.0.

```
Utilization.runQueue : () -> Int
Utilization.schedulers : (Int) -> Float
Utilization.cpu : () -> Option(Float)
Utilization.memory : () -> Option(Float)
Utilization.disk : () -> Option(Float)
```

### Appendix G.5. Unused

### Appendix G.6. `libs/json` (namespace `Json`)

JSON text as RFC 8259 defines it, read into a value and written from one by the host's `json` module. `format` and `encode` are primitives written in the host's language (E.0 rule 1). `parse` is Ernest around a primitive that answers the host's value and the text after it, or what the host raised and at which byte; the white space after the value, a byte-order mark at the text's start, a position, and an error this section names where the host names another are Ernest's.

`parse` reads one value, with white space before it and after it and nothing else. It passes over a byte-order mark (U+FEFF) at the text's start, and counts positions from the character after it. A number written with neither a fraction nor an exponent is an `Integer`, of any size the host can hold, and one written with either is a `Real`; a `Real` nearer to zero than a `Float` can hold is `0.0`, and so is `-0.0` (§3.1). An object is a `Map` from its members' names to their values, and a text that names a member twice in one object is an error.

An error says what is wrong and where:

- `UnexpectedEnd` is a text that ends inside its value or holds none;
- `UnexpectedCharacter` is a character that cannot stand where it is, the one after a `\` that begins no escape, `x` in `"\x"`, or the first that differs from the `true`, `false` or `null` the text breaks off, with its position;
- `UnexpectedSequence` is one of two sequences, with its position: an escape that writes no character, as the text writes it up to the character that breaks it, a surrogate's escape without its pair's and one broken off before its digits end among them; or a number the host cannot hold, as the text writes it, an integer too long or a real larger than a `Float` can hold;
- `RepeatedMember` is an object that names a member twice, with the member's name and the position of the `"` that opens its second appearance.

A position is the line and the column the character or the sequence begins at, counted as a diagnostic's are (§11.5).

A repeat is found where its object ends. An error the text holds before that end is answered in the repeat's place. Of two repeats, the one whose object ends first is answered, and of two in one object, the one whose name's second appearance comes first.

`errorText(error)` is the error in words, which stand after a program's own. `UnexpectedEnd` is `unexpected end of the text`. A character is written as `Io.show` writes the `String` of it (E.1), `unexpected "<" at line 1, column 1`, and a sequence between backticks, ``unexpected `1e400` at line 1, column 2``. A repeat is `the member "port" named again at line 4, column 3`, the name written as `Io.show` writes a `String`. A sequence or a name longer than 40 code points is cut to its first 40 and `…` before it is written.

`format` lays a value out over lines as the host's `json:format` does, two spaces to a level, and ends it with a line feed. It writes an object's members in the order of their names' code points, an order of the library's own, which the host's leaves to its caller. `encode` writes a value on one line as the host's `json:encode` does, with no white space between its parts and no line feed after it, an object's members in `format`'s order. `parse` reads what `format` and `encode` write as the value it was written from.

In a text `format` and `encode` write `"` and `\` as `\"` and `\\`; a line feed, a carriage return, a tab, a backspace and a form feed as `\n`, `\r`, `\t`, `\b` and `\f`; every other character below U+0020 as `\u` and four uppercase hexadecimal digits; and every other character as itself, U+007F to U+009F, a bidirectional control, a line or a paragraph separator (§2.1) and `/` among them.

```
type Value = Null | Boolean(Bool) | Integer(Int) | Real(Float) | Text(String)
  | Array(List(Value)) | Object(Map(String, Value))
type Position = Position(line : Int, column : Int)
type Error = UnexpectedEnd | UnexpectedCharacter(char : Char, at : Position)
  | UnexpectedSequence(text : String, at : Position) | RepeatedMember(name : String, at : Position)
Json.parse : (String) -> Either(Error, Value)
Json.format : (Value) -> String
Json.encode : (Value) -> String
Json.errorText : (Error) -> String
```

### Appendix G.7. `libs/proxy` (namespace `Proxy`)

A proxy for a service a peer offers (§8.7) gives one address for the service across its end and its return. `start(service, ms)` spawns the proxy's process and answers the proxy's address, an adapted address of the process (§6.5), of the service's message type. The process finds the service within `ms` milliseconds, monitors the service, and forwards to it each message it is sent.

Where the find fails, and when the service ends or its node is lost, the process holds the service's last address or none, and finds the service again, within `ms`, when the next message comes. A message that comes while a find is under way waits for that find and shares its outcome. One find is under way at a time. The process waits on no clock of its own.

A message that comes while the service is away and whose find fails goes to the last address held. There it is lost as a message to an ended process is (§6.2), or reaches the service where its node is back in reach. Where no address is held, the message is lost. So a call through the proxy's address answers `None` at its own time (§6.6), which says nothing of whether the request ran (§8.7). A service `services` does not list is never found, and every message to the address is lost.

Where a find answers `OtherType` (E.27), the process faults with a cause naming the service, `the service counter is offered at another type`, reported as every fault is (§11.2), and the address is dead from then on.

The process belongs to the process that called `start`, at a shell prompt the input's process (§11.2), and ends with it as one started with `Process.spawnOwned` does (Appendix E.21). It is an ordinary process: a message through it may pass one sent to the service directly, as through any process.

```
Proxy.start : (Peer.Service(m), Int) -> Address(m)
```

### Appendix G.8. `libs/base64` (namespace `Base64`)

The base 64 encoding of RFC 4648, its standard alphabet with padding, over the host's `base64`. `encode` writes the bytes as text padded with `=` to a multiple of four characters. `decode` reads what `encode` writes and answers `None` for anything else:

- a character outside the alphabet, white space among them, which the host's `base64:decode` skips and this library does not;
- a count of characters that is no multiple of four;
- a `=` anywhere but as the last one or two characters;
- a last character before a `=` that sets a bit the bytes do not use, `Zh==` where `encode` writes `Zg==`.

`decode` reads the text in Ernest and calls the host's `base64:decode` only on a text `encode` writes, on which the host does not raise (E.0 rule 1).

```
Base64.encode : (Bytes) -> String
Base64.decode : (String) -> Option(Bytes) // None for a text encode does not write
```

### Appendix G.9. `libs/crypto` (namespace `Crypto`)

Four shims over the host's `crypto` (E.0 rule 1). `sha1` is the SHA-1 digest of the bytes, 20 bytes, and `sha256` their SHA-256 digest, 32 bytes, each as FIPS 180-4 defines it. `randomBytes(count)` is `count` bytes from the host's strong random source, the one a key or a cookie is drawn from, each of the 256 values as likely as any other; a count below 0 is 0, and where the host's source cannot give the bytes the caller faults with the host's reason (§7.4). `bitXor(left, right)` is the exclusive or of two byte strings of one size, octet by octet; two of different sizes fault the caller (§7.4).

```
Crypto.sha1 : (Bytes) -> Bytes // the digest, 20 bytes
Crypto.sha256 : (Bytes) -> Bytes // the digest, 32 bytes
Crypto.randomBytes : (Int) -> Bytes // from the host's strong random source
Crypto.bitXor : (Bytes, Bytes) -> Bytes // the exclusive or of two byte strings of one size
```

### Appendix G.10. `libs/time` (namespace `Time`)

The civil calendar, the proleptic Gregorian calendar in UTC, over the host's `calendar`. `toCivil(time)` is the civil date and time of the second that holds the epoch time `time`, in milliseconds as `Clock` counts them (E.15), the milliseconds within the second dropped; a year before 0 is negative. `fromCivil(civil)` is the time at which that second begins, or `None` for a date or a time of day the calendar has not, a 30th of February, hour 24 or second 60 among them.

`weekday(civil)` is the day of the week of a civil date, `None` for a date the calendar has not, a 30th of February or a 13th month, as `fromCivil` answers it (§7.4). No year bounds the three, and the year before 1 is 0. A text form of a date is its owner's, written over `toCivil`: RFC 3339's, as the runtime's own lines write it, is `Clock.toString` (E.15).

```
type Civil = Civil(year : Int, month : Int, day : Int, hour : Int, minute : Int, second : Int)
type Weekday = Monday | Tuesday | Wednesday | Thursday | Friday | Saturday | Sunday
Time.toCivil : (Int) -> Civil // the civil date and time, in UTC, of the second holding the epoch time
Time.fromCivil : (Civil) -> Option(Int) // the epoch time at which the second begins; None for a date or a time of day the calendar has not
Time.weekday : (Civil) -> Option(Weekday) // the day of the week of the civil date; None for a date the calendar has not
```

### Appendix G.11. Unused

### Appendix G.12. `libs/uri` (namespace `Uri`)

RFC 3986's URI reference read into its components and written from them, percent-encoding read and written, and a query's pairs read and written as the URL Standard's `application/x-www-form-urlencoded` has them.

`parse(text)` reads a URI reference, a URI or a relative reference, into its scheme, its authority, its path, its query and its fragment, each as written and still percent-encoded. It answers `None` where the text is not one:

- a character outside those the RFC writes a reference in, a space, a `|`, a control character and one outside ASCII among them;
- a second `#`;
- a `%` not followed by two hexadecimal digits;
- a port that is not digits alone;
- a port of more than five digits, an IPvFuture literal or RFC 6874's zone id in an IP literal, which this library does not read.

It is a primitive over the host's `uri_string:parse`, written in the host's language (E.0 rule 1), the check of each `%` being Ernest around it.

An authority's `host` is a registered name, an IPv4 address or an IPv6 literal, the literal without its brackets, as `Tcp.connect` takes a host (E.18), and may be empty. `port` is its digits' number, which may be above 65535, and `None` where the port is absent or empty, `host:`; the library gives no scheme's default. A component is read as written: a scheme's or a host's case is kept, and no `.` or `..` segment is removed. Normalization, RFC 3986 §6, and resolving a relative reference, §5, are not this library's.

`parseAuthority(text)` reads an authority alone, `host`, `host:port` or either with `userinfo@` before it, as RFC 9112's `CONNECT` target and RFC 9110's `Host` header write one, and answers `None` for another text. It is Ernest over `parse`, the relative reference `//` and the text, refused where it has a path, a query or a fragment.

`percentDecode(text)` is the octets the text percent-encodes: each `%` and two hexadecimal digits, in either case, the octet they write, and every other character its UTF-8 bytes; `None` for a `%` not followed by two hexadecimal digits. It is Ernest alone. A component is decoded after it is parted at its delimiters, as RFC 3986 §2.4 orders it: a path is parted at `/` and each segment decoded, in which `%2F` is the octet `/`, and a segment's text is `String.fromUtf8` of its octets (E.5). The `percentDecode` of a segment of the path `parse` answers is never `None`, each `%` there beginning an encoding.

`percentEncode(bytes)` is the text that percent-encodes the octets: the octet of an unreserved character, a letter, a digit, `-`, `.`, `_` or `~`, as the character, and every other as `%` and two upper-case hexadecimal digits, a form every component takes. `percentDecode` reads it back as the octets. A component is encoded before it is joined to its delimiters, as it is decoded after it is parted. It is Ernest alone.

`toString(reference)` is the reference recomposed as RFC 3986 §5.3 has it: each component that is there, as it stands, with its delimiter, and a host that holds a `:` between `[` and `]`. A reference `parse` answered is written as a text `parse` reads as that reference. Where `parse` does not read the text back as the reference given, `toString` faults with `Fault("the reference has no text")`, the three references RFC 3986 §3.3 rules out among them:

- one with no authority whose path begins `//`;
- one with no scheme whose path does not begin `/` and holds a `:` in its first segment;
- one with an authority whose path is not empty and does not begin `/`.

`toString` is Ernest alone.

`parseQuery(text)` is a query's name and value pairs, in order, as the URL Standard's `application/x-www-form-urlencoded` parser reads them: the text's UTF-8 octets are parted at each `&`, an empty part is skipped, each part is parted at its first `=`, a part with no `=` is a name whose value is empty, each `+` is a space, and each side is percent-decoded and read as UTF-8. It answers `None` where a name or a value holds a `%` not followed by two hexadecimal digits, which the Standard keeps as written, or where its octets are not UTF-8, which the Standard replaces with U+FFFD. It is Ernest alone.

`queryToString(pairs)` is the query the URL Standard's `application/x-www-form-urlencoded` serializer writes of the pairs, in order: each name and each value is encoded as `percentEncode` encodes its UTF-8 octets, but that `*` stands as itself, `~` is encoded, and a space is `+`; each name is joined to its value by `=`, and the pairs by `&`. No pairs are the empty text. `parseQuery` reads it back as the pairs. It is Ernest around a primitive that is the host's `uri_string:compose_query/1`, called where there are pairs (E.0 rule 1).

```
type Reference = Reference(scheme : Option(String), authority : Option(Authority), path : String,
  query : Option(String), fragment : Option(String))
type Authority = Authority(userinfo : Option(String), host : String, port : Option(Int))
Uri.parse : (String) -> Option(Reference) // the components as written; None for a text that is no URI reference
Uri.parseAuthority : (String) -> Option(Authority) // host, host:port, or either after userinfo@; None for another text
Uri.percentDecode : (String) -> Option(Bytes) // the percent-encoded octets; None for a % without two hexadecimal digits
Uri.percentEncode : (Bytes) -> String // each octet but an unreserved character's as % and two upper-case hexadecimal digits
Uri.toString : (Reference) -> String // the reference recomposed, each component as it stands; a reference whose text `parse` does not read back as it faults with Fault("the reference has no text") (§7.4)
Uri.parseQuery : (String) -> Option(List(#(String, String))) // a query's pairs in order, each side decoded; None for a % without two hexadecimal digits or octets that are not UTF-8
Uri.queryToString : (List(#(String, String))) -> String // the pairs as a query, a space as + and every octet but a letter's, a digit's, *, -, . and _ as % and two upper-case hexadecimal digits
```

### Appendix G.13. `libs/regex` (namespace `Regex`)

Regular expressions over the host's `re`. The pattern language is PCRE2's as the host has it, and is not restated here. A pattern is compiled with the host's `unicode`, so it matches code points and not bytes, and a match may begin or end inside a grapheme, where E.5's searches match whole graphemes alone: `e` matches in `"e\u{301}"`, in which `String.contains` does not find `"e"`. `\d` and `\w` are ASCII's, as the host has them, and `(*UCP)` in the pattern widens them. A setting is set in the pattern, `(?i)`, `(?m)`, `(?s)` or `(?x)`, and by no argument. Without `(?m)`, `$` matches at the text's end and before a line feed that ends it, and `\z` at the end alone. In every function the text comes first.

`compile(text)` answers the `Pattern`, or `Left(Error(message = ..., at = ...))` for a text that is no pattern: `message` is the host's, `missing closing parenthesis`, and `at` is the index of the grapheme the host points at, as E.5 counts, and the pattern's size where the host points past its end. A `Pattern` is a foreign type. It stays on its node (§3.11), and two compiled from one text are not equal (§3.10). A pattern a program writes is a top-level `let`, compiled once (§8.5).

`contains(text, pattern)` is whether the pattern matches anywhere in the text. `find` answers the first match and `findAll` every match, in the text's order. A `Match` holds the `text` matched and its `groups`, one entry for each group of the pattern, in the pattern's order: `None` for a group that took no part in the match, and `[]` for a pattern with no group. An empty match is a match. After one, a match that is not empty is looked for at the same place, and then a code point on, or past a CR LF where the pattern's newline convention makes the two one, `(*CRLF)`, `(*ANYCRLF)` or `(*ANY)`, as the host steps: `x*` finds three matches in `"aé"`, each empty, and `^|,` finds `""`, `","` and `","` in `",a,b"`.

`replace(text, pattern, new)` is the text with every match, an empty one among them, replaced by `new`, written as it stands. `replaceWith(text, pattern, f)` replaces every match by what `f` answers for it instead. `f` is called once for each match, in the text's order, and its answer is written as it stands. A fault of `replaceWith` (below) comes before `f` is first called.

`split(text, pattern)` is the parts of the text between its matches, in order, and no group's capture among them. An empty part is kept, at the end too, and a text with no match is one part, `""` among them. An empty match splits only where the part before it is not empty: `x*` splits `"ab"` into `"a"`, `"b"` and `""`. The parts and `findAll`'s matches stand in turn only where no match is empty.

The host bounds a match by the positions it may record to go back to, 10,000,000, counted anew from each place in the text a match is tried from. A function whose match passes the bound faults its caller with `Fault("the match passed the host's limit")` (§7.4), where the host answers no match. A group or an alternation under a repeat records a position each round: `(a|b)*c` meets the bound on a text of 5,000,000 characters, having held up to 2.5 GB. A class or a dot under a repeat records none. The bound limits no match's time. A pattern sets a lower one, `(*LIMIT_MATCH=n)`, and the library passes none of its own.

A pattern's own bound on a match's depth, `(*LIMIT_DEPTH=n)`, faults so too where it is passed. The host tells of no bound on a match's memory, `(*LIMIT_HEAP=n)`: where a pattern sets one and a match passes it, the functions answer as for no match, and where the match had run long the host ends the process, which a run reports as a fault with the host's term for its cause. A pattern whose recursion loops, `((?1)|a)b`, answers as for no match too, as the host answers it.

A match or a group that begins or ends inside a code point, as `\C` matches one byte, faults the caller of `find`, `findAll`, `replace`, `replaceWith` or `split` with `Fault("the pattern matched part of a character")`. `contains` cuts no text and answers `true` there.

`compile` is a primitive over the host's `re:compile`, and whether a text has a match, its first match and its every match are primitives over the host's `re:run`, written in the host's language (E.0 rule 1). The rest is Ernest over them, `replace`, `replaceWith` and `split` among it.

```
foreign type Pattern
type Error = Error(message : String, at : Int)
type Match = Match(text : String, groups : List(Option(String)))
Regex.compile : (String) -> Either(Error, Pattern) // the pattern; Left for a text that is none, the host's message and the grapheme it points at
Regex.contains : (String, Pattern) -> Bool // whether the pattern matches anywhere in the text
Regex.find : (String, Pattern) -> Option(Match) // the first match
Regex.findAll : (String, Pattern) -> List(Match) // every match, in the text's order
Regex.replace : (String, Pattern, String) -> String // every match replaced by the third, as it stands
Regex.replaceWith : (String, Pattern, (Match) -> String receiving e) -> String receiving e // every match replaced by the function's answer for it
Regex.split : (String, Pattern) -> List(String) // the parts between the matches
```
