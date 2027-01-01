---
name: skill-design
description: >-
  Design, review, test, or refactor AI agent skills (SKILL.md). Use before
  answering questions or making changes involving skill authoring principles,
  what belongs in a skill vs README/docs/config/AGENTS.md/company overlays,
  durability, runtime instructions, side-effect boundaries, or skill evals, and
  before testing a skill or judging from its runs whether it is worth having.
---

# Skill Design

Write only what an agent cannot infer and what stays true until the design
changes. Keep `SKILL.md` minimal; route to authoritative sources instead of
copying them.

## Audit ownership and place content

Search adjacent skills first; extend or reference an existing owner instead of
creating an overlapping skill. Give every shared fact one canonical owner:

| Content | Canonical owner |
|---|---|
| Reusable methodology or opinion | Public skill repo (portable skill) |
| Company policy, internal names, URLs, or services | Private company repo (overlay; never restate portable rules) |
| Hostnames, paths, account names, IDs, or UIDs | Per-machine config read at runtime |
| Setup, toolchain, architecture, build, or test steps | Owning repo's README or `docs/` |
| Lint, format, or syntax rules | Linter, formatter, or hooks |
| Tool names, parameters, or command syntax | Tool description, `--help`, or official docs |
| MCP and project-specific skill setup | The skill or owning tool's docs |
| Eval cases | Beside the skill, at the same visibility |
| Layout, frontmatter limits, registration, or delivery | `skill-tooling` |
| Cross-skill sequence | Orchestrator (only after underlying command/API exists) |

- Never reference or depend on `AGENTS.md` from a skill.
- Keep skill-specific, MCP, and project-setup rules out of `AGENTS.md`.
- On an existing skill, change only what the request requires.

## Apply core principles

- **Durable:** Keep current-state design truth only. Exclude versions, dates,
  counts, IDs, hostnames, paths, account names, changelogs, and migration
  history (git owns the past; stable platform limits may remain).
- **Minimal:** Omit generic knowledge the model already has and cut zero-lift
  prose. Use adaptive templates only with evidence; omit irrelevant sections
  for small tasks.
- **Result-focused:** State outcomes, invariants, and checks ("Done when X;
  verify with Z") over tutorial recipes; specify step order only when
  non-obvious or costly to reverse.
- **Configured:** Name the config file and keys—never their values—with a
  placeholder schema. Stop and name a missing key instead of inventing one.
- **Composed:** Reference adjacent owners by name (`git-commit-style`) and note
  prerequisite skills or tools required to run or evaluate.
- **Modular:** Link directly to self-contained `references/` files with an
  explicit load condition. Keep links one hop; never chain references or load
  trees unconditionally.
- **Multi-harness:** Support harnesses (e.g., Claude Code, Copilot CLI, VS
  Code, OpenCode) without assuming one marketplace, shell, tool name,
  registration flow, or machine layout; isolate client mechanics behind
  adapters or docs.

## Write runtime instructions and discovery metadata

- Use action headers and imperative verbs; place runnable commands, checks,
  stop conditions, and required evidence before explanation.
- Replace vague boundaries ("simple commands") with concrete commands,
  conditions, and permitted/prohibited actions.
- State only verified behavior in the supported environment; mark uncertainty.
- Require explicit user authorization for that action before any outward
  mutation (posting, uploading, publishing, submitting, or similar side
  effects). Never fabricate completion, output, or evidence.
- Name the subject plainly (`obsidian-notes`); use `{company}-*` only for
  company-specific skills.
- Write trigger-first descriptions using natural user situations—never eval
  phrase-echoes—and validate frontmatter with `skill-tooling`.

## Validate with evals

- Before running a test or trusting its score, write down the behavior the skill
  must cause and check that the measure proves all of it ("tests ran before the
  commit", not "tests ran"). Confirm any proxy with the user, or state it.
- Report four measures separately: **triggering/discovery**, **correctness**,
  **paired lift** (vs no-skill or prior version), and **efficiency**.
- Never judge a skill from scores alone. Fill one row per arm from the
  transcripts, not agents' self-reports, or say which cells are missing:

  | Arm | Runs | Score | Tokens: new / cached / output | Tool calls | Time | Skill text read |
  |---|---|---|---|---|---|---|

  New tokens include cache writes. Count each reply's usage once: some clients
  repeat it across records. Skill text read is the description, the body, and
  all they make agents open. Mark unreliable numbers, such as time on a busy
  machine.
- Check every arm's transcripts for what loaded, in what order, and what first
  revealed it. A skill that never loaded is a discovery failure; a baseline that
  found the answer through the test setup, such as the latest commit, is a
  broken test.
- Give the sample size: at 95% confidence, 4 clean passes still allow a miss
  rate near 50%; showing under 5% takes about 60.
- Keep deterministic checks separate from LLM-judge scores.
- Write realistic, natural user prompts (no leading phrasing or skill wording)
  with negative controls; grade observable outcomes, not phrase repetition.
- Cut zero- or negative-lift prose unless required for correctness, then re-run
  the paired suite.
- Scope claims to the tested model, client, environment, date, and suite;
  offline/synthetic checks never prove live, production, or remote execution.

## Gate reviews and route adjacent work

Load `references/review-checklist.md` before reviewing or shipping any new or
changed skill and complete every gate. Route layout/delivery to
`skill-tooling`, end-to-end flow to `skill-orchestrator`, and (when installed)
drafting/tuning to `skill-creator`, abstraction evidence to
`pattern-principles`, and memory promotion to `skill-promotion`.
