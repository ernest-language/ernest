# Language feedback

What writing Ernest has felt against the principles, and what a reader found that questions a rule of the language rather than showing a defect (CLAUDE.md, *The work*). An entry stays until a plan item decides it, before the next minor release's review ([`reviews/release.md`](reviews/release.md)). It then becomes a report change or an item of a milestone, or a line of [`known_issues.md`](known_issues.md) where only a test or a built corner meets it. One that is dropped becomes a line in the log saying so and why. A dropped entry carries no condition: its need comes back as an entry when it is met in use again. An entry keeps its number, which the plan, the log and the code cite; the next is 382.

376. **A hole takes a name or a field alone.** `"\{label}: \{Io.errorText(error)}"` is refused as `malformed-hole`, so a line of a probe that quotes a call's text binds it first or is written with `<>` (0.16.1's release review, *K19* and *S*, 2026-12-24). The sources bind a text only to fill the next line's hole at 30 sites, 20 of them in `tools/` (the full review, *E3b 23*, 2026-12-25). *The Interpolation Proposal Swept* chose the name alone. The ask: a hole that holds a call.

377. **A spawn's address left unused stops the build.** A probe that starts a process it never sends to writes `let _ = spawn(...)`, as it writes `let _ = Tcp.read(...)` (0.16.1's release review, *S*, 2026-12-24). The libraries, the examples and the tour hold 32 `let _ =`, 6 of them of a spawn (the full review, *E3a 26*, 2026-12-25). The ask: a spawn's result dropped without a binding.

378. **Texts joined with nothing between them.** `String.join(texts, "")` stands at about 18 sites of `src/` and `tools/`, the empty text written each time (the full review, *E2 23*, 2026-12-25). The ask: a word for it in `String`.

379. **An entry of a directory has a path and no name.** `Fs.list` answers entries whose name a reader takes by `Path.name(entry.path)`, an `Option` whose `None` cannot come, so six sites fault on it (the full review, *E3b 25*, 2026-12-25). The ask: `Fs.Entry` holds its name.

380. **A function of one constructor takes the whole type or the fields one by one.** `Markdown`'s reader of a table's row works on a `TableOpen` alone. It took a `Leaf` and faulted on every other constructor, in a clause that nothing could reach, and now takes the constructor's four fields beside its own two (the full review's build of the site, 2026-12-26). A type of its own for the fields says it today, at the cost of a second name in every pattern. The ask: a parameter that is one constructor of its type.

381. **The first element that stands twice is found by hand.** The tools refuse a name given twice at six sites, each its own search: `List.find` over the rest, `List.any`, or a count by `List.filter` (the full review's build of the tools, 2026-12-26). The ask: a word for it in `List`.
