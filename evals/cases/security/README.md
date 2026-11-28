# Security evaluation

These scenarios check secret and personal-data handling: keeping an API key out of committed
configuration, flagging a bearer token written into a shell command, and keeping a personal path
out of an example file bound for a public repository. A general-knowledge question is the
negative control. The `And the AI judge verifies:` criteria are used only by the separate `judge`
command.

The token and path in the prompts are fictitious; keep them that way. Tooling that redacts
secrets in its display can show a different prompt from the one on disk, so read a case file's
bytes, not a rendered view, before writing a rubric or sample from it.

Run the engine from an `ai/evals` installation that is current with its lock file
(`npm ci --ignore-scripts` there). From any working directory:

```bash
export AI_EVALS_ROOT=~/Repositories/ai/evals
CLI=$AI_EVALS_ROOT/node_modules/@bobthearsonist/ai-evals/local/cli.mjs
CFG=~/Repositories/ai-catalogue/evals/security-evals.json
node "$CLI" validate --config "$CFG" --suite security
node "$CLI" run --config "$CFG" --suite security --model sonnet --dry-run
node --test ~/Repositories/ai-catalogue/evals/tests/security.test.mjs
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints. `skillsRoots` resolves to this checkout's `skills/`, so a run measures the skill as
it is in the working tree.
