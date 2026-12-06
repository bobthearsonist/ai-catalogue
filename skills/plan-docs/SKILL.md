---
name: plan-docs
description: >-
  Where implementation plans live, how they are kept current while a goal is
  being built, and how they are closed and deleted when it finishes. Use when
  starting work that will take several commits or pull requests, when
  writing, updating, resuming or finishing an implementation plan, a PLAN.md
  or a file under plans/, when one step of a multi-PR goal lands, when a goal
  is dropped, or when asked which plans or goals are in flight. A single
  commit or one-PR fix needs no plan. Depends on persistent-docs.
---

# Plan docs

A plan is the working document for one **goal**: an outcome that takes
several changes (commits, pull requests, merges) to reach, such as a feature,
a migration, a hardening pass or an investigation. One plan per goal; the
changes are steps inside it. A single change never gets its own plan, and work
that fits in one change needs none.

**A plan that exists is in progress.** Plans are deleted when their goal
finishes or is dropped, so every plan anyone finds is live work and can be
trusted as such without opening it. Everything below keeps that true.

## Where it lives

- `plans/<goal-slug>.md` at the root of the repository the goal changes.
- Commit it with the work. It stays on the default branch while the goal is in
  progress, since a goal usually lands over several merges; its history in git
  is fine.
- A goal spanning repositories keeps its plan where most of the work happens.
  When no repository is involved, ask the user where the plan should live.
- Nothing persistent (README, `docs/`, code comments) links to a plan: the
  link would break when the plan is deleted.

## What it holds

Only what the next session needs to carry the goal forward:

```markdown
# <Goal>
Done when: <the observable result that means the goal is reached>
Scope: <what is in, what is deliberately out, settled decisions>

## Steps
- [x] <step> (<PR or commit>)
- [ ] <step>

## Open questions
- <question still undecided>
```

- Edit it in place so it always shows the current state: tick steps as they
  land, and when a question is settled, state the answer as a fact in Scope or
  the steps and remove the question. No changelog, dated updates or earlier
  versions; git keeps those.
- A new session must be able to resume from the plan alone: what is done, what
  is next, what is still open.
- No findings, lessons learned, retrospective or outcomes sections. When you
  learn something (a gotcha, a dead end, why a step took an hour), record it
  in the agent memory layer your instructions name at the moment you find it.
  It is neither plan content nor persistent-docs content.

## Finishing a goal

The change that completes the goal also closes it, never a follow-up change:

1. Move the durable information the plan holds that is still needed into the
   persistent docs. `persistent-docs` decides what qualifies and where it goes.
2. Delete the plan in that same change.

The goal is done when its last change has landed, the needed facts are in the
docs and the plan is gone. Don't mark a plan complete, archive it or move it.

## Dropping a goal

Record why it was dropped in the agent memory layer, then delete the plan.
Nothing about the dropped goal goes into the repository's docs.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `persistent-docs` | What durable information goes into persistent docs, and where | `skills/persistent-docs/` |
