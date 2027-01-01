# termpilot

Playwright for the terminal. termpilot runs any terminal program in a hidden terminal, so an AI agent,
a test or a script can read the screen, press keys and wait for text. It is one binary that speaks MCP
over stdio, written in [Blood](https://github.com/anomalyco/blood).

## Install

termpilot runs on macOS 15+ (Apple Silicon) and Linux (glibc 2.27+). There are no prebuilt binaries
yet, so you build it with Blood and Clang (on a Mac, `xcode-select --install`; on Linux, Clang 18+).
The finished binary needs neither.

```sh
# 1. Blood, the compiler
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"

# 2. termpilot
git clone https://github.com/onekind-tech/termpilot.git
cd termpilot
mkdir -p dist
blood build termpilot.main --release -o dist/termpilot

# 3. Add it to Claude Code
claude mcp add termpilot -- "$PWD/dist/termpilot" mcp
```

If step 2 stops with `dlopen refused ... libLLVM.dylib`, add `--lto thin` to the build command
([why](docs/development.md#build-problems)).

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
$ dist/termpilot run -- cat
hello Space world Enter
Ctrl+d
```

**From code.** Any MCP client works; see [TypeScript and Go examples](docs/clients.md).

## Test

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
| Linux arm64, glibc 2.27+ | tested on Ubuntu 24.04 |
| Linux x86-64, glibc 2.27+ | Blood supports it; not tested here yet |
| The BSDs, illumos | not possible yet: Blood 0.0.30 has no target for them |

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
