# termpilot

[![ci](https://github.com/onekind-tech/termpilot/actions/workflows/ci.yml/badge.svg)](https://github.com/onekind-tech/termpilot/actions/workflows/ci.yml)

**Playwright for the terminal.** termpilot lets an AI agent, a test or a script run any terminal
program, read its screen, press keys and wait for text. It is a single binary that works with any MCP
client, such as Claude Code.

```text
session_start {"command": "python3", "args": ["-q"]}            -> {"session": "s1"}
wait_for      {"session": "s1", "text": ">>> "}                 -> {"found": true, "screen": {...}}
send_keys     {"session": "s1", "keys": ["6 * 7", "Enter"],
               "wait_for": "42"}                              -> {"found": true, "screen": {...}}
```

## Install

On macOS 15+ (Apple Silicon) or Linux (x86-64 or arm64):

```sh
curl -fsSL https://raw.githubusercontent.com/onekind-tech/termpilot/main/install.sh | sh
```

This puts one binary in `~/.local/bin`, after verifying its checksum. You can also
[build from source](docs/development.md#build-from-source).

## Quick start

Add it to Claude Code:

```sh
claude mcp add termpilot -- ~/.local/bin/termpilot mcp
```

Then, in a new session, ask for something like:

> Use termpilot to open vim, write a haiku to /tmp/haiku.txt, save and quit. Show me each screen.

> Run `top` with termpilot and tell me what is using the most CPU.

> Start my app with termpilot, press Down twice and Enter, and check that the details page opens.

To try it without an agent, type keys separated by spaces. The screen is printed after each line:

```console
$ ~/.local/bin/termpilot run -- cat
hello Space world Enter
Ctrl+d
```

## Use cases

- **Build terminal apps with an agent.** It can run the app, press keys and see what is wrong,
  instead of guessing from the code.
- **Test a TUI end to end.** Drive menus, forms and shortcuts, and check what is on screen.
- **Get through interactive prompts**, such as installers, setup wizards and `git rebase -i`.
- **Work in REPLs and debuggers**, such as `python`, `psql` and `gdb`, without losing state between
  steps.
- **Watch long-running programs.** Start a dev server and wait for the line that says it is ready.
- **Check layouts at different sizes** by resizing the terminal.

## Tools

| Tool | Arguments | Result |
|---|---|---|
| `session_start` | `command`, `args?`, `cwd?`, `rows=24`, `cols=80`, `env?` | `{session}` |
| `screen` | `session`, `styles=false` | `{text, cursor_row, cursor_col, rows, cols, exited}`, or `{screen, styles}` |
| `send_keys` | `session`, `keys`, *wait* | `ok`, or as the wait |
| `paste` | `session`, `text`, *wait* | `ok`, or as the wait |
| `mouse` | `session`, `action=click`, `text?` or `row?` and `col?`, `to_row?`, `to_col?`, `button=left`, `count=1`, *wait* | `ok`, or as the wait |
| `wait_for` | `session`, `text`, `timeout_ms=5000` | `{found, screen}` |
| `wait_idle` | `session`, `quiet_ms=300`, `timeout_ms=5000` | `{screen}` |
| `resize` | `session`, `rows`, `cols` | `ok` |
| `session_stop` | `session` | `{exit_code}` or `{signal}` |

*wait* is `wait_for` (a text) or `quiet_ms`, with `timeout_ms=5000`: act, wait and get the screen in
one call.

`keys` are literal text or named keys: `Enter`, `Tab`, `Esc`, `Backspace`, `Delete`, `Insert`, `Up`, `Down`, `Left`,
`Right`, `Home`, `End`, `PageUp`, `PageDown`, `F1` to `F12`, `Ctrl+<letter>` and
`Alt+<letter>`. `Ctrl+`, `Alt+` and `Shift+` also go before a named key, such as `Shift+Tab`.

Programs run with your permissions. termpilot is not a sandbox.

## Documentation

- [Tool guide](docs/tools.md): waiting, keys, exit codes, limits and errors
- [Use it from code](docs/clients.md): TypeScript and Go examples
- [Development](docs/development.md): building, design, CI and releases

## Platforms

| Platform | Status |
|---|---|
| macOS 15+ on Apple Silicon | tested |
| Linux arm64 | tested on Ubuntu 18.04 and 24.04, Debian 12 and Alpine |
| Linux x86-64 | tested on Ubuntu 24.04 |
| Intel Macs | no binary |
| The BSDs, illumos | not possible yet: Blood has no target for them |

The Linux binaries are static, so they don't depend on the distribution's C library.

## Test

With [Blood and Clang](docs/development.md#build-from-source) installed, run this in a clone of the repo:

```sh
blood check
blood test
```

The tests start real programs in real terminals and take a few seconds. Expect `failed=0`.

<details>
<summary>Transcript: Claude Code driving the test app in <code>fixture/</code></summary>

`>` is a tool call and `<` is its result.

```text
> session_start {"command": "/path/to/counter", "rows": 8, "cols": 40}
< {"session":"s1"}
> wait_for {"session": "s1", "text": "Count: 0"}
< {"found":true,"screen":{"text":"\n Count: 0\n  Add one\n Enter adds one, q quits\n\n\n\n","cursor_row":7,"cursor_col":0,"rows":8,"cols":40,"exited":false}}
> send_keys {"session": "s1", "keys": ["Enter", "Enter", "Enter"]}
< ok
> wait_for {"session": "s1", "text": "Count: 3"}
< {"found":true,"screen":{"text":"\n Count: 3\n  Add one\n Enter adds one, q quits\n\n\n\n","cursor_row":1,"cursor_col":9,"rows":8,"cols":40,"exited":false}}
> send_keys {"session": "s1", "keys": ["q"]}
< ok
> wait_idle {"session": "s1"}
< {"screen":{"text":"\n\n\n\n\n\n\n","cursor_row":0,"cursor_col":0,"rows":8,"cols":40,"exited":true}}
> screen {"session": "s1"}
< {"text":"\n\n\n\n\n\n\n","cursor_row":0,"cursor_col":0,"rows":8,"cols":40,"exited":true}
> session_stop {"session": "s1"}
< {"exit_code":0}
```

</details>

## License

[MIT](LICENSE)

---

Built with 🩸 [Blood](https://github.com/anomalyco/blood) by [onekind.tech](https://onekind.tech)
