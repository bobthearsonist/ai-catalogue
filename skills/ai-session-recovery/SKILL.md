---
name: ai-session-recovery
description: >-
  Enumerate and recover AI coding-agent sessions after a crash, OOM, or force-quit,
  per client. Use when an editor (VS Code/Insiders) froze or was killed and you need
  to find session IDs and resume commands, when you can't remember which sessions
  were open, or when designing/adding recovery for a new agent client. Recovers from
  on-disk state, not from live processes, so it works after the process is gone.
  Triggers on: "recover session", "resume lost session", "session id", "which
  sessions were open", "vscode crashed", "force quit", "OOM", "list claude sessions",
  "claude --resume", "session recovery", "lost my session".
---

# AI Session Recovery

Find and resume AI coding-agent sessions after a host crash/OOM/force-quit. One
adapter script per client under `scripts/`; this doc is the shared contract and the
recovery playbook.

## Core principle (durable)

**Recover from on-disk session state, not from running processes.** Agent CLIs
persist each session to disk and keep writing as you work. After a crash the
processes are gone, but the state remains — so recovery reads files, never signals
or introspects live processes. A recovery tool that depends on a process being alive
is the wrong design: it fails in exactly the situation it exists for.

Corollary: you **cannot** make already-running ("captive") sessions cooperate in
their own recovery from outside — you can't inject input into another app's terminal
(macOS blocks `TIOCSTI`), and a signal triggers a silent exit path, not the
resume-print path. Don't try; read the state files instead.

## Recovery playbook

1. Force-quit the wedged host (the state is already on disk; nothing is gained by a
   "graceful" exit — transcripts are written continuously).
2. Run the adapter for the affected client: `scripts/<client>`. It prints a table of
   known sessions plus ready-to-paste reentry commands.
3. Resume the ones you need. Don't bulk-resume — restoring many heavy sessions at
   once is what OOMs the host in the first place.

## Per-client storage map

| Client | Session state (current layout) | Reentry | Adapter |
|--------|--------------------------------|---------|---------|
| Claude Code | `~/.claude/projects/<sanitized-cwd>/<session-id>.jsonl` (transcript, id-keyed, append-only, kept `cleanupPeriodDays` days) + `~/.claude/sessions/<pid>.json` (live per-process index: `sessionId`, `cwd`, `name`, `status`) | `claude --resume <id>` | `scripts/claude-code` |
| OpenCode | `~/.local/share/opencode/storage/session/<projectID>/ses_*.json` — each carries `id`, `directory` (real cwd), `title`, `time.updated`. Subagents share this namespace (see below). | `opencode --session <id>` | `scripts/opencode` |
| Copilot CLI | `~/.copilot/session-store.db` (SQLite) → `sessions(id, cwd, repository, branch, summary, updated_at)`; per-session event logs in `~/.copilot/session-state/<id>.jsonl` | `copilot --resume <id>` | `scripts/copilot` |
| Claude Desktop | not yet mapped | — | — |
| Cline (VS Code) | not yet mapped (VS Code `globalStorage`) | UI, no shell resume | — |

`scripts/all` is the primary view — a **thin deterministic renderer** (no LLM): it
collects every adapter's `--tsv` records, regroups them **by project (cwd), then by
date** (newest first) — *not* by client — and fills `templates/report.md` to emit a
Markdown report. Each row is date · client · description · a resume command in a
`` `code` `` span (click-to-copy in any Markdown renderer). Output is Markdown on
stdout:

```bash
scripts/all > ~/session-report.md      # save / open in Obsidian
scripts/all --all                       # lift per-adapter caps
scripts/all --template path/to/alt.md   # use a different template
```

### Architecture (three layers)

1. **Per-client adapter scripts** — pure data extractors; `--tsv` emits normalized
   records. No presentation.
2. **`templates/report.md`** — owns presentation. Edit it to change columns, wording,
   or layout *without touching code*. Supports a mustache subset: `{{var}}` scalars
   and `{{#section}}…{{/section}}` repeats. Context provided to the template:
   `generated`, `count`, `projects`, and `groups[]` → each `{project, rows[]}` →
   each row `{date, client, desc, resume}`.
3. **`scripts/all`** — the renderer: merge → group → fill template. Deterministic and
   free; the agent's only job is to run it and surface/save the output.

Fill a row in by writing its adapter (see contract). Map state locations from the
client's own docs/source — do not guess paths.

### Per-client gotchas (durable)

- **OpenCode flattens subagents into the session namespace.** Every `@agent`
  invocation is persisted as a top-level `ses_*` whose title ends in
  `(@<name> subagent)` — typically ~95% of the files. `scripts/opencode` hides these
  by default (`--subagents` to include). Contrast Claude Code, which nests subagents
  under `<session>/subagents/` so they never pollute the list.
- **Copilot CLI session cwd lives in the SQLite `sessions` row**, not in the event
  log — read the DB, not the `.jsonl`.

## Claude Code specifics (durable facts)

- **Transcript** path encodes cwd: `~/.claude/projects/` + cwd with `/`→`-`, file is
  `<session-id>.jsonl`. The id is the filename; the cwd is the directory name.
- **Live index** `~/.claude/sessions/<pid>.json` is updated as the session runs and
  persists after the process dies. PID-keyed, so it can be overwritten if a PID is
  reused — the transcript is the more durable record.
- **PID does not survive a host restart.** A revived terminal is a new process; never
  key recovery on PID across a crash.
- **Naming pins identity.** `claude --name <name>` (or `/rename`) sets the session
  display name *and* the terminal tab title; the title rides in terminal metadata
  (not scrollback), so it is the durable per-tab label across a revive. Unnamed
  sessions fall back to cwd + transcript content for identification.
- Version note: paths and the `--resume` flag are current as of Claude Code 2.1.x;
  re-verify against `claude --help` and `ls ~/.claude` if they appear to have moved.

## Adapter contract

Each `scripts/<client>` is self-contained, named for its client, and:

1. Reads **only that client's** on-disk session state (no live-process dependency).
2. **Human mode (default):** prints a table newest-first (project/cwd, id,
   last-active, name/title if any) followed by paste-ready resume lines.
3. **`--tsv` mode (required, for the aggregator):** prints one normalized record per
   line, tab-separated, **six fields in this order**:
   `epoch <TAB> client <TAB> cwd <TAB> id <TAB> description <TAB> resume_cmd`
   - `epoch` — last-active as Unix seconds (0 if unknown).
   - `description` — a short, single-line label (≤70 chars, no tabs). Use the
     client's own title/summary if it has one; otherwise derive one (Claude Code has
     no title, so its adapter reads the first user message from the transcript).
   - `resume_cmd` — a bare shell command, no surrounding `( )` so it's copy-paste
     clean (`cd "<cwd>" && <client> --resume <id>`).
4. Exits 0 with a clear "no sessions found" message rather than erroring on an empty
   or missing state dir.

`scripts/all` consumes only `--tsv`, so that contract is the real integration point;
human mode is for using an adapter standalone. Conventions: stdlib-only Python,
newest-first, a `--all` flag to lift the default count cap.

## Adding a client

1. Find where that client stores session state (its docs/source — never guess).
2. Copy `scripts/_template` to `scripts/<client>` and implement the read + print.
   Watch for namespace quirks like OpenCode's flattened subagents.
3. Add its row to the storage map above and append it to `ADAPTERS` in `scripts/all`.
4. Scripts are plain executables — no `/reload-plugins` needed; run by path
   (`scripts/<client>`) or all at once (`scripts/all`).

## Boundaries (what this skill is NOT)

- **`ai-client-config`** covers where each client reads *config* (instructions, MCP);
  this skill covers where each client writes *session state*. Adjacent, not the same.
- The optional `--name` auto-naming **shell wrapper** and any `PATH` entry are
  `dotfiles-workflow` territory (they edit `zshrc`). This skill documents that resume
  relies on named sessions but does not own shell config.
