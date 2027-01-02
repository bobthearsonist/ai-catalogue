# Status line

A status line for Claude Code that shows what a session is running and where, and how much of the
context window and of your usage limits is used.

```text
Opus 5·high·ultra ○ │ ws demo │ wt api-fix-login │ br fix/login
ctx ▰▰▰▰▱▱▱▱▱▱ 42% │ 5h ▰▰▰▰▰▰▱▱▱▱ 61% → 2:28pm │ 7d ▰▰▱▱▱▱▱▱▱▱ 23% → Sat 11:28am │ $1.50 │ ↓1.2M ↑8.9K │ @example │ <session ID>
```

| Part | Meaning |
|---|---|
| `Opus 5·high·ultra ○` | Model, effort level, and whether ultracode is on (`●`) or off (`○`) for the session |
| `ws` | Workspace: the folder that Claude Code was started in |
| `wt` or `dir` | Folder that the session is in now: `wt` if that is a linked Git worktree, otherwise `dir` |
| `br` | Git branch of that folder |
| `ctx` | Context window used |
| `5h`, `7d` | 5-hour and weekly limit used, and when they reset |
| `$1.50` | Cost of the session |
| `↓1.2M ↑8.9K` | Input and output tokens |
| `@example` | Domain of the account's email address, to tell accounts apart |
| `<session ID>` | For resuming the session |

The bars are green, then yellow from 70% and red from 90%. Effort, account and session are left out
when there are none. Claude Code doesn't tell a status line about ultracode, so the script reads it
from the session's transcript, and a change may only show after your next prompt.

Once a limit is used up,
the second row also shows this month's spend on usage credits. Only then does it start `claude` in the
background to ask, at most once every 5 minutes and without sending a prompt. It keeps the answer
in `~/.claude`.

## Set it up

You need [`jq`](https://jqlang.org/) and Bash, which on Windows comes with Git.

1. Copy [`statusline.sh`](statusline.sh) to `~/.claude/statusline.sh`, or link it there.
2. Add this to `~/.claude/settings.json`:

   ```json
   "statusLine": { "type": "command", "command": "bash ~/.claude/statusline.sh", "refreshInterval": 60 }
   ```

   `refreshInterval` is in seconds. It keeps the line current while a session is idle.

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
