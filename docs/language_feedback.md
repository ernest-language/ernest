# Language feedback

What writing Ernest has felt against the principles, and what a reader found that questions a rule of the language rather than showing a defect (CLAUDE.md, *The work*). An entry stays until a plan item decides it, before the next minor release's review ([`reviews/release.md`](reviews/release.md)). It then becomes a report change or an item of a milestone, or a line of [`known_issues.md`](known_issues.md) where only a test or a built corner meets it. One that is dropped becomes a line in the log saying so and why. A dropped entry carries no condition: its need comes back as an entry when it is met in use again. An entry keeps its number, which the plan, the log and the code cite; the next is 386.


384. **Styled text is measured in columns and cannot be cut to them.** `Terminal.width` passes over escape sequences. The shell's region writes its own `clip` with a second copy of `Terminal`'s private reader of a sequence, and `examples/snake.ern` cuts its status line by graphemes, which are no columns (the same review, *E2 24*). The ask: a cut of a text to a number of columns in `Terminal`.

385. **An `Io.Error` does not name its path.** The toolchain's Ernest adds the path at about 40 sites, 23 of them through a helper that is given the path beside a call that holds it already (the same review, *E3*'s fifth). The host's error names none either. The ask: the path in the error, or one function that joins the two.
