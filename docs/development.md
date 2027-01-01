# Development

| Folder | Package | What it does |
|---|---|---|
| `engine/` | `termpilot.engine` | sessions: one pty child and one `vt` emulator each; no MCP or CLI code |
| `server/` | `termpilot.server` | the MCP tools and the stdio loop |
| `cli/` | `termpilot` | the `termpilot` command |
| `fixture/` | `counter` | the counter app the tests drive |

Run `blood check`, `blood lint` and `blood test` after every edit. The end-to-end tests build the
fixture with the `blood` on your `PATH`, then start it and programs such as `cat`, `sh` and `sleep`.

## Build from source

You need Clang (on a Mac, `xcode-select --install`; on Linux, Clang 18+) and Blood:

```sh
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"

git clone https://github.com/onekind-tech/termpilot.git
cd termpilot
mkdir -p dist
blood build termpilot.main --release -o dist/termpilot
```

On Linux this binary needs a C library at least as new as the one on the machine that built it. For a
static binary that runs on any distribution, install `musl-dev` and add
`--target x86_64-unknown-linux-musl` or `--target aarch64-unknown-linux-musl`.

## CI and releases

The `ci` workflow tests and builds on macOS arm64, Linux x86-64 and Linux arm64 for every push to
`main` and every pull request.

To release, set `VERSION` in `server/server.blood` and `version` in the `package.blood` files, push,
then push a matching tag such as `v0.2.0`. The workflow stops if the tag and `termpilot --version`
differ. Otherwise it publishes the binaries and `SHA256SUMS`, which `install.sh` downloads.

## How it works

The server is one thread. It waits in one `poll` call for stdin, signals and every program's
terminal. A `wait_for` or `wait_idle` is kept in a list and answered later, so it never holds up other
calls. Terminals are non-blocking, so a program that stops reading can't hang the server.

## Compiler version

`workspace.blood` pins Blood 0.0.30. Blood is pre-alpha and changes often. To move to a new version,
run `blood toolchain use X.Y.Z`, then `blood pkg update`, and run the tests.

## Build problems

**`dlopen refused /usr/local/opt/llvm/lib/libLLVM.dylib`** on a Mac: Blood 0.0.30 found an LLVM for
Intel Macs, installed by Homebrew, and can't load it. Build through Apple Clang instead:

```sh
blood build termpilot.main --release --lto thin -o dist/termpilot
```
