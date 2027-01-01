# Development

| Folder | Package | What it does |
|---|---|---|
| `engine/` | `termpilot.engine` | sessions: one pty child and one `vt` emulator each; no MCP or CLI code |
| `server/` | `termpilot.server` | the MCP tools and the stdio loop |
| `cli/` | `termpilot` | the `termpilot` command |
| `fixture/` | `counter` | the counter app the tests drive |

Run `blood check`, `blood lint` and `blood test` after every edit. The end-to-end tests build the
fixture with the `blood` on your `PATH`, then start it and programs such as `cat`, `sh` and `sleep`.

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
