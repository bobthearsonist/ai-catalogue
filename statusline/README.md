# Status line

A status line for Claude Code that shows how much of the context window and of your usage limits
is used, and which project, branch and account a session belongs to.

```text
Opus 5 │ ctx:42% │ $1.5000 │ 5h:61% (2h01m→2:28pm) 7d:23% (3d01h→Sat 11:28am) │ main │ demo │ @example │ <session ID> │ ↓1.2M ↑8.9K
```

| Part | Meaning |
|---|---|
| `Opus 5` | Model |
| `ctx:42%` | Context window used |
| `$1.5000` | Cost of the session |
| `5h:61% (2h01m→2:28pm)` | 5-hour limit used, time left until it resets, and when that is |
| `7d:23% (…)` | The same for the weekly limit |
| `main` | Git branch |
| `demo` | Folder |
| `@example` | Domain of the account's email address, to tell accounts apart |
| `<session ID>` | For resuming the session |
| `↓1.2M ↑8.9K` | Input and output tokens |

Branch, folder, account and session ID are left out when there are none. Once a limit is used up,
the line also shows this month's spend on usage credits. Only then does it start `claude` in the
background to ask, at most once every 5 minutes and without sending a prompt. It keeps the answer
in `~/.claude`.

## Set it up

You need [`jq`](https://jqlang.org/) and Bash, which on Windows comes with Git.

1. Copy [`statusline.sh`](statusline.sh) to `~/.claude/statusline.sh`, or link it there.
2. Add this to `~/.claude/settings.json`:

   ```json
   "statusLine": { "type": "command", "command": "bash ~/.claude/statusline.sh", "refreshInterval": 60 }
   ```

   `refreshInterval` is in seconds. It keeps the countdowns moving while a session is idle.

## With the usage gate

The [`usage-gate`](../plugins/usage-gate/README.md) plugin has to be the status line itself, because
that is how it learns your usage. Its script then runs the command in
`~/.claude/usage-gate/my-statusline.sh`, so both work together:

1. Put this line in `~/.claude/usage-gate/my-statusline.sh`:

   ```bash
   bash ~/.claude/statusline.sh
   ```

2. In `settings.json`, set the command to `bash ~/.claude/usage-gate/statusline.sh`.

If this status line is already set up, `/usage-gate:usage-gate` makes both changes for you.
