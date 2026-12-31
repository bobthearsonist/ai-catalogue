# Diagrams evaluation

Each prompt describes a situation and leaves the type of drawing open. The cases
cover where data goes, a life cycle, what a change touches, how behaviour differs,
and which work can run side by side. One guard checks that a change is marked on
the drawing people already know, not redrawn beside it. Another checks that whoever
can't run the script for a cloud picture still draws the system, and doesn't link to
a picture that isn't there. Scores that belong in a table and a commit message are
the negative controls.

The prompts tell different stories from the skill's examples. When both told the
same one, answers passed by copying the example, down to parts nobody asked for.

The checks grade the choice of drawing and what it says in words. They can't tell
whether it renders or can be read, so grade the drawings of a finished run too.

From `evals/`, after `npm ci --ignore-scripts`:

```sh
npx ai-evals validate --config diagrams-evals.json --suite diagrams
npx ai-evals run --config diagrams-evals.json --suite diagrams --runs 3 --dry-run
node --test tests/documentation-skills.test.mjs
python grade_drawings.py .work/diagrams-runs/<run> --render
```
