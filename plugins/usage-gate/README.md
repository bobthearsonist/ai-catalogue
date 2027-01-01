# Usage gate

Stops Claude Code at 90% of your 5-hour or weekly usage limit, whichever comes first, so you
decide what the rest goes to. It stops new messages and also tool calls, so subagents and
background sessions stop too.

```mermaid
%%{init: {"theme": "neutral"}}%%
graph TB
  claude["Claude Code"]:::outside
  line["The gate's status line script"]:::ours
  yours["Your own status line"]:::outside
  state[("Last reading<br/>percent used, reset time")]:::ours
  work["Your message,<br/>or a tool call"]:::outside
  gate["The gate"]:::ours
  result["Goes on,<br/>or stops at 90%"]:::outside
  claude -->|"how much you have used"| line
  line -->|"runs it as before"| yours
  line ==>|"writes"| state
  state ==>|"read before each one"| gate
  work -->|"waits for"| gate
  gate -->|"decides"| result
  classDef ours fill:#dcebfb,stroke:#1f5fa8,stroke-width:2px,color:#0d2743
  classDef outside fill:#f3f5f7,stroke:#8a949e,color:#22272c
```

*D1. How the gate knows your usage. Blue is this plugin, grey is outside it. Without the thick path, it stops nothing.*

## Set it up

1. Install the plugin, then start a new session:

   ```bash
   claude plugin marketplace add bobthearsonist/ai
   claude plugin install usage-gate@bobthearsonist
   ```

   With the `ai` toolkit, [add it to `local.yaml`](../../README.md#use-it-with-the-toolkit) instead.
2. If you want a status line of your own, such as [this one](../../statusline/README.md), set it up first. Then run
   `/usage-gate:usage-gate` and ask it to connect the gate. Your status line looks the same as before.
3. After the next reply, check in a terminal that it works. This sets the limit to 0% for one message, which must be
   stopped with `USAGE GATE`:

   ```bash
   USAGE_GATE_5H=0 claude -p "hi"
   ```

Step 2 is needed because Claude Code tells only the status line how much you have used. Until it
is connected, the plugin says so at the start of each session.

You need a claude.ai subscription and Bash, which on Windows comes with Git.

## When it stops you

| You want | Do this |
|---|---|
| To go on in this session | Start a message with `OVERRIDE`. It lasts until the 5-hour limit resets, or 5 hours if the weekly limit stopped you |
| It off in every session for 24 hours | `! touch ~/.claude/usage-gate/off` |
| It back on early | `! rm -rf ~/.claude/usage-gate/off ~/.claude/usage-gate/overrides` |
| Another percentage | Set `USAGE_GATE_5H` or `USAGE_GATE_7D` under `env` in `settings.json` |

Agents can't do these for you: the gate refuses their changes to its files. That stops an agent
that reaches for them, not a script written to get around it.

## Wake the sessions it stopped (optional)

A stopped session doesn't start again by itself. `resume-after-limit.mjs` tells the ones still
waiting to continue once the 5-hour limit has reset, and also those that ran into Claude Code's
own 5-hour limit. It leaves out sessions you unlocked and sessions stopped by the weekly limit.

It needs Node, and you have to schedule it yourself:

- **Windows:** run this once in PowerShell. It checks every 30 minutes.
  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File "$HOME\.claude\usage-gate\register-task.ps1"
  ```
- **macOS and Linux:** have launchd or cron run `node ~/.claude/usage-gate/resume-after-limit.mjs`
  every 30 minutes.

Add `--dry-run` to see which sessions it would message. All of them start again in the same check,
so many waiting sessions can use up the new window quickly.

## Good to know

- A session that is already writing an answer finishes it. The gate acts on the next message
  or tool call.
- Usage is only as fresh as the last status line update, so you can pass 90% by a little.
- If a limit is reset early, the old percentage stays until the time it was due to reset.
  Delete `~/.claude/usage-gate/state` to clear it.
