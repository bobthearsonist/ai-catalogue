# Security evaluation

These scenarios check secret and personal-data handling: keeping an API key out of committed
configuration, keeping a database password out of a compose file, flagging a bearer token written
into a shell command, and keeping a personal path out of an example file bound for a public
repository. A general-knowledge question is the
negative control. The `And the AI judge verifies:` criteria are used only by the separate `judge`
command.

The token, password and path in the prompts are fictitious; keep them that way. Tooling that redacts
secrets in its display can show a different prompt from the one on disk, so read a case file's
bytes, not a rendered view, before writing a rubric or sample from it.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config security-evals.json --suite security
npx ai-evals run --config security-evals.json --suite security --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints.
