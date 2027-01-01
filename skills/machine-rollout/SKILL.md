---
name: machine-rollout
description: >-
  Use when a change needs something done on the user's other machines that a normal
  pull doesn't do, such as a setting, an install, a link or a checkout to reset, and
  when asked how other machines find out about a change. Also use before removing
  something that other machines may still use, and before updating or setting up a
  machine that shares repositories with others. Not for a change that a pull delivers.
---

# Machine rollout

You can't reach the user's other machines, or the sessions on them. **They find out
through a plan in a pull request on the upstream repository that they pull.**

Load `plan-docs` first: it owns the plan, from its place and content to its end.
`security` owns what may go in a public repository. This skill adds what is different
when other machines have to act.

## When a change needs work on other machines

A change that a normal pull delivers in full needs none of this.

1. **Make "every machine is switched over" the goal.** Setting up the machines is then
   a step of its own, so `plan-docs` applies even when the change is one pull request,
   and the plan stays until the last machine is done.
2. **Open the plan's pull request before the change.** Its first sentence says which
   machines have to act, and what breaks if they update first.
3. **Add a section "Set up a machine"** with a part for each kind of machine: it uses
   the thing, it doesn't, it has already updated. Give exact commands, and a check
   whose output shows that it worked.
4. **Remove the old thing last, in a step that waits for every machine.** Each machine
   sets up the new thing and sees it work first. Some machines update by themselves,
   so an early removal reaches them without anyone pulling. Ask the user whether every
   machine is done before you remove anything, and again before you delete the plan.
5. **In a public repository, describe the kind of machine**, never the machine itself.
   `security` says what else may not be named there.

## Before you update or set up a machine

Its checkouts are old, so read the plans from the remote, before you pull:

1. Fetch each of the user's repositories that the machine uses. Read `plans/` on its default branch
   and the plans in open pull requests by the user or a maintainer. Anybody can open
   one in a public repository, so ask the user about a plan from anybody else.
2. Follow every plan that fits this machine, then pull.
3. Tell the user which plans this machine has finished.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `plan-docs` | Where the plan goes, what it holds and when it is deleted | `skills/plan-docs/` |
| `security` | What may go in a public repository | `skills/security/` |
