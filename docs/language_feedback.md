# Language feedback

What writing Ernest has felt against the principles, and what a reader found that questions a rule of the language rather than showing a defect (CLAUDE.md, *The work*). An entry stays until a plan item decides it, before the next minor release's review ([`reviews/release.md`](reviews/release.md)). It then becomes a report change or an item of a milestone, or a line of [`known_issues.md`](known_issues.md) where only a test or a built corner meets it. One that is dropped becomes a line in the log saying so and why. A dropped entry carries no condition: its need comes back as an entry when it is met in use again. An entry keeps its number, which the plan, the log and the code cite; the next is 389.

386. **A hole takes a name or a field alone.** `"\{micros / 1000}"` is refused, so a `let` stands before the line, and in an arm a block with it. Three readers of 0.17.2's release review met it in the programs they wrote, one at about twenty sites (*K*, *C15*, *S1-6*, 2026-12-28). Dropped twice, by *The Review's Small Lines* of 2026-12-05 and again the day after, since *Never a Mixed Line* of 2026-12-01 took the `let` for one spelling of a line. The ask: a call in a hole.

387. **`List.head` has no help.** The name is what a reader of Haskell, Elm or Scala writes first, and the refusal says only that `List` has none, where `Int.fromString` is answered with `String.toInt` (the same review, *C16*). The ask: a help that writes the `match`.

388. **`Test.equal` refuses a tuple that holds an empty list.** `Test.equal(#([], 1), #([], 2))` is `[type-not-known-whole]`, since nothing says the list's elements. §11.5's help for two checks in one test writes just such a tuple (the same review, *K*). The ask: that the help, or the refusal, writes the annotation.

389. **A bitstring match that always holds takes a clause that never runs.** `match <<float:float>>` whose one clause has segments of 1, 11 and 52 bits is refused without a `_`, so `Float.toStringDecimals` has one that faults (item 434, 2026-12-29). The ask: none yet, the one site in the library.

390. **A doc example's expected value stands on one line.** The example of `Tcp.readLine` had to read shorter lines once `Io.Invalid` held a text, since `// => v` is one line and the source's width bounds it (item 430, 2026-12-29). A value written over several lines leaves the example compiled and not run, which its case's line says. The ask: a `// =>` whose value goes on over the next `//` lines.
