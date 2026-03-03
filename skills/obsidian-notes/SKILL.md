---
name: obsidian-notes
description: >-
  Save session summaries and notes to an Obsidian vault. Use when saving a session
  summary, appending to daily notes, creating Obsidian notes, writing to the
  configured daily notes, running Dataview queries, or reading
  vault content. AUTO-TRIGGER: When all items in the session's todo list are marked
  completed. Also triggered at end of sessions when the user wants to capture work
  done. Triggers on: "obsidian", "daily note", "Work Log",
  "session summary", "save notes", "save to obsidian", "end of session",
  "dataview", "vault query", todo-list-complete.
---

# Obsidian Notes

Interact with Obsidian vaults using the **Obsidian CLI** (`obsidian`).

## Obsidian CLI

The CLI controls the running Obsidian app from the terminal. **Prefer the CLI over direct file system operations** — it respects vault settings, updates internal caches, and handles link resolution.

- Obsidian must be running (first command launches it if not)
- Run `obsidian help` for all commands, `obsidian help <command>` for details
- Use `vault=<name>` as the first parameter to target a specific vault
- Multiline content: use `\n` for newline
- Fallback to direct file system operations only if the CLI is unavailable

## Configuration

Folder names are stored in `~/ai/local.yaml` (per-machine, gitignored):

```yaml
obsidian:
  vault_path: /path/to/your/obsidian/vault
  personal_daily_folder: Personal/Daily
  work_daily_folder: Work/Daily
```

Read `local.yaml` to resolve folder names when constructing `path=` arguments.

## Dataview Queries

Dataview queries are not built into the CLI — use `obsidian eval` with the Dataview JS API. Async calls must be wrapped in an IIFE.

```bash
# DQL query (LIST, TABLE, TASK) — returns rendered markdown
obsidian eval code="(async()=>{const dv=app.plugins.plugins.dataview.api;const r=await dv.queryMarkdown('LIST FROM \"folder\" SORT file.name DESC LIMIT 10');return r.value})()"

# JS API — page count, filtering, etc.
obsidian eval code="app.plugins.plugins.dataview.api.pages().length + ' pages'"

# Check if Dataview is loaded
obsidian eval code="app.plugins.plugins.dataview ? 'loaded' : 'not found'"
```

- Folder paths in DQL use escaped quotes: `'LIST FROM \"folder/subfolder\"'`
- `dv.queryMarkdown()` returns `{successful, value}` — use `.value`
- `dv.pages()` returns a DataArray with `.filter()`, `.map()`, `.sort()`

## Session Summary Workflow (auto-trigger)

Daily note naming: `YYYYMMDD.md` (e.g., `20260303.md`)

### Summary format

```markdown
## AI Session Summary - Brief topic description
**HH:MM**
- What was accomplished
- Key decisions made
- Open items or next steps
```

Keep summaries concise — 3-6 bullet points. Use `- [ ]` for open items.

### Steps

1. **Read** `~/ai/local.yaml` to get folder names
2. **Get the current local time** from the terminal — the AI context only provides the date, not the time. Never guess.
3. **Ask** the user (via `ask_questions` tool): personal or work?
4. **Append** the summary:
   ```bash
   obsidian append path="{folder}/{YYYYMMDD}.md" content="## AI Session Summary - topic\n**HH:MM**\n- bullet points"
   ```
5. **If file doesn't exist**: Run `obsidian daily` first (creates note from template), then append.
