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

## Tier 1 — `$CLAUDE_CODE_SESSION_ID` env var (primary, programmatic)

Added in Claude Code **2.1.132** (per CHANGELOG: "Added `CLAUDE_CODE_SESSION_ID` environment variable to the Bash tool subprocess environment, matching the `session_id` passed to hooks"). Extended to stdio MCP servers in 2.1.163.

```bash
session_id="$CLAUDE_CODE_SESSION_ID"
```

That's it. No hook, no sentinel, no `/status` paste. Set in every Bash tool subprocess, hook subprocess, and stdio MCP subprocess Claude Code spawns. Read-only. Updates on `/clear`. Per-process, parallel-safe by construction.

> ⚠️ Not listed in the official [env-vars docs page](https://code.claude.com/docs/en/env-vars) as of 2026-06-09 — the [community gist](https://gist.github.com/jedisct1/9627644cda1c3929affe9b1ce8eaf714) flags it as "Internal/hidden". The variable is real and stable (matches the JSONL filename in `~/.claude/projects/<project_id>/<session_id>.jsonl`); the docs gap is on Anthropic's side.

### Pre-2.1.132 fallback

If `$CLAUDE_CODE_SESSION_ID` is empty (older CC, unusual launch context), ask the user to run `/status` and paste the session ID. The CLI provides no other way to retrieve it without going through hooks or transcript snooping.

```bash
session_id="${CLAUDE_CODE_SESSION_ID:-}"
if [ -z "$session_id" ]; then
    echo "Set CLAUDE_CODE_SESSION_ID isn't populated (CC < 2.1.132). Asking user." >&2
    # → ask user to run /status
fi
```

## Tier 2 — `ccusage` (offline lookup once `session_id` is known)

```bash
ccusage session --since "$(date +%Y%m%d)" --json --order desc \
  | jq ".sessions[] | select(.sessionId == \"$session_id\") \
        | {totalTokens, totalCost, totalTurns}"
```

Useful when filling in `**Tokens:** ... | **Cost:** ... | **Turns:** ...` after the fact. The `SessionStart` payload does not include live cost/token counters; only the `statusLine` payload does. `ccusage` aggregates them from the transcript JSONL.

## SessionStart vs statusLine payload differences (for reference)

If you ever DO need a hook (e.g. for a harness without env-var support), these are the field sets:

| Field | `SessionStart` | `statusLine` |
|---|---|---|
| `session_id` | ✓ | ✓ |
| `model.display_name` | ✓ | ✓ |
| `cwd` / `workspace.current_dir` | ✓ | ✓ |
| `transcript_path` | ✓ | usually |
| `cost.total_cost_usd` | usually absent | ✓ |
| `context_window.used_percentage` | absent | ✓ |
| `context_window.total_input_tokens` | absent | ✓ |
| `rate_limits.five_hour.used_percentage` | absent | ✓ |

For *Tokens*, *Cost*, *Turns*, and rate-limit fields you typically need Tier 2 (`ccusage`) or a `statusLine`-side capture.
