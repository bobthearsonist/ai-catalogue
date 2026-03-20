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
- Multiline content: use `\n` only for short content; for larger blocks use a multiline variable (heredoc/here-string) and pass it as `content="$summary"`
- Fallback to direct file system operations only if the CLI is unavailable

### Reliable multiline formatting

Prefer these patterns to avoid broken escaping.

```bash
# Bash: build summary with literal newlines, then append
summary=$(cat <<'EOF'
## AI Session Summary - topic
**HH:MM** #ai-tooling #dev-utils
### Outcomes
- Outcome statement
  - Command: `obsidian read path="..."`
  - Snippet:
    ~~~text
    small excerpt
    ~~~
EOF
)
obsidian append path="{folder}/{YYYYMMDD}.md" content="$summary"
```

```powershell
# PowerShell: here-string preserves newlines safely
$summary = @"
## AI Session Summary - topic
**HH:MM** #ai-tooling #dev-utils
### Outcomes
- Outcome statement
  - Command: `obsidian read path=\"...\"`
  - Snippet:
    ~~~text
    small excerpt
    ~~~
"@
obsidian append path="{folder}/{YYYYMMDD}.md" content="$summary"
```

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

## Tag Discovery (CLI)

Use CLI tag commands before appending when selecting tags.

```bash
# Top tags in vault (with counts)
obsidian tags counts sort=count format=tsv

# Tags used in a specific note
obsidian tags path="Work Log/20260319.md" format=tsv

# Details for one tag
obsidian tag name="#ai-tooling" verbose
```

- Prefer tags returned by `obsidian tags counts sort=count` to keep naming consistent.
- If unsure between similar tags, check usage with `obsidian tag name="#tag" verbose`.
- Only create a new tag when no close existing tag is found.

## Session Summary Workflow (auto-trigger)

Daily note naming: `YYYYMMDD.md` (e.g., `20260303.md`)

### Summary format (required)

````markdown
## AI Session Summary - Brief topic description
**HH:MM** #ai-tooling #note-taking #dev-utils #bug-123456
### Outcomes
- What was accomplished
- Key decisions made
  - Command: `exact command used for this outcome`
  - Snippet:
    ~~~text
    Small, high-value snippet tied to this outcome
    ~~~

### References
- [Label](https://example.com)

### Follow-ups
- [ ] Open items or next steps
````

Keep summaries concise and scannable. Prefer short bullets and focused snippets.

### Content rules

- Always include `Outcomes`, `Follow-ups`, and tags (on the timestamp line).
- Inline shell commands and code snippets under the specific outcome where they were used.
- Do not use separate `Shell Commands Used` or `Code Snippets` sections.
- Include `References` when web pages, docs, issues, PRs, or external resources were used.
- If a section is not applicable, write `- none` under that section instead of omitting it.
- For commands, include only commands actually run; do not invent or infer commands.
- For snippets, include only minimal excerpts that explain the result (5-20 lines preferred).
- Tags appear inline on the timestamp line (e.g., `**HH:MM** #tag1 #tag2 #tag3`) — not in a separate section.

### Tagging rules

- Use existing vault conventions: flat kebab-case tags (examples: `#ai-tooling`, `#dev-utils`, `#environment-setup`, `#retro`, `#bug-123456`).
- Do not use hierarchical slash tags like `#project/...` or `#topic/...`.
- Target 3-5 tags when meaningful context exists.
- Reuse existing tags from recent notes before inventing new ones.
- Reuse existing tags by checking CLI output first (`obsidian tags counts sort=count`).
- Prefer this mix when applicable:
  - one workflow/context tag (for example `#ai-tooling` or `#note-taking`)
  - one area/workstream tag (for example `#dev-utils`, `#environment-setup`, `#retro`)
  - one ticket/entity tag when available (for example `#bug-123456`, `#1v1`)
- Keep tags lowercase and consistent across sessions.

### Steps

1. **Read** `~/ai/local.yaml` to get folder names
2. **Get the current local time** from the terminal — the AI context only provides the date, not the time. Never guess.
3. **Ask** the user (via `ask_questions` tool): personal or work?
4. **Build** the summary using the required format above.
5. **Append** the summary:
   ```bash
  summary=$(cat <<'EOF'
  ## AI Session Summary - topic
  **HH:MM** #ai-tooling #note-taking #dev-utils #bug-123456
  ### Outcomes
  - Outcome statement
    - Command: `obsidian append ...`
    - Snippet:
      ~~~text
      small excerpt tied to this outcome
      ~~~

  ### References
  - [Label](https://...)

  ### Follow-ups
  - [ ] ...
  EOF
  )
  obsidian append path="{folder}/{YYYYMMDD}.md" content="$summary"
   ```
6. **If file doesn't exist**: Run `obsidian daily` first (creates note from template), then append.
7. **Verify formatting** after append:
  ```bash
  obsidian read path="{folder}/{YYYYMMDD}.md"
  ```
