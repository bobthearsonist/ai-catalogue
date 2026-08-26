---
name: skill-orchestrator
description: >-
  Create, improve, and register new AI skills end-to-end. Orchestrates skill
  design principles, folder/tooling setup, the Anthropic skill-creator workflow,
  local discovery, and source-repository publication routing. Use when creating
  a skill from scratch, turning a conversation into a skill, improving an
  existing skill, or evaluating skill quality. Triggers on "create skill", "new
  skill", "make a skill", "turn this into a skill", "improve skill", "skill
  eval", and "write a skill".
---

# Skill Orchestrator

End-to-end workflow for creating and improving skills. This skill orchestrates four concerns:

1. **What** the skill should contain and how to scope it → load `skill-design`
2. **Where** the skill lives and which delivery channels apply → load `skill-tooling`
3. **How** to write, test, and iterate on the skill → load the Anthropic `skill-creator` (from `external-skills.yaml`)
4. **How** the source repository publishes it → load the repository-specific publishing workflow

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

### Phase 3: Place and register — load `skill-tooling`

After the skill is written:

1. **Choose the canonical source repo**: personal, work, internal, or external
2. **Create the folder**: `skills/<name>/SKILL.md` (plus references/scripts if needed)
3. **Classify delivery**: local discovery, repository publication,
   organization bundle, standalone package, or a combination
4. **Register and sync when needed**: load `ai-repo-management`
5. **Validate**: confirm the canonical source and requested local discovery

### Phase 4: Publish through the source repository

Registration is not the end of the workflow.

1. Read the source repository's instructions and build configuration.
2. Load its publishing skill when one exists.
3. Build and validate every artifact required by the requested delivery channel.
4. Commit source and generated artifacts according to repository policy.
5. Verify publication from a clean committed state before declaring completion.

Do not create organization bundles or standalone packages unless that channel is
requested or required by the repository.

## Quick Path

If the user already knows what they want and the scope is clear:

1. Confirm name and repo placement
2. Write the SKILL.md
3. Register and sync if local discovery is needed
4. Run the source repository's publication workflow
5. Run test prompts when they add value

Don't over-process simple skills — if someone says "make a skill for X" and the scope is obvious, just do it.

## Improving an Existing Skill

1. Load `skill-design` — check if the scope is still right, or if the skill has grown beyond what it should contain
2. Load the Anthropic `skill-creator` — use its iteration loop (run test cases, get feedback, improve)
3. If the skill needs splitting, use the design principles to determine the right split
4. Route the final change through the source repository's publishing workflow

## Dependencies

This skill requires these companion skills to be available:

| Skill | Purpose | Source |
|-------|---------|--------|
| `skill-design` | Scoping, naming, content philosophy | `private-skills/skills/skill-design/` |
| `skill-tooling` | Structure, validation, delivery classification | `private-skills/skills/skill-tooling/` |
| `skill-creator` (Anthropic) | Writing, testing, iterating, description optimization | `external-skills.yaml` (git-fetched) |
| `ai-repo-management` | Shared registration and local client discovery, when needed | `~/AI/skills/ai-repo-management/` |
| Repository publishing skill | Source-specific build and publication | Defined by the source repository |
