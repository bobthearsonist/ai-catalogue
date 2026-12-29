---
name: persistent-docs
description: >-
  What belongs in a repository's persistent documentation (README, docs/,
  code comments) and what goes elsewhere. Use when writing or updating a
  repository README or docs/ page, when deciding where a piece of information
  about a codebase should live, when moving durable facts out of working
  notes into docs, or when asked to document something in a repository. Also
  use to keep history, task lists, findings and lessons learned out of
  repository docs.
---

# Persistent docs

Docs describe the system as it is now, for a reader months later who never saw
the conversation, plan or ticket behind it. Keep what that reader needs to use,
run, change or trust it: interfaces, defaults, setup, operation, constraints,
and the present-tense reason for a choice ("JSON is compact so CI diffs stay
small"), not the story of deciding. A reason tied to one piece of code goes in
a comment beside it.

Never write machine-specific values (hosts, IPs, home or volume paths, user
names, IDs): docs outlive the machine and are read by others. Name the config
key or file the value comes from.

| Keep out | Put in |
|---|---|
| Work in progress | Where the work is tracked: a ticket, or the `TODO.md` at the repository's root; `plan-docs` for implementation plans |
| Lessons, dead ends, dropped goals and approaches and why they were dropped; not a decision record, which goes where the team keeps them | The cross-session memory store the agent instructions name or, when they name none, the pull request description |
| Findings of a review, a test run or an investigation, fixed or not; not a risk, which `architecture-docs` defines | Where that process keeps them, such as its report or the pull request; it decides what else happens to them |
| History, previous behaviour, references to PRs, tickets or sessions | Commit messages and PR descriptions; citing a commit for an old setup is fine, and so is a link from a risk to `TODO.md` |

Write in the present tense and edit the existing page: no dated sections,
"previously" notes or changelogs.
