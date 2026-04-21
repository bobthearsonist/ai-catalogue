---
name: skill-design
description: >-
  Principles for scoping, naming, and deciding what belongs in an AI skill
  versus a README, linter config, or MCP tool. Use when planning new skills,
  reviewing skill scope, deciding where knowledge should live, or naming a
  skill. Triggers on "skill scope", "skill naming", "what belongs in a skill",
  "opinion bucket", "skill philosophy", "design a skill", "plan a skill".
tags: [skills, design, naming, scoping, philosophy]
---

# Skill Design Principles

Guidelines for deciding what a skill should contain, how to scope it, and how to name it.

## Two Groups of Skills

Skills fall into two groups.

**Opinion buckets** encode a book, methodology, or industry pattern into a skill. You condense the ideas and tell the model "do things this way." There's a million ways to do things — you don't have to use any particular names or conventions — but your team likes these, so you encode that preference. The model is smart enough to internalize a methodology and apply it broadly; you don't need to spell out every scenario.

Examples that happen to be for design: `design-atomic-design`, `design-gang-of-four`, `design-clean-code`, `design-clean-architecture`. But the same approach works for any domain — testing, architecture, documentation, whatever.

**Company/team-specific skills** capture what makes your team's approach unique. The model already knows React, TypeScript, how to write PRs, how to structure tests. What it doesn't know is how *your team* prefers to do those things. Scope these skills specifically to what makes your team different.

Examples: `acme-react-components`, `acme-react-rules`, `acme-pr`.

## Naming Convention

Group skills by domain using a prefix:

- `design-*` for design patterns and methodology — `design-gang-of-four`, `design-clean-code`, `design-atomic-design`
- `testing-*` for testing methodologies — `testing-test-pyramid`, `testing-architecture` (how you categorize unit, integration, and system tests)
- `{company}-*` for things unique to your team — `acme-react-components`, `acme-react-rules`, `acme-pr`

The name is for human organization. Matching is driven by the description metadata. But a consistent naming convention keeps the library navigable as it grows.

## Scoping: What Belongs in a Skill

A skill should encode **standards and context the model can't infer** from the codebase alone. The skill's job is to say "here's the book we read, now do it our way." Let the model handle the generic knowledge it already has.

### Good skill content

- Your team's preferred patterns and conventions that differ from generic best practices
- Methodology condensed from a specific book or framework ("here's the book, do it this way")
- Workflow steps unique to your team's process
- Platform-specific constraints that are durable (e.g., Azure DevOps ~1000 char PR description limit, image linking workarounds)
- Trigger descriptions broad enough to activate when relevant

### What does NOT belong in a skill

**README content.** Technical design overview, toolchain listing, environment setup, and how to run tests are tempting to put in a skill, but models are already well-trained to find and reference READMEs. Make a dream README instead — it benefits humans *and* AI, and you don't maintain information in two places.

**Linting and syntax rules.** These belong in editorconfig, linter configs, and similar toolchain files. Just tell the model "we use this git hook that runs this linter" and let it figure out the rest.

**MCP tool commands.** Don't hardcode specific commands the model can discover from MCP tool descriptions. If the Azure DevOps MCP changes, you'd have to update the skill. Only include high-level pointers ("use the DevOps MCP for PR creation") not step-by-step command sequences.

**Generic technology knowledge.** Don't teach the model React, TypeScript, or any well-known technology. It already knows those things. Teach it how your team *uses* those things differently.

## Splitting Overlapping Skills

When a proposed skill covers both a generic methodology and team-specific conventions, split it:

1. Create an opinion bucket skill for the methodology (e.g., `design-atomic-design`)
2. Create a team-specific skill for your conventions (e.g., `acme-react-components`)

This keeps the opinion skill reusable across teams and the team skill focused on what's actually unique.

## Writing Good Descriptions

The description is the primary triggering mechanism. Make it slightly "pushy" — lean toward activating when relevant rather than staying silent. Include:

- What the skill does
- Specific contexts and phrases that should trigger it
- Related terms someone might use without knowing the exact skill name

## Checklist for New Skills

Before writing, run through:

1. Does this belong in a skill, or in a README / linter config / MCP tool?
2. Is this an opinion bucket or a team-specific skill?
3. What's the right domain prefix?
4. Am I teaching the model something it can't already infer?
5. Is the description broad enough to trigger when useful?
6. If there's overlap with another skill, should I split?
