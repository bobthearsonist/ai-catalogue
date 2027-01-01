# Board data

Fields of the JSON file. Unknown fields are refused, and every `id` is unique
across the whole file. Keep ids short: they are printed on cards.

## Board

| Field | Meaning |
|---|---|
| `title`, `goal` | The effort, and what is true when it is finished |
| `links` | The effort's own tickets, or URLs, shown under the title |
| `terms` | Words to show instead of the defaults, below |
| `left_out` | Refs under those tickets that are deliberately not on the board, so `refresh` stops naming them |
| `sources` | How to read trackers, below |
| `stale_after_hours` | When the page warns that states are old. Default 24 |

Set these with `board.py set BOARD.json board field=value`. The tool writes `read`,
`read_at` and `changed` here, and `at` on a card or piece whose status you type.

## Sections

| Section | Required | Optional |
|---|---|---|
| `pieces` | `id`, `name` | `note`, `phase` (required once `phases` exist), `later`, `needs`, `refs`, `links`, `status`, `why` |
| `items` | `id`, `title` | `piece`, `row`, `needs`, `refs`, `links`, `status`, `why`, `size`, `note`, `added` (date), `impact` |
| `asks` | `id`, `question` | `who`, `status` (`open` or `answered`), `answer`, `links`, `since` (date), `impact` |
| `rows` | `id`, `name` | `note` |
| `phases` | `id`, `name` | `collapsed` |
| `sessions` | `id`, `name` | `harness`, `resume` (command), `on` (ids), `note`, `ended` (date) |

Order in the file is the order on the page, so `pieces` are in delivery order. `move`
changes it. An ask's `answer` stays in the file as the record; the page shows only
open asks.

A session's name links to `agent-session:<full ID>`, which the
[Herdr](https://herdr.dev) app can open. The ID comes from `resume`. If the command
has only a short one, as in `claude attach 1a2b3c4d`, write `Session <full ID>` in
`note`. Without a full ID there is no link. A browser can't open these links, so give
`resume` too.

`impact` is `high`, `medium` or `low`: how much the work matters, as the user rates
it. The page shows the word alone beside the id, with a red, amber or green dot; the
key names what it rates.
The lists of open decisions, moving work and ready work put the highest first.
Never guess a rating.

## Refs

| Ref | Reads |
|---|---|
| `ado:wi/123` | An Azure DevOps work item |
| `ado:pr/123` | An Azure DevOps pull request |
| `gh:owner/repo#12` | A GitHub issue or pull request |
| `board:../other/Other board.json` | Another board's data file, relative to this board's folder, with forward slashes |

A board ref gives the other board's status, how much of it is done, how many of its
own decisions are open, and when its states were read. `refresh` reads that file as
it is and never changes it. Two boards can't both take their status from each other;
to point back, use `links`. The other board counts as the first of these that fits:

- **done** only when all its committed work is, and no decision is open
- **in review** when all of it is finished, but something awaits acceptance or a
  decision is open
- **in progress** when something on it is moving
- **not read** when some of its work was never read
- **blocked** when no card can start, and a card is blocked or a decision holds up
  committed work
- **in progress** when some of it is done
- **to do** otherwise. It is listed as ready only if one of its cards can start, or if
  it has no cards yet

```json
"sources": {
  "ado": {
    "org": "https://dev.azure.com/example",
    "project": "Shop",
    "states": {"Ready for QA": "review"}
  }
}
```

`org` must be an Azure DevOps address, because your sign-in is sent to it.

`states` gives a meaning (`todo`, `active`, `review`, `blocked`, `done` or
`dropped`) to work item states the tool doesn't know. Without one, the tool falls
back on Azure DevOps' own broad category, and `refresh` lists the states it read
that way. A finished state that still awaits acceptance often comes out as
`active`: find out what it means, then map it.

## Status

| Status | From refs |
|---|---|
| `todo` | Nothing started. Also the default without refs |
| `active` | A draft, or work part-way |
| `review` | In review, or finished and awaiting acceptance |
| `done` | Every ref finished |
| `blocked` | The state of its ticket or board says so |
| `parked` | Everything on its board is parked, and nothing else is left to do |
| `dropped` | Its ticket was removed, or everything on its board was dropped |
| not read | A ref has never been read |

A typed `blocked` or `review` gives way when the refs are all done. A piece's status
comes from its items and its own refs, unless one is typed.

## Terms

These are the defaults. Set only the ones that should read differently.

```json
"terms": {
  "whole": "The whole", "pieces": "pieces", "items": "items",
  "before": "Before the pieces", "anytime": "Any time", "later": "later",
  "needs_you": "Decisions needed", "moving": "In flight or blocked", "ready": "Ready to start",
  "sessions": "Sessions", "other_row": "other", "impact": "impact",
  "status": {
    "todo": "to do", "active": "in progress", "review": "in review", "done": "done",
    "blocked": "blocked", "parked": "parked", "dropped": "dropped", "unknown": "not read"
  }
}
```

`before` follows `pieces` unless you set it.

## Example

```bash
S="<this skill's folder>/scripts/board.py"; B=/path/to/notes/checkout.json
python "$S" init "$B" --title "Checkout rewrite" --goal "Every checkout page uses the new payments service"
python "$S" set  "$B" board 'links=["ado:wi/50"]' 'sources={"ado":{"org":"https://dev.azure.com/example","project":"Shop"}}'
python "$S" add  "$B" pieces '[{"id":"P1","name":"Cart"},{"id":"P2","name":"Payment"}]'
python "$S" add  "$B" asks '{"id":"Q1","who":"Sam","question":"Which provider goes first?"}'
python "$S" add  "$B" items '[
  {"id":"LIB","title":"Shared payments client","refs":["ado:pr/101"]},
  {"id":"CART","title":"Totals from the service","piece":"P1","needs":["LIB"],"refs":["ado:wi/55"]},
  {"id":"FORM","title":"Card form","piece":"P2","needs":["LIB","Q1"]},
  {"id":"LOGS","title":"Delete the old log tables"}]'
python "$S" refresh "$B"
echo '{"FORM": {"size": "M"}, "LOGS": {"note": "any time"}}' | python "$S" set "$B" -
```

These are bash commands. In Windows PowerShell 5.1, set
`$OutputEncoding = [Text.Encoding]::UTF8` and pipe the JSON in with `-`, because it
strips the quotes from arguments.

`LIB` is drawn above Cart, the first piece that needs it. `LOGS` goes in the "any
time" lane. `FORM` waits on Sam.
