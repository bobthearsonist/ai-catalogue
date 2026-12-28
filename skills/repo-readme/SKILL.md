---
name: repo-readme
description: >-
  Use before writing, reviewing or cutting back the README of a repo, project,
  tool or script, however small, and before answering what belongs in one, what
  stays or moves out, or why newcomers give up on it. Covers the high-level
  intro: what the repository is, how to start and where to read more. Not for a
  single README section, a docs/ page or release notes.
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
3. Treat notes you were given as source material, not an outline. Before
   writing, strike from them every plan, status and history item, and every
   detail of how a part works inside. None of it goes in the README, even in
   its own section; list it in your reply unless asked for the README alone.
4. Move anything deeper than the front door to its own page and link it:
   design to the architecture page (`architecture-docs`), full setup,
   configuration and troubleshooting to `docs/`. When cutting an
   existing README, create the page if there is none, so no text is lost. In a
   new README, link the source file that holds the answer instead.

- **Opening:** name the outcome for the user, not the technology, then who it
  is for and why it exists. Say what it does not do when a newcomer would
  assume otherwise.
- **Core requirements:** fewer than ten numbered sentences on what it must do or
  never do, each one a user could check. Say what, not how. Take them from the
  code, docs and tests; list any you had to infer in your reply.
- **Diagram:** only when something flows through it: what the user puts in, what
  comes out and any outside service their data reaches. Draw the repository as
  one box unless the user installs its parts separately. At most about six
  boxes, named the way a user would name them. The inner parts belong on the
  architecture page.
- **Quick start:** the shortest path to a visible result, preferring a published
  release over a source build. Every command, menu item and setting must exist
  in the repository or its release. Run a command only if it exits on its own and
  changes nothing outside the checkout; otherwise say in your reply that you
  didn't run it.
- **Repo map:** the folders a newcomer opens, one line each, not a full tree.
- **Links:** the last section, worded by what the reader wants to do ("Add a
  camera"), not by file name.

## Check

Reread the README before you hand it over and delete these, headings included:

- any roadmap, planned feature, status, history or to-do list
- any implementation detail, such as sizes, algorithms and retry rules
- in a public repository, any private system or person

`persistent-docs` says where each belongs.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `doc-style` | How the page reads | `skills/doc-style/` |
| `persistent-docs` | What belongs in docs, and where the rest goes | `skills/persistent-docs/` |
| `architecture-docs` | The page that holds the design | `skills/architecture-docs/` |
