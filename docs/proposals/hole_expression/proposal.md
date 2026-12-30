# A hole takes an expression

A hole holds any expression: `"took \{micros / 1000} ms"`. The string around it still ends at its next `"`. So that a string can stand in a hole, a string is written between either quote, `'foo'` or `"foo"`, and a character is written `$a`:

```text
"\{count} rows:\n\{String.join(rows, '\n')}"
```

This replaces §2.5's hole, which holds the name of a value or a field selected from one, and §2.5's character literal, `'a'`. It answers entry 386 of [`language_feedback.md`](../../language_feedback.md). The form was asked for as a proposal on 2026-12-30 and decided with the user, question by question, the same day. It is item 443 of the plan, in Milestone 1.0.0. *What is decided, and what is next* lists the decisions and what stands before the build.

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

   A `$` with a line break or the input's end after it is an error. A letter, a digit or an `_` directly after a character literal is an error, `$ab`, as one after a number is.

3. **`Io.show`** writes a `Char` as its literal is written, `$a` (Appendix E.1).

### A hole

4. **The hole.** A hole holds one expression (§5), typed and evaluated as it would be outside the string.

   ```
   hole = '\{' Expr '}' .
   ```

5. **The string's end.** A string ends at the first quote of its own kind that is no escape, as it does today. The end is found before the holes are read: a `\` is passed over with the character after it, in a hole as in the text. So a hole holds no string of the quote around it.
6. **A string in a hole** takes the other quote: `"fields: \{String.join(fields, ', ')}"`. It is a string as any other, with its escapes, `'\n'`. Where it holds a hole of its own, a string in that hole can take neither quote and is written between backticks, so an interpolation stands in a hole of another and no deeper.
7. **A quote in a hole.** The quote of a string around a hole stands in the hole only as its escape: in a string of the other quote, `'say \"hi\"'`, and in a character literal, `$\"`. A raw string in a hole keeps a `\` as it keeps one anywhere, so it holds that quote only behind a `\` that it keeps.
8. **One line, no comment.** A hole holds no line break, as the string around it holds none, in a raw string too, and no comment.
9. **Braces.** A `{` in a hole is closed by its own `}`, and the hole ends at the next `}` after that. A `}` in a string, a character literal or an interpolation in the hole closes nothing, since each is one token.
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

The table has each text and help that changes or is new. An error in a hole is reported inside the string, and asks the shell for no more input. The code `malformed-hole` holds the first two rows. `empty-character` stays, for a `$` that no character follows. `multi-character-literal` leaves Appendix I, since `'ab'` is a string, and `letter-after-character` enters for the last row.

| Where | Text | Help |
|---|---|---|
| a hole that is empty, or that a quote of its string or the line's end meets before its `}` | ``\{` needs an expression followed by `}` `` | ``a string in a hole takes the other quote, `'...'` in `"..."`; a raw string takes `\{` as written``, the example by the quote around the hole |
| a comment in a hole | `a hole holds no comment` | none |
| a hole of another type that holds a name or a field | as today, `` `\{items}` needs a String, a Char, an Int, a Float, a Bool or a Path, and items is a List(Int)`` | ``write `\{Io.show(items)}` ``, or the type's `toString` where it has one |
| a hole of another type that holds any other expression | `a hole needs a String, a Char, an Int, a Float, a Bool or a Path, and this one holds a List(Int)` | ``write `\{Io.show(...)}` ``, as §11.5 writes a call on an expression that is no name |
| a `\` in a hole, outside a string and a character literal | as today outside a string, ``illegal character `\` `` | `a raw string, between backticks, takes a backslash as written` |
| a hole whose type nothing fixes, that holds any other expression | `the type of this hole is not determined`, where a name has ``the type of `\{count}` is not determined`` | the annotation's, as today (§4.8) |
| a call that never returns, in a hole | as §5.2's refusal, `` `tick(0)` never returns, so the string is never made `` | as §5.2's refusal has it |
| a string of one character where a `Char` is wanted, an expression or a pattern, `Char.isDigit('7')` | the mismatch as today | ``a character is written `$7` `` |
| a `$` that no character follows | `` `$` needs a character after it`` | none |
| a letter, a digit or an `_` directly after a character literal, `$ab` | as a number's, `` `b` cannot follow a character literal directly`` | none |

The first row serves three slips with one text: a `}` forgotten, a string of the same quote written in a hole, and a pattern such as `"a\{3\}"` meant as text. The lexer cannot tell the first two apart, since both end at a quote with the hole open, so the help names both ways out. The row of a `\` in a hole is the third slip's, once its `\{3` reads as a hole.

Any other error in a hole is the one its expression would have outside a string: `"\{count +}"` is the parser's and `"\{count + name}"` the checker's, each at its own column. A reserved word in a hole no longer needs a case of its own.

A hole at a type variable of the signature keeps its text, and its help becomes ``under `needs a.show`, write `\{Io.show(value)}` ``. A help that writes a call on a hole's expression writes the expression where it is a name or a field, and `...` otherwise, as §11.5 does elsewhere.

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

**A `let` moved into a hole changes its definition's hash**, so a reload after the sweep reads each such definition as changed. A chain made one interpolation is the chain it was (Appendix H), and a character literal's hash is its value's, so neither moves a hash.

## Compatibility

**The hole breaks no program.** Every hole of today is an expression under rule 4 and means what it meant.

**The character literal breaks every program that writes one.** `'a'` becomes a `String`, and nearly every site is then refused by its type, with the help that writes `$a`. Where no type decides, the program compiles and means something else: `Io.show('a')` gives `"a"` where it gave `'a'`, and `['a', 'b']` is a `List(String)` until something reads it as a list of `Char`s.

**What `Io.show` writes changes** for a `Char`, so a doc example's `// => 'a'` becomes `// => $a`, and so does any text a program prints through it.

**Compiled forms.** No node is new in the canonical form, and a literal's form is its value, so the version stays and no hash moves for the quote or the `$`.

**Migration.** Ernest's sources are rewritten by a script that reads the lexer's tokens, so no character literal is missed and no apostrophe in a text is taken for one. A project's session follows the compiler's help. `CHANGES.md` names the silent case.

It is a change to the language that breaks source, so it needs a minor release.

## What it reverses

The log's entry *A Hole Takes an Expression, Decided* of 2026-12-30 marks each of these.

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

## The report's sentences

What each section says once the form is built. A sentence that is not given here stands as it is. The sentences of §2.5 were read cold once, on 2026-12-30, and stand here as mended after that reading.

**§2.1**, its last paragraph:

> Outside a comment, a doc block, a literal and the text of an interpolation around its holes (§2.5), a character that begins no token is an error, `§`, and so is a `#` that no `(` follows.

**§2.5**, four rules of its grammar:

```
char     = "$" ( character | escape ) .
string   = '"' { character | escape } '"' | "'" { character | escape } "'" | "`" { rawchar } "`" .
interpolation = '"' { character | escape } hole { character | escape | hole } '"'
              | "'" { character | escape } hole { character | escape | hole } "'" .
hole          = '\{' Expr '}' .
```

**§2.5**, in place of its text after the table of escapes:

> `\u{...}` denotes a Unicode scalar value, U+0000 through U+10FFFF excluding the surrogates U+D800 through U+DFFF. One that names a surrogate or a value above U+10FFFF is an error: `$\u{D800}`. A `character` is any code point other than `\`, U+000A and U+000D. In a `string` or an `interpolation` between quotes, the quote that opened it is no `character` either.
>
> A string or an interpolation between single quotes has the value it has between double quotes: `'foo'` is `"foo"`. A double quote stands between single quotes as itself, and a single quote between double quotes: `'say "hi"'`, `"don't"`. A raw string, `` `\d+\.\d+` ``, is a `String` whose text is taken as written: `rawchar` is any code point other than the backtick, there are no escapes, and it may span lines, a line break in it being a line feed, with a carriage return before it dropped.
>
> A character is written after a `$`: `$a`, `$\n`, `$\u{1F600}`, a space `$ ` and a quote `$"` or `$\"`. A `$` with a line break or the input's end after it is an error. A letter, a digit or an `_` directly after a character literal is an error: `$ab`.
>
> A *hole*, `\{count}`, stands in a string between quotes and makes it an *interpolation*: `"count is \{count} of \{total}"`. A hole holds one expression, the `Expr` of §5, in the tokens of this section: `"took \{micros / 1000} ms"`. An interpolation in a hole is one token of that hole.
>
> The quote that ends an interpolation is found before its holes are read. From the opening quote to the line's end, a `\` is passed over with the character after it, in a hole as in the text. The first quote of the opening kind that is not passed over ends the interpolation. So a string in a hole is written between backticks, or between a quote that opened no interpolation around the hole: `"fields: \{String.join(fields, ', ')}"`. A quote that did open one stands in the hole only where it is passed over: `'say \"hi\"'`, `$\"`.
>
> A line break in a hole is an error, in a raw string too, and so is a comment. A hole ends at the first `}` token that closes no `{` token of the hole. A hole that holds no expression is an error: `"\{}"`. So is a hole that has no such `}` before the interpolation's end or the line's end: `"\{count"`, `"\{String.join(rows, ", ")}"`.
>
> An interpolation is an expression of type `String` and no literal: the text around its holes and each hole's text, joined in order. A hole's text is its expression's value where that is a `String`, and what `Char.toString`, `Int.toString`, `Float.toString`, `Bool.toString` or `Path.toString` gives of it where it is of the type that function takes (Appendix E.6 to E.9, E.14). A hole of another type is a type error, whose help writes the type's `toString` where it has one (§11.5), and `Io.show` otherwise.

**§4.8**:

> A hole (§2.5) is resolved in the same way, against its expression's type, and no requirement reaches it.

**§5.1** gains a sentence:

> An interpolation's holes are evaluated left to right (§2.5).

**§5.2** names a hole among the places where a call that never returns is an error:

> ... as an element of a tuple, a list or a bitstring, as a hole's expression (§2.5), or as a field's value or the base of an update (§5.6).

**§11.5**:

> A hole of such a type has the help that writes the call in the hole, on the hole's expression where it is a name or a field's selection and on `...` otherwise, ``help: write `\{Uri.toString(reference)}` ``. Where the type has no `toString`, the help writes `Io.show`, ``help: write `\{Io.show(items)}` ``. Where the type is a type variable of the signature, `a`, the hole's help is ``help: under `needs a.show`, write `\{Io.show(x)}` `` (§2.5, §4.9).

> A string literal of one character where a `Char` is expected, an expression or a pattern, has the help that writes it as a character, ``help: a character is written `$7` ``.

> An error in a hole's expression is reported inside the string, where it is reported outside one, and asks for no more input (§11.2). A hole that holds no expression, or that does not close, is reported at its `\{` (§2.5), with the help ``a string in a hole takes the other quote, `'...'` in `"..."`; a raw string takes `\{` as written``, the example written by the quote around the hole. A comment in a hole is refused at the comment. A `\` in a hole outside a literal is refused as a character that begins no token is (§2.1), with the help `a raw string, between backticks, takes a backslash as written`.

Its sentence on §5.2's message gains ``for a hole's expression `so the string is never made` ``. Its sentence on a reserved word in a hole goes.

**§11.6**, after the sentence that a literal keeps its spelling:

> An interpolation is one token, written whole as it was written, and a field in its holes is made no pun.

**Appendix E.1**:

> `Io.show` writes each value as its literal or construction is written: a negative number with `-` before it, `-1`, a `Char` as `$a`, `Bytes` as `<<104, 105>>`, a named constructor with its fields in their declared order (§3.5), `Main.Snap(dir = "x", seen = 2)`. A `String` is written between double quotes, a double quote in it as `\"`, and a quote after a `Char`'s `$` as itself, `$'`. In either, a backslash is written `\\`, and a tab, a line feed and a carriage return `\t`, `\n` and `\r`.

**Appendix G.6**:

> A character is written as `Io.show` writes the `String` of it (E.1), `unexpected "<" at line 1, column 1`, and a sequence between backticks, ``unexpected `1e400` at line 1, column 2``.

**Appendix F**:

> - **hole** — `\{count}`, an expression standing in a string between quotes, which makes it an interpolation. §2.5.
> - **interpolation** — a string between quotes that holds a hole at least, an expression of type `String` and no literal. §2.5, Appendix H.

**Appendix H**:

> An interpolation (§2.5) is the `<>` chain the checker makes of it, joined left to right: each run of its text before, between or after its holes a string literal where it is not empty, and each hole its expression, or the call of its type's `toString` on it.

**Appendix I** loses `multi-character-literal` and gains `letter-after-character`, of §2.5.

**`docs/soundness.md`**, §3's line:

> an interpolation is `String.<>` over its text and its holes, each hole its expression where that is a `String`, or the call of its type's `toString` on it (§2.5, Appendix H);

## What changes where

- **Report:** the sentences of *The report's sentences*, and every example in the report that writes a character literal: §12.1's keys, E.5's `List.contains(String.toList("\r\n"), $\r)`. Appendix A's `Primary` stands as it is.
- **`docs/soundness.md`:** §3's line on an interpolation. No rule is added.
- **`docs/known_issues.md`** gains two lines:
  - A doc example cannot give a space `Char` as its value, since §11.2 reads the example's last line without the spaces it ends with, and `// => $ ` then asks for `$`.
  - A help that writes a string for a place inside a hole writes it between double quotes, as `Io.show` does (§11.5), and that text cannot be pasted into a hole of a string between double quotes.
- **Guide:** the language guide's passages on strings and characters, the style guide's rules and its word *hole*, and the tour.
- **Code:**
  - The lexer: the second quote, `$a`, and a hole's tokens, read to the `}` that closes it, after the string's end is found.
  - The parser: a hole's tokens are read as `Expr`. The hole's `}` ends them, so an error at a hole's end names the `}` and is never read as an input that more lines may finish. The text of a token that a help writes back gives a string in a hole the other quote.
  - The checker: the texts for a hole that holds no name, the help for a string of one character where a `Char` is wanted, and §5.2's refusal in a hole. Every walk of the tree but three clauses is generic, and the build reads each for a hole that holds a block, a lambda or a `match`.
  - `ern_literal:char_text/1`, by which `Io.show` writes a `Char`, and a help writes a pattern back.
  - The shell's reload, `ern_shell:written_tokens/1`, which reads the tokens of a hole and must read those of an interpolation in a hole too.
  - The style test: the chain rule, the quote rule, and a `{` and a `\{` in a hole. Its reader of a long text finds a hole's end by the next `}`, and takes the lexer's hole instead.
  - `test/ern_lexical_tests.erl`, which reads §2's rules, for a rule that names `Expr`.
  - The Emacs mode: `'` opens a string, and `$` takes the character after it out of the syntax, where it holds a rule for `'a'` today. `$` is given no syntax of its own in the table, since `"cost: $"` would then keep its string open.
  - `docs/diagnostics.md`, written by `make diagnostics`.
- **Not changed:** the formatter, which cuts each token from the source, the emitter, the canonical form and `tools/ern_lexemes.erl`. `tools/clones.ern` keeps an interpolation as one literal, so two lines that differ only in a hole's expression read as one clone. The shell's bracket matching reads the lexer's tokens, and an unfinished string gives it none.
- **To check in the build:** the shell's completion in a hole. A line that does not parse is completed as an expression (`ern_shell:slot/1`), so a name in a hole is offered. Whether a field after a `.` is offered there was not run.

## What is decided, and what is next

**Decided with the user, 2026-12-30:**

- The form enters, in Milestone 1.0.0, as item 443 of the plan. That release already breaks source for absolute namespaces, so a project rewrites once.
- The style rule: every chain that holds a string between double quotes becomes one interpolation.
- `ern format` writes a hole as written, and the Emacs mode leaves an interpolation a string.
- A string takes either quote, and a character is written `$a`.
- A space is `$ `: what stood between the quotes stands after the `$`, with no exception and no new escape.
- `Json.errorText` writes a character as `Io.show` writes the string of it, `unexpected "<" at line 1, column 1`. The member's name beside it is written so already, and the sender's controls stay escaped.
- The errors' texts and helps, as *Errors* has them.

**Settled by the reading against the owners, 2026-12-30**, each following a decision above or a rule of the report:

- The string's end is found before its holes are read (rule 5), which is what "as today" means for a raw string in a hole.
- An `_` directly after a character literal is refused with the letter and the digit, and a `$` with nothing after it on its line is an error.
- A call that never returns is refused in a hole (§5.2), since a hole is an operand of the `<>` chain.
- The text for a hole of no fixed type that holds no name, by the pattern of the decided texts.
- The codes of Appendix I, and the help's example by the quote around the hole.
- `Io.show` writes a space `Char` as `$ `, as rule 3 has it, and the doc example that cannot say so is a known issue.

**Called ready by the user on 2026-12-30.** The log has its entry, *A Hole Takes an Expression, Decided*, with a mark on each entry of *What it reverses*, and entry 386 has left the language feedback.

**Next:** the build, by agents: the report and `docs/soundness.md` first, then the lexer, the parser and the checker, then the sweep of Ernest's own sources, the guide and the style test.
