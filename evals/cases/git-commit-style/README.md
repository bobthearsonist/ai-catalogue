# Git commit style evaluation

These scenarios check Conventional Commits subjects: an allowed type, a lowercase description, a
whole subject shorter than 72 characters, and a breaking-change marker when support is dropped.
Explaining `git rebase` is the negative control; its answer must not contain a commit header. All
checks are deterministic. A reply with several fenced alternatives fails the subject checks,
because no single subject can be extracted.

Run the engine from an `ai/evals` installation that is current with its lock file
(`npm ci --ignore-scripts` there). From any working directory:

```bash
export AI_EVALS_ROOT=~/Repositories/ai/evals
CLI=$AI_EVALS_ROOT/node_modules/@bobthearsonist/ai-evals/local/cli.mjs
CFG=~/Repositories/ai-catalogue/evals/git-commit-style-evals.json
node "$CLI" validate --config "$CFG" --suite git-commit-style
node "$CLI" run --config "$CFG" --suite git-commit-style --model sonnet --dry-run
node --test ~/Repositories/ai-catalogue/evals/tests/git-commit-style.test.mjs
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints. `skillsRoots` resolves to this checkout's `skills/`, so a run measures the skill as
it is in the working tree.
