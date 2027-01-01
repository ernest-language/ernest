<picture>
  <source media="(prefers-color-scheme: dark)"
          srcset="assets/ernest-combined-dark.svg">
  <source media="(prefers-color-scheme: light)"
          srcset="assets/ernest-combined-light.svg">
  <img src="assets/ernest-combined-light.svg" alt="Ernest" width="256">
</picture>

# Ernest

*The Importance of Being Ernest, a Trivial Comedy for Serious People*

[Ernest](https://ernest-lang.org) is a small language on the BEAM, the Erlang runtime, built around code that travels. Two things set it apart from Erlang:

- A process brings its Ernest code along when it is started on another *node*, a running program that others may reach, even where that node has none of the program installed. A function is known by the hash of its compiled content, much as in [Unison](https://www.unison-lang.org/).
- Every version of a module stays loaded beside the others, so a new version loads without disturbing the processes that run older ones. Erlang keeps two versions, and a third loads only once the processes that still run the oldest are killed.

Mailboxes have types as well. The mailbox type of a process is part of the type of the function it runs, so the compiler checks every send against the mailbox the send reaches. A message that is not of the mailbox's type is a compile error, and not, as in Erlang, a message that sits in the mailbox forever. A message of the type that no clause takes still sits there. The types are Hindley-Milner, as in ML.

A counter, whose loop names its mailbox type, `CounterMsg`. Save it as `counter.ern` in the directory you start the shell in:

```ernest
export type CounterMsg = Inc(Int) | Get(Reply(Int))

export fn count(total : Int) : Unit receiving CounterMsg =
    receive {
        Inc(amount) ->
            count(total + amount)
      | Get(reply) -> {
            answer(reply, total);
            count(total)
        }
    }
```

A `Reply(Int)` carries one answer, an `Int`, back to the process that asked, and `answer` sends it. And a shell talking to a bare node `foo`, which holds only Ernest's standard library. [*Installing*](#installing) names the forms of `ern` that make the two nodes' directories and start `foo`:

```console
$ ern shell --config-dir a
Ernest 1.1.0, session 1. :help for help.
> :load Counter
Counter, compiled from counter.ern
> let far <- Peer.spawn("foo", fn() = Counter.count(0), 5000)
the peer foo connected
far : Address(Counter.CounterMsg)
> send(far, Counter.Inc(5))
> Address.call(far, Counter.Get, 1000)
Some(5) : Option(Int)
```

`Peer.spawn` waits up to `5000` milliseconds for `foo`. It returns the address in a `Right`, or the reason it could not spawn in a `Left`, and `let far <-` binds the address. `foo` compiled `count` and its type before the process started. `Address.call` makes a `Reply`, gives it to `Counter.Get`, sends the request and waits up to `1000` milliseconds for the answer. It returns the answer in a `Some`, or `None` where no answer comes. Each input runs in a process of its own, and the counter is on another node, so nothing promises that the `Inc` reaches it before the `Get`. Where both stand in one input, `{ send(far, Counter.Inc(5)); Address.call(far, Counter.Get, 1000) }`, one process sends the `Inc` and the `Get`, and they keep their order.

The two nodes are two configuration directories, `a` for the shell and `foo` for the bare node. Each names the other's public key. They share one TLS connection: no shared secret, no port mapper, no mesh. [The tour](tour/README.md#2-two-bare-nodes)'s chapter 2 makes the directories and starts `foo`.

You can run this in your browser. The front page of [ernest-lang.org](https://ernest-lang.org) has the same counter with a Try it button, and each visitor gets a shell and a bare `foo` of their own. The site and its shell are served by [a web server written in Ernest](https://github.com/joagre/ernest-httpd).

The compiler checks more than sends. `count` receives from the mailbox of the process that runs it, so a call from a `main` with another mailbox is refused before the program runs. A Gleam `Subject` lets the same mistake through: a receive on a subject that another process made compiles, and panics at run time. [Why Ernest](guide/why.md#the-mailbox-in-the-functions-type) shows Gleam's call and the refused program, `other.ern`, whole. [The soundness argument](docs/soundness.md) says what a checked program never does, in prose that no machine checks.

```console
$ ern build other.ern
other.ern:6:5: [wrong-mailbox] count needs mailbox CounterMsg, and the mailbox here is OtherMsg
4 |
5 | export fn main() : Unit receiving OtherMsg =
  |                                   -------- main is declared `receiving OtherMsg` here
6 |     count(0)
  |     ^^^^^^^^
```

[The tour](tour/README.md) ends by moving this running counter to new code on the remote node, its state intact.

What Ernest adds, which [Why Ernest](guide/why.md) argues:

- [Code travels](guide/why.md#code-travels)
- [The mailbox in the function's type](guide/why.md#the-mailbox-in-the-functions-type)
- [Distribution needs no trusted network](guide/why.md#distribution-needs-no-trusted-network)
- [A deadlock of the whole program is found](guide/why.md#a-deadlock-of-the-whole-program-is-found)
- [A restart keeps the address](guide/why.md#a-restart-keeps-the-address)
- [Little else](guide/why.md#little-else)

Ernest runs on the BEAM without OTP's behaviors: a server is a `receive` loop, a supervision tree is the library's `Supervisor`, and a process's end arrives as a message from a monitor. [The questions](guide/faq.md) say what stands in place of the behaviors, and how Ernest differs from Gleam and Unison. The guide's [§10](guide/language.md#10-from-erlang) lists what an Erlang programmer finds in place of what they know. A program calls Erlang through a `foreign fn`. A plain Erlang node cannot be a peer.

## Where to begin

Read the tour first, then the guide.

- **[The tour](tour/README.md)**: one program grown through eight chapters, in an evening.
- **[The guide](guide/language.md)**, *Programming in Ernest*: the language, each rule taught where a program first needs it.
- **[The report](report/README.md)**: the definition, which everything else defers to.
- **[`examples/`](examples/)**: complete programs, from `hello.ern` to a game at a terminal.
- **[`ernest-template`](https://github.com/ernest-language/ernest-template)**: where an application in Ernest begins.
- **[The packages](site/packages.md)**: libraries and programs written in Ernest, each in a repository of its own.

[`guide/README.md`](guide/README.md) lists the other guides: style, and running nodes.

## Where it stands

The [releases page](https://github.com/ernest-language/ernest/releases) names the latest release, and the report says what a program does. From 1.0.0 on, a release steps the major number where it refuses a program that the release before it accepted, or changes what such a program does. Mending a defect, so that Ernest does as the report says, does not step it. Each release builds a program again, and nodes of two minor releases do not connect. The FAQ says [what the number promises, and why](guide/faq.md#what-does-a-version-number-promise-and-why-do-nodes-need-the-same-minor-release). What is known to be wrong or missing is [listed](docs/known_issues.md).

## Installing

The front page of [ernest-lang.org](https://ernest-lang.org) runs a shell in the browser, where you can try Ernest before installing anything.

Ernest is tested on Linux, where a node started with `--config-dir` needs a kernel of 5.3 or later. Instructions for macOS are on their way. Ernest needs Erlang/OTP 29 with its C headers, GNU make and a C compiler:

| The system | Erlang/OTP 29 | make and a C compiler |
|---|---|---|
| Debian 12 and 13, Ubuntu 22.04, 24.04 and 26.04 | the packages of the RabbitMQ team, as below | `build-essential` |
| Debian testing and unstable, Ubuntu 26.10 | `sudo apt install erlang-nox erlang-dev` | `build-essential` |
| Red Hat Enterprise Linux 8, 9 and 10 and the systems built from it, Fedora | the RPM of the RabbitMQ team, as below | `make` and `gcc` |
| Arch Linux | `sudo pacman -Syu erlang` | `make` and `gcc` |
| Alpine Linux edge | `erlang29` and `erlang29-dev`, from `testing` | `make`, `gcc` and `musl-dev` |
| another Linux | built from its source, as below | its own packages |

Ernest 1.0.1 has been installed and run on each of the named systems, on x86-64, with Rocky Linux standing in for Red Hat Enterprise Linux.

Why OTP 29, and nothing older? [A technical note](notes/01-why-ernest-requires-otp-29.md) goes through what Ernest uses of the newer releases, and what for.

Debian 12 and 13 and Ubuntu 22.04 to 26.04 have an older OTP of their own. The RabbitMQ team, whose server is written in Erlang, publishes OTP 29 for them on x86-64:

```
sudo apt install curl gnupg build-essential
curl -fsSL https://keys.openpgp.org/vks/v1/by-fingerprint/0A9AF2115F4687BD29803A206B73A36E6026DFCA |
    gpg --dearmor | sudo tee /usr/share/keyrings/com.rabbitmq.team.gpg > /dev/null
. /etc/os-release
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/com.rabbitmq.team.gpg]" \
    "https://deb1.rabbitmq.com/rabbitmq-erlang/$ID/$VERSION_CODENAME $VERSION_CODENAME main" |
    sudo tee /etc/apt/sources.list.d/rabbitmq-erlang.list
sudo apt update
sudo apt install erlang-nox erlang-dev
```

An image made with `--no-install-recommends` needs the package `libsctp1` too. Without it OTP prints a warning on standard output each time it starts.

On Red Hat Enterprise Linux 9 it is one package, and `el8`, `el10` or `fc42` stands for `el9` on version 8, version 10 or Fedora:

```
sudo dnf install make gcc \
    https://github.com/rabbitmq/erlang-rpm/releases/download/v29.2.1/erlang-29.2.1-1.el9.x86_64.rpm
```

To install the newest release, 1.0.1, check its archive, unpack it, build it and install it:

```
curl -LO https://github.com/ernest-language/ernest/releases/download/v1.0.1/ern-1.0.1.tar.gz
curl -LO https://github.com/ernest-language/ernest/releases/download/v1.0.1/ern-1.0.1.tar.gz.sha256
sha256sum -c ern-1.0.1.tar.gz.sha256
tar xzf ern-1.0.1.tar.gz
cd ern-1.0.1
make
sudo make install           # into /usr/local
cp /usr/local/share/doc/ernest/examples/hello.ern .
ern build hello.ern         # writes hello.erc, the compiled module
ern run hello.erc           # hello, world
ern shell                   # :quit to leave
man ern                     # the toolchain
man Ernest.List             # a module
```

The archive holds Ernest compiled, and a README that says where to begin. `make` compiles the two parts of Ernest in C for your machine. Every release is on the [releases page](https://github.com/ernest-language/ernest/releases). [`CHANGES.md`](CHANGES.md) says what each release changes, and what a program written for the previous release must change.

To build OTP 29 from its source, download the source archive from [erlang.org/downloads](https://www.erlang.org/downloads), unpack it, and run these commands in the directory the archive unpacks to:

```
./configure
make
sudo make install           # into /usr/local
```

OTP's `configure` wants the headers of ncurses and of OpenSSL, on Debian and Ubuntu the packages `libncurses-dev` and `libssl-dev`. Without OpenSSL's headers, OTP builds no `crypto` and no `ssl`, and Ernest needs both. A version manager such as kerl is one more way to get OTP 29. `erl -noshell -eval 'io:format("~s~n", [erlang:system_info(otp_release)]), halt().'` prints the release of the OTP on `PATH`.

From a clone, to work on Ernest itself:

```
git clone https://github.com/ernest-language/ernest.git
cd ernest
make
sudo make install           # into /usr/local
```

A clone is a development build, which connects only to nodes of the same build. For nodes on several machines, install a release (the deployment guide's [§2.2](guide/deployment.md#22-the-connection)). A clone's `bin/ern` runs in place, with nothing installed.

Two nodes on one machine take four more forms of `ern`. `ern config --config-dir` makes a node's directory with its key, and takes `--listen address:port` for a node that is dialed, as `foo` above is. `ern config --peer-dir` lists the other node in the file of the node that `--config-dir` names. `ern run --config-dir` starts a node that is no shell, such as `foo` above. `ern stop --config-dir` ends the node that `ern run --config-dir` started from the same directory. [The deployment guide](guide/deployment.md) walks through them.

`make install PREFIX=$HOME/.local` installs Ernest for you alone, with no `sudo`, provided `~/.local/bin` is on your `PATH`. `make uninstall`, with the same `PREFIX`, removes it. The Emacs mode is installed with the rest, as `share/emacs/site-lisp/ernest-mode.el`, and [`editors/emacs/README.md`](editors/emacs/README.md) says how to turn it on. There is no language server, so Ernest has no mode for another editor.

## License

Ernest is released under the Zero-Clause BSD license, 0BSD, the terms in [`LICENSE`](LICENSE). Third-party components are listed, with their licenses, in [`THIRD_PARTY_LICENSES`](THIRD_PARTY_LICENSES).
