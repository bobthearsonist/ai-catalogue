---
name: obsidian-notes
description: >-
  Save session summaries and notes to an Obsidian vault. Use when saving a session
  summary, creating AI session notes, creating Obsidian notes, writing to the
  configured daily notes, running Dataview queries, or reading
  vault content. AUTO-TRIGGER: When all items in the session's todo list are marked
  completed. Also triggered at end of sessions when the user wants to capture work
  done. Triggers on: "obsidian", "daily note", "Work Log",
  "session summary", "save notes", "save to obsidian", "end of session",
  "dataview", "vault query", todo-list-complete.
---

# Obsidian Notes

Interact with Obsidian vaults using the **Obsidian CLI** (`obsidian`).

## Obsidian CLI — ALWAYS use it

**NEVER write to vault paths via filesystem operations** (Python `open()`, Write tool, shell heredoc redirects, `cp`, `mv`, `cat >`, etc.). The CLI is the ONLY supported write path. Direct writes bypass Obsidian's index AND plugin events — files exist on disk but Visual Notes sidecars don't generate, Dataview doesn't index, links don't resolve, and downstream tooling silently lacks data.

If a CLI invocation seems to be failing, **investigate the CLI failure** — don't reach for the filesystem as a workaround. Common CLI gotchas covered below.

- Obsidian must be running (first command launches it if not — accept ~5-8s cold-start latency)
- Run `obsidian help` for all commands, `obsidian help <command>` for details
- Use `vault=<name>` as the first parameter to target a specific vault
- Multiline content: use `\n` only for short content; for larger blocks use a multiline variable (heredoc/here-string) and pass it as `content="$summary"`

### Which subcommand for which case

| File exists? | Use | Result |
|---|---|---|
| **No (new file)** | `obsidian create path=<vault-rel> content=<content>` | Creates on disk + adds `created`/`modified` frontmatter + fires plugin events |
| **Yes (existing file)** | `obsidian append path=<vault-rel> content=<addition>` | Appends to end + fires plugin events |
| **Yes (want to overwrite)** | `obsidian delete path=<...>` then `obsidian create path=<...>` | Two-step; no in-place overwrite primitive |

**DO NOT use `obsidian create` against a file that already exists** — content lands in Obsidian's in-memory buffer ONLY; disk doesn't change; `obsidian read` shows the new content but `cat` / `wc -c` show the old. Confusing silent failure. Check existence first, or just use `obsidian append`.

### Verification after every vault write (three signals)

```bash
wc -c "<absolute-path-to-file>"                           # 1. disk-persisted?
obsidian read path="<vault-relative-path>" | head -5      # 2. Obsidian index has it?
ls "<absolute-folder>/<basename>-overview.json"           # 3. plugin sidecar generated? (if applicable)
```

If signal #1 didn't grow, the write didn't land — `obsidian delete` + `obsidian create` again, or `obsidian append` to nudge. If only #1 passes but #2 fails, Obsidian's index is stale — `obsidian append` with `$'\n'` forces a re-process.

### Cold-start gotcha (warm first, don't bypass)

Tight back-to-back `obsidian create` + `obsidian append` immediately after launching Obsidian sometimes both report success while NOTHING flushes to disk (cold-start lazy-loading of `obsidian-1.12.7.asar`). Symptom: `wc -c` reports "No such file or directory" even though both CLI calls "succeeded".

**Fix**: warm the CLI first with a cheap read (`obsidian list` or `obsidian read path=<known-existing-file>`), wait ~1s for the .asar to finish loading, THEN do create/append. **Do NOT fall back to filesystem writes** — that's the failure mode this rule exists to prevent.

### Reliable multiline formatting

Prefer these patterns to avoid broken escaping.

```bash
# Bash: build summary with literal newlines, then write it to an AI session note
summary=$(cat <<'EOF'
---
type: ai-session
status: active
schema: v2
context: personal
tags:
  - ai-session
  - date/2026/04/08
---

# topic

> [!summary] Session Summary
> One-line session summary.

## 2026-04-08
**Time:** HH:MM | **Tokens:** 52k | **Cost:** $1.24 | **Turns:** 15 | **Tools Used:** 3
**Harness:** GitHub Copilot (VS Code) | **Model:** GPT-5.3-Codex | **Session:** session-id

### Tools Used
- Memory MCP - search_nodes - checked for prior context
- Azure DevOps MCP - get_work_item - retrieved bug details

### Outcomes
- [x] Fixed NuGet restore failure for admin user context #ai-tooling #dev-utils #nuget-restore #environment-setup ✅ 2026-04-08
  - `obsidian read path="..."`
  - Snippet:
    ~~~text
    small excerpt
    ~~~

### Next Steps
- [ ] Document NuGet admin workaround in wiki #ai-tooling #dev-utils #documentation
EOF
)
obsidian append path="{sessions_folder}/{YYYY-MM-DD topic}/{YYYY-MM-DD topic}.md" content="$summary"
```

```powershell
# PowerShell: here-string preserves newlines safely
$summary = @"
---
type: ai-session
status: active
schema: v2
context: work
tags:
  - ai-session
  - date/2026/04/08
---

# topic

> [!summary] Session Summary
> One-line session summary.

## 2026-04-08
**Time:** HH:MM | **Tokens:** 52k | **Cost:** `$1.24 | **Turns:** 15 | **Tools Used:** 3
**Harness:** GitHub Copilot (VS Code) | **Model:** GPT-5.3-Codex | **Session:** session-id

### Tools Used
- Memory MCP - search_nodes - checked for prior context

### Outcomes
- [x] Fixed NuGet restore failure #ai-tooling #dev-utils #nuget-restore #environment-setup ✅ 2026-04-08
  - ``obsidian read path="..."``

### Next Steps
- [ ] Document NuGet admin workaround in wiki #ai-tooling #dev-utils #documentation
"@
obsidian append path="{sessions_folder}/{YYYY-MM-DD topic}/{YYYY-MM-DD topic}.md" content="$summary"
```

## Configuration

Folder names are stored in `~/ai/local.yaml` (per-machine, gitignored):

```yaml
obsidian:
  vault_path: /path/to/your/obsidian/vault
  personal_daily_folder: Personal/Daily
  work_daily_folder: Work/Daily
  personal_sessions_folder: 0 AI Sessions
  work_sessions_folder: Work/AI Sessions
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

**Cutover rule effective 2026-05-16:** new AI session summaries are no longer
appended to daily notes. Daily notes remain human-authored day pages. AI session
summaries live in first-class session documents under the configured sessions
folder, and daily notes surface them through date tags, Dataview, Tasks queries,
and optional legacy transclusion stubs.

Daily note naming remains `YYYYMMDD.md` (e.g., `20260303.md`) for date-based lookup.
Session folder naming is `{YYYY-MM-DD-start} {topic}`; the root note filename
matches the folder name exactly:

```text
{sessions_folder}/2026-05-16 plugin test harness cleanup/
  2026-05-16 plugin test harness cleanup.md
  2026-05-16 plugin test harness cleanup-overview.json
```

Default session folders:

| Context | Folder |
|---|---|
| Personal | `0 AI Sessions/` |
| Work | `Work/AI Sessions/` |

Never write a new `## AI Session Summary` block into `{daily_folder}/{YYYYMMDD}.md`.
Use daily-note edits only for non-summary daily-note work or for legacy migration
stubs approved by the user.

### Summary format (required)

````markdown
---
type: ai-session
status: active
schema: v2
created: 2026-04-08 14:30:00
modified: 2026-04-08 14:30:00
context: personal
tags:
  - ai-session
  - date/2026/04/08
---

# Brief topic description #ai-tooling #note-taking #dev-utils #bug-123456

> [!summary] Session Summary
> One-line description of the session.

## Session Visual

```visual-notes
```

## 2026-04-08
**Time:** HH:MM | **Tokens:** 52k | **Cost:** $1.24 | **Turns:** 15 | **Tools Used:** 5
**Harness:** GitHub Copilot (VS Code) | **Model:** GPT-5.3-Codex | **Session:** session-id

### Tools Used
- Azure DevOps MCP - list_pull_request_threads - listed PR threads for review
- Memory MCP - search_nodes - checked for prior context on topic
- Context7 - query-docs - looked up React Router auth patterns

### Outcomes
- [x] Identified root cause of the MCP protocol error #ai-tooling #note-taking #dev-utils #bug-123456 #mcp #azure-devops ✅ 2026-04-08
  - `obsidian tags counts sort=count format=tsv`
  - Snippet:
    ~~~text
    Small, high-value snippet tied to this outcome
    ~~~
- [x] Confirmed MCP tools work with correct parameters #ai-tooling #note-taking #dev-utils #bug-123456 #mcp ✅ 2026-04-08

[Optional: include only when you have real references]
### References
- [Label](https://example.com)

[Optional: include only when next steps were explicitly identified during the session]
### Next Steps
- [ ] Update MCP tools for clearer error messages #ai-tooling #note-taking #dev-utils #bug-123456 #mcp 📅 2026-04-15
- [ ] Document correct MCP tool usage in wiki #ai-tooling #note-taking #dev-utils #bug-123456 #documentation 📅 2026-04-20

[Optional: include only when there are standalone reference commands or snippets not tied to a specific outcome]
### Notes
**Bash command used to test MCP tool**:
```bash
curl -X POST "https://mcp-server/tools/call" \
     -H "Content-Type: application/json" \
     -d '{"tool": "list_threads", "parameters": {"project": "my-project"}}'
```
````

Keep summaries concise and scannable. Prefer short bullets and focused snippets.
If a sample section is marked optional, omit it entirely when empty.

For multi-day sessions, keep one session document and add one H2 day section per
calendar day:

```markdown
## 2026-05-16
...

## 2026-05-17
...
```

Each H2 date heading marks the day section. Use explicit `date/YYYY/MM/DD` tags
to associate the session doc with the day; do not add a daily-note wikilink line
inside the session summary.

### Session metadata lines

Every summary includes a metrics line and an execution metadata line directly below the heading. Only include values that are exact — never estimate.

```
**Time:** HH:MM | **Tokens:** 52k | **Cost:** $1.24 | **Turns:** 15 | **Tools Used:** 5
**Harness:** GitHub Copilot (VS Code) | **Model:** GPT-5.3-Codex | **Session:** session-id
```

- **Time** — always included. Get local wall-clock time from the terminal, never guess.
- **Tokens** and **Cost** — only include if exact values are available from `ccusage`. Never estimate. If `ccusage` is unavailable or fails, omit those fields.
- **Turns** — count of user-agent exchanges in the session. Omit if not available.
- **Tools Used** — count of distinct MCP tools invoked. Omit if not trackable.
- **Harness** — client/runtime used for the session (for example: `GitHub Copilot (VS Code)`, `OpenCode`, `Claude Code`). Omit if unavailable.
- **Model** — exact model identifier used for the session. Prefer provider-qualified values when available (for example: `github-copilot/gpt-5.3-codex`). Omit if unavailable.
- **Session** — the session or conversation ID provided by the active harness runtime. Each harness exposes this differently — check session metadata, environment variables, or runtime context for the identifier. If both a human-readable name and an opaque ID are available, prefer the ID. Omit if unavailable.
- If either Harness or Model is unavailable, include whichever field is known. If both are unknown, omit the execution metadata line.

A line with just `**Time:** HH:MM` is fine if other metrics are unavailable.

To get session metrics, pipe `ccusage` JSON output through `jq`:
```bash
ccusage session --since YYYYMMDD --json --order desc | jq '.sessions[] | select(.sessionId == "SESSION_ID") | {totalTokens, totalCost}'
```
The session ID is derived from the project working directory with path separators replaced by dashes (e.g., `C--Users-me` for `C:\Users\me`). Use today's date for `--since`.

Use `|` as separator between fields. Round cost to two decimal places. Express tokens in `k` shorthand (e.g., `52k` for 52,000). For millions, use `M` (e.g., `4.1M`).

Use this source priority for harness/model values:
1. Runtime/session metadata provided by the active harness.
2. Explicit agent or session configuration for the current run.
3. Ask the user once if values are still unknown.
4. Omit unknown field(s) rather than inferring.

### Content rules

**Required sections:**
- `Tools Used` — always include. List each distinct MCP tool invoked during the session as `- {MCP server name} - {tool name} - {brief use case}`. Only list tools actually called, not available tools.
- `Outcomes` — always include. Each outcome is an Obsidian Tasks plugin task. Inline commands and snippets under the specific outcome where they were used. Each outcome should represent a distinct deliverable or decision the user would recognize, not individual edits or sub-steps. If multiple changes serve one goal, combine them into one outcome. Ask: "Would the user describe this as a separate thing they accomplished?" If not, merge it.

  **Obsidian Tasks date format (MANDATORY):**
  - Done date: `- [x] Description #tag ✅ YYYY-MM-DD` — the ✅ emoji followed by the date, on the SAME LINE as the task text.
  - Due date: `- [ ] Description #tag 📅 YYYY-MM-DD` — the 📅 emoji followed by the date.
  - NEVER write `- completed`, `- done`, `- due`, or any word-based date prefix. The Tasks plugin ONLY recognizes the emoji format.

**Optional sections (omit entirely when empty — no placeholders like `- none`):**
- `References` — include when web pages, docs, issues, PRs, or external resources were used.
- `Next Steps` — only include when the user explicitly identified follow-up work. Do not invent next steps. Format as: `- [ ] Description #tag 📅 YYYY-MM-DD`. Due dates are optional — include only when the user specified a timeframe.
- `Notes` — include for standalone reference material (bash commands, code snippets, configuration examples) that is broadly useful but not tied to a single outcome. Keep each note brief with a bold label and a code block.
- `Session Visual` — include for AI session summaries so the Visual Notes
  plugin renders the generated sidecar inline. Contains only the Visual Notes
  code block:
  ````markdown
  ## Session Visual

  ```visual-notes
  ```
  ````

**General rules:**
- Put broad session tags on the summary heading line.
- Put narrower tags on the specific outcome or next-step line they apply to.
- Every outcome and next-step item must include at least one relevant tag on the same line.
- Outcome-specific commands go inline under that outcome. General-purpose reference commands go in Notes.
- Do not use a standalone tags line or a separate tags section.
- When writing outcomes, create `[[wikilinks]]` to entity notes for systems, components, and recurring patterns that appear in 2+ sessions. Target 3-5 outbound links per summary. Examples: `Fixed [[NuGet Restore]] credential path`, `Debugged [[MCP Configuration]] timeout`. Use existing entity notes when they exist; create new ones when a concept is significant enough to recur. Tags remain for Dataview queries; wikilinks build the native graph.
- For commands, include only commands actually run; do not invent or infer commands.
- For snippets, include only minimal excerpts that explain the result (5-20 lines preferred).
- Tags should be attached to the heading or the exact task line they apply to so Dataview task queries show useful context.
- **Why repeat heading tags on task lines:** `FROM #tag` filters at the note level (matches if the tag appears anywhere in the note, including the heading). `TASK FROM #tag` is line-scoped — it only returns tasks whose tag is on the same line as the `- [ ]` / `- [x]`. Any tag you want surfaced via TASK queries — including category, workflow, and effort tags — must be repeated on each task line it applies to.

### Tag derivation

Derive tags from session content by analyzing:
1. **Topics discussed** — what domains, tools, or systems were the focus?
2. **MCP tools used** — which servers and capabilities were invoked?
3. **Outcomes achieved** — what kind of work was completed (fix, feature, investigation, config)?
4. **Issues or tickets** — any bug numbers, PR IDs, or work item references?

Before selecting tags, always run `obsidian tags counts sort=count` to discover existing vault tags. Prefer existing tags over inventing new ones — consistency improves searchability. Only create a new tag when no existing tag adequately covers the topic.

### Tagging rules

**Format:**
- Default to flat kebab-case: `#ai-tooling`, `#dev-utils`, `#environment-setup`, `#bug-123456`.
- Use hierarchical `#parent/child` tags when an established parent tag already exists in the vault (e.g., `#mcp/azure-devops` if `#mcp` is already in use). Check with `obsidian tag name="#parent" verbose` before creating hierarchy.
- Keep tags lowercase and consistent across sessions.

**Minimum sufficient principle:**
- Each tag must earn its place by adding distinct searchability value. If removing a tag would not reduce the findability of any outcome or next step in a future Dataview query, remove it.
- Avoid overly broad tags like `#work` or `#code` that match too many notes — a tag that would match half the vault is not useful.
- Prefer tags that describe the specific tool, issue, or technique (e.g., `#nuget-restore` not just `#troubleshooting`).
- Do not pad with tags for the sake of a target count. A session that touched one narrow topic may need only 1-2 tags. A session spanning multiple domains may need more.

**Tag accuracy:**
- Match tags to what the work IS, not what it tangentially relates to. Updating a skill is `#ai-skills`, not `#process-improvement` — even if the skill update could eventually improve a process.
- Ask: "If I search this tag, would I expect to find this item?" If the answer is "only loosely," pick a more direct tag.
- When in doubt, reuse a tag already on the heading rather than introducing a weakly-related one.

**Placement:**
- **Every tag that applies to a task line must be on that task line.** Dataview `TASK FROM #tag` is line-scoped — heading-only tags return zero task matches even when the whole note is about that tag.
- Heading: carries the whole-session tag set as a scannable label and for note-level `FROM #tag` queries.
- Each outcome/next-step line: carries every heading tag that applies to that line, plus any narrower tag specific to it.
- If a tag only applies to one bullet, put it on that bullet only — do not add it to the heading.
- Trial rule (2026-04-28): repeating every heading tag on every task line is verbose. Back off if it becomes unmanageable in practice — but only with evidence from real use.

**Useful tag categories** (include when applicable):
  - workflow/context tag (e.g., `#ai-tooling`, `#note-taking`)
  - area/workstream tag (e.g., `#dev-utils`, `#environment-setup`, `#retro`)
  - ticket/entity tag (e.g., `#bug-123456`, `#1v1`)
  - effort/project umbrella tag (e.g., `#laptop-setup`, `#server-migration`) — multi-session initiatives. Track them as a distinct bucket so multi-day work can be rolled up via `TASK FROM #tag` across daily notes. Same placement rule applies: heading + every applicable task line.

**Examples:**
- Session heading: `# Obsidian skill formatting #ai-tooling #note-taking #dev-utils`
- Outcome: `- [x] Replaced fragile append with multiline-safe patterns #ai-tooling #note-taking #dev-utils #environment-setup ✅ 2026-04-08`
- Next step: `- [ ] Verify Dataview task queries return tagged outcomes cleanly #ai-tooling #note-taking #dev-utils #process-improvement`

### Steps

1. **Read** `~/ai/local.yaml` to get folder names.
2. **Get the current local time** from the terminal — the AI context only provides the date, not the time. Never guess.
3. **Capture harness/model metadata**:
  - Prefer runtime/session metadata from the active harness.
  - If unavailable, use explicit agent or session config for the current run.
  - Ask the user once only if still missing.
  - Never infer or guess model identity.
4. **Choose or create the session document**:
   - Ask the user once whether this is personal or work unless the user already
     stated it.
   - Resolve `sessions_folder` from `personal_sessions_folder` or
     `work_sessions_folder`; use the defaults above if local config omits them.
   - Compute a short topic slug from the user-recognizable workstream. Keep it
     human-readable and avoid slashes.
   - Create or update:
     `{sessions_folder}/{YYYY-MM-DD-start} {topic}/{YYYY-MM-DD-start} {topic}.md`
   - If continuing an existing session, update that existing doc instead of
     creating a new daily-note entry.
5. **Use the AI session template shape** — mirror
   `Templates/AISessionSummaryTemplate.md`: include the green `[!summary]`
   callout, a `## Session Visual` section with a `visual-notes` code block,
   and a plain `## YYYY-MM-DD` day heading. The Obsidian Visual Notes plugin
   extracts the session markdown into a sibling `{note-basename}-overview.json`
   sidecar and renders the block inline. Do not hand-write iframe HTML or daily
   note wikilinks.
6. **Discover tags** — run `obsidian tags counts sort=count` and review existing tags before selecting.
7. **Derive tags** — analyze session topics, MCP tools used, outcomes, and any ticket/issue references. Select the minimum set of tags that make each item findable via Dataview queries.
8. **Build or update the session doc** using the required format above. Include Tools Used, Outcomes (as `[x]` tasks), and any applicable optional sections under the current day's H2.
9. **Let the plugin update the session visual** — after the session document is
   written, the Visual Notes plugin handles extraction/rendering from the
   watched AI session folder. Use the plugin command **Visual Notes: Regenerate
   (force)** only when you need an immediate refresh or the sidecar is stale.
10. **Write the session document, not the daily note** — use the right subcommand based on whether the session doc already exists:
   ```bash
  # Build the content once
  summary=$(cat <<'EOF'
  ---
  type: ai-session
  status: active
  schema: v2
  created: 2026-04-08 14:30:00
  modified: 2026-04-08 14:30:00
  context: personal
  tags:
    - ai-session
    - date/2026/04/08
  ---

  # topic #ai-tooling #dev-utils

  > [!summary] Session Summary
  > One-line session summary.

  ## Session Visual

  ```visual-notes
  ```

  ## 2026-04-08
  **Time:** HH:MM | **Tokens:** 52k | **Cost:** $1.24 | **Turns:** 15 | **Tools Used:** 3
  **Harness:** GitHub Copilot (VS Code) | **Model:** GPT-5.3-Codex | **Session:** session-id

  ### Tools Used
  - Memory MCP - search_nodes - checked for prior context

  ### Outcomes
  - [x] Outcome statement #ai-tooling #dev-utils #environment-setup ✅ 2026-04-08
    - `obsidian append ...`
    - Snippet:
      ~~~text
      small excerpt tied to this outcome
      ~~~

  ### References
  - [Label](https://...)

  ### Next Steps
  - [ ] Follow-up task #ai-tooling #dev-utils #process-improvement
  EOF
  )

  # Pick the right command based on whether the session doc already exists.
  # The session path is {sessions_folder}/{YYYY-MM-DD topic}/{YYYY-MM-DD topic}.md
  SESSION_PATH="{sessions_folder}/{YYYY-MM-DD topic}/{YYYY-MM-DD topic}.md"

  if obsidian read path="$SESSION_PATH" >/dev/null 2>&1; then
    # Existing session doc → append (continuing a multi-day session, or adding a day)
    obsidian append path="$SESSION_PATH" content="$summary"
  else
    # New session doc → create
    obsidian create path="$SESSION_PATH" content="$summary"
  fi
   ```
   Only write to the session document path. **Never** append session summaries
   to `{daily_folder}/{YYYYMMDD}.md`. **Never** write to vault paths via
   filesystem (per the rule at the top of this skill).
11. **If the daily note doesn't exist**: do not create it solely to hold the session summary. Create it only when the user asked for daily-note work or when the daily overview needs its iframe host.
12. **Verify the write landed across all three signals** (per the verification subsection above):
  ```bash
  # 1. disk
  wc -c "<absolute-path>"
  # 2. Obsidian index
  obsidian read path="$SESSION_PATH" | head -5
  # 3. plugin sidecar (Visual Notes generates this for session docs)
  ls "<absolute-folder>/{YYYY-MM-DD topic}-overview.json"
  ```
  If signal #3 is missing, the Visual Notes plugin didn't fire. Nudge with
  `obsidian append path="$SESSION_PATH" content=$'\n'` to re-trigger
  file-watcher events.
13. **Daily overview generation is plugin-owned** — Daily Context discovers
    date-tagged session documents and Visual Notes extracts the daily overview
    from those structured sources. Do not append the session summary to the
    daily note to make it visible.
