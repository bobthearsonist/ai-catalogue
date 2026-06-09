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

## Tier 1 — Plugin-managed sentinel file (primary, programmatic)

A plugin ships a `SessionStart` hook (`hooks/capture-session-id.sh`, wired in `hooks/hooks.json`) that captures Claude Code's session payload on stdin and writes it to two sentinel files:

- `~/.claude/session-${CLAUDE_CODE_SSE_PORT}.json` — per-session (robust to parallel CC instances in the same project)
- `~/.claude/session.json` — global (the most-recently-started session; convenience for single-session machines)

Both files contain the raw JSON payload Claude Code feeds the hook — at minimum `session_id`, `model`, `cwd`, `transcript_path`. Same payload `statusline.sh` consumes on stdin (`SID=$(echo "$input" | jq -r '.session_id')`).

Consume from any skill:

```bash
# Prefer per-port (parallel-safe); fall back to global
sentinel="${HOME}/.claude/session-${CLAUDE_CODE_SSE_PORT:-}.json"
[ -f "$sentinel" ] || sentinel="${HOME}/.claude/session.json"

session_id=$(jq -r '.session_id // empty' "$sentinel" 2>/dev/null)
model=$(jq -r '.model.display_name // .model // empty' "$sentinel" 2>/dev/null)
cwd=$(jq -r '.cwd // empty' "$sentinel" 2>/dev/null)
```

No user round-trip. No transcript grepping. No `/status` paste.

If the sentinel is missing, the plugin isn't installed/enabled or the hook hasn't fired yet — fall through to Tier 2.

## Tier 2 — `/status` (fallback, user-driven)

Ask the user to run `/status`. The output lands in conversation context; parse the fields it shows. The agent can request and consume slash-command output but cannot invoke slash commands itself. Use this when:

- the plugin isn't enabled (sentinel doesn't exist)
- Running under a different Claude Code config that hasn't installed the capture hook
- The skill needs values the SessionStart payload doesn't carry (live cost/token counters — those only appear in `statusLine`'s payload, not `SessionStart`'s)

## Tier 3 — `ccusage` (offline lookup once `session_id` is known)

```bash
ccusage session --since "$(date +%Y%m%d)" --json --order desc \
  | jq ".sessions[] | select(.sessionId == \"$session_id\") \
        | {totalTokens, totalCost, totalTurns}"
```

Useful when filling in a summary after the fact, or when `/status` data has already scrolled out of conversation context. Combine with Tier 1 to get the session_id first.

## SessionStart vs statusLine payload differences

Both hooks receive JSON on stdin, but the field sets differ:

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

For *Tokens*, *Cost*, *Turns*, and rate-limit fields you typically need either Tier 3 (`ccusage`) or a statusLine-side capture. The plugin currently captures the `SessionStart` payload only; capturing `statusLine` invocations would require a new hook that piggybacks on the statusline command (or a separate timed sampler).
