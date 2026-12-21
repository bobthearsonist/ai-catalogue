---
name: clean-code
description: >-
  Use when the user asks you to clean up code by editing it in place: trim
  redundant or narrating comments, delete stale comments, or rename vague
  identifiers so the code reads without comments, keeping only comments that
  explain why. Triggers include "clean code pass", "clean this up", "make it
  self-documenting", "too many comments", "remove the noise comments", "tidy
  the names". This skill edits files, unlike the read-only design-pattern
  skills, and it never changes behaviour. Not for pattern analysis or
  pattern-based refactoring (design-patterns), smell diagnosis
  (code-anti-patterns), read-only clean code reviews, writing docs or doc
  comments, formatter or lint fixes, or moving code between modules.
---

# Clean Code

Edit existing code so it reads without its comments. A comment stays only where
the code cannot say why. This skill changes files. The design-pattern skills
only report, so when the user wants a review and no edits, this skill does not
apply.

## Scope

- Edit only the files or symbols the user named. If none, ask which.
- Behaviour, public signatures and observable output stay the same. Don't change
  control flow, reorder side effects, add abstractions, or extract types or
  methods.
- Rename locals, parameters and private members whose names are vague (`d`,
  `tmp`, `flag2`, `data`) to a name that states what the value means.
- Leave exported or public names, serialized fields and anything read across a
  boundary alone unless the user asks. Report them as left for a decision.

## Comments

Keep a comment only when it says something the code cannot:

- an invariant or precondition the surrounding code relies on
- a workaround for a named bug, platform, library or protocol quirk
- an external constraint: a contract, a rule, or an order another system requires
- a non-obvious reason for a choice that looks wrong

Delete a comment that:

- restates the next line or narrates steps ("get the customer", "loop over items")
- names an author, ticket, PR or date, or describes what the code used to do
- no longer matches the code

When a comment only says what the code does, rename the identifier so the code
says it. Keep kept comments word for word; don't reword them into longer ones.

## Out of scope

- Structural refactoring, pattern introduction, class or module splits, file moves.
- Whitespace, import order and lint fixes: the formatter and linter own those.
- Writing documentation, doc comments or README text.
- Removing dead code unless the user asks.
- Diagnosing smells or proposing patterns. Offer `code-anti-patterns` or
  `design-patterns` as a read-only follow-up instead.

## Procedure

1. Read the target and the tests that cover it. Note the behaviour they pin down.
2. Apply the comment rules, then the renames.
3. Run the project's existing tests or build with output sent to a log file, and
   read only the summary. If the project has no tests, say so in the report.
4. Review the diff. Only comment lines and identifier names should change. If a
   logic line changed, revert it.

Done when the diff touches only comments and identifiers, the tests pass as they
did before, and the report lists the comments removed, the comments kept with
their reason, the renames, and anything left alone because it needed a behaviour
or API change.
