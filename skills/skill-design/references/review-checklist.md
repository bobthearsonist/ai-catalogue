# Skill review checklist

Use when reviewing or refactoring an existing skill. Each group checks one
principle from `SKILL.md`; fix what fails, then re-run the skill's evals.

## Placement

- Does each section belong in this skill, or in a README, config file, linter
  config, tool description or another skill?
- Does the skill cover one concern? If it mixes a reusable methodology with
  team conventions, split it.
- Does it restate another skill's rules? Replace them with a pointer and
  declare the dependency.

## Durability

- Search for version numbers, dates, counts, hostnames, paths, account names,
  IDs and UIDs. Move instance values to configuration; delete the rest or point
  to where they live.
- Remove changelog, history, "previously" and "as of" text, and rewrite it as
  the current state.
- Find copied procedures: setup, CLI syntax, MCP call sequences. Replace each
  with a pointer to its source.

## Size and focus

- For each section: would the model do this without being told? If so, cut it.
- Could a step list be replaced by the outcome it produces and a check for it?
- Is the core lean? Move detail needed only sometimes into `references/` and
  say when to load it.

## Configuration

- Does the skill name the config file and keys it reads, and say what to do
  when one is missing?
- Do the examples use placeholders rather than one machine's values?

## Description

- Does it say what the skill does and when to use it, in the words a user
  would say?
- Does it still match the body after this change? `skill-tooling` holds the
  length limits.

## Proof

- Is there an eval case for each behaviour the change should fix, plus a
  negative control?
- Do the cases show lift over no skill, or over the previous version? Cut
  content that shows none.
- Do the cases live beside the skill, in the same repo and at the same
  visibility?
