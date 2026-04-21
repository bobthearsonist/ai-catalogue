---
name: skill-orchestrator
description: >-
  Create, improve, and register new AI skills end-to-end. Orchestrates skill
  design principles, folder/tooling setup, and the Anthropic skill-creator
  workflow. Use when creating a skill from scratch, turning a conversation into
  a skill, improving an existing skill, or evaluating skill quality. Triggers
  on "create skill", "new skill", "make a skill", "turn this into a skill",
  "improve skill", "skill eval", "write a skill".
tags: [skills, creator, orchestrator, workflow]
---

# Skill Orchestrator

End-to-end workflow for creating and improving skills. This skill orchestrates three concerns:

1. **What** the skill should contain and how to scope it → load `skill-design`
2. **Where** the skill lives and how to register it → load `skill-tooling`
3. **How** to write, test, and iterate on the skill → load the Anthropic `skill-creator` (from `external-skills.yaml`)

## Workflow

### Phase 1: Design — load `skill-design`

Before writing any files, work through the design checklist:

1. **Classify**: Is this an opinion bucket (methodology/book) or a team-specific skill?
2. **Scope**: What belongs in this skill vs a README, linter config, or MCP tool?
3. **Name**: Pick the right domain prefix (`design-*`, `testing-*`, `{company}-*`, etc.)
4. **Split check**: If there's overlap between generic methodology and team conventions, split into two skills.
5. **Description**: Draft a description that's broad enough to trigger when useful.

If the user hasn't thought through these, walk them through it. If they have clear answers, move on.

### Phase 2: Create — load Anthropic `skill-creator`

Use the Anthropic skill-creator's process for actually writing the SKILL.md:

- Capture intent (what, when, expected output)
- Interview for edge cases and details
- Write the SKILL.md draft
- Create test prompts and evaluate
- Iterate based on feedback

The Anthropic skill-creator has detailed guidance on writing patterns, progressive disclosure, test cases, benchmarking, and description optimization. Defer to it for the mechanics of skill authoring.

**Key constraint from skill-design**: When writing the skill content, remember:
- Don't include README-level content (setup, toolchain, how to run tests)
- Don't duplicate linting/syntax rules that belong in config files
- Don't hardcode MCP commands the model can discover from tool descriptions
- Don't teach generic technology knowledge the model already has
- Focus on what the model can't infer from the codebase alone

### Phase 3: Register — load `skill-tooling`

After the skill is written:

1. **Choose the repo**: personal (`private-skills`), work (from `local.yaml`), or internal (`~/AI/skills/`)
2. **Create the folder**: `skills/<name>/SKILL.md` (plus references/scripts if needed)
3. **Register**: Add to `local.yaml` or `external-skills.yaml`
4. **Sync**: Run `cd ~/AI && ./scripts/sync.sh`
5. **Validate**: Check the symlink exists and isn't broken

## Quick Path

If the user already knows what they want and the scope is clear:

1. Confirm name and repo placement
2. Write the SKILL.md
3. Register and sync
4. Offer to run test prompts

Don't over-process simple skills — if someone says "make a skill for X" and the scope is obvious, just do it.

## Improving an Existing Skill

1. Load `skill-design` — check if the scope is still right, or if the skill has grown beyond what it should contain
2. Load the Anthropic `skill-creator` — use its iteration loop (run test cases, get feedback, improve)
3. If the skill needs splitting, use the design principles to determine the right split

## Dependencies

This skill requires these companion skills to be available:

| Skill | Purpose | Source |
|-------|---------|--------|
| `skill-design` | Scoping, naming, content philosophy | `private-skills/skills/skill-design/` |
| `skill-tooling` | Folder structure, registration, syncing | `private-skills/skills/skill-tooling/` |
| `skill-creator` (Anthropic) | Writing, testing, iterating, description optimization | `external-skills.yaml` (git-fetched) |
