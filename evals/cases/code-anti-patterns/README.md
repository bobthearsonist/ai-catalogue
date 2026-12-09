# Code anti-patterns evaluation

These scenarios check that a model names a design smell from its symptoms and recommends a fix
that addresses it: a god object split by responsibility, and shotgun surgery from a change that
touches many files. A string-reversal request is the negative control. `god-object` is a guard
case: a strong baseline also names that smell, so expect no lift there; it catches regressions.
Its `And the AI judge verifies:` criteria are used only by the separate `judge` command.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config code-anti-patterns-evals.json --suite code-anti-patterns
npx ai-evals run --config code-anti-patterns-evals.json --suite code-anti-patterns --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints. `skillsRoots` resolves to this checkout's
`plugins/design-patterns/skills/`, so a run measures the packaged skill as it is
in the working tree.
