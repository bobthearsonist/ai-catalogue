# Code anti-patterns evaluation

These scenarios check that a model names a design smell from its symptoms and recommends a fix
that addresses it: a god object split by responsibility, and shotgun surgery from a change that
touches many files. A string-reversal request is the negative control. `god-object` is a guard
case: a strong baseline also names that smell, so expect no lift there; it catches regressions.
Its `And the AI judge verifies:` criteria are used only by the separate `judge` command.

Run the engine from an `ai/evals` installation that is current with its lock file
(`npm ci --ignore-scripts` there). From any working directory:

```bash
export AI_EVALS_ROOT=~/Repositories/ai/evals
CLI=$AI_EVALS_ROOT/node_modules/@bobthearsonist/ai-evals/local/cli.mjs
CFG=~/Repositories/ai-catalogue/evals/code-anti-patterns-evals.json
node "$CLI" validate --config "$CFG" --suite code-anti-patterns
node "$CLI" run --config "$CFG" --suite code-anti-patterns --model sonnet --dry-run
node --test ~/Repositories/ai-catalogue/evals/tests/code-anti-patterns.test.mjs
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints. `skillsRoots` resolves to this checkout's `skills/`, so a run measures the skill as
it is in the working tree.
