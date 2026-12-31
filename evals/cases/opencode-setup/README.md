# Opencode setup evaluation

These scenarios check the settings that fail without a message: the order of permission rules, an
agent file that overrides the global rules, an agent that should delegate, rules written for another
version, and the shell on Windows.
A question about another tool is the negative control.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config opencode-setup-evals.json --suite opencode-setup
npx ai-evals run --config opencode-setup-evals.json --suite opencode-setup --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints.
