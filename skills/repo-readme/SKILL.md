---
name: repo-readme
description: >-
  Write the high-level intro README for one repository: what it is, how the
  parts fit, how to start and where to read more. Use whenever someone asks
  for a README for a repo, project, tool or script, however small, or asks
  what a README should contain, what to cut from one or why newcomers give up
  on it. Not for a single README section, a docs/ page or release notes.
---

# Repo README

A README is the front door. After one screen a newcomer knows what the
repository is for, whether they need it and where to go next. Load `doc-style`
for how it reads.

1. Read the code, manifests, scripts and `docs/` first. The README reports
   what is there, not what was intended.
2. A tool with one script and no `docs/` gets the opening, one usage example,
   and any prerequisite or warning its user needs, with no table, map or
   diagram. For anything larger, fill in `assets/README.template.md` and delete
   every part that would be empty, obvious or a repeat.
3. Treat notes you were given as source material, not an outline.
4. Move anything deeper than the front door to its own page and link it:
   design to the architecture page (`architecture-docs`), full setup,
   configuration and troubleshooting to `docs/`. Where no page exists, link the
   source file that holds the answer.

- **Opening:** name the outcome for the user, not the technology, then who it
  is for and why it exists. Say what it does not do when a newcomer would
  assume otherwise.
- **Diagram:** only when data or control passes between parts. At most about
  six boxes, named the way a user would name them. If a component's own page
  already has the drawing, link to it.
- **Quick start:** the shortest path to a visible result, using commands that
  exist in the repository. Run a command only if it exits on its own and
  changes nothing outside the checkout; otherwise say in your reply that you
  didn't run it.
- **Repo map:** the folders a newcomer opens, one line each, not a full tree.
- **Links:** worded by what the reader wants to do ("Add a camera"), not by
  file name.

## Check

Reread the README before you hand it over and delete:

- any roadmap, planned feature, status, history or to-do list
- any implementation detail, such as sizes, algorithms and retry rules
- in a public repository, any private system or person

Then say in your reply what you left out. `persistent-docs` says where each
belongs.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `doc-style` | How the page reads | `skills/doc-style/` |
| `persistent-docs` | What belongs in docs, and where the rest goes | `skills/persistent-docs/` |
| `architecture-docs` | The page that holds the design | `skills/architecture-docs/` |
