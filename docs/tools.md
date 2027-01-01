# Tool guide

The [README](../README.md#tools) lists every tool with its arguments and result.

## Starting programs

- `command` runs directly, not through a shell. For pipes or `&&`, start `sh` with `["-c", "..."]`.
- `env` is added to the environment termpilot itself has. `TERM` is `xterm-256color` unless you set it.
- `cwd` defaults to the folder termpilot was started in.

## Reading the screen

- `text` has one line per row, without trailing spaces. `cursor_row` and `cursor_col` count from 0.
- Only the visible screen is returned. Lines that scrolled off are not available; pass more `rows` to
  `session_start` if you need them.
- After a program exits, `screen` still works and has `exited: true`. Full-screen programs such as vim
  restore the screen from before they started, so their last message is usually gone by then.

- `styles: true` adds every stretch of text that isn't in the default style, such as
  `{"row": 4, "col": 2, "text": "Open", "style": "bold reverse fg=#ff5a5f bg=4"}`. Use it to see
  which row is selected. A number is a palette color. Blank stretches are left out.

## Waiting

Wait after acting before you read, because the program needs time to react. `send_keys`, `paste` and
`mouse` do it in the same call if you pass `wait_for` or `quiet_ms`, and this also catches messages
that soon disappear. Text that was already visible counts only once the screen has changed, or at the
timeout. Or use the separate tools:

- **`wait_for`** is best when you know what should appear. `found` is `false` on a timeout. If the
  program exits without showing the text, you get an error with its exit status and last screen.
  Text that is already on the screen matches at once, including your own echoed typing.
- **`wait_idle`** is for when you don't know. It returns once nothing has changed for `quiet_ms`,
  counted from the start of the call, or when `timeout_ms` is up.

Other calls are served while a wait is pending.

## Keys

- Items are sent in order. Named keys are case-sensitive, except the letter after `Ctrl+`.
- `Ctrl+`, `Alt+` and `Shift+` go before a named key, and can be combined: `Ctrl+Shift+End`.
  For a capital letter, send `A`: `Shift+a` is an error.
- A newline in literal text is sent as Enter.
- To type the word "Enter", split it: `["En", "ter"]`.
- **Esc in vim:** vim waits about a second after Esc, in case it starts a longer key sequence. Keys
  you send right after it work, but the screen still shows `-- INSERT --` until then. To see normal
  mode, use `wait_idle` with `quiet_ms: 1200`.

## Mouse and paste

- `mouse` works only in programs that turn on mouse input. Others give an error.
- Aim with `text` that is on the screen exactly once, or with `row` and `col`, counted from 0. If the
  text is there more than once, the error lists where.
- `to_row` and `to_col` drag from the aim to there. `count: 2` is a double click. For
  `scroll_up` and `scroll_down`, `count` is the number of wheel steps, and `to_row` and `to_col` are an
  error.
- `paste` marks the text as pasted if the program asks for that, so an editor won't indent or run it
  line by line. Control characters other than newline and tab become spaces.

## Stopping

- To get a program's own exit code, quit it with its own keys, wait until `exited` is `true`, and then
  call `session_stop`.
- `session_stop` on a running program hangs up (signal 1) and returns the signal. A program that
  ignores this is killed after 2 seconds, and other calls wait meanwhile.
- A program stopped this way may leave files behind, such as vim's `.swp`.
- When stdin closes, or on `SIGINT`, `SIGTERM` or `SIGHUP`, termpilot kills every program it started.

## Limits

| Limit | Value |
|---|---|
| Sessions | 8; a finished one counts until `session_stop` |
| `timeout_ms` | 600,000 (10 minutes) |
| `rows` and `cols` | 1 to 1,000 |
| Input a program has not read | 1 MiB |

## Errors

Failures come back as tool errors (`isError: true`) with a message:

| Message | Meaning |
|---|---|
| `unknown session 's9'` | never started, or already stopped |
| `the process has exited (exit code 0)` | it can't take keys, a resize or a wait for new text |
| `all 8 sessions are in use; ...` | stop one first |
| `could not start '...': ...` | the program or `cwd` does not exist, or can't be run |
| `unknown key 'Ctrl+1': ...` | `Ctrl+` and `Alt+` take one letter or a named key |
| `the program can't tell 'Ctrl+Enter' ...` | terminals send the same byte for both |
| `the program has not turned on mouse input; ...` | use keys |
| `'...' is on the screen 2 times: ...` | aim with `row` and `col` |
| `the process is not reading its input; ...` | it has 1 MiB of unread keys |
| `bad arguments: ...` | a field is missing, misspelled or of the wrong type |
