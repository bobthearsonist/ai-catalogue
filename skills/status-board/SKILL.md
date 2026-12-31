---
name: status-board
description: >-
  Use before making, sketching or updating anything that shows where a body of
  work stands: a status board, status page, dashboard, tracker, slice board or
  progress picture for a feature, migration or multi-session effort. Also use
  when the user keeps losing track of work spread over many tickets or pull
  requests, asks what is blocked, waiting on someone or ready to pick up across
  it, wants one page over several efforts or boards, or says a board is stale;
  and when an effort's notes or plan link to a status board and the work has
  changed, such as a merged pull request. Draws the page from one data file and
  reads statuses from the trackers. Not for a single pull request, a sprint
  board in a tracker, charts of numbers, listing plans (`plan-docs`), or a
  one-off diagram of steps or architecture (`diagrams`).
---

# Status board

One JSON file holds the work; `scripts/board.py` checks it and draws the HTML
page beside it. Never edit the page, and never restyle it for one board: the
same look everywhere is the point.

Run `python <this skill's folder>/scripts/board.py --help` for the commands. It
needs Python 3.9 or later, a signed-in `az` to read Azure DevOps, and `gh` to
read GitHub.

## What the board owns

The state of the work, and nothing else. Take the rest from its owner:

| Take | From |
|---|---|
| The pieces, their names and their order | The effort's plan (`plan-docs`), its tickets, or the skill for the method you follow. If they aren't settled, ask; don't invent them |
| What each step is, and why | The plan or the ticket. A card title is a few words |
| The tracker's address, and what its states mean | The skill or config that covers that tracker, or ask |
| Moving a ticket, merging | That same skill, with the user's approval. The board only reads |

## Split the work into the data

| Put it in | When it is |
|---|---|
| `pieces` | A smaller body of work that delivers something by itself, in delivery order. The columns |
| `items` with a `piece` | Work inside that piece. The cards |
| `items` without a `piece` | Work that belongs to no one piece: enablers, shared libraries, test runs, another team's change |
| `asks` | A decision or approval someone must give. `who` names them |
| `rows` | Optional. What the cards line up against, such as layers, repositories or kinds of work |
| `phases` | Optional. Groups of pieces, for more than about nine. Set `collapsed` on the ones not started |

- **Say what each card waits on** in `needs`: ids of items, pieces or asks,
  whether it can't start or can't finish without them. The board places shared
  work above the first piece that needs it, or in the "any time" lane when none
  does, and shows how much each card holds up.
- **Put the user's words** for the pieces and stages in `terms`. The field names
  never change.
- **Set `later: true`** on a piece that is agreed but not committed. Don't leave
  it out: the whole should stay visible.
- **Include all of this effort and nothing else.** Put its own tickets in the
  board's `links`; `refresh` then names Azure DevOps work under them that the
  board is missing. Work found along the way goes on with an `added` date.

Read `references/data.md` before writing the first board or a field you haven't
used.

## Status is read, not typed

- Give each card the tickets and pull requests that prove it, in `refs`.
  `refresh` reads them, and the status follows.
- One pull request that delivers a whole piece goes in the piece's `refs`, and
  cards with nothing of their own follow it. A ticket that covers the piece goes
  there too: the piece isn't done until it closes.
- A card is done only when every ref is. A merged pull request whose ticket is
  still open shows as in progress or in review; fix the ticket, not the board.
- Put a ticket that is wider than the card in `links`, which show state without
  deciding it.
- Type a status only for what no tracker knows, with a `why`: `blocked`, `parked`
  (also for work that opens only if something else happens), `dropped`, or
  `review` for work that is finished while its ticket hasn't been moved. Only
  work that no ticket or pull request proves may be typed `active` or `done`; for
  `done`, the `why` names the evidence, or says whose word it is if you couldn't
  check.
- If a person's answer would unblock the work, add an ask instead of typing
  `blocked`.

## A board of boards

To show several efforts at once, make a board whose cards are the efforts.

- Give each card its effort's board in `refs`, as `board:` and the path from this
  board's folder. Its status, progress and open decisions then come from that board.
- An effort too small for its own board stays a plain card with its own `refs`.
- Leave decisions and cards on the board they belong to; don't copy them up.
- Set `pieces` only when the efforts fall into groups the user already names.
- `refresh` the boards it names first, then this one. It reads their files as they
  are.
- Put this board in each effort board's `links`, not its `refs`, to point back.

## Keep it current without being asked

Before you start work on an effort, look for a board linked from its plan or
notes. If there is one, update it in the same turn as the event:

| Event | Command |
|---|---|
| Opened, merged or abandoned a pull request; moved a ticket | `refresh` |
| Created a ticket or pull request for this effort | `add` a card or `set` its `refs`, then `refresh` |
| Found new work, or a new dependency | `add` it with `added`, or `set` `needs` |
| Need a decision from someone | `add` an ask, and put its id in the `needs` of what it blocks |
| Got the decision | `set BOARD.json ID status=answered answer="..."` |
| Joined or left the effort | `add` your row in `sessions` with its resume command, or `set` its `ended` date. Skip it if you are a subagent or don't know your session id |
| About to report status | `refresh`, then `summary`; report from that, not from memory |

- Change the file only through `board.py`. It locks the file, so several sessions
  can write, and it refuses bad data without writing anything.
- Pass on what `refresh` and `summary` report: tickets behind the work, work the
  board is missing, and states it had to guess.
- If `refresh` can't read something, the last known state stays and the card is
  marked. Say so and what would fix it, such as signing in. Don't type a status in
  its place, even on the user's word.

## Where it lives

- Keep the JSON and the page side by side in one folder that every session writes
  to, such as the project's notes. **Not in a code repository:** each worktree
  would get its own copy, and the files hold ticket titles and session commands.
  If no folder is clear, ask once; if nobody can answer, pick one outside the
  repository and say where.
- Link the board from the effort's plan or project note, where a new session
  starts. A board nothing links to doesn't get updated.
- Keep one board per effort; a board of boards doesn't replace them. If another
  page shows the same status, propose replacing it. Leave a page where people
  comment or sign off, and link to it.
- When the effort ends, ask whether to keep the board as a record or delete it.

A new board is done when `refresh` read every ref or you named the ones it
didn't, you have looked at the page in a browser or a screenshot (or said that
you couldn't), and the user knows where it is.
