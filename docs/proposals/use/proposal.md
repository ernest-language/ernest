# Absolute namespaces

A qualified name means what its own file says it means. It is written whole, from the root, or through a `use`. No other file can change which namespace it names.

This replaces the outward lookup of report §4.2 and its shortest resolving form.

## The problem

A name's meaning depends on which other modules exist. Given:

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

So today no spelling pins a name against a nearer module.

The spelling depends on the tree too. With both `price.ern` files, `page.ern` reaches the farther one as `Shop.Price.format`. Remove `web/price.ern`, and that name is refused as longer than its shortest form, though it still names the same function.

## The rules

1. **Lookup.** The first segment of a qualified name is looked up among the last segments of the module's `use`s. If none gives it, it names a namespace at the root. The segments after it descend from there.
2. **Targets.** A `use`'s target is written whole, from the root. The module's other `use`s do not affect it.
3. **Forms.** A name is written whole or through a `use`. No form is refused for its length.
4. **A module's own names.** A module writes its own declaration plain wherever no binding hides the plain name. Written qualified, it follows the same rules as a name of any other module, and so does a namespace after `..`. In `shop/order.ern`, `..Order` therefore becomes `..Shop.Order`, or stays under `use Shop.Order`.
5. **Refused `use`s.** Two `use`s of one last segment are an error, as today. So is a target of one segment, `use Io`, which shortens nothing. A `use` of the module's own namespace is accepted, though today it is refused. It has an effect: under `use Epx.Window` in `epx/window.ern`, `Window` alone names the type that `epx.ern` exports.
6. **Hiding.** A `use` hides the root namespace of its last segment. Under `use Acme.Lib`, `Lib.Box.seal` is `Acme.Lib.Box.seal`. The root's `Lib.Box` is still reached by `use Lib.Box`, since targets ignore the other `use`s, unless another `use` already gives `Box`. Where the `use`s of a module leave a namespace out of reach, the writer drops one of them and writes its names whole.

These stay as they are:

- the grammar;
- unqualified names, visibility, type members and `Prelude.`;
- the type that a `use` reaches, and a directory as a target;
- the namespaces that are taken, at every depth;
- which root provides a module when several hold it (§11.1, §11.2).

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

The help is given where one module has that last segment. Where several do, it lists them. Where another `use` already gives the segment, the help writes the whole name. The compiler searches the tree for this only after an error.

Code that a diagnostic or the shell writes takes the shortest form that the `use`s in force give, or else the whole name. It takes only a form that resolves to the declaration meant. Under `use Acme.Lib` and `use Other.Box`, no form reaches the root's `Lib.Box.seal`, and a help then names a `use` to drop. A type that is only printed, and not advised, is printed as it is today.

## Pros and cons

**Pros**

- Adding a module can no longer change, without a word, which namespace a name in another file means.
- A reader finds what a name means in the file itself, without knowing the directory tree.
- Only a `use` in the file itself can hide a namespace. Today a module added elsewhere can put a whole tree at the root out of reach.
- There is one way to shorten a name, `use`, where there are two today.
- Removing a module never makes a name in another file too long.
- A single file can move without its references to other modules changing their meaning.
- §4.2, the resolver and the build's check of what is current all get smaller.

**Cons**

- It breaks source: 62 of the 151 modules counted need a change, 158 new `use` lines in all.
- Modules that work closely together say so in `use` lines, up to 14 in one file, where a short sibling name was enough.
- Moving or renaming a whole family of modules means editing the `use`s between them.
- One case changes meaning silently on upgrade, a nearer module and a root module of one name (*Compatibility*).
- Two `use`s together can leave a namespace out of reach, until one of them is dropped.
- It does not protect against a program's root module that hides a library's (*What it does not promise*).
- No program we know of has met the problem it solves.

## Why: the five principles

1. **Least surprise** decides. §0 lets it override where a rule makes code mean something other than its reader predicts. Where a rule only asks for a line more, it does not override. Outward lookup does the first, and this proposal does the second.
2. **One way, one job.** Outward lookup was taken on 2026-11-09 to shorten long names. `use` came on 2026-12-20 and does the same job. One of them is enough.
3. **Nothing invisible.** Every short name has its `use` at the head of the file.
4. **Simple to parse.** The grammar does not change.
5. **Small.** The outward search and the shortest resolving form go, and so do the rules about which of two namespaces is nearer and about a module's own names written qualified.

## What it costs

**More `use` lines.** Counted from the compiled forms of Ernest and six projects, 151 modules:

| | Modules that need a change | New `use` lines |
|---|---|---|
| Shell | 10 | 17 |
| Tools and site generator | 13 | 64 |
| ernest-httpd | 10 | 41 |
| ernest-libsodium | 29 | 36 |
| ernest-http, ernest-epx, ernest-matrix, ernest-template, the standard library and the toolchain's libraries | 0 | 0 |
| **Total** | **62** | **158** |

Three of the 62 need no new `use`: two modules of the shell have only a target to write from the root, and one of ernest-httpd's names its own declaration by a short form. The largest module, `Site`, would open with 14 `use`s. A name used once can be written whole instead. Doc examples, test fixtures and the guide's programs are not counted.

**Moving a family of modules is dearer.** When ernest-httpd moved 13 modules under `ernest_httpd/`, no reference between them had to change. Under this proposal each would, and the compiler would report each one. Moving a single file gets easier, since its references to other modules keep their meaning.

## Compatibility

The change breaks source, and it does so loudly.

- **What breaks.** A module that names a sibling, a child, a parent or itself by a short qualified name. A `use` whose target is not written from the root, of which the shell has four.
- **What does not.** A program whose modules all stand at the root. Code that calls a package by its whole name or through a `use` written from the root, which is how a package's callers write today.
- **Compiled forms.** Nothing new. A new release already has every module built again, and nodes of two minor releases already do not connect. Hashes are made from whole names, so none moves for this reason.

**One case is silent.** If a program has both a nearer module and a root module of one name, a short name moves from the nearer to the root. With `acme/json.ern`, `Json.parse` in `acme/app.ern` would become the library's. No name in the 151 modules is in this case.

**Migration.** The `.erc` files already record what each name and each `use`'s target resolves to. A one-off script can therefore write the `use`s for the repository and the projects, and list any name in the silent case. A migration job in `ern` is not needed. `CHANGES.md` names the silent case for everyone else.

**Verification.** A build that succeeds does not show that the meaning was kept, since two declarations may have one type. So the script compares two things, before and after.

- **What each name names.** It resolves the module's qualified names under the old rules and the new, and compares the whole names one by one, in source order. The target of each `use` that stood there before must be the same too.
- **What the program is.** Each definition's hash and each module's interface hash must be equal. They are made from whole names, and hold neither the spelling nor the lines (Appendix H).

The migration fails at the first difference. The build that changes the rule must leave the canonical form's version alone, or the hashes cannot be compared.

Neither comparison is enough alone. An alias is its expansion (§3.12), so a name that moves from one alias to another of the same type keeps every hash. The first comparison sees only the qualified names, and the hashes hold everything else in a definition.

What a `.erc` records is not enough for the first comparison. It is one list for the module, so two names that changed places leave it as it was. Each of these cases was tried on a small program with `ern` 0.18.0-dev.

Doc examples have no hash, so the runs that test them check them. Neither comparison becomes part of the toolchain.

This is a change to the language, so it needs a minor release.

## What it does not promise

The namespace is fixed by the file. The module that provides the namespace is not.

A program's `base64.ern` at the root still hides the library `Base64`. Adding it silently changed what `Base64.encode` ran, in the same test as above. Removing it goes back to the library's. That is the order of the roots, §11.1's and §11.2's subject, and a separate question.

## What becomes possible

- **A known issue closes.** An incremental build can today pass where a fresh one refuses a name for its form. No name is refused for a form that depends on the tree any more.
- **Taken names could shrink.** `acme/code.ern` is refused today because it would hide the standard `Code` from its family. Without outward lookup only a `use` could hide it. This proposal leaves the rule alone, and the question can be asked afterwards.

## Alternatives

**Keep the outward lookup, and refuse a name that two namespaces hold.** This ends the silent change and needs no new `use`. But a new library module could then break a program on upgrade: a library `Session` would refuse ernest-httpd's own `Session`. It also adds a rule where this proposal removes several.

**Write only `use` targets from the root.** This mends the second case in the table and leaves the first.

**Leave it.** No program we know of has met the silent change, and short sibling names are pleasant to write. Against that, the change gives no sign when it comes, and mending it costs more with every program written.

## What changes where

- **Report:** §4.2; §5.6's namespace after `..` and its example; §11.1's list of when a module is recompiled; §11.2; §11.5's helps; the shell's **Printing** and **Scope**; Appendix F's *qualified name* and *shortest resolving form*; Appendix I's `overqualified-name`, which is then left for `Prelude.` alone, and `use-shortens-nothing`.
- **Guide:** §7.1 and `style.md`.
- **Design and reference:** `design/shell.md`, `architecture.md`, `code_glossary.md`, `diagnostics.md` and `known_issues.md`.
- **Not `soundness.md`:** names resolve before types.

The changed sentences of §4.2 get one cold reading before any code is written.
