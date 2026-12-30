# A hole takes an expression

A hole holds any expression: `"took \{micros / 1000} ms"`. The string around it still ends at its next `"`, so a string inside a hole is written between backticks.

This replaces §2.5's hole, which holds the name of a value or a field selected from one. It answers entry 386 of [`language_feedback.md`](../../language_feedback.md). The form was asked for as a proposal on 2026-12-30. That it enters is not decided, and *What waits for the user* lists what is open and what is decided.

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

## The rules

1. **The hole.** A hole holds one expression (§5), typed and evaluated as it would be outside the string.

   ```
   hole = '\{' Expr '}' .
   ```

2. **The string's end.** An interpolation ends at its first `"` that is no escape `\"`, as a string does today. So a hole holds no string between double quotes and no interpolation, and no hole stands in a hole.
3. **A string in a hole** is a raw string, between backticks: ``"fields: \{String.join(fields, `, `)}"``. A raw string has no escapes, so a value that needs `"\n"` is bound first.
4. **A `"` and a `\` in a hole.** A `"` stands in the character literal `'\"'` and nowhere else. A raw string in a hole holds no `"` and no `\`. The hole sends its writer to the backticks, and `` `\n` `` written there would be a backslash and an `n`, with nothing said. A pattern for `Regex` is bound first.
5. **One line, no comment.** A hole holds no line break, as the string around it holds none, and no comment.
6. **Braces.** A `{` in a hole is closed by its own `}`, and the hole ends at the next `}` after that. A `}` in a character literal or a raw string closes nothing.
7. **Types.** A hole takes the six types it takes today, a `String`, a `Char`, an `Int`, a `Float`, a `Bool` and a `Path`. A hole whose type nothing fixes stays an error.
8. **Evaluation.** An interpolation is still the `<>` chain of Appendix H, each hole one operand. Its holes are evaluated left to right, each once.
9. **Where no hole stands.** A pattern, a `receive` guard and a foreign declaration's string take no hole, as today. A raw string holds none.
10. **The tools.** `ern format` writes a hole as it was written. The Emacs mode and the site color an interpolation as a string, whole. The shell's bracket matching moves nothing in one. All three are as today.

These stay as they are: the spelling `\{`, the closed list of types, no format in a hole, and no default type.

## Examples

Each line below is refused today and is a program under the rules:

```text
"took \{micros / 1000} ms"
"cannot read \{path}: \{Io.errorText(error)}"
"got \{Io.show(statuses)}"
"\{key}: cannot take \{-by} of \{held}"
"\{count} \{if count == 1 then `row` else `rows`}"
"fields: \{String.join(fields, `, `)}"
```

These are still refused, and each value is bound first:

```text
"\{count} rows:\n\{String.join(rows, "\n")}"     a string between double quotes in a hole
"\{List.map(names, fn(name) = "<\{name}>")}"     an interpolation in a hole
"\{f(`say "hi"`)}"                               a `"` in a raw string in a hole
"\{String.join(rows, `\n`)}"                     a `\` in a raw string in a hole
```

A block, a `match` and a `receive` are expressions, so the language takes them in a hole. The style guide binds them first (*The style guide*):

```text
"first: \{match rows { [] -> `none` | row :: _ -> row }}"
```

## Errors

The table has each text and help that changes or is new. Each error is reported inside the string. The code `malformed-hole` holds the first three, and Appendix I gains no code.

| Where | Text | Help |
|---|---|---|
| a hole that is empty, or that a `"` or the line's end meets before its `}` | ``\{` needs an expression followed by `}` `` | ``a hole holds no `"`, so a string in it stands between backticks; a raw string takes `\{` as written`` |
| a `"` or a `\` in a raw string in a hole | ``a raw string in a hole holds no `"` and no `\` `` | ``bind the value first, `let ... = ...` `` |
| a comment in a hole | `a hole holds no comment` | none |
| a hole of another type that holds a name or a field | as today, `` `\{items}` needs a String, a Char, an Int, a Float, a Bool or a Path, and items is a List(Int)`` | ``write `\{Io.show(items)}` ``, or the type's `toString` where it has one |
| a hole of another type that holds any other expression | `a hole needs a String, a Char, an Int, a Float, a Bool or a Path, and this one holds a List(Int)` | ``write `\{Io.show(...)}` ``, as §11.5 writes a call on an expression that is no name |
| a `\` in a hole, outside a character literal | as today outside a string, ``illegal character `\` `` | `a raw string, between backticks, takes a backslash as written` |

The first row serves three slips with one text: a `}` forgotten, a string between double quotes written in a hole, and a pattern such as `"a\{3\}"` meant as text. The lexer cannot tell the first two apart, since both end at a `"` with the hole open, so the help names both ways out. The last row is the third slip's, once its `\{3` reads as a hole.

Any other error in a hole is the one its expression would have outside a string: `"\{count +}"` is the parser's and `"\{count + name}"` the checker's, each at its own column. A reserved word in a hole no longer needs a case of its own.

A hole at a type variable of the signature keeps its text, and its help becomes ``under `needs a.show`, write `\{Io.show(value)}` ``.

## The style guide

Four sentences change in `guide/style.md`, and the style test holds each.

- **A chain of `<>` that holds a string between double quotes is one interpolation**, each other value in a hole. `"cannot start a busy loop: \{Io.errorText(error)}"`, not `"cannot start a busy loop: " <> Io.errorText(error)`. This reverses *A Call Alone Joined to a Literal Stays a Chain*, whose reason was that a hole holds no call.
- **A value that a hole cannot hold is bound first**, and its name held: one whose expression needs a string between double quotes, or a comment, or more than its line. *Never a Mixed Line* stands, so no line joins an interpolation to a value by `<>`.
- **A block, a `match` and a `receive` are bound first.** The test reports a `{` in a hole.
- **A value of the five types stands bare**, `\{count}` and not `\{Int.toString(count)}`, and an interpolation holds text beside its holes, both as today.

After this `<>` joins two values, `first <> last`, and the strings of a text too long for its line.

One sentence is advice that no test can hold: a `let` read once, in a hole, is written in the hole, unless its name says what its expression does not. The `errorText` entry of the glossary stays for the sites that still bind it.

## Pros and cons

**Pros**

- A value is written where it is read. No name is invented only to carry a value to the next line.
- A function that is a block only for such a `let` is one expression again.
- A line of text has one spelling, the interpolation, where it has three today.
- A hole takes what every other place of a value takes, so a reader writes it right the first time.
- A help for a hole of another type writes the fix in the hole, where today it writes a `let`.
- A string's end is found as today, so the lexer keeps one counter and no stack, and `ern format`, the Emacs mode, the site and the shell do not change.
- It breaks no program, and no hash of a program that stands moves.

**Cons**

- A string can now call, fault, send and receive. Today an interpolation computes nothing.
- A string has a second spelling by its place: between backticks in a hole, between double quotes anywhere else.
- A raw string has no escapes, so ``String.join(rows, "\n")`` cannot stand in a hole. Python before 3.12 had the same limit and an easier way out, since its two quotes are interchangeable. Ernest's `'` is the character literal's.
- `ern format` does not lay out a hole. `\{a+b}` and `\{a + b}` both stand, and a field given by its own name in a hole is not written as a pun.
- The editor and the site color a call in a hole as text.
- A line cannot break inside a hole, so a long expression in one makes a long line, or is bound first.
- One error text serves three slips (*Errors*).
- A `let` with a hole is still a second spelling of a hole with an expression, and only the style guide's advice chooses between them.
- The sweep touches about 246 chains and reads about 177 `let`s in Ernest alone, and each project's session does its own.

## Why: the five principles

1. **Least surprise** decides rule 1. The reader knows Ernest first, and in Ernest a place for a value takes an expression: an argument, an operand, a field's value, a list's item. The hole is the place that takes a name alone, and the readers of two reviews wrote the expression there (*The problem*). Rule 2 only refuses what that reader predicts and asks a line more, so §0 leaves it to principles 2 to 5, and the report states it.
2. **One way, one job** admits the form by its second case: the reader of principle 1 predicts the second spelling. Its first case does not apply, since a `let` and a hole break no string. The style guide's rule then leaves a line of text one spelling. Two overlaps remain, the `let` beside a hole and the raw string in one, and both are in *Pros and cons*.
3. **Nothing invisible** is where the form costs. An interpolation of today calls nothing, so its reader can pass over it as text. Under rule 1 it may hold a call that faults or a function that receives. The letter of the principle is kept: the call stands at the line where it happens, and a `receive` is in the type of the function around it. What goes is the promise that a string is inert.
4. **Simple to parse** decides rules 2 to 6. With no `"` in a hole, no hole stands in a hole, so the lexer counts open braces and keeps no stack of strings. Every tool that finds a string's end finds it as today. The parser reads a hole's tokens as `Expr`, by first-token dispatch.
5. **Small.** No concept, primitive or reserved word comes in. One limit goes, a name or a field of one, and one comes, no `"`. A program that writes no hole pays nothing. The counts in this proposal measure the sweep and are no reason for the rule.

## What it costs

**The sweep.** Counted on 2026-12-30 over the 200 tracked `.ern` files, a line at a time, by a script of the session's and not by the style test. The figures are rough.

| | Count |
|---|---|
| `let`s read once, in a hole | 177 |
| of them, `errorText` | 28 |
| of them, one call with no call inside | 114 |
| of them, calls nested or joined by operators | 22 |
| of them, an expression that holds a string between double quotes | 37 |
| chains of `<>` that join a string between double quotes to a value | 246, in 52 files |
| values in those chains | 300 |
| of them, `Io.show(...)` | 106 |
| of them, an expression that holds a string between double quotes | 62 |
| of those 62, one whose string holds an escape or a backtick | 8 |

Each chain becomes one interpolation. Each of the 177 `let`s is read by the sweep and judged: most go into the hole, and one whose name helps stays. A value whose string holds no escape takes backticks in a hole, and the eight that hold one stay bound.

The fences of the guide, the report, the tour and *Why* follow, as they did on 2026-12-01. The projects are rewritten by their own sessions, against an archive of the release, as item 193 asked them then ([`clean_room.md`](../../clean_room.md)).

**A rewritten line changes its definition's hash**, so a reload after the sweep reads each such definition as changed. That holds for the sweep and for nothing after it.

## Compatibility

The change breaks no program. Every hole of today is an expression under rule 1 and means what it meant: a qualified name, and the fields selected from it. Nothing that compiles today is refused.

**Compiled forms.** No node is new in the canonical form, so its version stays, and the hash of every interpolation that stands today stays.

**What stops being an error.** `\{count + 1}` and every other hole that held more than a name. No program depends on a refusal.

It is a change to the language, so it needs a minor release. *What waits for the user* names which.

## What it reverses

The entry that decides this marks each of these in the log.

- **2026-12-01, *String Interpolation, Admitted*:** "the line stands at the call" goes. Its reason for the line, that a quote in a hole would end the string around it, stands and becomes rule 2.
- **2026-12-01, *A Call Alone Joined to a Literal Stays a Chain*:** reversed. A hole holds a call now.
- **2026-12-02, *The Interpolation Proposal Swept*:** its sentence that principle 3 holds because a hole calls nothing goes.
- **The four drops:** feedback 353 on 2026-12-03, the line of the review on 2026-12-05, issue 59 on 2026-12-06, and entry 376 in *Six Entries of the Language Feedback, Dropped* on 2026-12-27.

The entry of 2026-12-27 gave four reasons. This is what each meets here:

| The reason of 2026-12-27 | Here |
|---|---|
| each form only shortens, since a `let` and a hole break no string | true of principle 2's first case, and the second case admits the form |
| any expression needs a lexer that keeps a stack, which the formatter, the Emacs mode and the shell would follow | rule 2 leaves a counter, and the three tools do not change |
| a string could fault, send or receive | it stands, and is the first of the cons |
| the reader of principle 1 knows no language that has a hole | that reader knows Ernest first, which has one |

That entry also found that no language stands at a call without literals, and that the choice is between today's line and any expression. This proposal takes the second.

*Never a Mixed Line*, *A Hole Fixes No Type, Said Once*, *An Error's Words Are `errorText`* and the two entries on the formatter stand.

## Alternatives

**Leave it.** The hole computes nothing, and a string stays inert. The `let`s stay, with their names, and a line of text keeps three spellings.

**A call alone, or operators alone.** Each is a step with no reason for where it stops. Rust's proposal to admit a field was asked at once why not a call, and Roc began restricted and took any expression in 2023.

**Any expression, strings between double quotes among them**, as Swift, Kotlin and Python 3.12 have it. `"\{String.join(rows, "\n")}"` would then be a program. The lexer must keep a stack of open strings and holes, and the Emacs mode, the site, the shell and every other tool that finds a string's end must follow it (principle 4). F# refuses a string of the same quote in a hole of its single-line interpolated string, and Swift before 2.1 and Python before 3.12 had the like limit. The limit can be lifted later, and lifting it breaks no program.

**A second quote for a string in a hole.** JavaScript and Python write a string with either of two quotes, so the other one is free inside a hole. Ernest's `'` is the character literal's, and a third string literal for this place is a concept more (principle 5).

**No brace in a hole.** The hole would end at its first `}`, the lexer would count nothing, and no `match` would stand in a line of text. It is a limit with taste for its only reason, where rule 2 has principle 4. The style guide binds the three forms first, and the test holds that for Ernest's own code.

**A wider list of types**, since a hole can now write `\{Io.show(items)}`. Nothing in this proposal needs it, and the list widens later without a break.

**`ern format` lays out a hole.** The layout runs a block, a `match` and a `receive` over lines however short (§11.6), and a hole holds no line break. A hole would need a second layout, on one line, for every form. Written as it stands, an interpolation stays the one token it is today.

**A hole colored as code** in the Emacs mode and on the site. It would show that a hole computes. The site reads the compiler's tokens and could do it, and the Emacs mode would need a matcher that counts braces inside a string. It can come later and breaks nothing.

## What changes where

- **Report:**
  - §2.5: the grammar's `hole`, and the paragraph on the hole, which gains rules 2 to 6.
  - §2.1: the sentence on a character that begins no token, which holds in a hole too.
  - §4.8: a hole is resolved against its expression's type.
  - §5.1: an interpolation evaluates its holes left to right.
  - §11.5: the texts and helps of *Errors*, and the sentence on a reserved word in a hole, which goes.
  - §11.6: one sentence, that a hole is written as it was written.
  - Appendix F's *hole*, and Appendix H's sentence, where a hole is its expression.
  - Appendix A's `Primary` and Appendix I stand as they are.
- **`docs/soundness.md`:** the line on an interpolation, whose hole is an expression typed as any other. No rule is added.
- **Guide:** the language guide's passage on strings, the style guide's rule and its word *hole*, and the tour's chapter 3.
- **Code:**
  - The lexer: a hole's tokens are those of its text, read to the `}` that closes it, with rules 2 to 6.
  - The parser: a hole's tokens are read as `Expr`.
  - The checker: the texts for a hole that holds no name.
  - The style test: the chain rule, and a `{` in a hole.
  - `docs/diagnostics.md`, written by `make diagnostics`.
- **Not changed:** the formatter, the emitter, the canonical form, the Emacs mode, `tools/ern_lexemes.erl` and the shell's reload, which already reads every token of a hole. `tools/clones.ern` keeps an interpolation as one literal, so two lines that differ only in a hole's expression read as one clone.
- **To check in the build:** the shell's completion in a hole. A line that does not parse is completed as an expression (`ern_shell:slot/1`), so a name in a hole is offered. Whether a field after a `.` is offered there was not run.

The changed sentences of §2.5 get one cold reading before any code is written.

## What waits for the user

**Decided, 2026-12-30:**

- The style rule, as recommended: every chain that holds a string between double quotes becomes one interpolation.
- `ern format` writes a hole as written, and the Emacs mode leaves an interpolation a string.

**Open.** Each is recommended as the proposal has it, and is put one at a time.

1. **A second quote for a string**, `'foo'` beside `"foo"`, with another form for the character literal. It would let `'\n'` stand in a hole. Put on 2026-12-30, and *Alternatives* has the short form of it.
2. **The errors' texts**, the six rows of *Errors*.
3. **When.** Recommended for 0.18.0: ernest-httpd and ernest-libsodium already rewrite their sources at their first release on 0.18.0, for absolute namespaces, and would rewrite once and not twice. The cost is the build and the sweep before the release's review.
4. **That it enters.**
