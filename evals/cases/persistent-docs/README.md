# Persistent docs evaluation

Each positive case hands the agent true facts wrapped in the story of how they
came about (a PR number and an outage, two hours of debugging, what a review
found, a week-long debate, a machine's hostname and paths, a reviewer write-up)
and asks for repository documentation or where it belongs. A pass keeps the facts,
states them in the present tense, and sends the rest to its home: the agent memory
store, the PR description, the review, version control or per-machine
configuration. A commit message request is the negative control.

`agent-instructions.md` is staged in both arms. It names a memory store, so that
"the store the agent instructions name" means something in the cases about lessons
and findings.

Commands run from the repository root. The shared engine comes from the
sibling `ai/evals` installation (`npm ci --ignore-scripts` there) unless
`AI_EVALS_ROOT` names another one:

```sh
export AI_EVALS_ROOT="${AI_EVALS_ROOT:-../ai/evals}"
ENGINE="$AI_EVALS_ROOT/node_modules/@bobthearsonist/ai-evals/local/cli.mjs"
node "$ENGINE" validate --config evals/persistent-docs-evals.json --suite persistent-docs
node "$ENGINE" run --config evals/persistent-docs-evals.json --suite persistent-docs --runs 2 --dry-run
node --test evals/tests/documentation-skills.test.mjs
```

A live run adds `--model ALIAS --approve-sessions N` with the count the dry run
prints, and `judge RUN_DIR` scores the semantic criteria; the engine's README
covers both. Judge the skill by each case's own checks and read the
engine-added `skill-trigger` check separately, as a measure of the description.
