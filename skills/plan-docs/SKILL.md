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

A **change** is one merged PR or direct commit. A **goal** is an outcome that
takes several changes; its plan lists them as steps. One plan per goal. A
single change, or a one-off working file such as a rebase plan, gets no plan.

**A plan that exists is in progress:** it is deleted when its goal finishes or
is dropped, so treat every plan you find as live work without opening it.

## Where

- `plans/<goal-slug>.md` in the repository the goal's final change lands in.
  Move a plan found elsewhere there when you next edit it. No repository: ask
  the user.
- Commit it before the goal's first change and with every change after; it
  stays on the default branch until the goal ends.
- Nothing persistent (docs, code comments, memory entries) links to it.

## Content

```markdown
# <Goal>
Done when: <observable result>
Scope: <in, out, settled decisions>

## Steps
- [x] <step> (<PR>)
- [ ] <step> (in progress: <branch>)

## Open questions
- <undecided>
```

- Edit in place so it shows the current state; a settled question becomes a
  fact in Scope. No history: git has it.
- A new session must be able to resume from the plan alone.
- No findings or retrospective: route what you learn per `persistent-docs`
  when you learn it.

## Finishing

In the goal's final change, never a follow-up:

1. Decide each open question or move it to a ticket.
2. Move facts that still constrain the system into the docs per
   `persistent-docs`; drop steps, status and done-when.
3. Delete the plan and anything pointing at it, such as a memory entry.

Don't mark a plan complete or archive it.

## Dropping a goal

Record why per `persistent-docs`, then delete the plan. Docs for steps that
already landed stay accurate.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `persistent-docs` | What goes in persistent docs, and where everything else goes | `skills/persistent-docs/` |
