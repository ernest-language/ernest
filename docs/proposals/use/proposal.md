# Absolute namespaces

A qualified name means what its own file says it means. It is written whole, from the root, or through a `use`. No other file can change which namespace it names.

This replaces the outward lookup of report §4.2, its shortest resolving form and its names taken at every depth.

## The problem

**Two mechanisms do one job.** Outward lookup was taken on 2026-11-09 to shorten long names, in place of a declaration at the head of a file. `use` came on 2026-12-20 and is that declaration. Much of what §4.2 has gained since follows from the outward lookup, or stands where it meets `use`: the shortest resolving form and the forms it refuses, the names taken at every depth, the help for a root that a nearer module hides, and a build that asks the tree whether each name still resolves as it did.

**A module can have no spelling.** With `shop/json.ern`, `Json.parse` in any module under `Shop` is `Shop.Json.parse`. No name written there reaches the library `Json`.

**Common names are refused at every depth.** `shop/supervisor.ern` is refused today, since under outward lookup it would hide the standard `Supervisor` from its family. So are `test`, `process`, `path` and `clock` under any directory, with the rest of the standard library's 27 namespaces and the prelude's. Each new standard module breaks every program that holds its name anywhere in its tree.

**A name's meaning depends on which other modules exist.** Given:

```text
acme/shop/price.ern
acme/shop/web/page.ern
```

`page.ern` calls `Price.format(n)`, which is `Acme.Shop.Price.format`. Add `acme/shop/web/price.ern`, and the same call is `Acme.Shop.Web.Price.format`, since the nearer namespace wins. If the types fit, nothing is reported.

A `use` is no safer, since its target resolves outward too. Neither is a name written whole. Both cases below were built and run with `ern` 0.18.0-dev, and the calling module was not edited:

| The caller writes | Module added | Before | After |
|---|---|---|---|
| `Price.format(n)` | `acme/shop/web/price.ern` | `shop 5` | `web 5` |
| `use Lib.Box`, then `Box.seal(n)` | `acme/lib/box.ern` | the root's `Lib.Box` | `Acme.Lib.Box` |

So today no spelling pins a name against a nearer module. A `use` hides a nearer module so that nothing outside a file changes what the `use` names, and the second row shows that its target still does.

**The spelling depends on the tree too.** With both `price.ern` files, `page.ern` reaches the farther one as `Shop.Price.format`. Remove `web/price.ern`, and that name is refused as longer than its shortest form, though it still names the same function.

**A `use` alone makes a dependency.** §11.1 has a module depend on each module that a `use` names, whether or not a name is written under the `use`. An unused `use Acme.Helper` in `main.ern` makes the run take `Acme.Helper` and evaluate its top-level bindings: the program printed the line that a binding of `Acme.Helper` prints, and then `main`'s. Where `acme/helper.ern` names `Main`, the same `use` is refused as `module cycle: Acme.Helper, Main`, and the program builds without the line. Both were run with `ern` 0.18.0-dev. No name in `main.ern` shows that the module is taken, and with `use` as the one way to shorten a name there will be more such lines.

## The rules

1. **Lookup.** The first segment of a qualified name is looked up among the last segments of the module's `use`s. If none gives it, it names a namespace at the root. The segments after it descend from there.
2. **Targets.** A `use`'s target is written whole, from the root. The module's other `use`s do not affect it.
3. **Forms.** A name is written whole or through a `use`, and it is accepted wherever it resolves. No form is refused for its length. Under `use Ernest.Shell` and `use Ernest.Shell.Command`, `Command.parse`, `Shell.Command.parse` and `Ernest.Shell.Command.parse` are all accepted. `guide/style.md` asks for the shortest form that the `use`s give. `Prelude.x` stays refused where the plain `x` is the prelude's.
4. **A module's own names.** A module writes its own declaration plain wherever no binding hides the plain name. Written qualified, it follows the same rules as a name of any other module, and so does a namespace after `..`. In `shop/order.ern`, `..Order` therefore becomes `..Shop.Order`, or stays under `use Shop.Order`.
5. **Refused `use`s.** Two `use`s of one last segment are an error, as today. So is a target of one segment, `use Io`, which shortens nothing. A `use` of the module's own namespace is accepted, though today it is refused. It has an effect: under `use Epx.Window` in `epx/window.ern`, `Window` alone names the type that `epx.ern` exports. A `use` under which no name is written stays accepted, and rule 8 leaves it without an effect.
6. **Hiding.** A `use` hides the root namespace of its last segment. Under `use Acme.Lib`, `Lib.Box.seal` is `Acme.Lib.Box.seal`. The root's `Lib.Box` is still reached by `use Lib.Box`, since targets ignore the other `use`s, unless another `use` already gives `Box`. Where the `use`s of a module leave a namespace out of reach, the writer drops one of them and writes its names whole.
7. **Taken names.** The first segment of a module's namespace is no taken one. `io.ern` and `fs/entry.ern` stay errors, and `Ernest` stays taken at the root with every namespace under it. Below the first segment a taken name is free: `shop/supervisor.ern` provides `Shop.Supervisor`, and `fides/io.ern` provides `Fides.Io`. A `use` of such a module follows rule 6 and has no rule of its own. Under `use Shop.List`, `List.map` is `Shop.List.map`, and the type `List(a)` is still the prelude's where `shop.ern` exports no type `List`. Where it does, the plain `List` is refused as today (§4.2). No module is named `Prelude`, as today.
8. **Dependencies.** A `use` makes no dependency. A module depends on each module that a qualified name in it names, written whole or through a `use`. It depends too on the module that exports the type a `use` reaches, where the plain name is written in a type, as today. Under `use Acme.Shop`, a module that writes only `Shop.Price.format` depends on `Acme.Shop.Price` and not on `Acme.Shop`. A target that names no namespace stays an error.

These stay as they are:

- the grammar;
- unqualified names, visibility, type members and `Prelude.`;
- the type that a `use` reaches, and a directory as a target;
- which root provides a module when several hold it, a program's module that hides a library's among them (§11.1, §11.2).

## Examples

With both `price.ern` files, `page.ern` may name each function whole:

```ernest
Acme.Shop.Price.format(n)
Acme.Shop.Web.Price.format(n)
```

It may shorten one:

```ernest
use Acme.Shop.Price

Price.format(n)
Acme.Shop.Web.Price.format(n)
```

Or it may shorten both through their parents:

```ernest
use Acme.Shop
use Acme.Shop.Web

Shop.Price.format(n)
Web.Price.format(n)
```

Two `use`s that both give `Price` are an error. A module at the root needs no `use`: `Io.println`, `List.map`.

## Errors

An unknown first segment is the error most readers will meet, so its help writes the fix:

```text
help: write `use Acme.Shop.Price`
```

§11.5 gives this help today where exactly one module has that last segment. Where several do, the help lists up to three, the nearest to the writer's namespace first and then by code point. Nearness orders the help and decides no meaning. The compiler searches the tree for this only after an error.

A name unknown under a `use`'s target keeps §4.2's help. Where a module at the root has the last segment of the `use`, the help says to drop the `use`, as today. Where a deeper module has it, the help writes the whole name of that module, since the `use` already gives the segment.

Two more helps follow from the rules:

- **A name unknown under a root namespace**, where a module of that last segment stands deeper in the tree. With `shop/supervisor.ern`, `Supervisor.mine` in `shop/app.ern` is unknown under the standard `Supervisor`, and the help writes `Shop.Supervisor.mine`.
- **A module's own short name with no `use`.** `Order.Closed` in `shop/order.ern` names no namespace at the root, and the help writes the plain `Closed`.

The texts of the two helps are written when they are built.

Code that a diagnostic or the shell writes takes the shortest form that the `use`s in force give, or else the whole name. It takes only a form that resolves to the declaration meant. Under `use Acme.Lib` and `use Other.Box`, no form reaches the root's `Lib.Box.seal`, and a help then names a `use` to drop. A type that is only printed, and not advised, is printed as it is today.

## Pros and cons

**Pros**

- There is one way to shorten a name, `use`, where there are two today.
- Every module can be named from every file. At worst the writer drops one of the file's own `use`s.
- A program names its modules as it likes below the first segment. A new standard module breaks only a program that holds its name at the root.
- Adding a module can no longer change, without a word, which namespace a name in another file means.
- A reader finds what a name means in the file itself, without knowing the directory tree.
- Only a `use` in the file itself can hide a namespace. Today a module added elsewhere can put a whole tree at the root out of reach.
- A program takes a module only where a name names it. A forgotten `use` takes no module, runs no binding and makes no cycle.
- Removing a module never makes a name in another file too long.
- A single file can move without its references to other modules changing their meaning.
- §4.2, the resolver and the build's check of what is current all get smaller.

**Cons**

- It breaks source: 62 of the 151 modules counted need a change.
- Modules that work closely together say so in `use` lines, or in one segment more at each name, where a short sibling name was enough.
- Moving or renaming a whole family of modules means editing the `use`s between them.
- One case changes meaning silently on upgrade, a nearer module and a root module of one name (*Compatibility*).
- Two `use`s together can leave a namespace out of reach, until one of them is dropped.
- A forgotten `use` stays at the head of its file, and nothing reports it.
- A module that a program took only through a `use` is no longer taken (*Compatibility*).
- A file with one `use` under another may write a name in three forms, and only the style guide asks for one.
- Under a `use` of a module with a standard name, `List.map` is not the standard library's, and only the head of the file says so.
- It does not protect against a program's root module that hides a library's (*What it does not promise*).
- No program we know of has met the silent change. The refused name has been met: `tools/site/code.ern` was renamed for it on 2026-11-09.

## Why: the five principles

1. **Least surprise** decides rule 7. A reader who knows that a file is a namespace predicts that `shop/supervisor.ern` provides `Shop.Supervisor` and takes nothing away. It agrees with rules 1 and 2. §0 lets it override where a rule makes code mean something other than its reader predicts. Where a rule only asks for a line more, it does not override. Outward lookup does the first, and this proposal does the second.
2. **One way, one job** decides rules 1 and 2. Outward lookup and `use` both shorten a name, and §0 allows no two concepts that overlap. Rule 3 goes against it in one place: a file may write a third form of a name.
3. **Nothing invisible** decides rule 8. Every short name has its `use` at the head of the file, and a module is taken into a program at a name that names it, no longer by a `use` alone. An unused `use` then does nothing. The compiler accepts what the text shows only unused, so the `use` stays accepted, as an unused binding and an unused private function are. `use Io` stays refused, since it can shorten nothing whatever the file writes.
4. **Simple to parse.** The grammar does not change.
5. **Small** decides rule 3 and agrees with the rest. The outward search, the nearer namespace, the shortest resolving form and the names taken at depth go, and no concept comes in. A program that does not use `Supervisor` pays nothing for it below the root.

**The host.** A module of the host has one name, written whole, and the order of the code path decides which file provides it. Rules 1 and 2 are the host's own, and so is what this proposal does not promise.

## What it costs

**More `use` lines, or longer names.** Counted from the compiled forms of Ernest and six projects, 151 modules:

| | Modules that need a change | New `use` lines |
|---|---|---|
| Shell | 10 | 17 |
| Tools and site generator | 13 | 64 |
| ernest-httpd | 10 | 41 |
| ernest-libsodium | 29 | 36 |
| ernest-http, ernest-epx, ernest-matrix, ernest-template, the standard library and the toolchain's libraries | 0 | 0 |
| **Total** | **62** | **158** |

Three of the 62 need no new `use`: two modules of the shell have only a target to write from the root, and one of ernest-httpd's names its own declaration by a short form. Doc examples, test fixtures and the guide's programs are not counted.

The table counts a `use` for every short name that stands today, and by that count the largest module, `Site`, opens with 14. The migration writes a `use` only for a module named at more than one site, as `guide/style.md` asks, and writes the other names whole. `Site` then opens with 10 `use`s and names four siblings whole.

**Moving a family of modules is dearer.** When ernest-httpd moved 13 modules under `ernest_httpd/`, no reference between them had to change. Under this proposal each would, and the compiler would report each one. Moving a single file gets easier, since its references to other modules keep their meaning.

## Compatibility

The change breaks source, and it does so loudly.

- **What breaks.** A module that names a sibling, a child, a parent or itself by a short qualified name. A `use` whose target is not written from the root, of which the shell has four.
- **What does not.** A program whose modules all stand at the root. Code that calls a package by its whole name or through a `use` written from the root, which is how a package's callers write today. Rule 7 breaks nothing, since it only accepts more.
- **Compiled forms.** Nothing new. A new release already has every module built again, and nodes of two minor releases already do not connect. Hashes are made from whole names, so none moves for this reason.

**Two cases are silent.** If a program has both a nearer module and a root module of one name, a short name moves from the nearer to the root. With `acme/json.ern`, `Json.parse` in `acme/app.ern` would become the library's. No name in the 151 modules is in this case.

A module that a program took only through a `use`, with no name of that module written anywhere, is no longer taken, and its top-level bindings no longer run (rule 8). In the tracked sources of Ernest and the six projects, every `use` has its last segment written somewhere in its file. A `use` of a module whose names are all written under a deeper module is not found that way, and the script lists each.

**Migration.** The `.erc` files already record what each name and each `use`'s target resolves to. A one-off script can therefore write the `use`s and the whole names for the repository, and list any name or `use` in a silent case. A migration job in `ern` is not needed. `CHANGES.md` names the two silent cases for everyone else.

The projects are not the script's to write, since an application's sources are its own session's (`docs/clean_room.md`). ernest-httpd and ernest-libsodium add their `use` lines by the compiler's helps, against an archive of the release, as a stranger would. That tests the helps on 41 lines and 36. No name of theirs is in the first silent case.

**Verification.** A build that succeeds does not show that the meaning was kept, since two declarations may have one type. So the script compares two things, before and after.

- **What each name names.** It resolves the module's qualified names under the old rules and the new, and compares the whole names one by one, in source order. The target of each `use` that stood there before must be the same too.
- **What the program is.** Each definition's hash and each module's interface hash must be equal. They are made from whole names, and hold neither the spelling nor the lines (Appendix H).

The migration fails at the first difference. The build that changes the rule must leave the canonical form's version alone, or the hashes cannot be compared.

Neither comparison is enough alone. An alias is its expansion (§3.12), so a name that moves from one alias to another of the same type keeps every hash. The first comparison sees only the qualified names, and the hashes hold everything else in a definition.

What a `.erc` records is not enough for the first comparison. It is one list for the module, so two names that changed places leave it as it was. Each of these cases was tried on a small program with `ern` 0.18.0-dev.

Doc examples have no hash, so the runs that test them check them. Neither comparison becomes part of the toolchain.

This is a change to the language, so it needs a minor release.

## What it does not promise

The namespace is fixed by the file. The module that provides the namespace is fixed by the order of the roots.

A program's `base64.ern` at the root still hides the library `Base64`. Adding it silently changed what `Base64.encode` ran, in the same test as above. Removing it goes back to the library's. That is §11.1's and §11.2's subject, and it stays.

Taking the libraries' names at the root, as `io.ern` is taken, was weighed again. On 2026-12-24 two reasons stood against it, and rule 7 removes the first, that a taken name was refused at every depth. The second stands: a library costs a program that does not use it nothing (principle 5), and each new library would break every program that holds its name at the root. Taking the names would not end the hiding either, since a module of a plain load path root is hidden in the same way. The host has the same split: `kernel` and `stdlib` are sticky, and any other module may be shadowed.

The hiding here is also the weaker case. The hiding file stands at the root of the program's own tree, a reader who knows that the source root stands first predicts the program's module, and the build already refuses where the program's reach depends on the hidden library.

## What it closes

**A known issue.** An incremental build can today pass where a fresh one refuses a name for its form. No name is refused for a form that depends on the tree any more.

## Alternatives

**Keep the outward lookup, and refuse a name that two namespaces hold.** This ends the silent change and needs no new `use`. But a new library module could then break a program on upgrade: a library `Session` would refuse ernest-httpd's own `Session`. It also adds a rule where this proposal removes several.

**Write only `use` targets from the root.** This mends the second case in the table and leaves the first.

**A spelling for the writer's own family**, as Python's `.` and Rust's `super`. It would keep a family cheap to move. It is a second spelling and a change to the grammar (principles 2 and 4), and a spelling for the root was refused on the same ground on 2026-11-09.

**A name of the writer's choosing**, `use Acme.Shop.Price as P`. Go, Elixir, Gleam, Haskell, Python, Rust and OCaml all have the like, and it mends a collision in one line. But a short name is then no longer an ending of a whole name. One module reads `P` in one file and `Pricing` in another, and a search for `Price.` no longer finds every site (principle 3). Every collision already has an answer in true segments: the module is named through its parent, or written whole. The form is refused today with a help that names the last segment, and adding it later would break no source.

**Refuse an unused `use`**, as Go refuses an unused import. The head of a file would then list only what the file shortens, and the build would need no record of a `use`'s target. But under rule 8 an unused `use` does nothing, and principle 3 accepts what the text shows only unused. The reason given for an unused private function on 2026-11-23 holds here: a refusal would stop a file whose `use` is written before its first name, or whose last name under the `use` is commented out. The refusal would also need an exception at the prompt, and a rule for the doc example of a private declaration, which `ern build` does not read.

**Keep the shortest form, counted from the file's own `use`s.** It no longer depends on the tree, and it keeps one short spelling of a name in a file. But it keeps a definition, an error code and a help for one case, a `use` under another. Adding a `use` would then refuse names that were right before it. No language that §0's reader knows refuses a longer form that resolves.

**Refuse a `use` of a module with a taken name.** `Io.` and `List.` would then mean the language's in every file. It costs a rule, and a new standard `Session` would break each file with `use Shop.Session`. A module may already declare a name that the prelude has, and a `use` already stands beside a type of its name.

**Leave it.** Short sibling names are pleasant to write, and no program we know of has met the silent change. Against that, `use` stays a second mechanism for one job, common names stay refused at every depth, and a `use`'s target still changes with the tree.

## What changes where

- **Report:**
  - §4.2, its **Taken namespaces** among it, and §5.6's namespace after `..` with its example.
  - §11.1: the sentence on what a `use` makes a module depend on; what the `.erc` records of names, which becomes each `use`'s target alone; the list of when a module is recompiled, whose two cases of names become one, a `use`'s target that would now be refused; and the refusal of a taken segment, with its text and its example `app/io.ern`.
  - §11.2: the two sentences on where a qualified name in a doc example resolves, which become one.
  - §11.5: the helps for a first segment found nowhere, for an unknown type and for a refused `use`, and the code that a diagnostic writes.
  - The shell's **Printing** and **Scope**. The prompt already resolves a name at the root under the session's `use`s, so these lose only the shortest form and the session's place under the root.
  - Appendix F's *qualified name*, *shortest resolving form* and *taken namespace*.
  - Appendix I's `overqualified-name`, which is then left for `Prelude.` alone, and `use-shortens-nothing`, left for a target of one segment.
  - Appendix E.1's sentence on where `Io.show`'s text reads back as code stands as it is.
- **Guide:** §7.1 and `style.md`, which gains the line that a name under a `use` takes the shortest form the `use`s give.
- **Design and reference:** `design/shell.md`, `architecture.md`, `code_glossary.md`, `diagnostics.md` and `known_issues.md`.
- **Not `soundness.md`:** names resolve before types.

The changed sentences of §4.2 get one cold reading before any code is written.
