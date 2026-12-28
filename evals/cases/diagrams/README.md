# Diagrams evaluation

Each prompt describes a situation and leaves the type of drawing open. The cases
cover where data goes, a life cycle, what a change touches, how behaviour differs,
and which work can run side by side. Two guards check that a small edit keeps an
approved layout and that scores stay a table. A commit message is the negative
control.

The checks grade the choice of drawing and what it says in words. To grade the
drawings themselves, run the skill's own checker over the saved answers.

From `evals/`, after `npm ci --ignore-scripts`:

```sh
npx ai-evals validate --config diagrams-evals.json --suite diagrams
npx ai-evals run --config diagrams-evals.json --suite diagrams --runs 3 --dry-run
node --test tests/documentation-skills.test.mjs
```
