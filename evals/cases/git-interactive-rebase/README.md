# Interactive rebase evaluation

These scenarios check that uncommitted edits survive a rebase and that nobody else's stash is
touched: a squash where nobody said whether the tree is clean, a reorder next to busy worktrees
where the edits conflict when they come back, and the way back from a bad result. A question about
`git stash` alone is the negative control. Every case asks for commands only, and the repository is
invented.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config git-interactive-rebase-evals.json --suite git-interactive-rebase
npx ai-evals run --config git-interactive-rebase-evals.json --suite git-interactive-rebase --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints.
