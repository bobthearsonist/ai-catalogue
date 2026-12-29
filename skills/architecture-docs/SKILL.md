---
name: architecture-docs
description: >-
  Use before writing, updating or reviewing architecture docs, such as
  docs/architecture.md, a technical overview or a design doc for a system,
  service, feature or planned change, when asked to write up a design, and when
  asked which docs a change, refactor or pull request affects. Leads with
  drawings of who uses the system, what runs and how its main flow works, as C4
  and arc42 define them, or of what a change alters. Also when a design doc is
  all words, too vague or too detailed.
---

# Architecture docs

Architecture docs are drawings with a little text beside them. Each one answers
one question. [arc42](https://docs.arc42.org/) says what it holds.

1. **Load the `diagrams` skill first and open its page for what you draw**, also when
   you update a page here: structure and flow for a system, change for a planned
   change. Each has tested examples, with the colours and marks they share.
2. Draw the three drawings, then any other that a question still needs.
3. Load `doc-style`, and write only what a drawing can't show.
4. Check the pages as `diagrams` says, then as the last section here says.

## Start with three drawings

| | Drawing | Answers | arc42 |
|---|---|---|---|
| D1 | System context | Who uses it, and what does it talk to? | 3 |
| D2 | Containers | What runs, and what stores data? | 5 |
| D3 | The main flow, as a sequence | What happens, in what order, and what does a failure leave behind? | 6 |

When one process is all there is, leave out D2. Add another drawing only when
these leave a question open:

| Add | When |
|---|---|
| Components, for one building block | It has rules or data of its own |
| Data flow | Data crosses several parts, or privacy or security is the question |
| State machine | Something has a life cycle with rules about what may follow |
| ER | Other parts read the tables, or a rule spans several |
| Deployment | Environments differ in shape |

A table never replaces a drawing. Put one beside it only for what the drawing
can't show.

## Write what a drawing can't show

| Text | Answers | arc42 | Write it |
|---|---|---|---|
| Core requirements | Why does it exist, and what must it do? | 1 | On every docs page set, before D1 |
| Building block | What does this part own, and what must it never break? | 5 | For each part with rules or data of its own |
| Concept | Which rule do several parts follow? | 8 | When building blocks share one |
| Decision record | Why this, and not the alternative? | 9 | When the choice is costly to reverse and a real alternative lost |
| Risk | What can go wrong that we accept for now? | 11 | When the owner has accepted it |
| Glossary | What does this word mean here? | 12 | When a newcomer would read it wrongly |

**Core requirements.** Two or three sentences on the problem it solves and for
whom. Then a numbered list of fewer than ten things it must do, each one
sentence that a user could check. Then what it does not do, where a reader would
assume otherwise. No "how", priorities or status.

**Building block.** A part with a job of its own, such as an importer or an
indexer, named for that job. A class, parser or retry helper is not a block: it
is inside one. Use these headings, in this order, and drop one that would be
empty:

- **Responsibility:** what it owns, and what it leaves to which other block.
- **How it works:** the one drawing that explains it best: its components, its
  flow or its states.
- **Interfaces:** a table of what others call, send or receive: in or out, the
  contract, its purpose. Leave out how it is polled, called or retried.
- **Data:** a table of what is stored, where, who writes it ("only the importer"
  when nothing else may) and how long it lives.
- **Invariants:** a numbered list of what must always be true, each one sentence
  that a test could prove, with the folder or file that holds it and its reason
  when one is stated. Put the number on the drawing where the rule applies, if it
  has a place there, and never reuse one. Say so when a rule holds only for some
  configurations. A rule the code breaks somewhere is a defect to report, not an
  invariant. A core requirement isn't repeated as one unless the block adds to it.
- **Where it runs:** its container and what starts it.
- **Code map:** where to start reading: folder to responsibility, or file in a
  small repository. No classes.

**Decision record.** One numbered file per decision, titled with the choice: status
(proposed, accepted, or superseded with a link to its replacement), context, the
decision, its consequences, and each alternative with why it lost. Don't rewrite
an accepted one: write a new one and mark the old one superseded. When a costly
choice has no stated reason, write no record and name the choice in your reply.

**Risk.** What can go wrong, under which conditions and what it costs, linked from
the rule it weakens. A limit the repository's own docs state openly counts as
accepted. It may link the ticket that tracks it; nothing else in the docs links
to a ticket.

**Concept.** One rule stated once, in a section titled with the rule itself, and
linked from each block that follows it.

**Glossary.** One meaning per term, and no ordinary words.

## Level of detail

The set sits between requirements and code. Core requirements say what must be
true for the user, not how. Building blocks are the lowest level: below them is
code, which is never drawn or retold. This holds inside drawings too.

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

- **One page:** `docs/architecture.md`: core requirements, the drawings in order,
  then the rest.
- **Three or more building blocks:** a page for each in
  `docs/architecture/building-blocks/`. `docs/architecture/README.md` links them
  and holds everything else.
- **Decision records:** a file each in `docs/architecture/decisions/`.

State each fact once and link to it. When the repository's front README already
lists the core requirements, link there.

## A change

A drawing or text is out of date when its question has a different answer. A
change that alters no answer needs no docs edit.

- **Planned:** open with two drawings instead of the three above: a change map, then
  today and after in one sequence. Both are on the change page of `diagrams`. Show
  only what changes, and name the pages and drawings it will make wrong. The design
  goes where the team keeps its plans, or in the pull request description when a
  single change needs no plan. It goes on a docs page only if the user names one. If
  `plan-docs` is installed, it says what else a plan holds.
- **Built:** a change that lands part of the design updates those drawings and
  texts in the same change, checked against the code as it leaves it, in the
  present tense and in the ordinary colours, without the change marks and the
  steps. Once the pages show the whole design, delete the plan, unless the team
  keeps finished ones.

In an unattended run, don't stop to ask: write from what you have.

## Check

Every element, line and path exists in the code, or in the plan is marked new.
The page passes the checks in `diagrams`.

Then reread each page, drawings and tables included, and delete every class,
method or field name, interval, delay and size that nobody outside the
component relies on. Names that cross a boundary stay, such as a library's
public API, an event, a queue or a file-format field. So do the folders and files
in a code map or beside an invariant.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `diagrams` | Which drawing answers a question, how it looks, and the check | `skills/diagrams/` |
| `doc-style` | How the text reads | `skills/doc-style/` |
| `persistent-docs` | What belongs in docs, and where the rest goes | `skills/persistent-docs/` |
