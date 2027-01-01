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

When one process is all there is, leave out D2. When work can start in several
ways, draw the one that does the most, and list the others in a table under it:
what starts it, what then runs, and what is different on that path. A drawing never
says how often something runs, and names no class or method: `loop each new file`,
not `loop every 30 s`. Add another drawing only when these leave a question open:

| Add | When |
|---|---|
| Components, for one building block | Which part may call or write what is a rule, not just how the code happens to be |
| Data flow | Data crosses several parts, or privacy or security is the question |
| State machine | Something has a life cycle with rules about what may follow |
| Overlap | Jobs, messages or users can work on the same thing at once |
| Flowchart | One decision picks between several paths |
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
| Reason | Why this, and not the alternative? | 9 | Beside the rule or drawing it explains, when one is stated |
| Risk | What can go wrong that nobody has closed yet? | 11 | When the owner has accepted it, or a guard between two parts is missing |
| Glossary | What does this word mean here? | 12 | When a newcomer would read it wrongly |

**Core requirements.** Two or three sentences on the problem it solves and for
whom. Then a numbered list of fewer than ten things it must do, each one
sentence that a user could check. Then what it does not do, where a reader would
assume otherwise. No "how", priorities or status.

**Building block.** A part with a job of its own, such as an importer or an
indexer, named for that job. A class, parser or retry helper is not a block: it
is inside one. A block can hold smaller blocks: list them under its
responsibility, and open the page of a smaller one by naming its parent. Use
these headings, in this order, and drop one that would be empty:

- **Links back up,** as the first line, because the host doesn't show where a page
  sits: `[Architecture](../README.md) › [Importer](importer.md) › Row checks`.
- **Responsibility:** what it owns, and what it leaves to which other block.
- **A section of its own,** named for what it holds, when the main fact about the
  block fits no other heading: what it deletes, which operations it offers, which
  rules it applies.
- **How it works:** the one drawing that explains it best: its components, its
  flow, its states or what may overlap.
- **Interfaces:** a table of what others call, send or receive: in or out, the
  contract, its purpose. Link another block to its page. Leave out how it is polled,
  called or retried.
- **Data:** a table of what is stored, where, who writes it ("only the importer"
  when nothing else may), which other blocks read it and how long it lives.
- **Invariants:** a numbered list of what must always be true, each one sentence
  that a test could prove, with the folder or file that holds it and its reason
  when one is stated. Put the number on the drawing where the rule applies, if it
  has a place there, and never reuse one. Say so when a rule holds only for some
  configurations. A rule the code breaks somewhere is a defect to report, not an
  invariant. A core requirement isn't repeated as one unless the block adds to it.
- **Where it runs:** its container and what starts it.
- **Code map:** where to start reading: each folder, what it is responsible for,
  and the path of the one file to open first. No classes or methods.

**Reason.** One sentence right beside the rule or drawing it explains, without a
heading of its own, and with what lost if that is stated: "The mailer reads an outbox,
because a queue would lose the email when the API crashes between two writes." Link the
decision wherever it is kept. Write and change no decision record here: the skill or
pipeline that keeps them owns their form and place.

**Risk.** One list headed "Risks", worst first. Each is a sentence or two: what can go
wrong, when and what it costs, linked from the rule it weakens. A limit the
repository's own docs state openly counts as accepted. A missing guard between two
parts that each work as meant, such as a clean-up that can start during an import,
belongs here even when nobody has accepted it: the next change can walk into it. What
you could not confirm, or a ticket promises and the code does not do, is not a risk:
it goes in your reply.

The fix is work, so it stays off the page: it is an item in the `TODO.md` at the
repository's root. Create that file if there is none. The item links to the ticket
that holds the fix, or says that there is none: `- [ ] Keep a clean-up from starting
during an import. No ticket yet.` End the risk with a link to the file. Docs pages
link to no ticket, and to `TODO.md` only from a risk. An accepted risk has no fix, so
no item. The change that lands a fix removes the risk and the item.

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
Give a number only when users or something outside the component rely on it, or
when it decides which path runs.

Give a reason only where the code, a commit, a doc or the user states it. Never
supply a likely one. Leave out any reason or fact you don't have, with no "not
stated" in its place, and list what is missing in your reply. That another package
or service decides something is a fact, so say so and name it. A defect inside one
part goes in your reply too, not the docs; a missing guard between parts is a
risk. A plan names either one in the step that has to deal with it.

## Place

Keep the repository's own layout, template and section names. If there is
already a design page, check it against the code and update it instead of adding
a second. If a usage guide also explains the design, leave the guide alone and
name the overlap in your reply. Otherwise:

- **One page:** `docs/architecture.md`: core requirements, the drawings in order,
  then the rest.
- **Three or more building blocks:** a page for each in
  `docs/architecture/building-blocks/`. `docs/architecture/README.md` holds
  everything else, with a table of the blocks: the link, what each one owns, and
  its folder. A smaller block goes under its parent.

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
  steps. Once the pages show the whole design and nobody has a step of the plan left
  to do, delete the plan, unless the team keeps finished ones.

In an unattended run, don't stop to ask: write from what you have.

## Check

Every element, line and path exists in the code, or in the plan is marked new.
The page passes the checks in `diagrams`.

Then reread each page, drawings and tables included, and delete every class,
method or field name, interval, delay and size that nobody outside the
component relies on and that decides no path. Names that cross a boundary stay, such as a library's
public API, an event, a queue or a file-format field. So do the folders and files
in a code map or beside an invariant.

## Dependencies

| Skill | Purpose | Source |
|---|---|---|
| `diagrams` | Which drawing answers a question, how it looks, and the check | `skills/diagrams/` |
| `doc-style` | How the text reads | `skills/doc-style/` |
| `persistent-docs` | What belongs in docs, and where the rest goes | `skills/persistent-docs/` |
