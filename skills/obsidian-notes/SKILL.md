---
name: obsidian-notes
description: >-
  Save AI session summaries and daily-note entries to the user's Obsidian vaults,
  with their contexts, templates, Tasks format and tags. Use when every item on the
  session's todo list is completed, when the user wraps up or asks for a session
  summary, and for a daily note, a project hub note or its status, an infographic in
  a note, choosing a vault or context, or a Dataview query. For other Obsidian CLI
  commands or Markdown syntax, use obsidian:obsidian-cli and obsidian:obsidian-markdown.
---

# Obsidian Notes

The user's session-summary and daily-note workflow for their Obsidian vaults. Generic Obsidian usage lives in the official skills; load them for anything this skill doesn't cover:

- `obsidian:obsidian-cli`: running the CLI, `obsidian help`, command and parameter syntax, `file=`/`path=` targeting, `content=` escaping and size limits, `eval`.
- `obsidian:obsidian-markdown`: wikilinks, embeds, callouts, properties (frontmatter) and tag syntax.

Where this skill and those skills disagree, this skill wins.

## Overrides to the official Obsidian skills

- **Put `vault=` first on every call.** `vault=<name>` only takes effect as the first parameter (`obsidian vault="$VAULT" eval …`); anywhere else it is ignored and the command runs against whichever vault is focused.
- **Write through Obsidian, not the file system.** Unlike the general obsidian-cli guidance, which writes long or backslash-containing content straight to the note's file, go through the CLI and the vault API here (`obsidian append`, or `obsidian eval` with `app.vault.*`, as in the session-summary steps). Obsidian then updates its caches, resolves links, and lets plugins that react to edits, such as date stampers and sync, see the change.
- **Load long note bodies from a temp file.** `content=` runs into the Windows command-line length limit and breaks on quotes and backslashes. Write the body to a temp file, load it with a short eval, then read the note back. `cygpath -m` gives a `C:/…` path that needs no escaping inside the JavaScript string:

  ```bash
  body="$(mktemp)"; printf '%s\n' "$summary" > "$body"
  obsidian vault="$VAULT" eval code="(async()=>{const t=require('fs').readFileSync('$(cygpath -m "$body")','utf8');const f=app.vault.getAbstractFileByPath('$NOTE');await app.vault.append(f,'\n'+t);return f.path})()"
  obsidian vault="$VAULT" read path="$NOTE"
  ```

  Use `app.vault.create(path, t)` for a new note and `app.vault.process(f, s => …)` to rewrite part of an existing one.
- **Metadata-only fixes may go to disk, with guards.** When a fix must not count as an edit (for example removing a stray date tag without a date-stamping plugin stamping today again), edit the file on disk only if all of these hold:
  - Obsidian is running. A sync plugin that compares mtimes (LiveSync, for example) can treat its own copy as newer when a note is backdated while Obsidian is closed, and restore it on the next start.
  - The note is not open in an editor tab. Reloading it fires `editor-change`, which plugins that stamp edits from editor events (date-tags, for example) treat as typing.
  - One file at a time, about two seconds apart. Obsidian's Windows watcher drops events from a burst of writes.
  - Write the content and set the mtime back to back, then confirm the note's `stat.mtime` through `app.vault` and its Dataview page. When the mtime moved backwards, Dataview keeps serving the cached page until `app.plugins.plugins.dataview.index.import(file)` re-reads it.
- **Count tags from the metadata cache.** `obsidian tags counts` can block the CLI pipe for minutes on a large vault. Use `obsidian vault="$VAULT" eval code="JSON.stringify(Object.entries(app.metadataCache.getTags()).sort((a,b)=>b[1]-a[1]).slice(0,150))"`.
- **Don't use the `daily` commands for a configured context.** Unlike the general obsidian-cli guidance (`obsidian daily:read`, `obsidian daily:append`), `obsidian daily` follows the core Daily Notes plugin, which supports only one daily folder per vault, so it may point at a different context's folder, and its CLI creation path may not run a Templater folder template. Resolve the context's `daily_folder` (`$DAILY`) and invoke its Templater folder template directly. Only do this when a daily note is itself needed; the session-summary workflow below never creates one:

  ```bash
  yyyymmdd="$(date +%Y%m%d)"
  obsidian vault="$VAULT" eval code="(async()=>{const folder='$DAILY'.replace(/\/+$/,'');const name='$yyyymmdd';const path=folder+'/'+name+'.md';let daily=app.vault.getAbstractFileByPath(path);if(!daily){const tp=app.plugins.plugins['templater-obsidian'];if(!tp)throw new Error('Templater is not enabled');const normalize=s=>s.replace(/^\/+|\/+$/g,'');const rule=(tp.settings.folder_templates||[]).filter(r=>{const configured=normalize(r.folder);return folder===configured||folder.startsWith(configured+'/')}).sort((a,b)=>normalize(b.folder).length-normalize(a.folder).length)[0];if(!rule)throw new Error('No Templater folder template configured for '+folder);const tpl=app.vault.getAbstractFileByPath(rule.template);if(!tpl)throw new Error('Template not found: '+rule.template);daily=await tp.templater.create_new_note_from_template(tpl,folder,name,false);if(!daily)throw new Error('Failed to create '+path)}return daily.path})()"
  ```
- **Create session notes with Templater, not `template=`.** See *Frontmatter + skeleton come from the vault template* below.

## Configuration

Vaults and folder layout are stored in `~/ai/local.yaml`, a file that stays on the machine and out of git (`AI_LOCAL_YAML` names another one). If it doesn't exist, show the user the block below and ask for their values. `obsidian.vault_path` is the **root folder that holds every vault**; each vault is a folder under it that contains `.obsidian/`. `obsidian.contexts` keys are user-defined contexts (the names are free-form — agents enumerate them, they aren't hardcoded):

```yaml
obsidian:
  vault_path: /path/to/Obsidian       # root: every vault is a folder under here
  default_vault: Main                 # vault used when a context names none
  contexts:
    <context-name>:
      vault: <vault folder name>      # optional, defaults to default_vault
      daily_folder: <vault-relative path>
      ai_session_folders:
        - <vault-relative path>     # session summaries go in [0]
      hubs:                           # optional: this context's project hub conventions
        folder: <vault-relative path> # where hub folders live
        type: <value>                 # frontmatter `type` that marks a hub
        template: <template path>     # optional headless Templater template
        args_global: <name>           # window property that template reads its arguments from
        work_item_field: <field>      # optional: status field mirrored from a work tracker
        status_field: <field>         # status field for every other hub
        statuses: [<value>, ...]      # allowed values; the first is the default
```

Legacy single-vault configs (no `default_vault`) still work: `vault_path` is then treated as the vault itself.

### Resolving vaults and folders

Don't grep `local.yaml` or build vault paths yourself — use the helper scripts in this skill's `scripts/` folder. They need `yq`, hide the YAML shape and handle both layouts. Never hardcode a vault path in a skill, script or note.

```bash
# every vault on this machine (TSV: <name>\t<absolute path>\t<default|->)
scripts/vault.sh
scripts/vault.sh --default    # default vault path
scripts/vault.sh "Recipes"  # one vault's path
scripts/vault.sh --root       # the root itself

# list available context keys (one per line)
scripts/context.sh

# fields for one context (TSV: <field>\t<value>); folders are relative to vault_dir
scripts/context.sh work
# → vault_dir            /Users/me/Obsidian/Main
#   daily_folder         Work/Daily
#   ai_session_folders   Work/AI Sessions
#   hubs.folder          Work/Projects
#   hubs.status_field    status
#   hubs.statuses        active          (one line per value, like ai_session_folders)
```

Exit codes (both scripts): `0` success · `1` config missing · `2` vault root or `obsidian.contexts` missing · `3` requested vault or context not found.

### Picking the active context

When a write needs a context:

1. **Try to infer** from session signals — current working directory, repo path, file paths in recent tool calls, content of the session itself.
2. **If ambiguous, ask**, presenting the keys returned by `context.sh` (no args) as the options. Never invent a context name not in that list.
3. **Use the chosen context's `daily_folder` and `ai_session_folders[0]`** to construct `path=` arguments.

## Dataview Queries

Dataview queries are not built into the CLI — use `obsidian eval` with the Dataview JS API. Async calls must be wrapped in an IIFE.

```bash
# DQL query (LIST, TABLE, TASK) — returns rendered markdown
obsidian vault="$VAULT" eval code="(async()=>{const dv=app.plugins.plugins.dataview.api;const r=await dv.queryMarkdown('LIST FROM \"folder\" SORT file.name DESC LIMIT 10');return r.value})()"

# JS API — page count, filtering, etc.
obsidian vault="$VAULT" eval code="app.plugins.plugins.dataview.api.pages().length + ' pages'"

# Check if Dataview is loaded
obsidian vault="$VAULT" eval code="app.plugins.plugins.dataview ? 'loaded' : 'not found'"
```

- Folder paths in DQL use escaped quotes: `'LIST FROM \"folder/subfolder\"'`
- `dv.queryMarkdown()` returns `{successful, value}` — use `.value`
- `dv.pages()` returns a DataArray with `.filter()`, `.map()`, `.sort()`

## Tag Discovery (CLI)

Check the vault's existing tags before choosing tags. Command syntax for `tags` and `tag` is in `obsidian:obsidian-cli` (or `obsidian help tags`).

- Prefer tags the vault already uses (see *Count tags from the metadata cache* above) to keep naming consistent.
- If unsure between similar tags, check usage with `obsidian vault="$VAULT" tag name="#tag" verbose`.
- Only create a new tag when no close existing tag is found.

## Embedding Infographics and Diagrams

The `diagrams` skill draws them; this section puts the result in a note. Concept maps, daily overviews and session visuals come from `visual-notes` instead.

1. Copy the HTML and the SVG into the note's folder.
2. Embed the SVG with `![[<name>.svg]]`. It needs no absolute path, so it also works on other devices that have the vault.
3. Embed the HTML only when the reader should interact with it. `![[<name>.html]]` gives just an attachment link, so use an iframe with the absolute path and `%20` for spaces:

   ```html
   <iframe src="file:///<absolute path>/<name>.html" width="100%" height="600" style="border:none"></iframe>
   ```

   - Run the `diagrams` skill's `scripts/inline-deps.py` on the HTML first. In Obsidian the page can't load other files from its folder, and a script from a CDN is missing offline.
   - The iframe shows only in the desktop app, on a computer that has the file at that path. A vault on a network share shows it blank.

## Project Hub Notes

A context can describe its project hubs under `hubs` in local.yaml. Read them with `context.sh <name>` (the `hubs.*` lines) and capture `hubs.folder`, `hubs.template` and `hubs.args_global` as `$HUB_FOLDER`, `$HUB_TEMPLATE` and `$HUB_ARGS`. A context without `hubs` has no hub conventions; don't invent any.

### Hub status fields

- A hub's frontmatter `type` is `hubs.type`. Queries select hubs on it, so set it on hand-made hubs too.
- A hub tied to a work item carries `hubs.work_item_field`, mirrored from the tracker.
- Every other hub carries `hubs.status_field`, set to one of `hubs.statuses`. The first value is the default for a new hub.

### Creating a hub headlessly

When `hubs.template` is set, it names an agent-facing Templater template that reads its arguments from a one-shot `window[hubs.args_global]` object instead of prompting. Before calling it, read that template and any user script it calls, to learn the argument names and what it does when the hub already exists:

```bash
obsidian vault="$VAULT" eval code="(async()=>{
  window['$HUB_ARGS'] = { /* the arguments the template reads */ };
  const t = app.plugins.plugins['templater-obsidian'].templater;
  const tpl = app.vault.getAbstractFileByPath('$HUB_TEMPLATE');
  const folder = '$HUB_FOLDER/<hub folder name>';
  if (!app.vault.getAbstractFileByPath(folder)) await app.vault.createFolder(folder);
  const f = await t.create_new_note_from_template(tpl, folder, '<note name>', false);
  return f ? f.path : 'no note returned';
})()"
```

- `create_new_note_from_template` can return `undefined` both when the template stops early (for example on an existing hub) and on a parsing failure, so a falsy result proves nothing. Verify the target note and check reported errors.
- Without `hubs.template`, create the hub through the vault API in `hubs.folder`, with the fields above.

## Session Summary Workflow (auto-trigger)

Each session lives in its own **subfolder** inside the active context's `ai_session_folders[0]`, named `{YYYY-MM-DD} {topic}`. The folder contains the summary `.md` and its sibling visual sidecar (`{YYYY-MM-DD} {topic}-overview.json`) that the `visual-notes` skill writes and the plugin fence renders. Never append a session summary, wikilink, or `## Sessions` heading to a daily note. The daily template's modified-files Dataview query discovers session notes through their date tags.

- **Session subfolder**: `{ai_session_folder}/{YYYY-MM-DD} {topic}/`
- **Summary file**: `{ai_session_folder}/{YYYY-MM-DD} {topic}/{YYYY-MM-DD} {topic}.md`
- **Visual sidecar** (written by `visual-notes`, rendered by the fence): `{ai_session_folder}/{YYYY-MM-DD} {topic}/{YYYY-MM-DD} {topic}-overview.json`
- **Daily note path** (for an existing daily visual): `{daily_folder}/{YYYYMMDD}.md`
- **`{topic}`**: the session's brief description (it becomes the `# <topic>` H1 title), lowercased, with `/` and `\` replaced by `-` and surrounding whitespace stripped. Collision → append ` (2)`, ` (3)`, etc. to the subfolder name (and propagate to the summary filename so they stay matched).

### Frontmatter + skeleton come from the vault template

Don't hand-write the YAML frontmatter — `AISessionSummaryTemplate.md` is a **Templater** template (`<% tp.* %>` timestamps + date tags), **provided by the visual-notes plugin**, which writes it into your Templater folder on load and overwrites it to stay current. Never hand-edit the vault copy; edit the source at `visual-notes/shared/AISessionSummaryTemplate.md`. `obsidian create … template=` does NOT work for it (that routes through the core *Templates* plugin, which can't expand Templater `<% %>`). Drive Templater's API via `obsidian eval`, resolving the templates folder from Templater's `templates_folder` setting rather than hardcoding it:

```bash
obsidian vault="$VAULT" eval code="(async()=>{const tp=app.plugins.plugins['templater-obsidian'];const folder=(tp?.settings?.templates_folder||'Templates').replace(/\/+$/,'');const tpl=app.vault.getAbstractFileByPath(folder+'/AISessionSummaryTemplate.md');if(!tpl)return 'template missing: install/enable the visual-notes plugin';try{await app.vault.createFolder('$SESSIONS/$slug')}catch(e){}const f=await tp.templater.create_new_note_from_template(tpl,'$SESSIONS/$slug','$slug',false);return f?f.path:'create failed';})()"
```

Each created note carries a `_template: visual-notes@<version>` frontmatter stamp recording the template version that produced it (the plugin bakes its own version in at deploy time — never hand-maintain it). The template defaults `context: personal` — if the chosen context differs, patch that line after create. The visual-notes codeblock is the inline mount — the `visual-notes` skill writes the sibling `{YYYY-MM-DD} {topic}-overview.json` (the only name the fence renders) and the plugin renders the graph in place.

### Summary format (required)

The template (plugin-provided) lays down the frontmatter, the H1 title, the metadata lines, the `> [!summary]` callout, and the `## Session Visual` fence. Fill the summary prose and the sections; **don't restructure** — one session, one file.

````markdown
# Brief topic description #ai-tooling #note-taking #build-tools #bug-123456
**Time:** HH:MM | **Tokens:** 52k | **Cost:** $1.24 | **Turns:** 15 | **Tools Used:** 5
**Harness:** GitHub Copilot (VS Code) | **Model:** GPT-5.3-Codex | **Session:** session-id

> [!summary] Session Summary
> One-line prose summary of what the session accomplished.

## Session Visual

```visual-notes
```

### Tools Used
- Azure DevOps MCP - list_pull_request_threads - listed PR threads for review
- Memory MCP - search_nodes - checked for prior context on topic
- Context7 - query-docs - looked up React Router auth patterns

### Outcomes
- [x] Identified root cause of the MCP protocol error #ai-tooling #note-taking #build-tools #bug-123456 #mcp #azure-devops ✅ 2026-04-08
  - `obsidian vault="$VAULT" tag name="#mcp" verbose`
  - Snippet:
    ~~~text
    Small, high-value snippet tied to this outcome
    ~~~
- [x] Confirmed MCP tools work with correct parameters #ai-tooling #note-taking #build-tools #bug-123456 #mcp ✅ 2026-04-08

[Optional: include only when you have real references]
### References
- [Label](https://example.com)

[Optional: include only when next steps were explicitly identified during the session]
### Next Steps
- [ ] Update MCP tools for clearer error messages #ai-tooling #note-taking #build-tools #bug-123456 #mcp 📅 2026-04-15
- [ ] Document correct MCP tool usage in wiki #ai-tooling #note-taking #build-tools #bug-123456 #documentation 📅 2026-04-20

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

### Session metadata lines

Every summary includes a metrics line and an execution metadata line directly below the H1 title (above the `> [!summary]` callout). Only include values that are exact — never estimate.

```
**Time:** HH:MM | **Tokens:** 52k | **Cost:** $1.24 | **Turns:** 15 | **Tools Used:** 5
**Harness:** GitHub Copilot (VS Code) | **Model:** GPT-5.3-Codex | **Session:** session-id
```

- **Time** — always included. Get local wall-clock time from the terminal, never guess.
- **Tokens** and **Cost** — only include if exact values are available. Never estimate. Omit if unavailable.
- **Turns** — count of user-agent exchanges in the session. Omit if not available.
- **Tools Used** — count of distinct MCP tools invoked. Omit if not trackable.
- **Harness** — client/runtime used for the session (for example: `GitHub Copilot (VS Code)`, `OpenCode`, `Claude Code`). Omit if unavailable.
- **Model** — exact model identifier used for the session. Prefer provider-qualified values when available (for example: `github-copilot/gpt-5.3-codex`). Omit if unavailable.
- **Session** — the session or conversation ID provided by the active harness runtime. Each harness exposes this differently. If both a human-readable name and an opaque ID are available, prefer the ID. Omit if unavailable.
- If either Harness or Model is unavailable, include whichever field is known. If both are unknown, omit the execution metadata line.

A line with just `**Time:** HH:MM` is fine if other metrics are unavailable.

For Claude Code, [references/harness-metrics.md](references/harness-metrics.md) has the commands for the exact values: tokens and cost from `ccusage session --id`, and turns, model and tools from the session's transcript. Read it when a field isn't already in your runtime context.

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
- `Session Visual` — already present as the ` ```visual-notes ` codeblock fence the template inserts; the plugin renders the sibling `{YYYY-MM-DD} {topic}-overview.json` inline.

**General rules:**
- Put broad session tags on the H1 title line.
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

Before selecting tags, always list the vault's existing tags (see *Count tags from the metadata cache* above). Prefer existing tags over inventing new ones — consistency improves searchability. Only create a new tag when no existing tag adequately covers the topic.

### Tagging rules

**Format:**
- Default to flat kebab-case: `#ai-tooling`, `#build-tools`, `#environment-setup`, `#bug-123456`.
- Use hierarchical `#parent/child` tags when an established parent tag already exists in the vault (e.g., `#mcp/azure-devops` if `#mcp` is already in use). Check with `obsidian vault="$VAULT" tag name="#parent" verbose` before creating hierarchy.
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

**Useful tag categories** (include when applicable):
  - workflow/context tag (e.g., `#ai-tooling`, `#note-taking`)
  - area/workstream tag (e.g., `#build-tools`, `#environment-setup`, `#retro`)
  - ticket/entity tag (e.g., `#bug-123456`, `#meeting`)
  - effort/project umbrella tag (e.g., `#laptop-setup`, `#server-migration`) — multi-session initiatives. Track them as a distinct bucket so multi-day work can be rolled up via `TASK FROM #tag` across daily notes. Same placement rule applies: heading + every applicable task line.

**Examples:**
- H1 title: `# Obsidian skill formatting #ai-tooling #note-taking #build-tools`
- Outcome: `- [x] Replaced fragile append with multiline-safe patterns #ai-tooling #note-taking #build-tools #environment-setup ✅ 2026-04-08`
- Next step: `- [ ] Verify Dataview task queries return tagged outcomes cleanly #ai-tooling #note-taking #build-tools #process-improvement`

### Steps

1. **Pick the context** — see *Picking the active context* above. Run `scripts/context.sh` to list available contexts; infer from session signals or ask. Then resolve folders with `context.sh <name>` and capture `daily_folder` and `ai_session_folders[0]` (call them `$DAILY` and `$SESSIONS` below). The vault name is the last folder of `vault_dir`; call it `$VAULT`.
2. **Get the current local time** from the terminal — the AI context only provides the date, not the time. Never guess.
3. **Capture harness/model metadata** — read directly from the harness's runtime (see [references/harness-metrics.md](references/harness-metrics.md) for per-harness specifics):
  - **Claude Code (≥ 2.1.132):** `session_id=$CLAUDE_CODE_SESSION_ID` — the env var is set in every Bash tool subprocess. No hook, no sentinel, no asking.
  - **Claude Code (< 2.1.132):** the env var isn't populated; ask the user to run `/status` and paste the session ID.
  - **Model:** use the model identifier baked into the harness/agent context for this session. If unknown, ask the user once.
  - Never infer or guess model identity.
4. **Initialize the session visual** — invoke the `visual-notes` skill for the session note. It authors + pins the sibling `{slug}-overview.json` that the note's ` ```visual-notes ` fence renders inline (choose the agent or plugin engine per that skill — no default). See `visual-notes` for the mechanism.
5. **Discover tags** — list the vault's existing tags (see *Count tags from the metadata cache* above) and review them before selecting.
6. **Derive tags** — analyze session topics, MCP tools used, outcomes, and any ticket/issue references. Select the minimum set of tags that make each item findable via Dataview queries.
7. **Build** the summary using the required format above. Include Tools Used, Outcomes (as `[x]` tasks), and any applicable optional sections. The H1 title is `# <topic> ...` (topic-only, tags appended) — `<topic>` becomes the session filename slug.
8. **Finalize the session visual** — re-invoke `visual-notes` with the built outcomes/tools/connections; it updates `{slug}-overview.json` with final state (completed/active/blocked).
9. **Create** the session file from the template, then fill in the body. The template provides frontmatter, the visual-notes codeblock, and the section skeleton — don't hand-write those.
   ```bash
   topic="brief lowercase slug derived from the heading"   # e.g. "fixed nuget restore"
   date="$(date +%Y-%m-%d)"
   slug="$date $topic"
   obsidian vault="$VAULT" eval code="(async()=>{const tp=app.plugins.plugins['templater-obsidian'];const folder=(tp?.settings?.templates_folder||'Templates').replace(/\/+$/,'');const tpl=app.vault.getAbstractFileByPath(folder+'/AISessionSummaryTemplate.md');if(!tpl)return 'template missing: install/enable the visual-notes plugin';try{await app.vault.createFolder('$SESSIONS/$slug')}catch(e){}const f=await tp.templater.create_new_note_from_template(tpl,'$SESSIONS/$slug','$slug',false);return f?f.path:'create failed';})()"
   ```
   Then use `obsidian append` (to add to the end) or `obsidian eval` + `app.vault.modify` (to patch existing lines — there is no `obsidian replace`) to do the following. Load a long body from a temp file (see *Load long note bodies from a temp file* above).
   - Fix the `context:` field if it's not `personal` (template hardcodes that).
   - Add the `Tools Used`, `Outcomes`, `References`, `Next Steps` content.
   - Add the metrics line (`**Time:** HH:MM | **Tokens:** ... | **Cost:** ...`) and the `**Harness:** ... | **Model:** ... | **Session:** ...` line if the template's defaults don't apply.

   If the eval returns a path ending in a numeric suffix (Templater auto-dedupes a name clash) or the subfolder already holds a summary, append ` (2)`, ` (3)`, etc. to `$slug` (the subfolder name AND the `.md` filename — keep them matched) and retry so the folder and file stay matched.
10. **Leave the daily note unchanged** — do not append a `## Sessions` heading, session wikilink, or summary text. The template's modified-files Dataview query automatically surfaces same-date session notes by date tag.
11. **Verify** the session file landed:
   ```bash
   obsidian vault="$VAULT" read path="$SESSIONS/$slug/$slug.md"
   ```
12. **Update an existing daily overview** — if the context's daily note exists, invoke `visual-notes` for it. Update only the `{YYYYMMDD}-overview.json` sidecar; do not create or append to a daily note just to record the session.
