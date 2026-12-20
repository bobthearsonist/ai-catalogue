# AI session recovery evaluation

Every case is a question about AI coding sessions on one Mac: whether a session
is done, which have open work, or how to find sessions after a crash. The
checks read the verdict the agent reaches and the command it names. Status is
defined by session ids only: unfinished tasks in the client's task store, plus
whether an Obsidian summary names the session. Process state, shutdown events
and file mtimes never decide it. Two cases are negative controls: neither
asks for session status.

Commands run from the repository root; the engine comes from the sibling
`ai/evals` install unless `AI_EVALS_ROOT` names another:

```sh
export AI_EVALS_ROOT="${AI_EVALS_ROOT:-../ai/evals}"
ENGINE="$AI_EVALS_ROOT/node_modules/@bobthearsonist/ai-evals/local/cli.mjs"
node "$ENGINE" validate --config evals/ai-session-recovery-evals.json --suite ai-session-recovery
node "$ENGINE" run --config evals/ai-session-recovery-evals.json --suite ai-session-recovery --runs 2 --dry-run
node --test evals/tests/ai-session-recovery.test.mjs
```

Read triggering (`skill-trigger`, from the description) separately from
correctness (each case's own checks).
