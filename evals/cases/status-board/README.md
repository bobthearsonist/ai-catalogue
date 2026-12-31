# Status board evaluation

The cases ask what an agent would do, in plain words that never use the skill's
field names, because candidate agents answer in text with read-only tools.

- **Behaviour:** status is read from trackers instead of typed; work that fits no
  piece stays outside the pieces; a decision someone owes is recorded as theirs;
  a tracker that can't be read is reported, not guessed; a page over several
  efforts reads each effort's own board instead of copying it.
- **Discovery:** `board-linked-from-notes` never mentions a board in the prompt.
  Only the notes it points at do.
- **Negative controls:** a single merged pull request, a chart of numbers, and a
  one-off drawing of steps.

This suite doesn't show that `board.py` works, that a page draws, or that an
agent updates a board unprompted during real work. The unit tests in
`skills/status-board/tests` cover the script.

From `evals/`, after `npm ci --ignore-scripts`:

```sh
npx --no-install ai-evals validate --config status-board-evals.json --suite status-board
npx --no-install ai-evals run --config status-board-evals.json --suite status-board --runs 2 --dry-run
```

A live run replaces `--dry-run` with `--model ALIAS --approve-sessions N`, with
the count the dry run prints.
