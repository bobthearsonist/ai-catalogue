# Claude Code session metadata

## Get session ID

```bash
session_id="$CLAUDE_CODE_SESSION_ID"
[ -z "$session_id" ] && echo "ask user to run /status — CC < 2.1.132" >&2
```

## Get tokens / cost / turns

```bash
ccusage session --since "$(date +%Y%m%d)" --json --order desc \
  | jq ".sessions[] | select(.sessionId == \"$session_id\") | {totalTokens, totalCost, totalTurns}"
```

## Get project ID

```bash
project_id=$(pwd | sed 's|[:/\\]|-|g' | sed 's|^-||')
# addresses ~/.claude/projects/$project_id/$session_id.jsonl
```
