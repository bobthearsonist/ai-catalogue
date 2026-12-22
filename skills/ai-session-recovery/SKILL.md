---
name: ai-session-recovery
description: >-
  Answer whether an AI coding-agent session (Claude Code, Copilot CLI, OpenCode) is
  done, ended, finished, still open or abandoned, which sessions still have
  unfinished work, and whether a session is safe to delete or clean up; also find
  session ids and resume commands after a crash, OOM or force-quit of an editor.
  Use for any question about a session's status or what is still open, before
  judging it from its log, process or file times, and when you can't remember which
  sessions were open or need to resume one.
---

# AI Session Status and Recovery

## Is a session done? Run the command, don't infer

```bash
scripts/status <id> [<id>...]     # verdict + evidence + resume command
scripts/all --days 14 --open      # every session with unfinished tasks or no summary
```

**Definition.** Status comes from session ids only, never from processes, PIDs,
shutdown events, event-log contents or file mtimes:

- `●N` — N unfinished tasks in the client's own task store.
- `○` — no Obsidian summary names the session.
- `✓` — a summary names it.

A session is done only with no unfinished tasks and a summary (`✓`, no `●`).
`●2 ✓` is still open. A shutdown event or dead process says nothing about done.
`UNKNOWN` (`●?`) means a task store could not be read: not done, say so.
`DONE (no task list recorded)` means summarized and the client kept no task list.

`○` means no note in the **searched folders** names the id; `status` prints those
folders. A summary kept in a vault or folder outside them reads as `○`, so when `○`
surprises you, find the note and fix the machine config (below) instead of
declaring the session unsummarized. Adapter failures print `⚠ INCOMPLETE` and exit
non-zero; an empty list after that warning means unread, not "no sessions".

## Core principle (the reason this works — and the trap to avoid)

**Recover from on-disk session state, never from running processes.** Agent CLIs
persist each session to disk and keep writing as you work, so after a crash the state
remains even though the processes are gone. A recovery tool that depends on a live
process fails in exactly the situation it exists for.

**Do not try to make captive (still-running) sessions cooperate from outside.** You
can't inject input into another app's terminal (macOS blocks `TIOCSTI`), and an
external signal triggers a *silent* exit, not the resume-print path. This is a proven
dead end — read the state files instead. (Corollary facts: a PID never survives a
host restart, so never key recovery on PID; and `claude --name`/`/rename` pins a
durable per-tab label via the terminal title, which survives a revive.)

## Recovery playbook

1. Force-quit the wedged host — the state is already on disk; a "graceful" exit gains
   nothing.
2. Render the combined report: `scripts/all` (terminal box tables, grouped by project
   then date, with paste-ready resume commands). Or run one client's adapter directly:
   `scripts/<client>`.
3. Resume only what you need — bulk-resuming heavy sessions is what OOMs the host in
   the first place.

## Supported clients

| Client | Adapter | Resume |
|--------|---------|--------|
| Claude Code | `scripts/claude-code` | `claude --resume <id>` |
| OpenCode | `scripts/opencode` | `opencode --session <id>` |
| Copilot CLI | `scripts/copilot` | `copilot --resume <id>` |

Each adapter is the source of truth for *where* and *how* its client stores sessions —
read the script's header, not this doc, for paths. Not yet mapped: Claude Desktop, Cline.

Two non-obvious gotchas worth knowing before you trust an adapter's output:
- **OpenCode flattens subagents into the session namespace** (~95% of sessions);
  `scripts/opencode` hides them unless `--subagents`. OpenCode moved from JSON files
  to `opencode.db` and stopped writing the JSON, so the adapter reads the DB and falls
  back to JSON only when the DB is absent.
- **Task counts come from each client's own store**, all keyed by session id:
  Claude's `~/.claude/tasks`, OpenCode's `todo` table, Copilot's per-session
  `session.db`. A blank count means that store has nothing for the id.
- **Claude Code has no session title in its index** — the adapter harvests the
  `ai-title` record from the transcript (the same title `/resume` shows).
- **Recovery runs and empty sessions are hidden.** The Claude adapter drops a resume
  chain whose first user message invoked this skill (it exists to produce the report,
  and forks inherit that first message) and any chain with no messages at all, such
  as a remote bridge session that never took a turn.
- **Transcript mtimes are not activity times** — backup and sync jobs can touch every
  file. The Claude adapter reads the newest timestamp inside each transcript instead.

## Architecture

1. **Adapter scripts** (`scripts/<client>`) — pure data extractors. `--tsv` emits
   normalized records; no presentation.
2. **Status** (`scripts/status`) — per-id verdict and evidence, built on the adapters
   and the renderer's note matcher.
3. **Renderer** (`scripts/all`) — deterministic merge → group-by-project → render. No
   LLM. Default output is **Unicode box tables** (plain text — renders in a raw
   terminal *and* inside a TUI code block; no markdown processor or color needed).
   Box mode drops the redundant `cd` since each table is titled by its project dir.
4. **Markdown template** (`templates/report.md`, via `--md`) — alternate output for
   when you want a portable Markdown artifact. Mustache subset: `{{var}}` and
   `{{#section}}…{{/section}}`; edit to restyle without touching code.
5. **HTML page** (`templates/report.html`, via `--html [DIR]`) — a fixed page that fits
   the window, filters as you type, toggles open-only, and copies the full `cd … &&`
   resume command on click. The renderer copies the page into DIR (default
   `./.session-report` under the current directory, so it lands inside the editor
   workspace that ran it) beside a generated `data.js` and a `.gitignore` of `*`, and
   prints only the page path, so an agent never has to read the report back. The data loads by
   `<script>`, not `fetch()`, because browsers block `fetch()` on `file://`.
6. **Machine config** (`obsidian.contexts` in `~/ai/local.yaml`) — per-machine, gitignored
   named sets of Obsidian note folders used to recognize sessions that already have a
   `**Session:** <id>` summary. It is the same block the `obsidian-notes` skill reads,
   so there is one place to say where notes live. Requires `yq`.

```bash
scripts/all                               # box tables (default), grouped by project
scripts/all --all                         # lift per-adapter caps
scripts/all --md > ~/session-report.md    # Markdown artifact instead
scripts/all --days 30 --html               # ./.session-report/index.html in the cwd; prints its path
scripts/all --days 3 --open               # still-open work: unfinished tasks or no summary
scripts/all --days 30 --unsummarized      # recent sessions lacking any summary
scripts/all --unsummarized --profile work # only count work notes as summaries
```

**Open column.** The definition above, as shown by `scripts/all`; transcripts are never read for it. A summary marks the session done however long it ran on
afterwards: note mtimes are rewritten by sync tools and shared by multi-session
notes, so they cannot tell real follow-up work from a quick reopen.
`●2 ✓` is still open: summarized, with tasks left. Summary matching checks every
context on this machine by default and also matches a collapsed fork's ancestor ids,
so a note naming the parent still counts for the child row. Each context's
`ai_session_folders` resolve against that context's vault (`vault`, else `default_vault`,
under the `obsidian.vault_path` root); `--profile` limits it to a
comma-separated subset. With no machine config the column shows tasks only, and
`--open`/`--unsummarized` exit with an error. A blank task count means the store has
no entry for that id, not zero tasks. **`⑂`** marks a fork chain where resume left
empty stub sessions that were hidden.

```yaml
# ~/ai/local.yaml — each machine declares only the contexts it has
obsidian:
  vault_path: /Users/me/Obsidian       # root holding every vault
  default_vault: Main
  contexts:
    personal: {ai_session_folders: ['0 AI Sessions']}
    work:     {ai_session_folders: ['Work/AI Sessions']}
    other:    {vault: Other-Vault, ai_session_folders: ['0 AI Sessions']}  # notes in a second vault
```

To set up a machine, add its contexts to that machine's `local.yaml`; the skill holds no
paths. Point `AI_LOCAL_YAML` at another file to override the location, or pass
`--profiles PATH` (or `AI_SESSION_PROFILES`) with a JSON `{"profiles": {name: {"notes":
[dirs]}}}` registry to bypass the machine config entirely. Session ids are globally
unique, so de-duping never needs to know which context a session belongs to.

## Adding a client

Copy `scripts/_template` to `scripts/<client>`, implement against the contract
documented in that file (notably the `--tsv` shape that `scripts/all` consumes), add
a row to **Supported clients** above and to `ADAPTERS` in `scripts/all`. Find the
client's storage location from its own docs/source — never guess paths.

## Boundaries (what this skill is NOT)

- **`ai-client-config`** covers where clients read *config* (instructions, MCP); this
  covers where they write *session state*. Adjacent, not the same.
- The optional `--name` auto-naming **shell wrapper** and any `PATH` entry are
  `dotfiles-workflow` territory (they edit `zshrc`).
