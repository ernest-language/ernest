# A constant has no place in the order of initialization

A binding that names a constant declared after it is evaluated late:

```ernest
let a = Io.println(c)
let b = Io.println("b")
let c = "a"

export fn main() : Unit = Unit
```

This prints `b`, then `a`. §4.6 says that a constant "is not evaluated: it has its value from the program's start", so nothing waits for `c`, and the report gives `a`, then `b`. The checker gives the constant a turn in the order, and `a` waits for a turn that the constant never takes.

The proposal takes the constants out of the order. It also has §8.5 state the order, which its sentence leaves open today, and correct a sentence on faults that the declared order made false.

A review of the report at `640d203a` found the three. The programs below were built and run at `19b361b7`. It is item 444 of the plan, in Milestone 0.18.0.

## The problem

**A constant delays a binding.** Each program replaces the third line above, or moves it.

| Program | Prints today | The report |
|---|---|---|
| `a` names a constant `c` declared after it | `b a` | `a b` |
| The literal `"a"` in the place of `c` | `a b` | `a b` |
| The constant `c` declared first | `a b` | `a b` |
| `a` names `c` through `fn text() : String = c` | `b a` | `a b` |

A reader who gives a literal a name does not predict that the effects change their order.

**§8.5 leaves the order open.** It says: "A binding is evaluated after those it depends on, and otherwise in the order its module declares it." No order keeps that for every pair here:

```ernest
let a = Io.println(c)
let b = Io.println("b")
let c = {
    Io.println("c");
    "a"
}
let d = Io.println("d")

export fn main() : Unit = Unit
```

`a` is declared before `b` and `b` before `c`, and `c` is evaluated before `a`. One pair gives way, and the sentence does not say which.

| Reading | Prints |
|---|---|
| Each binding in declared order, its dependencies evaluated first | `c a b d` |
| The first declared of the bindings that can be evaluated | `b c a d` |

The checker takes the second reading, and the program prints `b c a d`.

**A sentence on faults is left from before the declared order.** §8.5 says: "Which of two independent faulting initializers is reported is unspecified." Within a module the order is given since 2026-09-26, the first fault ends the program, and the second initializer never runs. The sentence holds between modules alone.

## The rules

1. **The first declared of the ready is next.** Of a module's bindings that are not yet evaluated and whose dependencies all have their values, the one declared first is evaluated next. This is what the checker does today.
2. **A constant has no place in the order.** It has its value from the start, so a binding that names it waits for nothing.
3. **Which fault is reported is unspecified between modules alone.** Within a module rule 1 decides it.

## Why

- **Rule 1, principle 3.** The log made the order the declared one on 2026-09-26, so that a reader can predict which bindings §11.2's reload counts as after a fault. A sentence that allows two orders does not give the reader that.
- **Rule 1 over the other reading.** Under rule 1 only a binding that waits moves, and it moves back: `a` falls behind `b` and `c`, and every other binding keeps its place. Under the other reading `c` moves ahead of `b`, which names nothing of `a` or `c`. Go's specification states rule 1 for a package's variables. The rule is in the code since 2026-09-26, and the tests of `:reload` hold it.
- **Rule 2, principle 1.** §4.6 and the opening of §8.5 already say that a constant is not evaluated. The code missed it, so the report gains the sentence, and a test cites it.

## The cause

`initialization_order/2` (`src/toolchain/checker/ern_typecheck.erl:3465`) gives every top-level `let` a place and counts every `let` that an initializer reaches as a need, a constant among them. The emitter then gives the constants their values before the first initializer runs (`init_function/2`, `src/toolchain/emitter/ern_emitter.erl:870`). So the binding that names a constant waits until the constant's place is passed, though the value was there from the start.

## The report's sentences

All four are in §8.5. They were read cold once on 2026-12-30, by a reader given the paragraphs alone, and mended: the reader decided every case below as the tests have it.

- In place of "A binding is evaluated after those it depends on, and otherwise in the order its module declares it":

  > The binding that a module evaluates next is the first declared of those not yet evaluated whose dependencies all have their values.

- After it:

  > A binding whose initializer is a constant (§4.6) is not among the bindings evaluated.

- The section's first sentence excepts a constant where it speaks of the standard library, and reads as if a program's constant were evaluated. "every top-level `let` of the standard library but a constant (§4.6), and then of the entry point's module and of every module it depends on, directly or through others" becomes:

  > every top-level `let` but a constant (§4.6): the standard library's, and then those of the entry point's module and of every module it depends on, directly or through others.

- In place of "Which of two independent faulting initializers is reported is unspecified":

  > Where two modules that do not depend on one another have faulting initializers, which fault is reported is unspecified.

The first draft of the order's sentence began "Of a module's bindings not yet evaluated whose", and the reader read it twice. The first draft of the constant's sentence said again that a constant has its value from the start, which §4.6 says.

§8.5 is a rule of §3 to §9, and this was its cold reading. The paragraph of `docs/soundness.md` on top-level bindings (line 208) is rewritten in the same commit: a name is read only after its binding has a value, and a constant has its value from the start.

## The code

- **The checker.** A constant is no need of another binding, and the order is made of the other bindings alone, by rule 1 as today. A constant names no binding, so no dependency is lost with it.
- **The test for a constant.** The checker has none today. The emitter decides it (`ground/2`, `ern_emitter.erl:570`), and its ground term is §4.6's constant. A run at `19b361b7` showed it for a string in parentheses, a record, a nested list of tuples, a character, `Unit` and `-(1)`, and showed a bitstring, an interpolation and `1 + 1` to be evaluated. The checker gains the test on the typed declaration. A constructor written without its one field is a function and no constant.
- **Two tests of one form must not drift.** A test holds the checker's and the emitter's against each form §4.6 lists, and against the nearest forms that are no constant.
- **`binding_order` keeps the constants.** The emitter reads a binding that the order lacks as one that an exchange's unit holds and does not evaluate (`carried/3`, `ern_emitter.erl:909`). So the constants stay in the unit's order, before the bindings that are evaluated.

## The tests

Each cites §8.5.

| Case | Expected |
|---|---|
| The four bindings above | `b c a d` |
| A constant declared after the binding that names it | `a b` |
| The literal in the constant's place | `a b` |
| The constant declared first | `a b` |
| The constant named through a function | `a b` |
| Two faulting initializers of one module, neither depending on the other | The first in the order is reported |

§11.2's reload says which bindings keep a value by this order: a faulting binding and those after it. A test of `:reload` that holds a constant declared after its use may move.

## Compatibility

A program whose effects at top level stand around a constant declared after its use changes its order. It gets a line in `CHANGES.md`. `make test-full` shows whether a program of the repository is one.

## Alternatives

- **A constant takes part in the order.** The report would say that a binding waits for a value that is there from the start. It keeps today's behavior and is consistent, and it surprises the reader who names a literal. Refused by principle 1.
- **The other reading of the order**, each binding in declared order with its dependencies first. It changes the order of programs that run today, for no reader who asked. Refused, as *Why* argues.
- **The sentences alone, and the defect a known issue.** The fix is one function of the checker, and the defect changes what a program prints. A first user who names a literal meets it.

## What changes where

- **Report:** four sentences of §8.5 (`report/language.md:1272`, `:1274` and `:1278`).
- **`docs/soundness.md`:** the paragraph at line 208.
- **Guide:** the language guide's §2.2 says the order in two sentences that leave it as open as §8.5 does (`guide/language.md:295`), and takes rule 1's words.
- **Log:** an entry that the constants left the order, and that rule 1 is now stated.
- **Code:** `ern_typecheck.erl`'s `initialization_order/2` and its test for a constant.
- **Tests:** the table above, and the test that holds the two tests for a constant together.
- **`CHANGES.md`:** one line.

## What is decided, and what is next

**Settled by the reading, 2026-12-30:**

- The defect is the code's against the report. The language does not change.
- Rule 1 states what the checker does. Nothing in the order of a program without a constant moves.
- The emitter's ground term is §4.6's constant, so no program's constants change.

**Decided with the user, 2026-12-30:**

- It is item 444 of the plan, in Milestone 0.18.0, built before feedback 387 to 391.
