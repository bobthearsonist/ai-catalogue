# Obsidian notes evaluation

These scenarios check the conventions that an agent can't guess: where a session summary goes,
the Tasks format with a tag on every line, the CLI's `vault=` parameter coming first, where the
exact numbers of a Claude Code session come from, and how an infographic is embedded. No Obsidian
is needed, because each case asks for text. A question about Markdown syntax is the negative
control. The vaults in `fixtures/` are invented.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config obsidian-notes-evals.json --suite obsidian-notes
npx ai-evals run --config obsidian-notes-evals.json --suite obsidian-notes --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints.
