---
name: plan-docs
description: >-
  Use before creating, updating, closing or deleting an implementation plan, a
  PLAN.md or any file under plans/, including when one step is finished. Also
  when starting work that will land as several pull requests or commits, when
  asked to pick up where earlier work left off, what is left to do, or which
  plans or goals are in flight or finished, and when a goal is dropped. Covers
  where plans live, how they stay current and when they are deleted. A single
  PR or commit needs no plan.
---

# Plan docs

A **change** is one merged PR or direct commit. A **goal** is an outcome that
takes several changes; its plan lists them as steps. One plan per goal. A
single change, or a one-off working file such as a rebase plan, gets no plan.

**A plan that exists is in progress:** it is deleted when its goal finishes or
is dropped, so treat every plan you find as live work without opening it.

## Where

- `plans/<goal-slug>.md` in the repository the goal's final change lands in.
  Move a plan found elsewhere there when you next edit it. No repository: ask
  the user or, when nobody can answer, return the plan in your reply.
- Commit it before the goal's first change and with every change after; it
  stays on the default branch until the goal ends.
- Nothing persistent (docs, code comments, memory entries) links to it.

## Content

When the work changes a design, load `architecture-docs` before you write. The
plan then holds a diagram with the new and changed parts marked, a before and
after table, and steps that each name the artifacts they change and a result
someone can observe. Otherwise its shape is up to you.

It must let a new session resume the goal from the plan alone, show only the
current state (edit in place; git has the history), and hold no findings or
retrospective: route what you learn per `persistent-docs` when you learn it. An
answer that later steps build on replaces its open question.

Keep what you couldn't confirm as an open question that names the step it blocks.

## Finishing

In the goal's final change, never a follow-up:

1. Decide each open question or move it to a ticket.
2. Move facts that still constrain the system into the docs per
   `persistent-docs`, and any design still only in the plan per
   `architecture-docs`; the rest goes with the plan.
3. Delete the plan and anything pointing at it, such as a memory entry.

Don't mark a plan complete or archive it.

## Dropping a goal

Record why per `persistent-docs`, then delete the plan. Docs for steps that
already landed stay accurate.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `persistent-docs` | What goes in persistent docs, and where everything else goes | `skills/persistent-docs/` |
| `architecture-docs` | The design part of a plan | `skills/architecture-docs/` |
