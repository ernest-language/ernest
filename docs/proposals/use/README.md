# Absolute namespaces

What each file here is, and which is current.

| File | What it is | Status |
|---|---|---|
| [`proposal.md`](proposal.md) | a qualified name written whole from the root or through a `use`, in place of report §4.2's outward lookup, its shortest resolving form and its names taken at every depth: the problem, the rules, the errors, the pros and cons, what it costs, compatibility and the alternatives | item 441 of the plan. Four questions were decided on 2026-12-30: a name resolves from the file alone, no form is refused for its length, a taken name binds the first segment alone, and a program's root module still hides a library's. Decided after them: an unused `use` is an error, and a name of the writer's choosing (`as`) stays out. Not yet read against its owners, so not ready; nothing built |
