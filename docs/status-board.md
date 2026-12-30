# How status-board is built

People lose track of work that is spread over many tickets, pull requests and
agent sessions, and the pages they keep by hand go stale. `status-board` keeps one
page per effort whose statuses come from the trackers. This page is for whoever
changes the skill; [SKILL.md](../skills/status-board/SKILL.md) says how to use it.

It must:

1. Show an effort as pieces in delivery order, with the status of each part.
2. Show work that belongs to no piece, and which piece needs it first.
3. Show what is waiting, on what or on whom, and what can start now.
4. Never show work as finished when its ticket or pull request says otherwise.
5. Let several sessions update the same board without losing a change.
6. Say how old its statuses are.
7. Work with any method's words for the pieces.
8. Show several efforts on one board, each with the status its own board gives it.

It doesn't change tickets or pull requests, decide how work is split, or refresh
itself on a schedule.

## Who uses it

```mermaid
%%{init: {"theme": "neutral"}}%%
graph TB
  agent(["Agent session"]):::outside
  user(["User"]):::outside
  board["status-board<br/>checks the data, works out statuses, draws the page"]:::ours
  ado["Azure DevOps"]:::outside
  github["GitHub"]:::outside
  others["Other boards"]:::outside
  agent -->|"adds work and decisions,<br/>asks for a refresh"| board
  board -->|"shows the page to"| user
  board -->|"reads work items<br/>and pull requests"| ado
  board -->|"reads issues<br/>and pull requests"| github
  board -->|"reads their<br/>data files"| others
  classDef ours fill:#dcebfb,stroke:#1f5fa8,stroke-width:2px,color:#0d2743
  classDef outside fill:#f3f5f7,stroke:#8a949e,color:#22272c
```

*D1. Who uses a board and what it reads. Blue is ours, grey is outside.*

## How a refresh works

```mermaid
%%{init: {"theme": "neutral"}}%%
sequenceDiagram
  autonumber
  participant A as Agent
  participant B as status-board
  participant T as Tracker
  participant F as Board files
  rect rgb(243, 245, 247)
    A->>B: refresh
    B->>T: ask for every ticket<br/>and pull request
    T-->>B: states
    B->>F: lock, then read the data again
    opt a read failed
      Note over B: keep the last state,<br/>marked as not read
    end
    Note over B: check everything<br/>and draw the page
    B->>F: save the data, then the page
    B-->>A: what changed, what couldn't be read,<br/>what the board is missing
  end
```

*D2. One refresh. Solid is a request, dashed is an answer.*

## What decides a card's status

```mermaid
%%{init: {"theme": "neutral"}}%%
graph TB
  card(["A card"]) -->|"is drawn"| stopped{"Did someone park<br/>or drop it?"}
  stopped -->|"yes"| typed["Parked or dropped"]
  stopped -->|"no"| proof{"Does a ticket or pull request<br/>prove it?"}
  proof -->|"no"| hand["The typed status,<br/>or to do"]
  proof -->|"yes"| all{"Are all of them<br/>finished?"}
  all -->|"yes"| done["Done"]
  all -->|"no"| person{"Did someone type blocked<br/>or review, with a reason?"}
  person -->|"yes"| reason["Blocked or in review"]
  person -->|"no"| read["What the tracker says"]
```

*D3. The proof is the card's own tickets, pull requests and boards, or else a pull
request that delivers its whole piece. Another board counts as a ticket.*

## What must stay true

1. When a tracker proves a card's progress, typing can't change it. Only blocked,
   parked, dropped or awaiting review can be typed over it, with a reason
   (`model.py`).
2. A state nobody has read shows as not read, never as a guess (`model.py`).
3. Bad data is refused whole, and nothing is saved that the page can't draw
   (`board.py`).
4. Whatever `check` complains about can be repaired with the same tool, because
   nobody may edit the file by hand (`board.py`).
5. The user's sign-in goes only to Azure DevOps: a board is a shared file, so it
   can't be trusted to name the server (`sources.py`).
6. A board names another board only by a relative path, so it can't send a reader to
   another computer (`model.py`). It reads that board and never writes to it
   (`board.py`).
7. Text from boards and trackers is escaped before it reaches the page
   (`page.py`).
8. Everything but the age warning and links into a collapsed group works without
   scripts (`page.py`).

## Choices worth keeping

| Choice | Because |
|---|---|
| Cards sit in ordered columns, not in a grid | A grid hides that the pieces are parts of one whole |
| Shared work is placed by its dependencies, never by hand | It moves by itself when the dependencies change |
| A board of boards reads the other boards' files and doesn't refresh them | Each board has its own sign-in, sources and sessions, and one slow tracker would hold up all of them |
| The page is generated, and looks the same for every effort | Pages edited by hand drift from the facts |
| Boards live outside code repositories | Each worktree would hold its own copy |
| Python's standard library only | The skill is installed by copying its folder, with no install step |
| One skill, not separate reader and wording skills | Nothing else uses those parts. `sources.py` depends on neither the rules nor the page, so it can move out when something does |

## Where to start reading

All in [`skills/status-board/`](../skills/status-board/):

| File | Holds |
|---|---|
| `scripts/model.py` | The rules: what is valid, each status, where shared work goes |
| `scripts/sources.py` | Reading Azure DevOps and GitHub |
| `scripts/page.py` | Drawing the page |
| `scripts/words.py` | The words shown, and how a board replaces them |
| `scripts/board.py` | The commands, the lock and saving |
| `references/data.md` | The data file's fields |
| `tests/` | The rules above as tests |

The [eval suite](../evals/cases/status-board/README.md) measures whether agents load
the skill and follow it.
