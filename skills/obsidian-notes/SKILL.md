---
name: obsidian-notes
description: >-
  Save session summaries and notes to an Obsidian vault. Use when saving a session
  summary, appending to daily notes, creating Obsidian notes, or writing to the
  configured daily notes. AUTO-TRIGGER: When all items in the
  session's todo list are marked completed. Also triggered at end of sessions when
  the user wants to capture work done. Triggers on: "obsidian", "daily note",
  "session summary", "save notes", "save to obsidian",
  "end of session", todo-list-complete.
---

# Obsidian Notes

Save session summaries and notes to an Obsidian vault.

## Capabilities

- Append session summaries to personal or work daily notes
- Read from `~/ai/local.yaml` for machine-specific vault paths

## Configuration

Vault paths are stored in `~/ai/local.yaml` (per-machine, gitignored):

```yaml
obsidian:
  vault_path: /path/to/your/obsidian/vault
  personal_daily_folder: Personal/Daily
  work_daily_folder: Work/Daily
```

**Always read `local.yaml` first** to resolve the vault path. Never hardcode paths.

## Daily Note Format

File naming: `YYYYMMDD.md` (e.g., `20260207.md`)

## Session Summary Format

**Always append to the end of the file.**

```markdown
## AI Session Summary - HH:MM
**Topic:** Brief topic description
- What was accomplished
- Key decisions made
- Open items or next steps
```

Keep summaries concise -- 3-6 bullet points. Use task syntax (`- [ ]`) for open items so they show up in Obsidian task queries.

## Workflow

1. **Read** `~/ai/local.yaml` to get `obsidian.vault_path` and folder names
2. **Ask** the user using the `ask_questions` tool: personal or work?
3. **Resolve** the full path: `{vault_path}/{folder}/{YYYYMMDD}.md`
4. **Check** if today's note exists
5. **If exists**: Read it, append the summary to the end of the file
6. **If not exists**: Do not create a new file. Inform the user that today's daily note doesn't exist yet.
