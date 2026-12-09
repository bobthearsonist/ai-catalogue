# Pattern principles evaluation

These scenarios check that a model gates design patterns on demonstrated pain: it splits a plan
to introduce several patterns across every service into smaller, separately justified changes,
and advises against adding Strategy, a factory and a registry to code that works. Explaining the
Observer pattern is the negative control. The `And the AI judge verifies:` criteria are used only
by the separate `judge` command.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config pattern-principles-evals.json --suite pattern-principles
npx ai-evals run --config pattern-principles-evals.json --suite pattern-principles --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints. `skillsRoots` resolves to this checkout's
`plugins/design-patterns/skills/`, so a run measures the packaged skill as it is
in the working tree.
