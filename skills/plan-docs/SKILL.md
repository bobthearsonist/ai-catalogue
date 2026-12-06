---
name: plan-docs
description: >-
  Where implementation plans live, how they are kept current while a goal is
  being built, and how they are closed and deleted when it finishes. Use when
  starting work that will land as several pull requests or commits, when
  writing, updating or finishing an implementation plan, a PLAN.md or a file
  under plans/, when one step of a multi-PR goal lands, when asked to pick up
  where earlier work left off or what is left to do, when a goal is dropped,
  or when asked which plans or goals are in flight. A single PR or commit
  needs no plan.
---

# Plan docs

A **change** is one unit that lands on the default branch: a merged pull
request or a direct commit. A **goal** is one outcome that takes several
changes to reach, such as a feature, a migration or a hardening pass. A plan
is the working document for one goal: one plan per goal, with its changes as
steps inside it. Work that fits in one change needs no plan; its context goes
in the PR description. Working files for a single operation (a rebase plan, a
scratch checklist) are not plans.

**A plan that exists is in progress.** Plans are deleted when their goal
finishes or is dropped, so every plan anyone finds is live work and can be
trusted as such without opening it. Everything below keeps that true.

## Where it lives

- `plans/<goal-slug>.md` at the root of the repository the goal changes. A
  plan found elsewhere (a root `PLAN.md`, `docs/plans/`) moves there the next
  time you edit it.
- Write and commit it before the first change of the goal, and commit it with
  each change after that. It stays on the default branch while the goal is in
  progress, since a goal usually lands over several merges; its history in
  git is fine.
- A goal spanning repositories keeps its plan in the repository its final
  change lands in. When no repository is involved, ask the user where the
  plan should live.
- Nothing persistent links to a plan: not the README, `docs/`, code comments
  or memory entries. The link would break when the plan is deleted.

## What it holds

Only what the next session needs to carry the goal forward:

```markdown
# <Goal>
Done when: <the observable result that means the goal is reached>
Scope: <what is in, what is deliberately out, settled decisions>

## Steps
- [x] <step> (<PR or commit>)
- [ ] <step> (in progress: <branch or PR>)
- [ ] <step>

## Open questions
- <question still undecided>
```

- Edit it in place so it always shows the current state: mark a step in
  progress when you start it and tick it when it lands; when a question is
  settled, state the answer as a fact in Scope or the steps and remove the
  question. No changelog, dated updates or earlier versions; git keeps those.
- A new session must be able to resume from the plan alone: what is done, what
  is next, what is still open.
- No findings, lessons learned, retrospective or outcomes sections. What you
  learn while working splits two ways. A constraint that still shapes the code
  is a present-tense fact for a code comment or the docs (`persistent-docs`).
  The story of finding it (the dead end, the surprise, the hour it took) goes
  to the cross-session memory store your agent instructions use for lessons
  and decisions, at the moment you find it.

## Finishing a goal

The change that completes the goal also closes it, never a follow-up change:

1. Settle or move every open question: decide it, or record it in memory or a
   ticket. None stays in the plan.
2. Move what still constrains the system into the persistent docs as
   present-tense facts: the settled decisions in Scope and how the result is
   used. `persistent-docs` decides what qualifies and where it goes. Steps,
   status and the done-when line are discarded.
3. Delete the plan in that same change, and remove anything else that points
   at it, such as a memory entry saying where the plan lives.

The goal is done when its last change has landed, the needed facts are in the
docs and the plan is gone. Don't mark a plan complete, archive it or move it.

## Dropping a goal

Record why it was dropped in the memory store, then delete the plan. Docs for
steps that already landed stay accurate; neither the plan nor the reason for
dropping it goes into the docs.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `persistent-docs` | What durable information goes into persistent docs, and where | `skills/persistent-docs/` |
