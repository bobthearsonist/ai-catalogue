---
name: plan-docs
description: >-
  Use before creating, updating, closing or deleting an implementation plan, a
  PLAN.md or any file under plans/, including when one step is finished or a goal is
  dropped. Also when work takes several pull requests, when a change needs something
  done on other machines or checkouts, to pick up where earlier work left off, or
  when asked which goals are in flight. Shows the change in drawings and says when a
  plan is deleted. Any other single PR or commit needs no plan.
---

# Plan docs

A **change** is one merged PR or direct commit. A **goal** is an outcome that
takes several changes; its plan lists them as steps. One plan per goal. A
single change, or a one-off working file such as a rebase plan, gets no plan,
unless other machines have to act on it (see below).

**A plan that exists is in progress:** it is deleted when its goal finishes or
is dropped, so treat every plan you find as live work without opening it.

## Where

- `plans/<goal-slug>.md` in the repository the goal's final change lands in.
  Move a plan found elsewhere there when you next edit it. No repository: ask
  the user or, when nobody can answer, return the plan in your reply.
- Commit it before the goal's first change and with every change after, through
  the repository's normal review; it stays on the default branch until the goal
  ends.
- Nothing persistent (docs, code comments, memory entries) links to it.

## Content

A plan that changes how a system works opens with drawings, so that a reader sees
the change before reading about it.

1. **Load the `diagrams` skill first and open its change page.** That has a tested
   example of each drawing below, with the colours and marks they share. Load
   `architecture-docs` too when the design needs more text than this section asks
   for.
2. **Settle open questions** as far as anyone can answer them, so that you draw the
   path that was chosen and not its alternatives.
3. **Draw:**

   | | Drawing | Answers | Draw it |
   |---|---|---|---|
   | D1 | Change map, top to bottom | What is new, changed and removed? | Always |
   | D2 | Today and after in one sequence, with the steps they share drawn once | How will it behave differently? | Always |
   | D3 | Step graph | What can be built side by side, and what waits? | Only when steps branch; steps in a straight line are a list, with no drawing |

4. **Write under the drawings:**
   - **Requirements:** what the change must achieve or keep true that the drawings
     don't show, and what it leaves out if a reader would assume otherwise. Fewer
     than ten, one sentence each.
   - **Steps:** what each one changes and decides, the docs pages and drawings it
     makes wrong, and a result someone can observe. A defect the goal has to deal
     with goes in its step. When the work has a status board, link to it and leave
     states out.
   - **Open questions:** only what nobody can answer yet, each naming the step it
     blocks. Mark the part it affects `[UNCONFIRMED]` in the drawing. An answer
     that later steps build on replaces its question.
5. **Check it** as `diagrams` says, and look at each drawing.

The plan must let a new session resume the goal from it alone, show only the
current state (edit in place; git has the history), and hold no findings or
retrospective: route what you learn per `persistent-docs` when you learn it.

## When other machines have to act

A change that reaches a machine by a normal pull needs nothing here. When someone
has to do something there (a setting, an install, a checkout to reset), the plan is
how that machine finds out. That holds for a single change too.

1. **Put the plan in a pull request on the upstream repository that those machines
   pull**, before the change that needs it or together with it. Say in the first
   sentence of the pull request who has to act, and what breaks if they update first.
2. **Add a section "Set up a machine"** with one part for each kind of machine: it
   uses the thing, it doesn't, it has already updated. Give exact commands, and a
   check whose output shows that it worked.
3. **Order the steps so that nothing is ever missing:** set the new thing up and see it
   work, then remove the old one. The step that removes it waits for every machine,
   since some update by themselves.
4. **In a public repository, scrub it.** Name no machine, person, employer, account or
   private repository, and describe the kind of machine instead. Check the diff, the
   commit messages and the pull request text.

On the other side: before you update or set up a machine, read the plans in
`plans/` and in open pull requests of the repositories it uses.

## When a step lands

In the change that lands it:

1. Update the docs pages and drawings it makes wrong, as `architecture-docs` says.
2. Cut the step to one line, since the docs now hold the rest. Mark it done in the
   list and in the step graph, unless a status board holds the states.
3. Redraw what it made true: in the change map and in "today", what now exists
   loses its mark.
4. Drop the open questions it settled, then check the plan as `diagrams` says.

## Finishing

In the goal's final change, never a follow-up:

1. Decide each open question or move it to a ticket.
2. Move facts that still constrain the system into the docs per
   `persistent-docs`. Move any design still only in the plan, per
   `architecture-docs`, onto the page the repository has, or onto one new page that
   holds just that design. The rest goes with the plan.
3. Delete the plan and anything pointing at it, such as a memory entry.

Don't mark a plan complete or archive it.

## Dropping a goal

Load `persistent-docs`: it says where the reason goes, which is not in the docs.
Put it there, then delete the plan. Docs for steps that already landed stay
accurate.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `persistent-docs` | What goes in persistent docs, and where everything else goes | `skills/persistent-docs/` |
| `diagrams` | How the plan's drawings look, and the check | `skills/diagrams/` |
| `architecture-docs` | What the design's text must hold | `skills/architecture-docs/` |
| `doc-style` | How the text reads | `skills/doc-style/` |
