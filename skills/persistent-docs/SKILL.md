---
name: persistent-docs
description: >-
  What belongs in a repository's persistent documentation (README, docs/,
  code comments) and what goes elsewhere. Use when writing or updating a
  repository README or docs/ page, when deciding where a piece of information
  about a codebase should live, when moving durable facts out of a finished
  plan, or when asked to document something in a repository. Also use to keep
  history, task lists, findings and lessons learned out of repository docs.
---

# Persistent docs

Persistent docs describe the system **as it is now**, for a reader who arrives
months later with no access to the conversation, plan or ticket that produced
it. If that reader needs a fact to use, run, change or trust the system, it
belongs in the docs: interfaces, defaults, setup, operation, constraints, and
why something is set the way it is, stated as a present-tense reason ("JSON
output is compact so files stay diffable"), not as the story of the decision.
A reason tied to one piece of code goes in a comment beside it, following the
code-comment rules in the shared agent instructions.

Docs are shared and outlive any one machine, so they never carry
machine-specific values: hostnames, IP addresses, home-directory or volume
paths, account and user names, record IDs. Describe what the system does and
name the configuration key or file each value comes from; the value itself
lives in per-machine configuration. A real host or path written into a doc
drifts when the machine changes and exposes private details to every reader.

## What stays out, and where it goes instead

| Content | Home |
|---|---|
| Plans, steps, task lists, status, open questions | The goal's plan (`plan-docs`), or the PR description for single-change work |
| Findings, lessons learned, dead ends, how long something took | The cross-session memory store the agent instructions name |
| History: what changed, when, previous behaviour, "we added" | Version control: commit messages and PR descriptions |
| References to plans, tickets, PRs or sessions | PR descriptions and tickets; citing a commit to find an old setup is fine |

Write in the present tense and edit the page that already covers the topic:
no "Update:" paragraphs, dated sections, "previously" notes or changelogs
inside a doc.
