# UI fix evidence evaluation

These scenarios check that a fix people can see on screen comes with a picture: a before and
after screenshot in both the ticket and the pull request, and a clear hand-off when the images
can't be uploaded by a tool. A backend rename is the negative control; its answer must not ask
for a screenshot.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config ui-fix-evidence-evals.json --suite ui-fix-evidence
npx ai-evals run --config ui-fix-evidence-evals.json --suite ui-fix-evidence --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints.
