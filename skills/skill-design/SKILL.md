---
name: skill-design
description: >-
  Use when writing, editing, reviewing, refactoring, or splitting any SKILL.md;
  creating a skill from scratch; deciding what belongs in a skill versus
  README, config, AGENTS.md, another skill, or a company overlay; separating
  portable/public standards from internal policy; writing skill evals or
  validation; choosing templates; or defining side effects. Design agent skills
  to be durable, minimal, result-focused, configured, composed, modular, and
  portable across Claude Code, Copilot CLI, VS Code, and OpenCode.
---

# Skill Design

Write only what an agent cannot infer and what remains true until the design
changes. Keep `SKILL.md` short enough to change behavior; put authoritative
detail at its source of truth and route to it.

## Audit ownership first

- Search adjacent skills before authoring. Extend or reference an existing
  owner instead of creating an overlapping skill.
- Assign every shared fact one canonical owner. Remove sibling copies and point
  each consumer to that owner.
- Split mixed concerns into distinct owners across these four axes:

| Axis | Owner |
|---|---|
| Methodology or opinion | Portable opinion skill |
| Company policy | Company-specific overlay or adapter |
| Tool and local mechanics | Tool docs, live schema, or configured local layer |
| Cross-skill orchestration | Composer that owns only the sequence between skills |

- Build a composer only after its underlying command or API exists. Do not
  encode an intended workflow around manual hand-edits or unbuilt tooling.
- On an existing skill, change only what the request requires. Do not mix
  unrelated cleanup into the edit.

## Where content belongs

| Content | Home |
|---|---|
| Reusable methodology or opinion | A portable opinion skill |
| Company-specific policy or conventions | A private company overlay |
| Hostnames, paths, account names, IDs, or UIDs | Per-machine configuration read at runtime |
| Setup, toolchain, architecture, build, or test procedure | Owning repo's README or `docs/` |
| Lint, format, or syntax rules | Linter, formatter, or hooks |
| Tool names, parameters, or command syntax | Tool description, `--help`, or official docs |
| MCP and project-specific skill setup | The skill or owning tool's documentation |
| Eval cases | Beside the skill, at the same visibility |
| Layout, frontmatter, registration, or delivery | `skill-tooling` |
| Cross-skill sequence | Orchestration skill |

Keep reusable, stack-agnostic standards in a public skill repository. Keep
company details in a private company repository as an overlay; never leak
internal names, URLs, services, or policy into a public skill, and never
duplicate the portable standard in the overlay.

Never make a skill reference or depend on `AGENTS.md`. Do not place
skill-specific, MCP, or project-setup rules in `AGENTS.md`.

## Principles

**Durable.** Keep only current, design-level truth.
- Exclude versions, dates, counts, IDs, paths, hostnames, and account names.
  Stable platform limits may remain.
- Delete changelog and migration history; represent the current state. Version
  control owns the past.
- Point to the source of truth instead of copying README, docs, CLI, MCP, or
  config detail. Keep only the routing the agent needs.

**Minimal.** Write the smallest `SKILL.md` that changes behavior.
- Omit languages, frameworks, common tools, and generic best practices the model
  already knows.
- Cut lines with no demonstrated behavioral lift.
- Use a template only when evidence supports it. Omit irrelevant sections for
  small or simple work.

**Result-focused.** State outcomes, invariants, and checks; let the model derive
obvious steps.
- Prefer "Done when X appears in Y; verify with Z" over a tutorial recipe.
- Keep explicit ordering only when sequence is non-obvious or mistakes are
  costly or irreversible.
- Require commands or checks before explanatory prose when acting at runtime.
  Use concise inline comments only to explain why or when.

**Configured.** Read machine-specific values from per-machine configuration.
- Name the file and keys, never their values. Stop and report exactly which
  key is missing; never invent a value.
- Store an example with placeholders as the schema.

**Composed.** Reference adjacent owners by name instead of restating them.
- Declare dependencies needed to stage and evaluate the skill.
- Say "apply `git-commit-style`" rather than copying its rules.
- Give an orchestrator ownership only of the sequence between narrower skills.

**Modular.** Keep `SKILL.md` lean and load detail one hop away.
- Link directly to each `references/` file and state exactly when to load it.
- Make each reference self-contained. Do not load reference trees
  unconditionally or introduce chains between references.

## Write for multiple harnesses

Make shared skills work by default in Claude Code, Copilot CLI, VS Code, and
OpenCode. Avoid assumptions about one client's marketplace, tool names, shell,
registration flow, or machine layout. Isolate unavoidable client or machine
mechanics behind configured adapters or tool-specific documentation.

## Write runtime instructions

- Use action headers and imperative verbs.
- Put runnable commands, checks, stop conditions, and required evidence before
  explanation.
- Replace vague boundaries such as "simple commands" with concrete commands,
  conditions, and permitted or prohibited actions.
- State only behavior verified in the supported environment. Mark uncertainty;
  do not present inferred or untested behavior as guaranteed.
- Require explicit user authorization before outward mutation: posting,
  uploading, publishing, or similar side effects. Never fabricate completion,
  results, or evidence.

## Names and descriptions

- Name the subject plainly (`obsidian-notes`, `nas-vendor`). A family may share a
  prefix; a `{company}-*` prefix identifies company-specific content.
- Make the description trigger-first: state concrete user situations and
  vocabulary before the abstract summary. Keep it natural rather than echoing
  eval phrases, and update it whenever scope changes.
- Validate frontmatter syntax, naming format, and character limits with
  `skill-tooling`.

## Validate with evals

Separate four measures:

1. **Triggering/discovery:** does the skill load for natural, in-scope requests
   and avoid negative controls?
2. **Correctness:** does the response perform the requested behavior and respect
   boundaries?
3. **Paired lift:** does it improve the same cases against no-skill or the
   previous version?
4. **Efficiency:** tokens, steps, time, or tool calls.

- Keep deterministic checks separate from LLM-judge scores. Report each result
  independently.
- Write prompts as realistic user intent, not leading instructions, vocabulary
  echoes, or copies of the skill's exact wording.
- Grade observable outcomes, not phrase repetition. Include negative controls.
- Remove zero- or negative-lift prose while preserving correctness, then rerun
  the paired suite.
- Scope claims to the tested model, client, environment, date, and suite.
  Offline or synthetic checks never prove live-stack, production, or remote
  execution.

## Related skills

- `skill-tooling`: layout, frontmatter limits, validation, registration, and
  delivery.
- `skill-orchestrator`: end-to-end creation and improvement.
- Anthropic `skill-creator`: drafting and description tuning.
- `pattern-principles`: evidence for abstraction.
- `skill-promotion`: promoting durable memory into a skill.

Load `references/review-checklist.md` when reviewing any new or changed skill;
complete every gate before declaring it ready.
