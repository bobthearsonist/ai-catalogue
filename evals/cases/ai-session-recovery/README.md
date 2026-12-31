# AI session recovery evaluation

Every case is a question about AI coding sessions on one Mac: whether a session
is done, which have open work, or how to find sessions after a crash. The
checks read the verdict the agent reaches and the command it names. Status is
defined by session ids only: unfinished tasks in the client's task store, plus
whether an Obsidian summary names the session. Process state, shutdown events
and file mtimes never decide it. Two cases are negative controls: neither
asks for session status.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config ai-session-recovery-evals.json --suite ai-session-recovery
npx ai-evals run --config ai-session-recovery-evals.json --suite ai-session-recovery --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints.

Read triggering (`skill-trigger`, from the description) separately from
correctness (each case's own checks).
