---
name: skill-orchestrator
description: >-
  Orchestrate the end-to-end lifecycle for creating, refactoring, reviewing,
  committing, or shipping an AI agent skill. Use before planning or advising on
  overlap audits, eval-first baselines, checking whether a locally synced skill
  is ready to ship, pre-ship review gates, commit types, or pushing and opening
  PRs for skill fixes across repos.
---

# Skill Orchestrator

Sequence narrower skills without duplicating their rules. Resolve
`skill-design`, `skill-tooling`, and (when installed) `skill-creator` and the
active toolkit's local sync/registration owner (e.g., `ai-repo-management`)
through the active harness.

## 1. Audit design and baseline evals

Load `skill-design` before drafting or editing:
1. Audit existing skills for overlap and ownership; compose or extend existing
   owners before creating a new skill.
2. Locate the source repository's eval suite config or harness instructions.
3. Wrap expected or current behavior in eval cases, capture a comparison
   baseline (no-skill for new skills; current behavior before refactoring,
   splitting, promoting, script migrations, or other behavior-changing edits),
   and commit evals **first in the PR** before any skill or script edits—never
   edit first and promise evals later.

## 2. Author, thin, and verify lift

Draft or tune within `skill-design` boundaries (using `skill-creator` when
installed), keeping existing-skill edits bounded to the request. Run the same
eval suite against the edited skill, thin zero/negative-lift prose, and scope
claims per `skill-design`.

## 3. Place, register, and validate

Load `skill-tooling` (and the active local sync/registration owner if needed)
to place the skill in its canonical source repo, classify delivery channels,
and pass `skill-tooling` validation.

## 4. Review and deliver

Separate read-only readiness checks from release execution:
1. Load `skill-design` and complete `references/review-checklist.md` for any
   new or changed skill.
2. Load `skill-tooling` to verify readiness against the source repo's delivery
   pipeline for each requested channel (local sync is never publication; never
   declare shipped while unverified).
3. Stop and report readiness (baseline vs edited eval metrics, checklist
   pass/fail, and exact remote actions awaiting approval) before any
   shared/remote mutation. Execute pushes, PRs, merges, approvals, comments,
   tags/releases, uploads, protection changes, or publication pipelines only
   with explicit user authorization for that specific action, then verify
   artifacts from a clean committed state.

## Commit, PRs, and quick path

- Use `feat(skill)`, `fix(skill)`, or `refactor(skill)`—never `docs(...)`—for
  agent-consumed skill files. Commit evals first in the PR.
- Direct-push to the default branch only when the user is the repo's sole
  author/owner and explicitly authorizes pushing.
- For teammate- or other-repo-owned skills, open a separate PR per owned repo
  or skill, verify owner approval is enforced (branch protection, CODEOWNERS,
  or required reviewers), tag owners, and report PR links. Never self-merge,
  approve, or alter branch protection; if enforcement cannot be verified, note
  it, stop, and hand off.
- Small requests may combine phases but never skip the overlap audit,
  eval-first baseline commit, post-edit eval rerun (reporting `skill-design`'s
  results table, or stopping if the harness cannot run), `skill-tooling` validation,
  `skill-design` review checklist, or per-action authorization before outward
  mutation. Preserve user-owned and unrelated work during cleanup.
