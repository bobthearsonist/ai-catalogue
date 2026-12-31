# Work tracking evaluation

These scenarios check that a ticket isn't given a second copy of what its tracker already links, and
that a number is still written down when the link is missing or wrong. A commit message and a
handoff that names no build are the negative controls. The tickets are invented.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config work-tracking-evals.json --suite work-tracking
npx ai-evals run --config work-tracking-evals.json --suite work-tracking --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints.
