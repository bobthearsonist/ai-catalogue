# Repo README evaluation

The cases ask for a new README from notes that mix in a roadmap and internals, a
README for a one-file tool, and advice on an overgrown one. A changelog is the
negative control.

`doc-style`, `persistent-docs` and `architecture-docs` are staged in both arms, so the comparison
measures only what `repo-readme` adds.

From `evals/`, after `npm ci --ignore-scripts`:

```sh
npx ai-evals validate --config repo-readme-evals.json --suite repo-readme
npx ai-evals run --config repo-readme-evals.json --suite repo-readme --runs 3 --dry-run
node --test tests/documentation-skills.test.mjs
```

A live run replaces `--dry-run` with `--model ALIAS --approve-sessions N`, using
the count the dry run prints. Judge the skill by each case's own checks and read
`skill-trigger` separately, as a measure of the description.
