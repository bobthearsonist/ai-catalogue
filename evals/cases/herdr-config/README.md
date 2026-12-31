# Herdr config evaluation

These scenarios check that a change to Herdr reaches every machine: it goes into the dotfiles
repository, a built-in mod is copied before it is edited, and a test doesn't disturb the running
app. Using Herdr as it is makes the negative control. The paths are invented.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config herdr-config-evals.json --suite herdr-config
npx ai-evals run --config herdr-config-evals.json --suite herdr-config --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints.
