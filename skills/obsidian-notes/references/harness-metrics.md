# Harness metrics — Claude Code

Where to find the SKILL.md required fields (`Time`, `Tokens`, `Cost`, `Turns`, `Tools Used`, `Harness`, `Model`, `Session`) when running under Claude Code. Other harnesses get their own sections as they're used — for now, ask the user once for missing fields under any harness that isn't documented here.

## Project ID

Useful for filtering session histories, grouping cross-session work, and addressing `~/.claude/projects/<project_id>/*.jsonl`. Derived from `pwd` with path separators replaced by `-`:

```bash
project_id=$(pwd | sed 's|[:/\\]|-|g' | sed 's|^-||')
# /c/Repositories/Workflow             → c-Repositories-Workflow
# C:\Users\me\projects\app      → C--Users-me-projects-app
```

Consistent across harnesses today because they all expose CWD via the shell.

## Tier 1 — `/status` (primary, user-driven)

Ask the user to run `/status`. The output lands in conversation context; parse the fields it shows. The agent can request and consume slash-command output but cannot invoke slash commands itself.

## Tier 2 — Hook stdin (programmatic, no user round-trip)

Claude Code pipes session metadata as JSON on stdin to hook scripts. `statusLine` and `SessionStart` hooks both receive at least `sessionId`, `model`, `cwd`, and (often) aggregate `tokens` / `cost`. The `ccusage statusline` source is a working example of consuming this payload.

Minimal stash-the-session-ID setup:

```bash
# ~/.claude/hooks/capture-session-id.sh
#!/usr/bin/env bash
jq -r '.session_id // .sessionId // empty' > ~/.claude/current-session-id
```

Wired up via one entry in `~/.claude/settings.json`:

```json
"SessionStart": [
  { "type": "command", "command": "~/.claude/hooks/capture-session-id.sh" }
]
```

Then in this skill:

```bash
session_id=$(cat ~/.claude/current-session-id 2>/dev/null)
```

## Tier 3 — `ccusage` (offline lookup once `session_id` is known)

```bash
ccusage session --since "$(date +%Y%m%d)" --json --order desc \
  | jq ".sessions[] | select(.sessionId == \"$session_id\") \
        | {totalTokens, totalCost, totalTurns}"
```

Useful when filling in a summary after the fact, or when `/status` data has already scrolled out of conversation context.
