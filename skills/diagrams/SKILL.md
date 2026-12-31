---
name: diagrams
description: >-
  Use before showing or explaining how a system fits together, what a change or
  pull request touches, how behaviour differs before and after, what can happen
  to something, where data goes, what order work goes in, or what can run at the
  same time and what waits, even when nobody says "diagram" and the answer is a
  docs section, plan or pull request description. Also before drawing any
  diagram (C4, cloud, sequence, data flow, state, ER, flowchart, timeline) or
  infographic. Picks and checks it.
---

# Diagrams

A drawing answers one question at a glance. If the reader has to study it, it is
the wrong drawing, or two drawings in one.

## Pick it by the question

| The reader asks | Draw | It has to show |
|---|---|---|
| Who uses this, and what does it talk to? | System context | The system as one box, its users and its direct neighbours |
| What runs, and what stores data? | Containers | Each application and store in its layer, and what crosses each line, with its protocol |
| What is inside this part? | Components | Its parts, and which may call which |
| What happens, in what order? | Sequence | The main path, and what a failure leaves behind |
| What can run at the same time, and what waits? | Overlap | Two runs side by side, and the lock or queue that makes one of them wait |
| Where does the data go? | Data flow | Processes, stores and outsiders, with the data named on each line; no decisions |
| What states can it be in? | State machine | The event that causes each move |
| What decides the outcome? | Flowchart | Each decision as a question, and where every answer leads |
| What is stored, and how is it related? | ER | The keys, and the fields other parts rely on |
| What runs where? | Deployment | The nodes of one environment, and what runs on each |
| Where does it sit in the cloud, and who can reach it? | Cloud picture | Networks and resource groups around what they hold, and every way in |
| What does this change touch? | Change map | What is new, changed and removed, with enough of the rest to place it |
| How will it behave differently? | Today and after | Both in one sequence, with the same participants in the same order, and shared steps only once |
| What do we build first? | Step graph | What waits for what, and what you can see when each step lands |
| Which option, and why? | The chosen one, then the others | The same parts in the same places, so the difference stands out |
| When did it happen, or will it? | Timeline | A real date axis, not a chain of boxes |

A flowchart suits decisions and nothing else; don't reach for one out of habit. Use
a table for facts with no flow between them, such as options scored on several
criteria.

**Open the page below that has the type you picked, before you draw it.** Its
example is known to render. Keep the form and colours, and replace everything it
names: each box, line and note has to come from your own system.

- [structure.md](references/structure.md): context, containers, components,
  deployment
- [flow.md](references/flow.md): sequence, overlap, data flow, state, flowchart, ER
- [change.md](references/change.md): change map, today and after, step graph,
  options, timeline
- [cloud.md](references/cloud.md): cloud picture, which a script draws with the
  icons of Azure or AWS

## One visual language

**Colour answers this drawing's question and nothing else.** The label always
says it in words too, such as `[NEW]`, because colour alone is lost on many
readers.

| Drawing | Blue | Grey | Green | Amber | Red |
|---|---|---|---|---|---|
| Structure and data flow | ours | outside | | | |
| Change map | | stays | new | changed | removed |
| Today and after | | the same in both | after | today | |
| Overlap | | | side by side | one at a time | |
| Step graph | next | deferred | done | to do | blocked |
| Options | ours | outside | | | why it lost |

In every other drawing, red marks what fails and the rest stays uncoloured.

```mermaid
%%{init: {"theme": "neutral"}}%%
graph TB
  api["API<br/>[CHANGED]"]:::changed -->|"saves the order"| db[("Orders database")]:::outside
  classDef ours fill:#dcebfb,stroke:#1f5fa8,stroke-width:2px,color:#0d2743
  classDef outside fill:#f3f5f7,stroke:#8a949e,color:#22272c
  classDef new fill:#e3f4e7,stroke:#2e7d32,stroke-width:3px,stroke-dasharray:7 4,color:#12361a
  classDef changed fill:#fff0d9,stroke:#c77700,stroke-width:3px,color:#3d2600
  classDef removed fill:#fde4e2,stroke:#c62828,stroke-dasharray:2 4,color:#4a0f0b
  classDef unconfirmed fill:#ffffff,stroke:#8a949e,stroke-width:3px,stroke-dasharray:2 4,color:#22272c
  classDef group fill:#ffffff,stroke:#b8c0c8,color:#22272c
```

*D1. What changes. Amber is changed, grey stays.*

- **Keep that order:** a `mermaid` fence, `init`, the type, the content, only the
  classes you use, and the caption under the fence. A class above the type line
  stops the drawing from rendering.
- **Quote every label**, in boxes and on lines: `-->|"[REMOVED] sends it"|`. A
  bracket outside quotes stops the drawing too.
- **Start every drawing with that `init` line**, the second and third on a page
  too, so that they all look alike, on a light page and on a dark one. Two types
  also need a panel behind them, or their lines disappear on a dark page: a
  sequence puts every message in a `rect` band, and people in it are a
  `participant`, not an `actor`; a state machine sits inside one outer state. Leave
  the line off a gantt, timeline, pie or journey.
- **Shape says what a thing is:** `([..])` a person, a plain box an application,
  `[(..)]` a store, `[[..]]` a queue, a `subgraph` a boundary or a layer.
- **Line says how:** solid is a call, dotted is a message nobody waits for, and
  thick is the one line the page is about. In a change map, a line's colour and
  weight show the change instead, and in a cloud picture a dashed arrow isn't
  decided yet.

## Every drawing

- **A caption under each one:** its number, its one job and what the colours mean,
  such as `*D1. What changes. Green is new, amber is changed, grey stays.*` Number
  them in reading order, from D1 on each page.
- **Few.** Three answer most pages. Add one only for a question still open, and
  drop one that repeats another.
- **Fits a screen:** about nine elements and never more than fifteen; in a
  sequence, six participants and about ten messages. Four boxes side by side is
  the most a page can show at a readable size, so run a longer chain top to bottom
  (`TB`). Keep the condition on an `alt` or `opt` to three or four words. Split by
  question, not by size.
- **A box says what it does,** in a few words under its name, unless the name
  already does.
- **Every line says what crosses it:** "reads unsent rows", not "uses". When all
  lines mean the same, as in a step graph, the caption says it once.
- **The same thing keeps its name, colour and place** in every drawing.
- **Draw from the group** when the whole group does it, and from one member only
  when that one does it alone.
- **Show every system the reader would look for**, or say under the drawing what
  you left out.

## Check it, then look at it

1. Run `python <skill_path>/scripts/check_diagrams.py <page.md> --render <temp
   folder>`. Add `--host github` or `--host azure-devops` when the page lives
   there. Fix every error.
2. Open each image and look for text that is cut off or overlaps, lines that run
   through boxes, a main path that goes backwards, and colours the key doesn't
   explain. Fix, render and look again.
3. When nothing can run here, or the script reports `not-rendered`, say so in your
   reply and check each drawing by eye:
   - a `mermaid` fence with the `init` line first, then the type
   - every label in quotes, and every line labelled
   - every message of a sequence inside a band, with no `actor`; a state machine
     inside one outer state
   - at most four boxes side by side
   - under it, not above, a caption with its number, its job and its colours

When you change a drawing someone already accepted, keep its layout and change
only what was asked. Never drop a drawing without saying so.

## Where it lives

Keep the source inline in the page, in a language its host renders. When the host
can't render what the drawing needs, such as PlantUML on GitHub, save the source
and its `.svg` side by side and embed the SVG. Azure DevOps serves an SVG as plain
text, so embed a `.png` there.

- **PlantUML:** load [plantuml.md](references/plantuml.md) when the repository
  already uses it, or when Mermaid can't lay the drawing out.
- **Infographics:** load [infographics.md](references/infographics.md) for a
  summary, comparison, SWOT or data layout meant for presenting.
- **Generated from data by another tool:** draw it once, return the source, and
  skip the checking loop.
