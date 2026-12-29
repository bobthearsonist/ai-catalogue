---
name: decision-records
description: >-
  Use when a choice that is costly to reverse has been made or has changed, such as
  a database, a protocol or a supplier, when meeting notes or a design settle one,
  and before writing, updating or superseding a decision record, ADR or decision
  log. Records why it won and what lost, in the place and format the team or its
  pipeline already has, or else in one numbered file each. Not for a choice that is
  still open, a plan or a commit message.
---

# Decision records

A decision record keeps why a choice was made and what lost to it, for whoever
wants to change it later.

1. **Use the place and format the team or its pipeline already has.** Look before
   you write: in the instructions you were given, the repository and the pipeline's
   own files, where it may go by another name. Add one entry there with every field
   the others have, numbered like them, and write nothing else. If that place is
   outside the repository, such as a tracker, put the entry in your reply unless you
   were asked to post it.
2. **Only when there is none,** write one file for each decision:
   `docs/architecture/decisions/0001-<the-choice>.md`, numbered in order and titled
   with the choice. It holds the status (proposed, accepted, or superseded with a
   link to its replacement), the context, the decision, its consequences, and each
   alternative with why it lost.

## What gets one

A choice that is costly to reverse **and** that beat a real alternative. Nothing
else does, even when the same notes mention it: not a choice that the next change
can undo, and not one without a rival.

## Keep it true

- **Don't rewrite an accepted record.** When the choice changes, write a new one. In
  the old one change only the status, to superseded with a link to the new one.
- **Don't make anything up.** Reasons and consequences come from the code, a commit,
  a doc or the user. Leave out what none of them says, with no "not recorded" in its
  place. When a costly choice has no stated reason, write no record and name the
  choice in your reply, so that someone who knows can say why.
