# Board data

Fields of the JSON file. Unknown fields are refused, and every `id` is unique
across the whole file. Keep ids short: they are printed on cards.

## Board

| Field | Meaning |
|---|---|
| `title`, `goal` | The effort, and what is true when it is finished |
| `links` | Refs or URLs shown under the title |
| `terms` | Words to show instead of the defaults, below |
| `sources` | How to read trackers, below |
| `stale_after_hours` | When the page warns that states are old. Default 24 |

Set these with `board.py set BOARD.json board field=value`. `read`, `read_at` and
`changed` are written by the tool.

## Rows of data

| Section | Required | Optional |
|---|---|---|
| `pieces` | `id`, `name` | `note`, `phase` (required once `phases` exist), `later`, `needs`, `refs`, `links`, `status`, `why` |
| `items` | `id`, `title` | `piece`, `row`, `needs`, `refs`, `links`, `status`, `why`, `size`, `note`, `added` (date) |
| `asks` | `id`, `question` | `who`, `status` (`open` or `answered`), `answer`, `links`, `since` (date) |
| `rows` | `id`, `name` | `note` |
| `phases` | `id`, `name` | `collapsed` |
| `sessions` | `id`, `name` | `harness`, `resume` (command), `on` (ids), `note`, `ended` (date) |

Order in the file is the order on the page, so `pieces` are in delivery order.

## Refs

| Ref | Reads |
|---|---|
| `ado:wi/123` | An Azure DevOps work item |
| `ado:pr/123` | An Azure DevOps pull request |
| `gh:owner/repo#12` | A GitHub issue or pull request |

```json
"sources": {
  "ado": {
    "org": "https://dev.azure.com/example",
    "project": "Shop",
    "states": {"Ready for QA": "review"}
  }
}
```

`states` gives a meaning (`todo`, `active`, `review`, `done` or `dropped`) to work
item states the tool doesn't know. `refresh` names any that are missing. Ask what
an unfamiliar state means before you map it.

## Status

| Status | From refs | Typed |
|---|---|---|
| `todo` | Nothing started | Default when there are no refs |
| `active` | A draft, or work part-way | No refs only |
| `review` | In review, or finished and awaiting acceptance | With refs, only for work that is finished while its ticket wasn't moved, with `why`. Gives way when the refs are all done |
| `done` | Every ref finished | No refs only, with `why` |
| `blocked` | Never | With `why`. Gives way when the refs are all done |
| `parked`, `dropped` | `dropped` when its ticket was removed | With `why` |
| not read | A ref has never been read | Never |

A piece's status comes from its items and its own refs, except a typed `blocked`,
`parked` or `dropped`.

## Terms

These are the defaults. Set only the ones that should read differently.

```json
"terms": {
  "whole": "The whole", "pieces": "pieces", "items": "items",
  "before": "Before the pieces", "anytime": "Any time", "later": "later",
  "needs_you": "Decisions needed", "moving": "In flight or blocked", "ready": "Ready to start",
  "sessions": "Sessions", "other_row": "other",
  "status": {
    "todo": "to do", "active": "in progress", "review": "in review", "done": "done",
    "blocked": "blocked", "parked": "parked", "dropped": "dropped", "unknown": "not read"
  }
}
```

`before` follows `pieces` unless you set it.

## Example

```bash
B=checkout/board.json
python scripts/board.py init $B --title "Checkout rewrite" --goal "Every checkout page uses the new payments service"
python scripts/board.py set  $B board 'sources={"ado":{"org":"https://dev.azure.com/example","project":"Shop"}}'
python scripts/board.py add  $B pieces '[{"id":"P1","name":"Cart"},{"id":"P2","name":"Payment"}]'
python scripts/board.py add  $B asks '{"id":"Q1","who":"Sam","question":"Which provider goes first?"}'
python scripts/board.py add  $B items '[
  {"id":"LIB","title":"Shared payments client","refs":["ado:pr/101"]},
  {"id":"CART","title":"Totals from the service","piece":"P1","needs":["LIB"],"refs":["ado:wi/55"]},
  {"id":"FORM","title":"Card form","piece":"P2","needs":["LIB","Q1"]},
  {"id":"LOGS","title":"Delete the old log tables"}]'
python scripts/board.py refresh $B
```

`LIB` is drawn above Cart, the first piece that needs it. `LOGS` goes in the "any
time" lane. `FORM` waits on Sam.
