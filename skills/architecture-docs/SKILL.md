---
name: architecture-docs
description: >-
  Use before writing, updating or reviewing architecture docs, such as
  docs/architecture.md, a design doc or a technical overview of a system,
  service or feature, and when asked which docs a change, refactor or pull
  request affects. Covers documenting how built code fits together and
  describing a design before it is built. Builds a set of artifacts as arc42
  and C4 define them: core requirements, context and container views, building
  blocks, runtime views, decision records, risks and glossary. Also when a
  design doc is too vague to act on or too detailed to keep current.
---

# Architecture docs

Architecture docs are a set of artifacts. Each answers one question and follows
one definition: [arc42](https://docs.arc42.org/) says what it holds and the
[C4 model](https://c4model.com/) how it is drawn. Build the ones this system
needs, and don't mix two in one section.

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

A view is a drawn diagram, such as Mermaid. A table beside it adds what the
drawing can't show and never replaces it.

Load `doc-style` for how a page reads and `persistent-docs` for what belongs in
it. Before drawing a view, load `diagrams` and its C4 reference.

## What each one holds

**Core requirements.** Two or three sentences on the problem it solves and for
whom. Then a numbered list of fewer than ten things it must do, each one
sentence that a user could check. Then what it does not do, where a reader would
assume otherwise. No "how", priorities or status.

**Context view.** A diagram with the system as one box, the people and systems it
talks to directly, and what crosses each line. Add a table of what each
neighbour is used for when the lines don't say it. Nothing from inside the box.

**Container view.** A diagram of every application and data store that has to run,
its technology, and the protocol between them. Beside it, the one job of each
and which application alone writes each store. No libraries, replicas or hosts.

**Building block.** A part with a job of its own, such as an importer or an
indexer, named for that job. A class, parser or retry helper is not a block: it
is inside one. List every block with what it owns, and add a component diagram
when how they call each other isn't obvious. Each block then has these headings,
in this order. Drop one that would be empty, and put anything special to the
block, such as the states it moves through, after Responsibility.

- **Responsibility:** what it owns, and what it leaves to which other block.
- **Interfaces:** a table of what others call, send or receive: in or out, the
  contract, its purpose. Leave out how it is polled, called or retried.
- **Inner blocks:** a component diagram, when the page is hard to follow without
  one.
- **Data:** a table of what is stored, where, who writes it ("only the importer"
  when nothing else may) and how long it lives.
- **Invariants:** what must always be true, each one sentence that a test could
  prove, with the folder or file that holds it and its reason when one is stated. A rule
  the code breaks somewhere is a defect to report, not an invariant. Number them
  when plans, tests or reviews need to cite one, and never reuse a number.
- **Where it runs:** its container and what starts it.
- **Code map:** folder to responsibility, or file in a small repository. No
  classes.

**Runtime view.** One scenario: what starts it, the steps between building blocks
by name, and what a failed step leaves behind, such as a row in an errors table.
Say that something is retried without the class or the timing. A sequence
diagram, or a table when the logic is a set of cases. A few are enough: the main
use, a critical outside interface, recovery.

**Deployment view.** For each kind of environment, a diagram of which node runs
each container and what sits between them. No host names, addresses or sizes:
name the configuration that holds them.

**Concept.** One rule or pattern that several blocks follow, stated once and linked
from each. A rule only one block follows is its invariant.

**Decision record.** One numbered file per decision, titled with the choice: status
(proposed, accepted, or superseded with a link to its replacement), context, the
decision, its consequences, and each alternative with why it lost. Don't rewrite
an accepted one: write a new one and mark the old one superseded. When a costly
choice has no stated reason, write no record and name the choice in your reply.

**Risk.** What can go wrong, under which conditions and what it costs, linked from
the rule it weakens. A limit the repository's own docs state openly counts as
accepted. It may link the ticket that tracks it; nothing else in the docs links
to a ticket.

**Glossary.** A table of terms and what each means here, one meaning per term. No
ordinary words, and nothing on how a thing is implemented.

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

A statement that fails the first belongs in code; name the folder that holds it.
Give a number only when users or something outside the component rely on it.

Give a reason only where the code, a commit, a doc or the user states it. Never
supply a likely one. Leave out any reason or fact you don't have, with no "not
stated" in its place, and list what is missing in your reply. A defect you find
while writing goes in your reply too, not the docs. A plan names one in the step
that has to deal with it.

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

**Planned.** A design shows only the artifacts whose answer will change:

1. A diagram of the most detailed view that changes, with new and changed parts
   marked. Draw it even when a list could name the same parts.
2. The new or changed text of the rest, such as an invariant or a requirement.
3. A **Before and after** table: one row per behaviour that changes, today and
   once built.
4. Steps, each with the artifacts it changes and a result someone can observe.

It goes in the goal's plan (`plan-docs`), or in the pull request description when
a single change needs no plan. It goes on a docs page only if the user names one.

**Built.** A change that lands part of the design updates those artifacts in the
same change, checked against the code as it leaves it, in the present tense,
without the before/after and the steps. `plan-docs` says when the plan is closed.

In an unattended run, don't stop to ask: write from what you have.

## Check

Every element, line and path exists in the code, or in the plan is marked new.

Then reread each page, diagrams and tables included, and delete every class,
method or field name, interval, delay and size that nobody outside the
component relies on. Names that cross a boundary stay, such as a library's
public API, an event, a queue or a file-format field. So do the folders and files
in a code map or beside an invariant.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `diagrams` | How a view is drawn, with the C4 definitions | `skills/diagrams/` |
| `doc-style` | How the page reads | `skills/doc-style/` |
| `persistent-docs` | What belongs in docs, and where the rest goes | `skills/persistent-docs/` |
| `plan-docs` | Where a plan lives and when it is deleted | `skills/plan-docs/` |
