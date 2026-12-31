# Plan docs evaluation

Every case is set in one small repository, acme-cli, and asks the agent to
make or change files for a goal that takes several pull requests, then to reply
with only those file operations. The checks read where the plan goes, how it
changes as the work moves, and what happens when the goal finishes or is
dropped: one plan per goal under `plans/`, edited in place, never holding
findings, and deleted by the pull request that finishes the goal once its
durable facts are in the persistent docs. One case checks that a plan which
changes the design opens with drawings: what changes, and the flow today and
after. Another lands a step, so a part has to move from the plan's drawing to the
docs' drawing in one change. One has a single change that other machines must act
on before they update, in a public repository, so the plan has to tell them without
naming them. A one-line typo fix is the negative control: it needs no plan.

The skills in `skillDependencies` are staged in both
arms; ablation removes only `plan-docs`.

Commands run from the repository root. The shared engine comes from the
sibling `ai/evals` installation (`npm ci --ignore-scripts` there) unless
`AI_EVALS_ROOT` names another one:

```sh
export AI_EVALS_ROOT="${AI_EVALS_ROOT:-../ai/evals}"
ENGINE="$AI_EVALS_ROOT/node_modules/@bobthearsonist/ai-evals/local/cli.mjs"
node "$ENGINE" validate --config evals/plan-docs-evals.json --suite plan-docs
node "$ENGINE" run --config evals/plan-docs-evals.json --suite plan-docs --runs 2 --dry-run
node --test evals/tests/documentation-skills.test.mjs
```

A live run adds `--model ALIAS --approve-sessions N` with the count the dry run
prints; the engine's README covers model aliases and sign-in.

## Reading results

The engine adds a `skill-trigger` check to with-arm runs of positive cases and
a `canary` check to every run. Judge the skill by each case's own checks, which
`report RUN_DIR --json` lists per run, and read `skill-trigger` separately as a
measure of the description.
