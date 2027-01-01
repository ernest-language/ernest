# Technical notes

A technical note takes one question about how Ernest is built and answers it for a reader who knows Erlang: what we chose, why, and what the alternative was. The report, [`report/`](../report/), is the language, and a note is never the rule.

Each note names the release of Ernest it was written for, and its links to the code lead to that release.

| Note | What it answers |
|---|---|
| [1. Why Ernest requires Erlang/OTP 29](01-why-ernest-requires-otp-29.md) | what Ernest needs of OTP 28 and 29, and what it uses of aliases, persistent terms and trace sessions |
| [2. Why Ernest has no `gen_server`](02-why-ernest-has-no-gen-server.md) | why neither the runtime nor the language is built on OTP's behaviors, what Ernest has in their place, and what we give up |
| [3. Why an Ernest process keeps its address when it restarts](03-why-an-ernest-process-keeps-its-address.md) | why a restart runs in the same process, what it must clear first, and what a client may trust afterwards |
