---
name: skill-orchestrator
description: >-
  Use whenever planning, creating, refactoring, reviewing, shipping, or
  publishing an agent skill—or answering workflow questions about skill
  changes: running an overlap audit before creating a new skill, wrapping an
  existing skill in evals and baselines before editing, checking whether a
  locally synced skill is ready to ship, or choosing commit types, branches,
  and PRs for skill fixes across repos. Orchestrates skill-design,
  skill-tooling, evals, and delivery gates.
---

# Skill Orchestrator

Orchestrate the narrower skills below; do not duplicate their guidance.

## Phase 1: Audit the design and establish the baseline

Load `skill-design` before drafting or restructuring a skill.

1. Audit existing skills for overlap and ownership.
2. Compose or extend existing owners before creating a new skill.
3. Resolve the skill's scope, name, triggers, and content boundaries.
4. Locate the current source repository's eval suite config or harness
   instructions and establish the baseline before any skill edits:
   - Wrap expected or current behavior in eval cases if the suite is missing.
   - Capture and preserve a baseline (no-skill baseline for a new skill;
     current-behavior baseline before refactoring, splitting, or promoting an
     existing skill).
   - Commit new or updated eval cases as the first commit in the pull request,
     before drafting or editing `SKILL.md`.

Never use a planned later eval suite as justification to draft or edit a skill
first.

## Phase 2: Author and iterate

Load `skill-creator` through the active harness for drafting, description
tuning, and test prompts.

Keep the draft within `skill-design`'s boundaries. For existing skills, limit
edits to the requested behavior.

After edits:

1. Run the same eval suite against the changed skill.
2. Thin zero-lift or negative-lift lines while preserving the score.
3. Re-run the suite and confirm measurable lift without regressions.
4. Do not claim improvement outside the tested model, client, and environment.

## Phase 3: Place, register, and validate

Load `skill-tooling`.

1. Identify the canonical source repository and required files.
2. Place the skill at `skills/<name>/SKILL.md`; add references or scripts only
   when `skill-design` requires them.
3. Classify local discovery and every requested delivery channel.
4. Load `ai-repo-management` when shared registration or local sync is needed.
5. Run `skill-tooling` validation for frontmatter, registration, discovery,
   and required repository artifacts.

## Phase 4: Review and deliver

Separate read-only readiness checks from release execution:

1. Load `skill-design` and complete its review checklist (adversarial and
   architectural review) for any new or changed skill.
2. Load `skill-tooling` to verify delivery readiness for each requested
   channel against the source repository's delivery or publication workflow.
3. Stop and report readiness before mutating shared or remote state. Only run
   pushes, pull request creation, uploads, or publication pipelines after
   explicit user authorization for that action.
4. After authorized publication, verify required artifacts from a clean
   committed state.

Local sync establishes discovery only; it is not publication. Do not declare a
skill shipped when the source repository's delivery pipeline is unverified.

## Commit and open pull requests

Commit working milestones incrementally. Preserve a comparison baseline before
refactors, script migrations, or other behavior-changing edits.

- Use `feat(skill)`, `fix(skill)`, or `refactor(skill)` for skill changes.
- Never use `docs(...)` for agent-consumed skill files.
- Commit eval additions or updates first, before skill edits.
- Direct-push to the default branch only when the user is the sole author and
  explicitly authorizes pushing.
- For a skill owned by another repository or team, open a separate pull request
  per owned repository or skill.
- Verify that each repository or skill owner is configured as a required
  reviewer (via branch protection, CODEOWNERS, or required-reviewer rules),
  tag them on the pull request, and report links — explicitly noting when
  owner approval cannot be enforced automatically.

## Use the Quick Path carefully

For a clear, simple request, minimize ceremony but preserve every gate:

1. Confirm the scope, overlap audit, name, and source repository.
2. Establish the eval harness, capture the baseline, and commit evals first.
3. Author and iterate on the skill, then re-run evals to confirm lift.
4. Place, register, validate with `skill-tooling`, complete the `skill-design`
   review checklist, and check delivery readiness — running publication only
   with explicit user authorization.

## Clean up before completion

Remove backups, temporary artifacts, generated scratch files, and stale
worktrees created during the task. Preserve unrelated or user-owned work.

## Dependencies

Resolve companion skills through the active harness; leave toolkit-specific
paths to `ai-repo-management`.

| Skill | Purpose |
|---|---|
| `skill-design` | Scope, overlap audit, and review checklist |
| `skill-tooling` | Structure, validation, and delivery routing |
| `skill-creator` | Drafting, eval iteration, and trigger tuning |
| `ai-repo-management` | Shared registration and local discovery |
| Source publishing workflow | Repository-specific delivery and publication |
