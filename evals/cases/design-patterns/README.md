# Design-patterns recognition evaluation

These scenarios check whether a client loads the `design-patterns` orchestrator for pattern and
clean-code questions, and leaves it alone for unrelated requests. `pattern-audit` is the
explicit-request case: the user names design patterns directly, matching the description's "finding
or rating design patterns". `clean-code-review` and `long-constructors` are cases the description
now names, so they are not held out; the held-out cases below are the evidence for unfamiliar wording.
`string-reverse`, `git-rebase` and `in-place-cleanup` are negative controls; the last is a near miss.

`vendor-sdks`, `fan-out-on-ship`, `boolean-state-flags` and `undo-history` are held out. Do not
use them when writing or tuning the description: they measure whether a rewrite recognizes design
questions it was not fitted to.

The regular expressions are a floor that an answer without the skill can also meet. The AI-judge
tables assess answer quality against each scenario's code and situation, not the skill's output format.

The same `cases.feature` drives two harnesses. They answer different questions.

## Description recognition (shared engine)

`design-patterns-evals.json` stages the orchestrator and its six sibling skills in both arms, so the
with-skill arm also shows whether the orchestrator wins over a narrower sibling. The engine's
listing always fits Claude Code's skill-listing budget, so this measures the description when it
is visible. It cannot reproduce a crowded installation.

From `evals/`, after `npm ci --ignore-scripts`:

```bash
npx --no-install ai-evals validate --config design-patterns-evals.json --suite design-patterns
npx --no-install ai-evals run --config design-patterns-evals.json --suite design-patterns --model sonnet --dry-run
node --test tests/design-patterns.test.mjs
```

## Listing and frontmatter probe (installed CLI)

When the skill listing exceeds its character budget, Claude Code keeps descriptions for the most
used skills and lists the others by name alone. A skill that is shown by name alone is rarely
loaded, so it never gains the usage that would bring its description back.
`probe-listing.mjs` runs the installed `claude` CLI with this checkout's `plugins/design-patterns` as a `--plugin-dir`, one
factor changed per arm:

| Arm | Plugin | `SLASH_COMMAND_TOOL_CHAR_BUDGET` | Shows |
|-----|--------|----------------------------------|-------|
| `visible` | this checkout | 200000 | every description |
| `name-only` | this checkout | 1 | names only, as in a crowded listing |
| `inline-visible` | `--plugin inline=<dir>` | 200000 | every description, alternative frontmatter |
| `production` | the signed-in user's installation | computed | that installation's own listing |
| `production-8k` | the signed-in user's installation | 8000 | the listing a 200K-context session gets |

Each session gets a temporary `CLAUDE_CONFIG_DIR` and home, so it neither reads nor bumps the real
`skillUsage` counters. The production arms replay the installation into that home: every enabled
plugin through `--plugin-dir`, a copy of `~/.claude/skills`, the user `CLAUDE.md` and the AGENTS.md
it imports, the `skillUsage` block, and listing-related settings only. Hooks, MCP servers and
settings `env` stay off. The bundled and account-provided skills of an interactive or cloud session
are not replayed, so its listing can still differ. In the isolated arms, a session fails as invalid
if its init event lists a skill from the real `~/.claude/skills` or from another plugin. `--check-listing` adds one session per arm that asks
the model to quote the listing entry, which confirms that the budget change took effect.
Recognition counts only top-level `Skill` calls naming the target. Calls made inside a forked
skill are reported separately as `nested`.

```bash
node cases/design-patterns/probe-listing.mjs --arms visible,name-only --runs 2 --check-listing
```

Without `--approve-sessions N` it prints the planned session count and exits. Traces and
`report.json` land in `evals/.work/design-patterns-probe/<timestamp>/`; `--regrade <run-dir>`
rebuilds the report from the traces of an interrupted run. The probe uses the signed-in Claude
OAuth token, passed to the child through its environment only. Use the model the skill is meant to
serve: Haiku tends to answer pattern questions directly without loading any skill.
