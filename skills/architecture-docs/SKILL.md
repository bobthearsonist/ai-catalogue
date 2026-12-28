---
name: architecture-docs
description: >-
  Use before writing or updating docs/architecture.md or any architecture
  page, design doc or technical overview of a system, service or feature:
  documenting how built code fits together, describing the design of a system
  before it is built, or deciding which docs a change affects. Builds a set of
  artifacts as arc42 and C4 define them: core requirements, context and
  container views, building blocks, runtime views, decision records, risks and
  glossary. Also when a design doc is too vague to act on or too detailed to
  keep current.
---

# Architecture docs

Architecture docs are a set of artifacts. Each answers one question and follows
one definition: arc42 says what it holds and C4 how it is drawn. Build the ones
this system needs, and don't mix two in one section.

| Artifact | Answers | Defined by | Build it |
|---|---|---|---|
| Core requirements | Why does it exist, and what must it do? | arc42 1 | Always |
| Context view | Who uses it, and what does it talk to? | arc42 3, C4 system context | Always |
| Container view | What runs, what stores data, and how do they talk? | arc42 5, C4 container | Unless one process is all there is |
| Building block | What does this part own, and what must it never break? | arc42 5, C4 component | For each part with its own rules or data |
| Runtime view | What happens, in what order? | arc42 6, C4 dynamic | When order, timing or failure matters |
| Deployment view | What runs where? | arc42 7, C4 deployment | When environments differ in shape |
| Concept | Which rule do several parts follow? | arc42 8 | When building blocks share one |
| Decision record | Why this, and not the alternative? | arc42 9 | When the choice is costly to reverse and a real alternative lost |
| Risk | What can go wrong that we accept for now? | arc42 11 | When the owner has accepted it |
| Glossary | What does this word mean here? | arc42 12 | When a newcomer would read it wrongly |

Load [definitions.md](references/definitions.md) before writing any of them: it
says what each holds and leaves out. Load `diagrams` and its C4 reference before
drawing a view, `doc-style` for how a page reads, and `persistent-docs` for what
belongs in it.

## Level of detail

The set sits between requirements and code. Core requirements say what must be
true for the user, not how. Building blocks are the lowest level: below them is
code, which is never drawn or retold.

| Too high | Right | Too low |
|---|---|---|
| "Syncs reliably" | "An import is deleted by its ID and rewritten, so a rerun never duplicates" | "Retries twice, after 1 s and 3 s" |
| "Uses a queue" | "The API only enqueues; the worker alone writes orders" | "`OrderWorker.HandleAsync` calls `SaveChangesAsync`" |

Keep a statement only if both hold:

1. It stays true after a refactor that keeps behaviour and boundaries.
2. Without it, a competent reader could make a wrong change.

A statement that fails the first belongs in code; name the module that holds
it. Give a number only when users or something outside the component rely on it.

Give a reason only where the code, a commit, a doc or the user states it. Never
supply a likely one: write the rule alone and list the missing reasons in your
reply. A defect you find while writing goes in your reply too, not the docs. A
plan names one in the step that has to deal with it.

## Place

Keep the repository's own layout, template and section names. If there is
already a design page, check it against the code and update it instead of adding
a second. If a usage guide also explains the design, leave the guide alone and
name the overlap in your reply. Otherwise:

- **One page:** `docs/architecture.md`, with the artifacts as sections in the
  table's order.
- **Three or more building blocks:** a page for each in
  `docs/architecture/building-blocks/`. `docs/architecture/README.md` links them
  and holds every other artifact.
- **Decision records:** a file each in `docs/architecture/decisions/`.

State each fact in one artifact and link to it from the others. When the
repository's front README already lists the core requirements, link there.

## A change

An artifact is out of date when its question has a different answer. A change
that alters no answer needs no docs edit.

- **Planned:** a design is the artifacts whose answer will change, showing only
  what changes, marked new or changed. It goes in the goal's plan
  (`plan-docs`), or in the pull request description when a single change needs
  no plan. It goes on a docs page only if the user names one. Follow it with a
  **Before and after** table: one row per behaviour that changes, today and once
  built. When two views would show the same change, draw only the more detailed
  one. Give each step the artifacts it changes and a result someone can observe.
- **Built:** a change that lands part of the design updates those artifacts in
  the same change, checked against the code as it leaves it, in the present
  tense, without the before/after and the steps. `plan-docs` says when the plan
  is closed.

In an unattended run, don't stop to ask: write from what you have.

## Check

Every element, line and path exists in the code, or in the plan is marked new.

Then reread each page, diagrams and tables included, and delete every class,
method or field name, interval, delay and size that nobody outside the
component relies on. Two kinds of name stay: those that cross a boundary, such as
a library's public API, an event, a queue or a file-format field, and the folders
and modules in a code map or beside an invariant.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `diagrams` | How a view is drawn, with the C4 definitions | `skills/diagrams/` |
| `doc-style` | How the page reads | `skills/doc-style/` |
| `persistent-docs` | What belongs in docs, and where the rest goes | `skills/persistent-docs/` |
| `plan-docs` | Where a plan lives and when it is deleted | `skills/plan-docs/` |
