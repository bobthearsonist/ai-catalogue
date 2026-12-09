# Complexity scoring evaluation

These scenarios check that a model quantifies complexity with the skill's four-dimension rubric
(size, coupling, cohesion, testability) and a composite score out of 20: rating a large class with
several responsibilities, and comparing a module before and after a split without treating
smaller files as proof of improvement. A one-sentence definition of cyclomatic complexity is the
negative control. The `And the AI judge ...` criteria, including the freeform composite-score
criterion on `before-after`, are used only by the separate `judge` command.

Install the pinned engine and run the suite from `evals/`:

```bash
cd evals
npm ci --ignore-scripts
npx ai-evals validate --config complexity-scoring-evals.json --suite complexity-scoring
npx ai-evals run --config complexity-scoring-evals.json --suite complexity-scoring --dry-run
```

A live run replaces `--dry-run` with `--approve-sessions N`, where N is the planned count the dry
run prints. `skillsRoots` resolves to this checkout's
`plugins/design-patterns/skills/`, so a run measures the packaged skill as it is
in the working tree.
