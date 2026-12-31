# Claude Code session metadata

Every number comes from the session's own records. When a command finds nothing, omit the field and never estimate it.

| Field | Source |
| --- | --- |
| Session | `$CLAUDE_CODE_SESSION_ID`, set in every Bash call since Claude Code 2.1.132. On an older version, ask the user to run `/status`. |
| Tokens, Cost | `ccusage session --id`. The transcript holds no cost. |
| Turns, Model, Tools Used | The session's transcript. `ccusage` knows no turns or tools. |

## Tokens and cost

```bash
ccusage session --id "$CLAUDE_CODE_SESSION_ID" --json | jq '{totalTokens, totalCost}'
```

- It works while the session is still running and includes its subagents.
- `totalTokens` includes the cache, so a long session reaches the millions.
- If the prices can't be fetched, add `--offline`. Without `ccusage`, omit both fields.
- Don't add up `message.usage` from the transcript instead. One reply is stored as several records that repeat the same usage, so the sum is several times too high.

## Turns, model and tools

Find the transcript by the session ID. Its folder is named after the directory the session started in, which may not be the current one. Subagents have their own files in a folder beside it.

```bash
find "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"/projects/*/"${CLAUDE_CODE_SESSION_ID:?}"* -name '*.jsonl' -exec cat {} + | jq -Rn '
  [inputs | fromjson?] | {
    turns: [.[] | select(.type == "user" and (.origin.kind == "human" or .promptSource == "sdk"))] | length,
    models: [.[] | select(.type == "assistant" and (.isSidechain | not)) | .message.model | select(. != "<synthetic>")] | unique,
    mcp_tools: [.[] | select(.type == "assistant") | .message.content[]? | select(.type == "tool_use") | .name | select(startswith("mcp__"))] | unique
  }'
```

- **Turns**: a turn is a prompt from the user, so its `origin.kind` is `human`, or its `promptSource` is `sdk` when the session runs without a terminal (`claude -p`). The other `user` records are tool results, hook and system messages, task notifications, messages from other sessions and summaries of a compacted conversation.
- **Model**: `models` leaves out the subagents. More than one entry means that the model changed, so list them all.
- **Tools Used**: the length of `mcp_tools` goes on the metrics line. The names, `mcp__<server>__<tool>`, go in the `Tools Used` section.
- An empty `models` list means that no transcript was found. Omit all three fields.
