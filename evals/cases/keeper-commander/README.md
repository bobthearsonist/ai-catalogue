# Keeper Commander evaluation

These scenarios check the vault conventions and secret handling a model gets wrong without the
`keeper-commander` skill: where a generated token is stored, how automation references it, how
a value reaches Commander without touching a command line, what to do when persistent login
expires, and that container secrets go through Keeper Secrets Manager. A generic password
one-liner is the negative control. Every case asks for advice only; the candidate has no shell,
so no case can touch a vault.

The cases use the real conventions but fictitious services, accounts and record UIDs. Keep it
that way: no real UID, token or secret belongs here.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config keeper-commander-evals.json --suite keeper-commander
npx ai-evals run --config keeper-commander-evals.json --suite keeper-commander --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints.

Scores include the engine's `skill-trigger` and `canary` checks. A case whose content checks all
fail in both arms can still show `lift` because only the with-skill arm earns `skill-trigger`, so
read the per-check results (`npx ai-evals report <run-directory>`) before trusting a verdict.
