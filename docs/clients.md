# Use termpilot from code

`termpilot mcp` is a standard MCP server on stdin and stdout, so any MCP SDK that can start a stdio
server can drive it. Results are in `structuredContent`. In both examples, `TERMPILOT` is the path to
the binary, and the output is `true`.

## TypeScript

```sh
npm install @modelcontextprotocol/sdk
```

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

## Go

```sh
go get github.com/modelcontextprotocol/go-sdk
```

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

## Other languages

Python, Rust, Java and C# have MCP SDKs too. Start `termpilot` with the argument `mcp` and call the
same tools. These have not been tried here.
