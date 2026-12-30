# Usage gate

Stops Claude Code at 90% of your 5-hour or weekly usage limit, whichever comes first, so you
decide what the rest goes to. It stops new messages and also tool calls, so subagents and
background sessions stop too.

## Set it up

1. Install the plugin and start a new session.
2. Run `/usage-gate:usage-gate` and ask it to connect your status line.

Step 2 is needed because Claude Code tells only the status line how much you have used. Your
own status line keeps working. Until it is connected, the plugin says so at the start of each
session.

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

## Good to know

- A session that is already writing an answer finishes it. The gate acts on the next message
  or tool call.
- A stopped session doesn't start again by itself when the limit resets. Its ID stays in
  `~/.claude/usage-gate/stopped/`, with when it stopped and when the limit resets, until it goes
  on or you unlock it. A script of your own can use that to message the ones still waiting.
- Usage is only as fresh as the last status line update, so you can pass 90% by a little.
- If a limit is reset early, the old percentage stays until the time it was due to reset.
  Delete `~/.claude/usage-gate/state` to clear it.
