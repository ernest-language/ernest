# Sentences that promise more than the runtime does

What each file here is, and which is current.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | narrower sentences where the report says more than the runtime does: `Code.running` reads no single moment (Appendix E.28, §6.10), a failed load ends the processes of its own node (E.28), a lost spawn (E.27), a call through an adapted address whose node is lost (§6.6), and a restart that a sibling's fault asks for undoes a move to new code (§6.9), with the guides, the tour and the example of a move beside them, and the two findings that change no rule, a monitor without a handle and `Process.run`'s missed restart | item 446 of the plan, in Milestone 0.18.0. Written on 2026-12-30 from two reviews of the report, each piece read against the code and the log at `19b361b7`. Decided with the user that day: E.27 promises that a failed monitored spawn has not run `f`, and the example's function is `move` with the line `Upgrade sent to 1`. Read against its owners and its sentences read cold once and mended, the same day (the log's *Three Items From Two Reviews of the Report*). Called ready by the user that day, and the whole is built since then (the log's *The Report Promises What the Runtime Does*) |
