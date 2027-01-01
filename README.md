# termpilot

Playwright for the terminal, written in [Blood](https://github.com/anomalyco/blood). It runs any
terminal program in a hidden terminal, so an AI agent, a test or a script can read the screen, press
keys and wait for text. It is an MCP server on stdio, so anything with an MCP client can use it.

## Platforms

| Platform | Status |
|---|---|
| macOS 15+ on Apple Silicon | tested |
| Linux arm64, glibc 2.27+ | tested on Ubuntu 24.04 |
| Linux x86-64, glibc 2.27+ | Blood supports it; not tested here yet |
| Other Unix (the BSDs, illumos) | not possible yet: Blood 0.0.30 has no target for them |

## Install

You need Clang (Xcode Command Line Tools on macOS) and Blood:

```sh
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"
```

`workspace.blood` pins the compiler to 0.0.30. Then, in this folder:

```sh
mkdir -p dist
blood build termpilot.main --release -o dist/termpilot
```

If a Mac build stops with `dlopen refused /usr/local/opt/llvm/lib/libLLVM.dylib`, Blood 0.0.30 has
picked up an Intel Homebrew LLVM. Add `--lto thin` to build with Apple Clang instead.

## Add it to Claude Code

```sh
claude mcp add termpilot -- /absolute/path/to/termpilot mcp
```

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

- **Commands** run directly, not through a shell. For pipes, start `sh` with `["-c", "..."]`.
- **Screen text** has one line per row, without trailing spaces. The cursor counts from 0.
- **Keys** are literal text or one of `Enter`, `Tab`, `Esc`, `Backspace`, `Up`, `Down`, `Left`,
  `Right`, `Home`, `End`, `PageUp`, `PageDown`, `F1` to `F12`, `Ctrl+<letter>` and `Alt+<letter>`.
  To type the word "Enter", split it: `["En", "ter"]`.
- **`wait_idle`** counts its quiet time from the start of the call, so it is safe right after `send_keys`.
- **After a program exits**, `screen` still shows its last output with `exited: true`. `send_keys`,
  `resize` and a `wait_for` whose text isn't there fail with the exit status.
- **Exit codes:** `session_stop` hangs up a program that is still running and reports the signal. To
  get its own exit code, wait until `exited` is true first.

## Limits

- At most 8 sessions. A finished one counts until `session_stop`.
- Waits last at most 10 minutes. Other calls are served while one is pending.
- `session_stop` gives a program 2 seconds after the hangup, then kills it. Other calls wait meanwhile.
- Each session keeps 1,000 lines of scrollback and at most 1 MiB of unread input.
- When stdin closes, or on `SIGINT`, `SIGTERM` or `SIGHUP`, the server kills every child.

Programs run with your permissions. termpilot is not a sandbox.

## Use it from code

TypeScript, with `@modelcontextprotocol/sdk`:

```js
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StdioClientTransport } from "@modelcontextprotocol/sdk/client/stdio.js";

const client = new Client({ name: "demo", version: "1.0.0" });
await client.connect(new StdioClientTransport({ command: process.env.TERMPILOT, args: ["mcp"] }));
const call = async (name, args) => (await client.callTool({ name, arguments: args })).structuredContent;

const { session } = await call("session_start", { command: "cat" });
await call("send_keys", { session, keys: ["hello", "Enter"] });
console.log((await call("wait_for", { session, text: "hello" })).found);
await call("session_stop", { session });
await client.close();
```

Go, with `github.com/modelcontextprotocol/go-sdk`:

```go
package main

import (
	"context"
	"fmt"
	"log"
	"os"
	"os/exec"

	"github.com/modelcontextprotocol/go-sdk/mcp"
)

func main() {
	ctx := context.Background()
	client := mcp.NewClient(&mcp.Implementation{Name: "demo", Version: "1.0.0"}, nil)
	conn, err := client.Connect(ctx, &mcp.CommandTransport{Command: exec.Command(os.Getenv("TERMPILOT"), "mcp")}, nil)
	if err != nil {
		log.Fatal(err)
	}
	defer conn.Close()
	call := func(name string, args map[string]any) map[string]any {
		res, err := conn.CallTool(ctx, &mcp.CallToolParams{Name: name, Arguments: args})
		if err != nil {
			log.Fatal(err)
		}
		out, _ := res.StructuredContent.(map[string]any)
		return out
	}
	id := call("session_start", map[string]any{"command": "cat"})["session"]
	call("send_keys", map[string]any{"session": id, "keys": []string{"hello", "Enter"}})
	fmt.Println(call("wait_for", map[string]any{"session": id, "text": "hello"})["found"])
	call("session_stop", map[string]any{"session": id})
}
```

In both, `TERMPILOT` is the path to the binary. Python, Rust, Java and C# have MCP SDKs that start a
stdio server the same way.

## Try it by hand

`termpilot run -- <cmd>` prints the screen after each line of keys. Keys are separated by spaces, and
`Space` is a space:

```console
$ printf 'hi Space there Enter\nCtrl+d\n' | termpilot run -- cat
```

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

## Develop

| Folder | Package | What it does |
|---|---|---|
| `engine/` | `termpilot.engine` | sessions: one pty child and one `vt` emulator each |
| `server/` | `termpilot.server` | the MCP tools and the stdio loop |
| `cli/` | `termpilot` | the `termpilot` command |
| `fixture/` | `counter` | the counter app the tests drive |

```sh
blood check
blood test
```

The tests build the fixture with the `blood` on your `PATH` and start real programs (`cat`, `sh`, `sleep`).
