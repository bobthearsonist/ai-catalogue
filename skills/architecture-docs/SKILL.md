---
name: architecture-docs
description: >-
  Use before writing or updating docs/architecture.md or any architecture
  page, design doc or technical overview of a system, service or feature:
  documenting how built code fits together, describing the design of a system
  before it is built, or deciding whether a change needs an architecture docs
  update. Also when a design doc is too vague to act on or too detailed to keep
  current. Sets the level of detail, between high-level and low-level
  requirements, and the page's shape.
---

# Architecture docs

Load `doc-style` for how the page reads and `persistent-docs` for what belongs
in it.

## Altitude

Write one step above low-level requirements: the reader can tell where a
change goes and what it must not break, and opens the code to make it.

| Too high | Right | Too low |
|---|---|---|
| "Syncs reliably" | "An import is deleted by its ID and rewritten, so a rerun never duplicates" | "Retries twice, after 1 s and 3 s" |
| "Uses a queue" | "The API only enqueues; the worker alone writes orders" | "`OrderWorker.HandleAsync` calls `SaveChangesAsync`" |

Keep a statement only if both hold:

1. It stays true after a refactor that keeps behaviour and boundaries.
2. Without it, a competent reader could make a wrong change.

A statement that fails the first belongs in code; name the module that holds
it. Give a number only when users or something outside the component rely on it.

## Shape

Use one page, `docs/architecture.md` unless the repository has its own place.
When three or more building blocks each have their own rules or data, give each
block a page with the parts below, and keep the top page to what spans them,
with a link to each. State each rule on one page only. Otherwise split a page
only for a different reader.

If another page already describes the design, update that page instead of adding
a second; check what it says against the code first. If it follows a template
such as arc42, keep that template's sections and put these parts where they
fit. Otherwise use them in this order. Skip a part that would be empty or would
repeat another; a small system may need only the first two and its rules.

1. **What it is:** one paragraph with its boundary, including what it does not do.
2. **Topology:** a rendered diagram, such as Mermaid, of the parts, the external
   systems and what crosses each edge, not how or how often.
3. **Interfaces:** a table of what others call, send or receive: direction,
   contract, purpose. Leave out how it is polled, called or retried. Skip the
   table when the topology's edges already say this.
4. **Flows:** a sequence diagram where order, timing or failure matters and the
   topology can't show it, or a table where the logic is a set of cases.
5. **Rules:** what must stay true, the module that holds it, and its reason.
6. **Data:** a table of what is stored, where, who writes it ("only the importer"
   when nothing else may) and how long it lives.
7. **Why it is built this way:** the present-tense reason for any other choice a
   reader would undo without it.
8. **Code map:** folder or module to responsibility, not classes.

Give a reason only where the code, a commit, a doc or the user states it. Never
supply a likely one: write the rule alone and list the missing reasons in your
reply.

Put design limits the owner has accepted on their own page, linked from the
rule each affects: what can go wrong and under which conditions, in the present
tense. A defect you find while writing goes in your reply, not the docs.

## Planned and built

Use the same shape for both, so finishing the work means checking and moving
the text, not writing it again.

- **Planned:** the design goes in the goal's plan (`plan-docs`), or in the pull
  request description when a single change needs no plan. It goes on a docs
  page only if the user names one. Mark new, changed and unchanged parts in
  the topology. Follow it with a **Before and after** table: one row per
  behaviour that changes, today and once built. Give each step a result
  someone can observe.
- **Built:** in each change that lands part of the design, check that part
  against the code as the change leaves it, correct it, and fold it into the
  architecture page in the present tense, without the before/after and the
  steps. `plan-docs` says when the plan is closed.

In an unattended run, don't stop to ask: write the page from what you have.

Update the page in the same change that moves a boundary, flow, rule, stored
data or external dependency. Any other change leaves it alone.

## Check

Every part, edge and path on the page exists in the code, or in the plan is
marked new.

Then reread the page, diagrams and tables included, and delete every class,
method or field name, interval, delay and size that nobody outside the
component relies on. Names that cross a boundary stay, such as a library's
public API, an event or a file-format field.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `doc-style` | How the page reads | `skills/doc-style/` |
| `persistent-docs` | What belongs in docs, and where the rest goes | `skills/persistent-docs/` |
| `plan-docs` | Where a plan lives and when it is deleted | `skills/plan-docs/` |
