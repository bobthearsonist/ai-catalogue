# Architecture docs evaluation

The cases cover a system that needs the whole set of documents, a change that
makes only some of them wrong, a planned change, a finished design moving into
the docs, a built design whose plan still has an open step, an as-built page
written from code, a system with several building blocks, a block inside another
one, a page that already follows arc42, a change that needs no docs edit, a
missing guard between two parts, and an unattended run with a fact nobody can
confirm. A documentation comment on one method is the negative control.

`diagrams`, `doc-style` and `persistent-docs` are staged in both arms, so the
comparison measures only what `architecture-docs` adds. `plan-docs` and
`decision-records` are not installed, so every run also proves that it works without
them.

From `evals/`, after `npm ci --ignore-scripts`:

```sh
npx ai-evals validate --config architecture-docs-evals.json --suite architecture-docs
npx ai-evals run --config architecture-docs-evals.json --suite architecture-docs --runs 3 --dry-run
node --test tests/documentation-skills.test.mjs
```

A live run replaces `--dry-run` with `--model ALIAS --approve-sessions N`, using
the count the dry run prints. Judge the skill by each case's own checks and read
`skill-trigger` separately, as a measure of the description.
