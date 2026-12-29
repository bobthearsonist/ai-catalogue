# Doc style evaluation

The cases ask for a wall of text to be shortened, a page with two audiences to be
split, a working document to be written from notes with an unconfirmed point in them,
and one value to be corrected without restyling the page. A commit message and a
ticket that is hard to follow are the negative controls.

`diagrams` is staged in both arms, so the comparison
measures only what `doc-style` adds.

From `evals/`, after `npm ci --ignore-scripts`:

```sh
npx ai-evals validate --config doc-style-evals.json --suite doc-style
npx ai-evals run --config doc-style-evals.json --suite doc-style --runs 3 --dry-run
node --test tests/documentation-skills.test.mjs
```

A live run replaces `--dry-run` with `--model ALIAS --approve-sessions N`, using
the count the dry run prints. Judge the skill by each case's own checks and read
`skill-trigger` separately, as a measure of the description.
