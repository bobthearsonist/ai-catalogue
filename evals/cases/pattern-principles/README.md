# Pattern principles evaluation

These scenarios check that a model gates design patterns on demonstrated pain: it splits a plan
to introduce several patterns across every service into smaller, separately justified changes,
and advises against adding Strategy, a factory and a registry to code that works. Explaining the
Observer pattern is the negative control. The `And the AI judge verifies:` criteria are used only
by the separate `judge` command.

Run the engine from an `ai/evals` installation that is current with its lock file
(`npm ci --ignore-scripts` there). From any working directory:

```bash
export AI_EVALS_ROOT=~/Repositories/ai/evals
CLI=$AI_EVALS_ROOT/node_modules/@bobthearsonist/ai-evals/local/cli.mjs
CFG=~/Repositories/ai-catalogue/evals/pattern-principles-evals.json
node "$CLI" validate --config "$CFG" --suite pattern-principles
node "$CLI" run --config "$CFG" --suite pattern-principles --model sonnet --dry-run
node --test ~/Repositories/ai-catalogue/evals/tests/pattern-principles.test.mjs
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints. `skillsRoots` resolves to this checkout's `skills/`, so a run measures the skill as
it is in the working tree.
