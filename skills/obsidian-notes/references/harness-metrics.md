# Harness metrics — Claude Code

Where to find the SKILL.md required fields (`Time`, `Tokens`, `Cost`, `Turns`, `Tools Used`, `Harness`, `Model`, `Session`) when running under Claude Code.

## Project ID

```bash
project_id=$(pwd | sed 's|[:/\\]|-|g' | sed 's|^-||')
# /c/Repositories/Workflow             → c-Repositories-Workflow
# C:\Users\me\projects\app      → C--Users-me-projects-app
```

Used to address `~/.claude/projects/<project_id>/*.jsonl`.

## Session ID

```bash
session_id="$CLAUDE_CODE_SESSION_ID"
```

Set in every Bash tool subprocess since Claude Code **2.1.132**. Read-only, updates on `/clear`, matches the JSONL filename in `~/.claude/projects/<project_id>/<session_id>.jsonl`.

If empty (CC < 2.1.132), ask the user to run `/status`.

## Tokens / Cost / Turns

```bash
ccusage session --since "$(date +%Y%m%d)" --json --order desc \
  | jq ".sessions[] | select(.sessionId == \"$session_id\") \
        | {totalTokens, totalCost, totalTurns}"
```

`ccusage` aggregates these from the transcript JSONL. Live values are only on the `statusLine` payload, not in env.
