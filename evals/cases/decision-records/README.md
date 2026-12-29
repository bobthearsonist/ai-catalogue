# Decision records evaluation

Every case is about one invented system, acme-clinic, where patients book
appointments. The cases cover meeting notes in which only one choice is worth a
record, an accepted decision that changes, a costly choice that nobody can explain,
and a repository whose pipeline already keeps what it has settled. A question about
a choice that is still open is the negative control.

The pipeline case stages the repository in `fixtures/acme-clinic`. The prompt asks for
a decision record and doesn't mention the pipeline, whose file has another name, so
the agent has to look for it.

No other skill is staged, so every run also proves that `decision-records` works
alone.

From `evals/`, after `npm ci --ignore-scripts`:

```sh
npx ai-evals validate --config decision-records-evals.json --suite decision-records
npx ai-evals run --config decision-records-evals.json --suite decision-records --runs 3 --dry-run
node --test tests/documentation-skills.test.mjs
```

A live run replaces `--dry-run` with `--model ALIAS --approve-sessions N`, using
the count the dry run prints. Judge the skill by each case's own checks and read
`skill-trigger` separately, as a measure of the description.
