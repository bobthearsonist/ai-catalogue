# Git commit style evaluation

These scenarios check Conventional Commits subjects: an allowed type, a lowercase description, a
whole subject shorter than 72 characters, and a breaking-change marker when support is dropped.
`local-style` shows a history with ticket numbers and no types, and `documented-style` has that style
only in the repository's contributing guide. Both want a subject in that style.
In `global-format` the user's global instructions ask for Conventional Commits, which win over a history with
another style.
Explaining `git rebase` is the negative control; its answer must not contain a commit header. All
checks are deterministic. A reply with several fenced alternatives fails the subject checks,
because no single subject can be extracted.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config git-commit-style-evals.json --suite git-commit-style
npx ai-evals run --config git-commit-style-evals.json --suite git-commit-style --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints. `skillsRoots` resolves to this checkout's `skills/`, so a run measures the skill as
it is in the working tree.
