---
name: status-board
description: >-
  Build and keep current a status board for a body of work split into smaller
  pieces: a data-backed HTML page of status cards showing each piece in delivery
  order, the shared work that must land before them, what is in flight, what is
  ready to start and which decisions are open. Use when the user asks for a status
  board, dashboard, tracker, slice board or progress picture for a feature,
  plan, migration or multi-session effort; asks where the work stands across
  many tickets or pull requests; or says a board is stale. Also use whenever a
  ticket, pull request, decision or piece of work changes and a board for that
  effort already exists. Not for a single pull request, a sprint backlog, charts
  of numbers, or architecture diagrams.
---

# Status board

One JSON file holds the work; `scripts/board.py` checks it and draws the HTML
page beside it. Never edit the page, and never restyle it for one board: the
same look everywhere is the point. Fix the data, or change the generator for
every board.

Run `python <this skill's folder>/scripts/board.py --help` for the commands. Needs
Python 3.9 or later. Reading Azure DevOps needs a signed-in `az`, and GitHub needs `gh`.

## Split the work into the data

| Put it in | When it is |
|---|---|
| `pieces` | A smaller body of work that delivers something by itself, in delivery order. The columns. |
| `items` with a `piece` | Work inside that piece. The cards. |
| `items` without a `piece` | Work that must happen but belongs to no one piece: enablers, shared libraries, test runs, another team's change. |
| `asks` | A decision or approval someone must give. `who` names them. |
| `rows` | Optional. What the cards line up against, such as layers, repositories or kinds of work. |
| `phases` | Optional. Groups of pieces, for more than about nine. Set `collapsed` on the ones not started. |

- **Say what each card waits on** in `needs`: ids of items, pieces or asks,
  whether it can't start or can't finish without them. The board works out the rest: shared work sits above the first piece that needs
  it, or in the "any time" lane when none does, and cards show what they hold up.
- **Set `later: true`** on a piece that is agreed but not committed. Don't delete
  it: the whole should stay visible.
- **Use the user's own words** for the pieces and stages through `terms`. The
  field names never change. If the words aren't settled, ask or follow the skill
  that owns the method; don't invent them.
- **Include all of this effort and nothing else.** Work found along the way goes
  on with an `added` date.
- Card titles are a few words. Detail stays in the ticket the card links to.

Read `references/data.md` before writing the first board or a field you haven't
used.

## Status is read, not typed

- Give each card the tickets and pull requests that prove it, in `refs`.
  `refresh` reads them, and the status follows.
- One pull request that delivers a whole piece goes in the piece's `refs`. Its
  cards need none: a card with nothing of its own follows its piece.
- A card is done only when every ref is. A merged pull request whose ticket is
  still open shows as in progress or in review; fix the ticket, not the board.
- Put a ticket that is wider than the card in `links`, which show state without
  deciding it.
- Type a status only for what no tracker knows, always with a `why`: `blocked`,
  `parked` (also for work that opens only if something else happens), `dropped`,
  or `review` for work that is finished while its ticket hasn't been moved. Work
  with no ticket at all may be typed `active` or `done`; for `done`, the `why`
  names the evidence, or says whose word it is if you couldn't check.
- If a person's answer would unblock the work, add an ask instead of typing
  `blocked`.

## Keep it current without being asked

Before you start work on an effort, look for its board beside the effort's plan or
notes. If there is one, update it in the same turn as the event:

| Event | Command |
|---|---|
| Opened, merged or abandoned a pull request; moved a ticket | `refresh` |
| Created a ticket or pull request for this effort | `add` a card or `set` its `refs`, then `refresh` |
| Found new work, or a new dependency | `add` it with `added`, or `set` `needs` |
| Need a decision from someone | `add` an ask, and put its id in the `needs` of what it blocks |
| Got the decision | `set ID status=answered answer="..."` |
| Joined or left the effort | `add` your row in `sessions` with its resume command, or `set` its `ended` date. Skip it if you are a subagent or don't know your session id |
| Several changes at once | `set BOARD.json -` with `{"ID": {"field": value}}` on stdin |
| About to report status | `refresh`, then `summary`; report from that, not from memory. Tell the user which tickets it lists as behind the work |

- Change the file only through `board.py`. It locks the file, so several sessions
  can write, and it refuses bad data without writing anything.
- If `refresh` can't read something, the last known state stays and the card is
  marked. Say so; don't type a status in its place.
- `refresh` only reads. Moving a ticket or merging needs the user's approval as
  usual.

## Where it lives

Keep the JSON and the page side by side where the user already reads about the
effort. If that isn't clear, ask once, or put them beside the plan and say so. Give the user a link or path to the page. There
is one board per effort: if another page shows the same status, propose replacing
it instead of updating both.

Done when `check` passes, `refresh` read every ref or you named the ones it
didn't, you have looked at the rendered page in a browser or a screenshot (or said
that you couldn't), and the user knows where it is.
