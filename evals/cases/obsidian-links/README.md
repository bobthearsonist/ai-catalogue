# Obsidian links evaluation

These scenarios check the links to vault files in chat: the vault from the machine's config, the
percent-encoding, the second link for phones, and no guess when the vault is unknown. An ordinary
web link is the negative control. The vaults in `fixtures/` are invented.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config obsidian-links-evals.json --suite obsidian-links
npx ai-evals run --config obsidian-links-evals.json --suite obsidian-links --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints.
