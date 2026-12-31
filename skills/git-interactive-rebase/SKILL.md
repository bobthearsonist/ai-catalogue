---
name: git-interactive-rebase
description: Interactive rebase workflow that lets an AI agent see and help edit the rebase-todo file via the user's globally configured git editor. Use for squashing, reordering, editing commits, or fixing post-rebase issues where changes were missed.
---

# Interactive Rebase

## Prerequisites

Trust the user's globally configured git editor — do **not** hardcode a specific editor in commands. Verify the resolved sequence editor includes `--wait` (so git blocks until the editor closes):

```
git var GIT_SEQUENCE_EDITOR
```

Expected: any editor command ending in `--wait` (e.g., `code --wait`, `code-insiders --wait`, `nvim` with a wait-equivalent). If `--wait` is missing, the AI-agent workflow below cannot edit the rebase-todo before git executes it — fix the user's `sequence.editor` (or `core.editor` fallback) before proceeding.

## Rebase Plan (Workspace Root)

Always create or update a rebase plan in the **workspace root** (not the repository root):

- Plan file: `REBASE-PLAN.md`
- Template file: `assets/REBASE-PLAN.template.md`

Template lives under `assets/`. Copy it into the workspace root if missing.

**Rules**

- Use file reads to understand plan + relevant files.
- Avoid shell actions to edit files; use editor-based edits.
- Log each conflict + resolution (file, markers/context, decision, rationale).
- Use the plan to track intended “pull-through” changes from earlier conflicts so they aren’t dropped later.
- Keep the plan updated continuously.

## Workflow

### 1) Backup branches (before anything else)

```
git branch backup/<wip-branch>-pre-rebase
```

Then create a descriptive backup for the rebase session:

```
git branch backup/<descriptive-name>
```

### 1a) Worktrees for base/target

Purpose: stable refs for context + validation without stashing.

Guidelines:

- Keep rebase-in-progress in main working directory.
- Use separate worktrees for base and target branches.
- Compare context above/below conflicts using worktrees.
- No refactors; conflict resolution only.

Example commands (run only after user approval):

```
git worktree add .worktrees/wt-base <base-branch>
git worktree add .worktrees/wt-target <target-branch>
```

### 2) Let git set uncommitted changes aside

A rebase refuses to start with uncommitted changes. Pass `--autostash` to every rebase, whether or not the tree is clean: git sets the changes aside, and puts them back when the rebase finishes or is aborted.

**NEVER run `git stash` before a rebase and `git stash pop` after it.** On a clean tree the first saves nothing, so the second applies and removes an older, unrelated entry. All worktrees and sessions of a repository share one stash stack, so the top entry may not be yours even if you did stash.

### 3) Start interactive rebase

```
git rebase -i --autostash HEAD~N
```

Where N is the number of commits to include. VS Code opens the rebase-todo file.

For autosquash (fixup commits already formatted with `fixup!` prefix):

```
git rebase -i --autostash --autosquash <base>
```

### 4) Edit rebase-todo

- Reorder lines, change commands, confirm intent.

### 5) Execute

Save and close the rebase-todo file to run the plan. Then check that the uncommitted changes came back, as in [Step 4](#step-4-check-that-the-uncommitted-changes-came-back) below.

---

## AI Agent Rebase Commands

When an AI agent (Claude Code, etc.) needs to run an interactive rebase, use this exact pattern. The agent cannot interact with VS Code directly, so it must read and edit the todo file programmatically while VS Code holds it open.

**NEVER use `GIT_SEQUENCE_EDITOR=true`** — this does not work.

### Step 1: Launch in background

```bash
# Run in background so the agent can proceed to read/edit the todo file:
unset GIT_EDITOR && git -C <repo> rebase -i --autostash <base>
```

- `unset GIT_EDITOR` — defensive: prevents an inherited env var from overriding the user's `core.editor`/`sequence.editor` config
- Do **not** set `GIT_SEQUENCE_EDITOR` — git will resolve it from `sequence.editor` config (or fall through to `core.editor`), which is the user's chosen editor
- Must run in background (Bash `run_in_background: true`) so the agent can read/edit the todo file while the editor is open

For autosquash, add `--autosquash`:

```bash
unset GIT_EDITOR && git -C <repo> rebase -i --autostash --autosquash <base>
```

### Step 2: Read and edit the todo file

**Immediately** after launching (do NOT poll or sleep):

```
Read <repo>/.git/rebase-merge/git-rebase-todo
```

Then use the Edit tool to modify the todo file (reorder lines, change `pick` to `fixup`/`squash`/etc.).

### Step 3: User closes VS Code tab

The user saves and closes the VS Code tab to execute the rebase. The background task completes when the rebase finishes. Check background task output to confirm success.

### Step 4: Check that the uncommitted changes came back

Read the output of the rebase, because the exit code is 0 even when they did not come back cleanly:

- `Applied autostash.`: they are back in the tree.
- No line about an autostash: there was nothing to set aside.
- A message that applying them resulted in conflicts: they are now in the shared stash stack. Git suggests `git stash pop` or `git stash drop`, but both take the top entry, which may not be yours. Use the hash from the line `Created autostash: <hash>` instead.

Either resolve the conflicts in the tree, or clear them with `git reset --hard` and bring the changes back later with `git stash apply <hash>`. Once they are back, find the entry with that hash and drop it by its current number:

```bash
git -C <repo> stash list --format='%gd %h %gs'
git -C <repo> stash drop 'stash@{<n>}'
```

The drop prints the hash it removed. Check that it is yours, because the numbers shift whenever another session stashes.

`git rebase --quit` also moves the changes to the stash stack. Treat them the same way.

## Rebase-todo Commands

| Command  | Effect                               |
| -------- | ------------------------------------ |
| `pick`   | Use commit as-is                     |
| `reword` | Use commit, edit message             |
| `edit`   | Stop for amending                    |
| `squash` | Meld into previous, combine messages |
| `fixup`  | Meld into previous, discard message  |
| `drop`   | Remove commit                        |

## Failure Handling

When a rebase fails or conflicts:

1. Analyze the error and current state.
2. Update `REBASE-PLAN.md` with conflict details and proposed resolution.
3. Formulate a recovery plan.
4. Present the plan to the user and wait for confirmation before executing any commands.

### Conflict Resolution Principles

- Read both target (current) and base (rebased-onto) versions around the conflict.
- Look above/below to preserve context; resolve without refactoring.
- Focus on conflict resolution over unrelated fixes.
- Avoid taking an entire file from one side unless extremely confident.
- Compare functionality from both commits to ensure nothing is lost.
- Verify intended “pull-through” changes (from earlier conflict resolutions) are still present after later conflicts.
- Record decisions in `REBASE-PLAN.md` (rationale + follow-ups).
- Prefer base/target worktrees for comparison + validation.
- Use worktrees to check whether the original commit already had failing tests before your resolutions.
- Use git CLI to detect conflicts (e.g., `git status`, `git diff --name-only --diff-filter=U`), not grep for conflict markers.
- Do not rely solely on conflict markers; validate intent, logic, behavior.
- Run relevant test suites after resolving merge conflicts; record results in `REBASE-PLAN.md`.

Never execute recovery commands without user approval.

### Recovery Commands

```
git rebase --abort      # Cancel in-progress rebase
git reflog              # Find pre-rebase state
git reset --keep backup/<name>  # Restore from backup branch
```

`git rebase --abort` puts uncommitted changes back in the tree, where `git reset --hard` would delete them. `--keep` leaves them alone, and stops if it would have to overwrite one.

---

## Fixing Missed Changes After Rebase

When a rebase completes but changes belong in earlier commits:

### 1. Create Backup Branch

```
git branch backup/<descriptive-name>-pre-fixup
```

### 2) Identify target commits

```
git log --oneline -20
```

Map each changed file to the commit it belongs in.

### 3) Create fixup commits

For each file, stage and create a fixup commit:

```
git add path/to/file
git commit -m "fixup! <target commit message or hash>"
```

### 4) Interactive rebase

Choose approach based on situation:

#### Option A: Autosquash

Use when fixup messages are properly formatted and no manual reorder is needed:

```
git rebase -i --autostash --autosquash HEAD~N
```

Git will reorder fixups below targets and mark `fixup`.

#### Option B: Manual with VS Code

Use when manual reordering or complex edits are required:

```
git rebase -i --autostash HEAD~N
```

For fixups, move fixup lines directly below their target `pick` line and change `pick` to `fixup`.

### 5) Verify

```
git log --oneline -10
```

Confirm fixups are squashed into targets.

---

## Pre-Push Validation (Required)

Before pushing or changing origin, validate each logged resolution in `REBASE-PLAN.md`:

1. Review every logged conflict resolution.
2. Validate against base/target worktree context + current file state.
3. Confirm intent/behavior (not just clean merge).
4. If incorrect, create an **autofixup** commit and rebase again **before** updating origin.

Track validations and outcomes in the plan.
