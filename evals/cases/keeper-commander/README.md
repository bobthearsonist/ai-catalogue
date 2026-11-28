# Keeper Commander evaluation

These scenarios check the vault conventions and secret handling a model gets wrong without the
`keeper-commander` skill: where a generated token is stored, how automation references it, how
a value reaches Commander without touching a command line, what to do when persistent login
expires, and that container secrets go through Keeper Secrets Manager. A generic password
one-liner is the negative control. Every case asks for advice only; the candidate has no shell,
so no case can touch a vault.

The cases use the real conventions but fictitious services, accounts and record UIDs. Keep it
that way: no real UID, token or secret belongs here.

Run the engine from an `ai/evals` installation that is current with its lock file
(`npm ci --ignore-scripts` there). From any working directory:

```bash
export AI_EVALS_ROOT=~/Repositories/ai/evals
CLI=$AI_EVALS_ROOT/node_modules/@bobthearsonist/ai-evals/local/cli.mjs
CFG=~/Repositories/skills/evals/keeper-commander-evals.json
node "$CLI" validate --config "$CFG" --suite keeper-commander
node "$CLI" run --config "$CFG" --suite keeper-commander --model sonnet --runs 2 --dry-run
node --test ~/Repositories/skills/evals/tests/keeper-commander.test.mjs
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints. `skillsRoots` resolves to this checkout's `skills/`, so a run measures the skill as
it is in the working tree. To measure another version, pass `--skill-root` with that version's
`skills` directory.

Scores include the engine's `skill-trigger` and `canary` checks. A case whose content checks all
fail in both arms can still show `lift` because only the with-skill arm earns `skill-trigger`, so
read the per-check results (`node "$CLI" report <run-directory>`) before trusting a verdict.
