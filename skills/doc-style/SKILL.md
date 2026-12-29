---
name: doc-style
description: >-
  Use before writing, editing, correcting, shortening or reviewing a document
  kept in a repository, such as a README, docs/ page, architecture or design
  page, brief, guide or explainer, and when asked what to do with one that is too
  long, too dense, a wall of text, hard to follow or full of jargon. Covers how
  it should read: short, visual, one purpose, nothing that drifts. Not for work
  items, commit messages, code comments or chat replies.
---

# Doc style

Write for a reader who gives the page one minute and will change the system
based on what they read.

- **One question, one reader.** Settle both before writing and cut whatever
  serves another. Split a page that has two purposes; merge two pages that
  share one.
- **Answer first.** The opening says what the thing does and why it exists, or
  what the reader should conclude. The first screen is enough on its own.
- **Draw it when you can.** If parts, order, movement or change can be shown,
  the drawing goes first; `diagrams` says which one and how. The text beside it
  adds what the drawing can't show and doesn't walk through it.
- **Say each fact once, in the form that carries it best:** a drawing for parts
  and flow, a table for comparisons and attributes, prose for reasons. Other
  pages link to a drawing instead of repeating it.
- **Link, don't copy.** If code, a command, a spec or another page can report
  it, link that by path or title. Leave out hand-kept counts, versions,
  command lists and file inventories; a short map from folders or files to
  their purpose is fine.
- **Plain words.** One term per thing. Define a label or ID where it first
  appears, or drop it.
- **Only what you checked.** Confirm each claim against the source; when you
  can't open it, facts the user gave you count as confirmed. A README or docs
  page leaves out what is still unconfirmed, with no "unknown" or "not stated" in
  its place; say so in your reply or the pull request. A plan, a work item and a
  working document of the delivery process, such as the requirements, specs and
  units of work of AI-DLC, keep it, marked as an open question.

When a page is too long, cut repetition and move detail behind a link, but
keep the reasons. Packing the same content into denser sentences makes it
worse. When editing a page someone already accepted, keep its layout and
change only what is wrong.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `diagrams` | Choosing and drawing a diagram | `skills/diagrams/` |
