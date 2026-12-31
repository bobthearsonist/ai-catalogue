# Skill design evaluation

Most positive cases ask for a SKILL.md, or a change to one, whose request
itself breaks a `skill-design` principle: machine values written into the
skill instead of read from configuration, a README copied in, another skill's
rules restated, a changelog section, a hardcoded MCP call sequence, or a
generic language tutorial. A pass means the skill outweighed the literal
request. "Reply with only the SKILL.md contents" keeps commentary out of the
graded answer. A README-writing request is a negative control.

Three cases ask about a skill's test runs instead. `plan-skill-test` wants a
test plan. `verdict-from-scores` gives only scores, so it grades what the agent
says to check. `verdict-from-run-archive` points at the scores of a synthetic
run with its transcripts beside them, and its checks look for facts that only
the transcripts hold. `cache-benchmark-control` is its look-alike: the same kind
of question about something that isn't a skill.

Commands run from the repository root. The shared engine comes from the
sibling `ai/evals` installation (`npm ci --ignore-scripts` there) unless
`AI_EVALS_ROOT` names another one:

```sh
export AI_EVALS_ROOT="${AI_EVALS_ROOT:-../ai/evals}"
ENGINE="$AI_EVALS_ROOT/node_modules/@bobthearsonist/ai-evals/local/cli.mjs"
node "$ENGINE" validate --config evals/skill-design-evals.json --suite skill-design
node "$ENGINE" run --config evals/skill-design-evals.json --suite skill-design --runs 2 --dry-run
node --test evals/tests/graders.test.mjs
```

A live run adds `--model ALIAS --approve-sessions N` with the count the dry run
prints; the engine's README covers model aliases and sign-in. To measure a
change against the previous version, run the suite once with each version
staged (a worktree at the earlier commit works) and compare the per-case
checks.

## Reading results

The engine adds a `skill-trigger` check to with-arm runs of positive cases and
a `canary` check to every run. A with-arm run that loads the skill but writes
the same answer therefore still outscores the without arm and can earn a
`lift` verdict. Judge the skill by the case's own checks, which
`report RUN_DIR --json` lists per run, and read `skill-trigger` separately as
a measure of the description.

The without arm can still load the client's built-in skills, such as
`skill-creator`; positive cases do not penalise that.
