---
name: persistent-docs
description: >-
  What belongs in a repository's persistent documentation (README, docs/,
  code comments) and what goes elsewhere. Use when writing or updating a README
  or docs/ page, when deciding where a piece of information should live, when
  moving durable facts out of a finished plan, or when asked to "document
  this", "write this up" or "add it to the docs". Also use to keep history,
  task lists, findings and lessons learned out of docs.
---

# Persistent docs

Persistent docs describe the system **as it is now**, for a reader who arrives
months later with no access to the conversation, plan or ticket that produced
it. If that reader needs a fact to use, run, change or trust the system, it
belongs in the docs. If the fact is about how the system got this way, it does
not.

## What goes in

- What the system is and does, and its interfaces: commands, options,
  defaults, formats, contracts.
- How to set it up, build, test, deploy and operate it.
- Configuration, and why it is set the way it is, stated as a present-tense
  reason ("JSON output is compact so files stay diffable"), not as the story of
  the decision.
- Architecture and constraints a maintainer must respect.

## Where it goes

- The README is the entry point: what the thing is, how to start, where the
  rest lives. Detail goes in `docs/`, linked from the README.
- A non-obvious reason tied to one piece of code goes in a comment beside it.
- Edit the page that already covers the topic; don't add a parallel page.
  Point to an existing source of truth (another doc, `--help`, official docs)
  instead of copying it.

## What stays out, and where it goes instead

| Content | Home |
|---|---|
| Plans, steps, task lists, status, open questions | The goal's plan (`plan-docs`) |
| Findings, lessons learned, dead ends, how long something took | The agent memory layer the agent instructions name |
| History: what changed, when, previous behaviour, "we added" | Version control: commit messages and PR descriptions |
| References to plans, tickets, PRs or sessions | PR descriptions and tickets |
| Machine-specific values (hosts, paths, IDs, accounts) | Per-machine configuration |

Write in the present tense and edit in place: no "Update:" paragraphs, dated
sections, "previously" notes or changelogs inside a doc.
