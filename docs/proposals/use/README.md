# Absolute namespaces

What each file here is, and which is current.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | a qualified name written whole from the root or through a `use`, in place of report §4.2's outward lookup, its shortest resolving form and its names taken at every depth: the problem, the rules, the errors, the pros and cons, what it costs, compatibility and the alternatives | item 441 of the plan. Four questions were decided on 2026-12-30: a name resolves from the file alone, no form is refused for its length, a taken name binds the first segment alone, and a program's root module still hides a library's. Decided after them: a name of the writer's choosing (`as`) stays out. Read against its owners on 2026-12-30: a `use` makes no dependency, and an unused `use` stays accepted. Built 2026-12-30, so the report's §4.2 is what holds, and the log's *Absolute Namespaces, Decided* and the entries after it say why |
