# Rebase Plan

## Metadata

- Date:
- Owner:
- Workspace root:
- Repository:
- Branch (current):
- Branch (base/target):
- Rebase range (e.g., HEAD~N):
- Backup branch:

## Goal

- Why are we rebasing?
- Expected end state:

## Pre-Flight Checklist

- [ ] Read current plan and relevant files
- [ ] Confirm `git var GIT_SEQUENCE_EDITOR` resolves to an editor command ending in `--wait` (whatever the user has configured globally)
- [ ] Create WIP backup branch (pre-rebase)
- [ ] Create descriptive backup branch
- [ ] Identify rebase range and commits involved

## Worktrees

- [ ] Base worktree path:
- [ ] Target worktree path:
- [ ] Worktrees ready for file/context comparison and test validation

## Conflict Resolution Principles (Always)

- [ ] Read both target and base file sections around the conflict
- [ ] Look above/below the conflict to preserve context
- [ ] Resolve conflicts without refactoring or unrelated fixes
- [ ] Record each decision and rationale

## Conflicts Resolved Log

| #   | File | Conflict Markers/Context | Decision | Rationale | Follow-up |
| --- | ---- | ------------------------ | -------- | --------- | --------- |
| 1   |      |                          |          |           |           |

## Files Touched (By Conflict)

- [ ]

## Decisions & Rationale

-

## Pre-Push Validation

- [ ] Reviewed each logged conflict resolution
- [ ] Validated against base/target worktree context
- [ ] Autofixup + rebase completed for any incorrect resolutions

## Verification

- [ ] Rebase completed
- [ ] Conflicts resolved and staged
- [ ] Spot-check key files (read both sides when needed)
- [ ] Tests/builds run (if requested)

## Notes / Open Questions

-
