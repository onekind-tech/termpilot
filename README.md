# termpilot

Playwright for the terminal. termpilot runs any terminal program in a hidden terminal, so an AI agent,
a test or a script can read the screen, press keys and wait for text. It is one binary that speaks MCP
over stdio, written in [Blood](https://github.com/anomalyco/blood).

## Use cases

- **Let an agent check the terminal app it is building.** It starts the app, presses keys, reads the
  screen and fixes what looks wrong, instead of guessing from the code.
- **Test a TUI end to end.** Drive menus, forms and shortcuts from your test suite and check what is
  on screen, on your machine or in CI.
- **Get through interactive prompts.** Installers, setup wizards and `git rebase -i` need a real
  terminal, which an agent's plain shell usually can't give them.
- **Work in REPLs and debuggers.** Keep `python`, `psql` or `gdb` open across many steps without
  losing state.
- **Watch long-running programs.** Start a dev server or `top`, wait for a line to appear, and read
  the screen whenever you need it.
- **Check layouts at different sizes.** Resize the terminal and see whether the screen still fits.

## Install

On macOS 15+ (Apple Silicon) or any Linux (x86-64 or arm64):

```sh
curl -fsSL https://raw.githubusercontent.com/onekind-tech/termpilot/main/install.sh | sh
```

This checks the download against its checksum and puts one binary in `~/.local/bin`. Then add it to
Claude Code:

```sh
claude mcp add termpilot -- ~/.local/bin/termpilot mcp
```

To build it yourself, see [building from source](docs/development.md#build-from-source).

## Examples

**Ask your agent.** In a new Claude Code session:

> Use termpilot to open vim, write a haiku to /tmp/haiku.txt, save and quit. Show me each screen.

> Run `top` with termpilot and tell me what is using the most CPU.

> Start my app with termpilot, press Down twice and Enter, and check that the details page opens.

**What the agent calls:**

```text
session_start {"command": "python3", "args": ["-q"]}            -> {"session": "s1"}
wait_for      {"session": "s1", "text": ">>> "}                 -> {"found": true, "screen": {...}}
send_keys     {"session": "s1", "keys": ["6 * 7", "Enter"]}     -> ok
wait_for      {"session": "s1", "text": "42"}                   -> {"found": true, "screen": {...}}
session_stop  {"session": "s1"}                                 -> {"signal": 1}
```

**By hand, without an agent.** Each line you type is keys separated by spaces, and the screen is
printed after it:

```console
$ termpilot run -- cat
hello Space world Enter
Ctrl+d
```

**From code.** Any MCP client works; see [TypeScript and Go examples](docs/clients.md).

## Test

From a clone of this repo, with [Blood and Clang](docs/development.md#build-from-source) installed:

```sh
blood check
blood test
```

The suite starts real programs in real terminals and takes a few seconds. Expect `failed=0`.

## Tools

| Tool | Arguments | Result |
|---|---|---|
| `session_start` | `command`, `args?`, `cwd?`, `rows=24`, `cols=80`, `env?` | `{session}` |
| `screen` | `session` | `{text, cursor_row, cursor_col, rows, cols, exited}` |
| `send_keys` | `session`, `keys` | `ok` |
| `wait_for` | `session`, `text`, `timeout_ms=5000` | `{found, screen}` |
| `wait_idle` | `session`, `quiet_ms=300`, `timeout_ms=5000` | `{screen}` |
| `resize` | `session`, `rows`, `cols` | `ok` |
| `session_stop` | `session` | `{exit_code}` or `{signal}` |

`keys` are literal text or named keys: `Enter`, `Tab`, `Esc`, `Backspace`, `Up`, `Down`, `Left`,
`Right`, `Home`, `End`, `PageUp`, `PageDown`, `F1` to `F12`, `Ctrl+<letter>` and `Alt+<letter>`.

The [tool guide](docs/tools.md) covers waiting, exit codes, limits and errors.

Programs run with your permissions. termpilot is not a sandbox.

## Platforms

| Platform | Status |
|---|---|
| macOS 15+ on Apple Silicon | tested |
| Linux arm64 | tested on Ubuntu 18.04 and 24.04, Debian 12 and Alpine |
| Linux x86-64 | tested on Ubuntu 24.04 |
| Intel Macs | no binary |
| The BSDs, illumos | not possible yet: Blood 0.0.30 has no target for them |

The Linux binaries are static, so they don't depend on the distribution's C library.

## Transcript

Claude Code driving the counter fixture (`fixture/main.blood`) through the release binary. `>` is a
tool call and `<` is its result.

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

## License

[MIT](LICENSE)
