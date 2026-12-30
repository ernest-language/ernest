# A hole takes an expression

A hole holds any expression: `"took \{micros / 1000} ms"`. The string around it still ends at its next `"`. So that a string can stand in a hole, a string is written between either quote, `'foo'` or `"foo"`, and a character is written `$a`:

```text
"\{count} rows:\n\{String.join(rows, '\n')}"
```

This replaces §2.5's hole, which holds the name of a value or a field selected from one, and §2.5's character literal, `'a'`. It answers entry 386 of [`language_feedback.md`](../../language_feedback.md). The form was asked for as a proposal on 2026-12-30. That it enters is not decided, and *What waits for the user* lists what is decided and what is open.

## The problem

**A value that is no name needs a `let`, and the `let` needs a name.** `"took \{micros / 1000} ms"` is refused today, so the line before it binds the value. Often the name says nothing that the expression does not:

```ernest
fn unreached(statuses : List(Process.Status)) : Result = {
    let shown = Io.show(statuses);
    Failed("got \{shown}")
}
```

The function is a block only to hold `shown`. About 177 `let`s in Ernest's own sources are read once, in a hole (*What it costs* has the count). `let errorText = Io.errorText(error)` alone took a log entry, a glossary entry, a sweep of 24 sites and a style test to give its name one spelling.

Some of those names help, as `wanted` does in `examples/services.ern`:

```ernest
let wanted = -by;
fault("\{key}: cannot take \{wanted} of \{held}")
```

A `let` stays wherever its writer wants the name. The proposal removes only the `let` that the hole forces.

**A line of text has three spellings, and what it joins decides which.** The style guide writes a name in a hole, binds any other value beside a name first, and leaves a call alone joined to a literal as a `<>` chain. So two messages of one shape are written two ways:

```ernest
"cannot start a busy loop: " <> Io.errorText(error)
```

```ernest
let errorText = Io.errorText(error);
"cannot read \{path}: \{errorText}"
```

Two of the projects' rewrites asked about this on 2026-12-01, and the answer was that a hole holds no call.

**Readers write the expression first.** Eleven readers of the review of 2026-12-05 met the refusal, and so did three readers of 0.17.2's release review, one at about twenty sites.

**An expression often holds a string.** About 100 of the values that would go into a hole hold a string between double quotes, `String.join(fields, ", ")`, and a `"` in a hole would end the string around it.

## The rules

### A string and a character

1. **Either quote.** A string is written between double quotes or between single quotes, and the two are one literal: `'foo'` is `"foo"`, with the same escapes, the same holes and the same hash. The other quote stands in it bare: `'say "hi"'`, `"don't"`.

   ```
   string = '"' { character | escape } '"' | "'" { character | escape } "'" | "`" { rawchar } "`" .
   ```

2. **A character** is written with `$` before it, as Erlang writes one: `$a`, `$\n`, `$\u{1F600}`. What stood between the quotes of `'a'` stands after the `$`, so a space is `$ `, and the escapes are the string's. A quote needs no escape, `$'` and `$"`, and takes one as before, `$\'` and `$\"`.

   ```
   char = "$" ( character | escape ) .
   ```

   A letter or a digit directly after a character literal is an error, `$ab`, as one after a number is.

3. **`Io.show`** writes a `Char` as its literal is written, `$a` (Appendix E.1).

### A hole

4. **The hole.** A hole holds one expression (§5), typed and evaluated as it would be outside the string.

   ```
   hole = '\{' Expr '}' .
   ```

5. **The string's end.** A string ends at the first quote of its own kind that is no escape, as it does today. So a hole holds no string of the quote around it.
6. **A string in a hole** takes the other quote: `"fields: \{String.join(fields, ', ')}"`. It is a string as any other, with its escapes, `'\n'`. Where it holds a hole of its own, that hole can take neither quote, so an interpolation stands in a hole of another and no deeper.
7. **A quote in a hole.** The quote of a string around a hole stands in the hole only as its escape: in a string of the other quote, `'say \"hi\"'`, and in a character literal, `$\"`. A raw string in a hole keeps a `\` as it keeps one anywhere, so it holds that quote only behind a `\` that it keeps.
8. **One line, no comment.** A hole holds no line break, as the string around it holds none, and no comment.
9. **Braces.** A `{` in a hole is closed by its own `}`, and the hole ends at the next `}` after that. A `}` in a string or a character literal closes nothing.
10. **Types.** A hole takes the six types it takes today, a `String`, a `Char`, an `Int`, a `Float`, a `Bool` and a `Path`. A hole whose type nothing fixes stays an error.
11. **Evaluation.** An interpolation is still the `<>` chain of Appendix H, each hole one operand. Its holes are evaluated left to right, each once.
12. **Where no hole stands.** A pattern, a `receive` guard and a foreign declaration's string take no hole, as today. A raw string holds none.
13. **The tools.** `ern format` writes a hole, and a string's quotes, as they were written. The Emacs mode and the site color an interpolation as a string, whole. The shell's bracket matching moves nothing in one.

These stay as they are: the spelling `\{`, the raw string, the seven escapes, the closed list of types, no format in a hole, and no default type.

## Examples

Each line below is refused today and is a program under the rules:

```text
"took \{micros / 1000} ms"
"cannot read \{path}: \{Io.errorText(error)}"
"got \{Io.show(statuses)}"
"\{key}: cannot take \{-by} of \{held}"
"\{count} \{if count == 1 then 'row' else 'rows'}"
"fields: \{String.join(fields, ', ')}"
"\{count} rows:\n\{String.join(rows, '\n')}"
"quoted: \{String.join(List.map(fields, quoted), '\"')}"
```

A character in a `match`, before and after:

```text
match char { '{' -> open(rest) | '"' -> text(rest) | ' ' -> skip(rest) | _ -> other(char, rest) }
match char { ${ -> open(rest) | $" -> text(rest) | $  -> skip(rest) | _ -> other(char, rest) }
```

These are refused:

```text
"\{String.join(rows, "\n")}"       the string ends at the second `"`
"\{f('say "hi"')}"                 the string ends at the `"` before hi
```

The language takes a block, a `match`, a `receive` and an interpolation in a hole, and the style guide binds each first (*The style guide*):

```text
"first: \{match rows { [] -> 'none' | row :: _ -> row }}"
"names: \{String.join(List.map(names, fn(name) = '<\{name}>'), ' ')}"
```

## Errors

The table has each text and help that changes or is new. An error in a hole is reported inside the string. The code `malformed-hole` holds the first two rows.

| Where | Text | Help |
|---|---|---|
| a hole that is empty, or that a quote of its string or the line's end meets before its `}` | ``\{` needs an expression followed by `}` `` | ``a string in a hole takes the other quote, `'...'` in `"..."`; a raw string takes `\{` as written`` |
| a comment in a hole | `a hole holds no comment` | none |
| a hole of another type that holds a name or a field | as today, `` `\{items}` needs a String, a Char, an Int, a Float, a Bool or a Path, and items is a List(Int)`` | ``write `\{Io.show(items)}` ``, or the type's `toString` where it has one |
| a hole of another type that holds any other expression | `a hole needs a String, a Char, an Int, a Float, a Bool or a Path, and this one holds a List(Int)` | ``write `\{Io.show(...)}` ``, as §11.5 writes a call on an expression that is no name |
| a `\` in a hole, outside a string and a character literal | as today outside a string, ``illegal character `\` `` | `a raw string, between backticks, takes a backslash as written` |
| a string of one character where a `Char` is wanted, `Char.isDigit('7')` | the mismatch as today | ``a character is written `$7` `` |
| a `$` that no character follows | `` `$` needs a character after it`` | none |
| a letter or a digit directly after a character literal, `$ab` | as a number's, `` `b` cannot follow a character literal directly`` | none |

The first row serves three slips with one text: a `}` forgotten, a string of the same quote written in a hole, and a pattern such as `"a\{3\}"` meant as text. The lexer cannot tell the first two apart, since both end at a quote with the hole open, so the help names both ways out. The fifth row is the third slip's, once its `\{3` reads as a hole.

Any other error in a hole is the one its expression would have outside a string: `"\{count +}"` is the parser's and `"\{count + name}"` the checker's, each at its own column. A reserved word in a hole no longer needs a case of its own.

A hole at a type variable of the signature keeps its text, and its help becomes ``under `needs a.show`, write `\{Io.show(value)}` ``.

## The style guide

These sentences change in `guide/style.md`, and the style test holds each.

- **A chain of `<>` that holds a string between double quotes is one interpolation**, each other value in a hole. `"cannot start a busy loop: \{Io.errorText(error)}"`, not `"cannot start a busy loop: " <> Io.errorText(error)`. This reverses *A Call Alone Joined to a Literal Stays a Chain*, whose reason was that a hole holds no call. Decided on 2026-12-30.
- **A string is written between double quotes, and between single quotes only in a hole.**
- **A block, a `match`, a `receive` and an interpolation are bound first**, and so is a value too long for its line. The test reports a `{` and a `\{` in a hole. *Never a Mixed Line* stands, so no line joins an interpolation to a value by `<>`.
- **A value of the five types stands bare**, `\{count}` and not `\{Int.toString(count)}`, and an interpolation holds text beside its holes, both as today.

After this `<>` joins two values, `first <> last`, and the strings of a text too long for its line.

One sentence is advice that no test can hold: a `let` read once, in a hole, is written in the hole, unless its name says what its expression does not. The `errorText` entry of the glossary stays for the sites that still bind it.

## Pros and cons

**Pros**

- A value is written where it is read. No name is invented only to carry a value to the next line.
- A function that is a block only for such a `let` is one expression again.
- A line of text has one spelling, the interpolation, where it has three today.
- A hole takes what every other place of a value takes, so a reader writes it right the first time.
- A string in a hole is a string, with its escapes. Only the string of the same quote is refused there.
- A character literal holds no quote, so it stands in any hole as it stands anywhere, and Ernest's most common reader knows `$a` from Erlang.
- A help for a hole of another type writes the fix in the hole, where today it writes a `let`.
- A string's end is found as today, by its own quote. `ern format`, the site and the shell's bracket matching do not change.

**Cons**

- A string can now call, fault, send and receive. Today an interpolation computes nothing.
- A string has two spellings everywhere, and only the style guide says which stands where. A program outside Ernest's own may mix them.
- It breaks every program that holds a character literal. One case is silent (*Compatibility*).
- To the reader who knows Erlang, `'foo'` is an atom, and to the one who knows OCaml, `'a'` is a character.
- `$ `, a space, ends in a character that cannot be seen, and `$)` and `$"` hold a bracket and a quote that close and open nothing.
- `Json.errorText` shows a `Char` to a program's user, and would read `unexpected $< at line 1` unless it writes the character another way (*What changes where*).
- `ern format` does not lay out a hole. `\{a+b}` and `\{a + b}` both stand, and a field given by its own name in a hole is not written as a pun.
- The editor and the site color a call in a hole as text.
- A line cannot break inside a hole, so a long expression in one makes a long line, or is bound first.
- One error text serves three slips (*Errors*).
- A `let` with a hole is still a second spelling of a hole with an expression, and only the style guide's advice chooses between them.
- The sweep is large (*What it costs*), and each project's session does its own.

## Why: the five principles

1. **Least surprise** decides rule 4. The reader knows Ernest first, and in Ernest a place for a value takes an expression: an argument, an operand, a field's value, a list's item. The hole is the place that takes a name alone, and the readers of two reviews wrote the expression there (*The problem*). Rule 5 only refuses what that reader predicts, so §0 leaves it to principles 2 to 5, and the report states it.

   The character literal has no form that §0's reader predicts, since Standard ML writes `#"a"` and OCaml `'a'`, and where the two differ the reader predicts neither. `$a` is Erlang's. `#"a"` was set aside: `#` opens a tuple in Ernest and would then mark two things.

2. **One way, one job.** The hole with an expression enters by principle 2's second case: the reader of principle 1 predicts it. The second quote enters by the third case, since it promises what the first cannot, a string in a hole of a string. The third case does not reach a `'foo'` written outside a hole, where the second quote promises nothing. Refusing it there would be a rule by the place and a literal that only a hole takes. The user's word of 2026-12-30 is that principle 2 gives way here, as JavaScript and Python have it, and the style guide leaves one spelling to a place.
3. **Nothing invisible** is where the form costs. An interpolation of today calls nothing, so its reader can pass over it as text. Under rule 4 it may hold a call that faults or a function that receives. The letter of the principle is kept: the call stands at the line where it happens, and a `receive` is in the type of the function around it. What goes is the promise that a string is inert.
4. **Simple to parse** decides rules 5 to 9. A string ends at its own quote, so every tool that finds a string's end finds it as today. The lexer reads a string in a hole as it reads any string, one interpolation deep, and counts open braces. A character literal is `$` and what follows it. The parser reads a hole's tokens as `Expr`, by first-token dispatch.
5. **Small.** No concept, primitive or reserved word comes in. A string gains a quote, the character literal changes its form, and the hole's limit to a name goes. A program that writes no hole pays nothing for one. The counts in this proposal measure the sweep and are no reason for the rule.

## What it costs

**The sweep.** Counted on 2026-12-30 over the 200 tracked `.ern` files, a line at a time, by a script of the session's and not by the style test. The figures are rough.

| | Count |
|---|---|
| character literals | 413, in 26 files |
| of them, in the shell's editor and in `Json` | 192 and 54 |
| of them, an escape, a space, and a quote or a backtick | 110, 19 and 14 |
| strings between double quotes | 7,323 |
| `let`s read once, in a hole | 177 |
| of them, `errorText` | 28 |
| of them, an expression that holds a string between double quotes | 37 |
| chains of `<>` that join a string between double quotes to a value | 246, in 52 files |
| values in those chains | 300 |
| of them, `Io.show(...)` | 106 |
| of them, an expression that holds a string between double quotes | 62 |

Each character literal is rewritten by a script, from the lexer's tokens. Each chain becomes one interpolation. Each of the 177 `let`s is read by the sweep and judged: most go into the hole, and one whose name helps stays. A string that goes into a hole takes single quotes.

Not counted: the Ernest that the Erlang tests hold in their strings, and the fences of the guide, the report, the tour and *Why*. No script reads those by their tokens, so agents rewrite them.

The projects are rewritten by their own sessions, against an archive of the release, as item 193 asked them on 2026-12-01 ([`clean_room.md`](../../clean_room.md)).

**A rewritten line of text changes its definition's hash**, so a reload after the sweep reads each such definition as changed. A character literal's hash is its value's and does not move.

## Compatibility

**The hole breaks no program.** Every hole of today is an expression under rule 4 and means what it meant.

**The character literal breaks every program that writes one.** `'a'` becomes a `String`, and nearly every site is then refused by its type, with the help that writes `$a`. Where no type decides, the program compiles and means something else: `Io.show('a')` gives `"a"` where it gave `'a'`, and `['a', 'b']` is a `List(String)` until something reads it as a list of `Char`s.

**What `Io.show` writes changes** for a `Char`, so a doc example's `// => 'a'` becomes `// => $a`, and so does any text a program prints through it.

**Compiled forms.** No node is new in the canonical form, and a literal's form is its value, so the version stays and no hash moves for the quote or the `$`.

**Migration.** Ernest's sources are rewritten by a script that reads the lexer's tokens, so no character literal is missed and no apostrophe in a text is taken for one. A project's session follows the compiler's help. `CHANGES.md` names the silent case.

It is a change to the language that breaks source, so it needs a minor release.

## What it reverses

The entry that decides this marks each of these in the log.

- **2026-12-01, *String Interpolation, Admitted*:** "the line stands at the call" goes. Its reason for the line, that a quote in a hole would end the string around it, stands and becomes rule 5.
- **2026-12-01, *A Call Alone Joined to a Literal Stays a Chain*:** reversed. A hole holds a call now.
- **2026-12-02, *The Interpolation Proposal Swept*:** its sentence that principle 3 holds because a hole calls nothing goes.
- **The four drops:** feedback 353 on 2026-12-03, the line of the review on 2026-12-05, issue 59 on 2026-12-06, and entry 376 in *Six Entries of the Language Feedback, Dropped* on 2026-12-27.

The entry of 2026-12-27 gave four reasons. This is what each meets here:

| The reason of 2026-12-27 | Here |
|---|---|
| each form only shortens, since a `let` and a hole break no string | true of principle 2's first case, and the second case admits the form |
| any expression needs a lexer that keeps a stack, which the formatter, the Emacs mode and the shell would follow | rule 5 has a string end at its own quote, as today; the formatter and the shell do not change, and the Emacs mode changes for the second quote and `$a` alone |
| a string could fault, send or receive | it stands, and is the first of the cons |
| the reader of principle 1 knows no language that has a hole | that reader knows Ernest first, which has one |

That entry also found that no language stands at a call without literals, and that the choice is between today's line and any expression. This proposal takes the second.

No entry of the log decides the character literal's form or the string's quote. *Never a Mixed Line*, *A Hole Fixes No Type, Said Once*, *An Error's Words Are `errorText`* and the two entries on the formatter stand.

## Alternatives

**Leave it.** The hole computes nothing, and a string stays inert. The `let`s stay, with their names, and a line of text keeps three spellings.

**A call alone, or operators alone.** Each is a step with no reason for where it stops. Rust's proposal to admit a field was asked at once why not a call, and Roc began restricted and took any expression in 2023.

**A raw string in a hole, and no second quote.** This was the proposal's first form: ``"fields: \{String.join(fields, `, `)}"``. It breaks no program and adds no spelling. But a raw string has no escapes, so `String.join(rows, "\n")` cannot stand in a hole, and `` `\n` `` written there is a backslash and an `n` with nothing said. About 16 of the values the sweep touches hold a string with an escape, and about 100 hold a string that would stand between backticks.

**Any expression, strings of the same quote among them**, as Swift, Kotlin and Python 3.12 have it. `"\{String.join(rows, "\n")}"` would then be a program. The lexer must keep a stack of open strings and holes, and the Emacs mode, the site, the shell and every other tool that finds a string's end must follow it (principle 4). F# refuses a string of the same quote in a hole of its single-line interpolated string, and Swift before 2.1 and Python before 3.12 had the like limit. The limit can be lifted later, and lifting it breaks no program.

**Another form for the character literal.**

| Form | Whose | Set aside because |
|---|---|---|
| `#"a"` | Standard ML | `#` opens a tuple, `#(1, 2)`, and would mark two things; it holds a quote, so in a hole it would follow the string's rule |
| `?a` | Elixir | it has what `$a` has, and fewer of Ernest's readers know it |
| `'a'`, with `'foo'` a string too | none | one literal of two types, where §2.5 has no overloaded literal |

**No brace in a hole.** The hole would end at its first `}`, the lexer would count nothing, and no `match` would stand in a line of text. It is a limit with taste for its only reason, where rule 5 has principle 4. The style guide binds the forms first, and the test holds that for Ernest's own code.

**No hole in a string in a hole.** The lexer would read a string to a depth of one. It is a rule more, and the two quotes already bound the depth.

**A wider list of types**, since a hole can now write `\{Io.show(items)}`. Nothing in this proposal needs it, and the list widens later without a break.

**`ern format` lays out a hole.** The layout runs a block, a `match` and a `receive` over lines however short (§11.6), and a hole holds no line break. A hole would need a second layout, on one line, for every form. Written as it stands, an interpolation stays the one token it is today.

**`ern format` writes the quotes**, `"` outside a hole. The value and the hash stay, as they do for the pun. But `'say "hi"'` would become `"say \"hi\""`, where §11.6 has a literal keep its spelling. The style guide holds the rule in its place.

**A hole colored as code** in the Emacs mode and on the site. It would show that a hole computes. The site reads the compiler's tokens and could do it, and the Emacs mode would need a matcher that counts braces inside a string. It can come later and breaks nothing.

## What changes where

- **Report:**
  - §2.5: the grammar's `string`, `char` and `hole`; the sentence on a `character`, whose enclosing quote is the string's own; and the paragraph on the hole, which gains rules 5 to 9.
  - §2.1: the sentence on a character that begins no token, which holds in a hole too.
  - §4.8: a hole is resolved against its expression's type.
  - §5.1: an interpolation evaluates its holes left to right.
  - §11.5: the texts and helps of *Errors*, and the sentence on a reserved word in a hole, which goes.
  - §11.6: one sentence, that a hole and a string's quotes are written as they were written.
  - Appendix E.1: what `Io.show` writes of a `Char`.
  - Appendix G.6: `Json.errorText` writes a character as `Io.show` writes a `Char`, `unexpected '<'`, and needs another form for a reader who is no programmer (*What waits for the user*). No other message of the report shows a `Char`.
  - Every example in the report that writes a character literal.
  - Appendix F's *hole*, and Appendix H's sentence, where a hole is its expression.
  - Appendix A's `Primary` and Appendix I stand as they are.
- **`docs/soundness.md`:** the line on an interpolation, whose hole is an expression typed as any other. No rule is added.
- **Guide:** the language guide's passages on strings and characters, the style guide's rules and its word *hole*, and the tour.
- **Code:**
  - The lexer: the second quote, `$a`, and a hole's tokens, read to the `}` that closes it.
  - The parser: a hole's tokens are read as `Expr`.
  - The checker: the texts for a hole that holds no name, and the help for a string of one character where a `Char` is wanted.
  - `ern_literal:char_text/1`, by which `Io.show` writes a `Char`.
  - The style test: the chain rule, the quote rule, and a `{` and a `\{` in a hole.
  - The Emacs mode: `'` opens a string, and `$` takes the character after it out of the syntax, where it holds a rule for `'a'` today.
  - `docs/diagnostics.md`, written by `make diagnostics`.
- **Not changed:** the formatter, the emitter, the canonical form, `tools/ern_lexemes.erl` and the shell's reload, which already reads every token of a hole. `tools/clones.ern` keeps an interpolation as one literal, so two lines that differ only in a hole's expression read as one clone.
- **To check in the build:** the shell's completion in a hole. A line that does not parse is completed as an expression (`ern_shell:slot/1`), so a name in a hole is offered. Whether a field after a `.` is offered there was not run.

The changed sentences of §2.5 get one cold reading before any code is written.

## What waits for the user

**Decided, 2026-12-30:**

- The style rule, as recommended: every chain that holds a string between double quotes becomes one interpolation.
- `ern format` writes a hole as written, and the Emacs mode leaves an interpolation a string.
- A string takes either quote, and a character is written `$a`.
- A space is `$ `, as recommended: what stood between the quotes stands after the `$`, with no exception and no new escape.

**Open.** Each is recommended as the proposal has it, and is put one at a time.

1. **`Json.errorText`'s character.** Recommended: the character is written as `Io.show` writes the string of it, `unexpected "<" at line 1, column 1`. The member's name beside it is written so already, `the member "port" named again`, and the sender's controls stay escaped. It is the one message of the report that shows a `Char` to a program's user.
2. **The errors' texts**, the rows of *Errors*.
3. **When.** Recommended for 0.18.0, which already breaks source for absolute namespaces: ernest-httpd and ernest-libsodium rewrite their sources at their first release on it, and would rewrite once and not twice. The cost is the build and the sweep before the release's review.
4. **That it enters.**
