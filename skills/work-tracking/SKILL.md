---
name: work-tracking
description: Keep tickets free of duplicated artifact information. Use when commenting on, updating, or handing off a ticket (bug, story, issue, work item) to QA or review, writing QA notes or a status update, or about to record a build number, build ID, commit, or pull request link on a ticket. Triggers on "record the build", "add the build number", "link the PR", "QA notes", "hand off to QA", "update the ticket".
---

# Work tracking

## Don't restate what the tracker already links

Most trackers link artifacts to a ticket on their own once its change is
connected: the pull request, its commits, and the build that integrated them.
That link is the record. Restating its number in a comment or field adds a
second copy that nobody updates when the link changes.

Before recording an artifact on a ticket:

1. Read the ticket's existing links.
2. If the artifact is already linked and is the right one (the merged pull
   request, the successful build QA will test), leave it. A note that needs it
   can say "the linked build" instead of copying its number.
3. Record it by hand only when the link is missing, or when the linked artifact
   is not the one under test, such as QA testing a later build or another
   environment.

When a team rule says the ticket must identify a build or pull request, a
correct automatic link satisfies it.
