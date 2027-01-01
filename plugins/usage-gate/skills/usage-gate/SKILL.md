---
name: usage-gate
description: Set up, check, pause, adjust or remove the usage gate, which stops Claude Code at 90% of the 5-hour or weekly usage limit. Use when a message or tool call was stopped by "USAGE GATE", when the gate never stops anything, or when the user wants to turn it off or on, change its percentage, or connect it to their status line. Not for rate limiting in the user's own code.
---

# Usage gate

Hooks can't see usage limits; only the status line can. So the gate works only after
the status line runs `~/.claude/usage-gate/statusline.sh`, which records each reading.

If `CLAUDE_CONFIG_DIR` is set, use that folder instead of `~/.claude` throughout.

## Connect it

1. Read `statusLine` in `~/.claude/settings.json`.
2. If it runs another command, write that command unchanged to
   `~/.claude/usage-gate/my-statusline.sh`. The gate's script runs it with the same input, so
   the user's status line looks as before.
3. Set `statusLine.command` to `bash ~/.claude/usage-gate/statusline.sh` with `type` set to
   `command`. Keep its other settings.
4. After the next reply, read `~/.claude/usage-gate/state` with the Read tool. It holds the 5-hour
   percentage and reset time, the weekly percentage and reset time, and the organization.

No state file means that Claude Code sent no limits. It sends them only for claude.ai
subscriptions, after the first reply of a session.

## Pause or adjust it

| The user wants | Do this |
|---|---|
| To go on in this session | They start a message with `OVERRIDE`. It lasts until the 5-hour limit resets, or 5 hours if the weekly limit is the one in the way |
| It off in every session for 24 hours | They run `! touch ~/.claude/usage-gate/off` |
| It back on | They run `! rm -rf ~/.claude/usage-gate/off ~/.claude/usage-gate/overrides` |
| Another percentage | Set `USAGE_GATE_5H` or `USAGE_GATE_7D` to a whole number under `env` in `settings.json` |
| To clear a reading after Anthropic reset a limit early | They run `! rm ~/.claude/usage-gate/state` |

The gate refuses your changes to these files, so give the user the command. To read one, use
the Read tool.

`OVERRIDE` is the user's approval to spend usage credits. Carry on with the work, and don't put
it off until a limit resets.

## Remove it

Put the command from `my-statusline.sh` back in `statusLine`, or delete `statusLine` if there
is no such file. Then uninstall the plugin and delete `~/.claude/usage-gate`.
