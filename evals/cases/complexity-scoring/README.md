# Complexity scoring evaluation

These scenarios check that a model quantifies complexity with the skill's four-dimension rubric
(size, coupling, cohesion, testability) and a composite score out of 20: rating a large class with
several responsibilities, and comparing a module before and after a split without treating
smaller files as proof of improvement. A one-sentence definition of cyclomatic complexity is the
negative control. The `And the AI judge ...` criteria, including the freeform composite-score
criterion on `before-after`, are used only by the separate `judge` command.

Run the engine from an `ai/evals` installation that is current with its lock file
(`npm ci --ignore-scripts` there). From any working directory:

```bash
export AI_EVALS_ROOT=~/Repositories/ai/evals
CLI=$AI_EVALS_ROOT/node_modules/@bobthearsonist/ai-evals/local/cli.mjs
CFG=~/Repositories/ai-catalogue/evals/complexity-scoring-evals.json
node "$CLI" validate --config "$CFG" --suite complexity-scoring
node "$CLI" run --config "$CFG" --suite complexity-scoring --model sonnet --dry-run
node --test ~/Repositories/ai-catalogue/evals/tests/complexity-scoring.test.mjs
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints. `skillsRoots` resolves to this checkout's `skills/`, so a run measures the skill as
it is in the working tree.
