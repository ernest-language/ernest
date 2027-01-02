# Packages

These are libraries and programs written in Ernest. They do not come with Ernest: you [download the ones you want](#use-a-package). You can also [write your own](#write-a-package).

## The packages

- [ernest-epx](https://github.com/joagre/ernest-epx), 0BSD, Linux on x86-64: A 2-D library of pixmaps and their pixels over epx, the pixel library for Erlang, with a window that shows a pixmap on the screen.
- [ernest-http](https://github.com/joagre/ernest-http), 0BSD: A library of HTTP/1.1 over `Tcp`, for a server or client: it reads and writes requests and responses, with their URLs, cookies and dates.
- [ernest-httpd](https://github.com/joagre/ernest-httpd), 0BSD: A web server, which ernest-lang.org runs on: static files over TLS, and a terminal in the browser connected to a program on the server.
- [ernest-libsodium](https://github.com/joagre/ernest-libsodium), 0BSD, Linux on x86-64: A library over libsodium, the cryptography library, through its Erlang binding `libsodium`, with a module for each page of libsodium's documentation, such as authenticated encryption, signatures and password hashing.
- [ernest-matrix](https://github.com/joagre/ernest-matrix), 0BSD, Linux on x86-64: A typed library of matrices over `matrix`, Erlang's matrix library: a matrix's type names its dimensions and element kind, so the compiler refuses a product that does not fit.

## Use a package

This example uses the package `http`, and every package is used the same way.

**1. Name it.** The button on the package's line copies its entry. Paste the entry into the list `packages` of the file `package.conf`, in your program's directory. If there is no such file, create it like this, with your version of Ernest, which `ern --version` prints:

```json
{
  "ernest": "1.0.0",
  "packages": [
    {"name": "http", "version": "0.6.0", "url": "https://github.com/joagre/ernest-http/releases/download/v0.6.0/http-0.6.0.tar.gz", "sha256": "a41560c5…"}
  ]
}
```

**2. Download it.** One command downloads the package to the directory `lib`, and every package that it needs:

```console
$ ern unpack --download
ern unpack: downloading https://github.com/joagre/ernest-http/releases/download/v0.6.0/http-0.6.0.tar.gz
```

**3. Call it.** The package's manual pages show its functions. This is `src/main.ern`, which `ern build src` builds and `ern run build/main.erc` runs:

```ernest
export fn main() : Unit =
    Io.println(Http.date(0))
```

Good to know:

- The `sha256` above is cut short. The button copies it whole.
- A package that says Linux on x86-64 holds C compiled for that system. For another system, see its README.
- A package may hold C that is not compiled. `ern unpack` then shows the command that compiles it.
- A listing here is not a review. A package's code can do anything your user account can.
- If you use git, add `lib/` to `.gitignore`. To keep the packages' archives in git instead, so that your program can always be built, see [the guide's §9.6](../guide/language.md#96-packages).
- For small programs without a `package.conf`, press Download on the package's line and run `ern install http-0.6.0.tar.gz` once. Every such program then finds the package.

[The guide's §9.6](../guide/language.md#96-packages) explains packages in full.

## Write a package

Start from [ernest-template](https://github.com/ernest-language/ernest-template), a repository with a layout, a Makefile and checks in place. Press *Use this template* on its GitHub page, or clone it:

```console
$ git clone https://github.com/ernest-language/ernest-template ernest-leaf
$ cd ernest-leaf
$ rm -rf .git
$ git init
```

Then follow [the last section of its README](https://github.com/ernest-language/ernest-template#beginning-from-the-template). [The guide's §9.7](../guide/language.md#97-writing-a-package) shows how to start from an empty directory instead, and how to release a package.

To have your package listed here, [open an issue](https://github.com/ernest-language/ernest/issues/new?template=package.yml) with the address of its repository. The name of a package listed here is taken, so choose another for yours.
