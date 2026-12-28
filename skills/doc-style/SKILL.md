---
name: doc-style
description: >-
  Use before writing, editing, correcting, shortening or reviewing a document
  people will read, such as a README, docs/ page, architecture or design page,
  brief, guide or explainer, and when asked what to do with a page that is too
  long, too dense, a wall of text, hard to follow or full of jargon. Covers how
  it should read: short, visual, one purpose, nothing that drifts. Not for
  commit messages, code comments or chat replies.
---

# Doc style

Write for a reader who gives the page one minute and will change the system
based on what they read.

- **One question, one reader.** Settle both before writing and cut whatever
  serves another. Split a page that has two purposes; merge two pages that
  share one.
- **Answer first.** The opening says what the thing does and why it exists, or
  what the reader should conclude. The first screen is enough on its own.
- **Say each fact once, in the form that carries it best:** a diagram for parts
  and flow, a table for comparisons and attributes, prose for reasons. Text
  beside a diagram adds what the drawing can't show; it doesn't walk through
  it.
- **One diagram, one question.** Draw the real parts by name, and when
  comparing, make the difference the thing that stands out. Drop a diagram
  that answers no new question. Fix a misleading drawing instead of adding a
  note under it. Keep the source inline, in one page, in a format its host
  renders; other pages link to it. `diagrams` covers drawing.
- **Link, don't copy.** If code, a command, a spec or another page can report
  it, link that by path or title. Leave out hand-kept counts, versions,
  command lists and file inventories; a map of folders to purposes is fine.
- **Plain words.** One term per thing. Define a label or ID where it first
  appears, or drop it.
- **Only what you checked.** Confirm each claim against the source; when you
  can't open it, facts the user gave you count as confirmed. Leave out what is
  still unconfirmed, with no "unknown" or "not stated" in its place, and say so
  in your reply or the pull request. Only a plan keeps it, as an open question.

When a page is too long, cut repetition and move detail behind a link, but
keep the reasons. Packing the same content into denser sentences makes it
worse. When editing a page someone already accepted, keep its layout and
change only what is wrong.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `diagrams` | Choosing and drawing a diagram | `skills/diagrams/` |
