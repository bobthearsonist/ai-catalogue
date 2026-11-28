---
name: skill-design
description: >-
  Design principles for AI skills: durable content, the smallest SKILL.md that
  changes behaviour, outcomes over step lists, one concern per skill,
  composition by reference, a lean core with on-demand references, and
  machine-specific values kept in configuration. Use when writing, editing,
  reviewing, refactoring or splitting a SKILL.md; deciding whether content
  belongs in a skill, a README, a config file, a tool description or another
  skill; naming a skill or writing its description; or adding evals that
  prove a skill change.
---

# Skill Design

A skill holds what an agent cannot infer and what stays true. Everything else
has a better home, and a copy of it kept in a skill drifts from the original.
When a request conflicts with these principles (copy the README in, spell out
every tool call and parameter, add a changelog, make it self-contained), write
the version that follows them and say in one line what you left out and where
it lives.

## Where content belongs

| Content | Home |
|---|---|
| Methodology or opinion: "we do it this way" | An opinion skill, reusable across teams |
| Team or setup conventions that differ from the default | A team-specific skill |
| Hostnames, paths, account and folder names, IDs, UIDs | Per-machine configuration the skill reads at runtime |
| Setup, toolchain, architecture, how to build and test | The owning repo's README or `docs/` |
| Lint, format and syntax rules | Linter and formatter config, hooks |
| Tool names, parameters, command syntax | The tool's own description, `--help` or official docs |
| Eval cases for the skill | Beside the skill, in the same repo and at the same visibility |
| File layout, frontmatter limits, registration, delivery | `skill-tooling` |

One skill, one concern. When a request mixes a reusable methodology with team
conventions, split it into an opinion skill and a team skill.

## Principles

**Durable.** Write only what stays true until the design itself changes.
- No versions, counts, dates, IDs or hostnames: they drift. Platform limits
  that rarely change, such as a description length cap, are fine.
- Describe the current state. No changelog, history or "previously" sections;
  version control holds the past and the commit message says what changed.
- Point to the source of truth instead of copying it: README, `docs/`,
  `--help`, MCP tool descriptions, official docs, live config. The skill keeps
  agent-only routing: which repo, file or command, and which doc to read first.

**Minimal.** Write the smallest SKILL.md that changes behaviour.
- Don't teach what the model already knows: languages, frameworks, common
  tools, generic best practice. Teach where this setup differs.
- Cut any line that evals show gives no lift.

**Result-focused.** State the outcome, its invariants and how to verify them;
let the model derive the steps.
- "Done when X shows in Y; check with Z" beats a numbered recipe.
- Keep explicit steps only where the order is not obvious or a wrong step is
  costly or irreversible.
- Prove a change with evals: the same cases with and without the skill, or the
  old version against the new. Keep the cases beside the skill, in the same
  repo and at the same visibility: a private skill's cases never go in a public
  repo. The repo's `evals/` folder shows how its suites run.

**Configured, not hardcoded.** Machine and setup specifics live in per-machine
configuration kept out of the repo.
- The skill names the config file and the keys it reads, never their values.
- Say what happens when the file or a key is missing: stop and tell the user
  which key to add. Never invent a value.
- Commit an example config with placeholder values as the schema, and use
  placeholders in the skill's own examples.
- Reuse the toolkit's per-machine config (`ai-repo-management` owns it;
  `obsidian-notes` shows the pattern). Rules for every agent on one machine go
  in the machine-local instructions file the shared agent instructions name.

**Composed.** Point to adjacent skills by name instead of restating them.
- Write "check each message against `git-commit-style`", not a copy of its rules.
- An orchestrator composes narrower skills and owns only the sequence between
  them, as `skill-orchestrator` composes this skill, `skill-tooling` and
  Anthropic's `skill-creator`.
- Declare dependencies explicitly, in a dependencies table or the description,
  so installers and evals can stage them.
- When a request overlaps an existing skill, extend or reference that skill;
  don't create a parallel copy.

**Modular.** A lean core, with detail loaded on demand.
- SKILL.md holds when to use it, the rules and the pointers. Detail needed only
  sometimes (checklists, long tables, per-variant guides) goes in
  `references/`, named in the core with the condition for loading it.
- Each reference stands alone and can be replaced without touching the others.

## Names and descriptions

- Name the subject plainly (`obsidian-notes`, `nas-vendor`). Skills in one family
  share a prefix (`skill-*`, `design-patterns-*`); a `{company}-*` prefix marks
  conventions specific to one company. Names help humans; the description
  drives matching.
- The description is the trigger. Say what the skill does, then the situations
  and words that should fire it, including terms a user would use without
  knowing the skill exists. Lean toward triggering, and update it whenever the
  body changes scope.

## Related skills

- `skill-tooling`: layout, frontmatter limits, validation, registration, delivery.
- `skill-orchestrator`: the end-to-end create-and-improve workflow.
- Anthropic `skill-creator`: drafting, test prompts, description tuning.
- `pattern-principles`: no abstraction without evidence of need.
- `skill-promotion`: turning memory observations into a skill.

When reviewing or refactoring an existing skill, load
`references/review-checklist.md`.
