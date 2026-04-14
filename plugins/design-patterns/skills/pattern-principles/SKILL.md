---
name: pattern-principles
description: Use when evaluating whether to apply a design pattern, reviewing code for over-engineering, or when a pattern recommendation lacks concrete evidence of pain. Also use as a pre-flight gate before any pattern suggestion in the design-patterns workflow.
---

> **Attribution**:
> - Iron Laws and over-engineering guardrails adapted from [VoDaiLocz/Design-Patterns](https://github.com/VoDaiLocz/Design-Patterns/blob/main/skills/design-patterns/SKILL.md) by [VoDaiLocz](https://github.com/VoDaiLocz)
> - Extensions and integration: bobthearsonist/ai-catalogue

# Pattern Principles

## Overview

Three laws that prevent design patterns from becoming design problems. Patterns are powerful tools — applied without discipline, they produce the very complexity they claim to solve.

**Core principle:** A pattern is a response to measured pain, never a prophylactic against imagined pain.

## The Three Iron Laws

1. **No Pattern Without Pain** — Only apply patterns when concrete problems exist with `file:line` evidence. See `reference/iron-laws.md`.
2. **Evidence Before Elegance** — Measure complexity objectively before proposing solutions. If code works, is testable, and is readable: leave it alone.
3. **Incremental Over Revolutionary** — One pattern, one module, one PR. Never refactor 20 files in a single changeset.

## When to Use

- Before recommending any design pattern
- When reviewing a pattern proposal from a developer or tech lead
- When the `design-patterns` orchestrator delegates to you as a guardrail gate
- When you feel the urge to "improve" working code with a pattern

## When NOT to Use

- Discussing patterns academically (teaching, comparing trade-offs)
- Code already has the pattern and you're extending it
- Greenfield code where you're choosing initial architecture

## Pre-Pattern Gate

Before ANY pattern recommendation, complete the checklist in `checklists/pre-pattern-checklist.md`. If any gate question fails, **STOP** — the pattern is not justified.

## Red Flags — Rationalizations That Signal Over-Engineering

| Rationalization | Reality |
|----------------|---------|
| "We might need this later" | YAGNI. Design for pressure you feel, not pressure you imagine. |
| "This violates Open/Closed Principle" | OCP is a response to pain, not a prophylactic. Is modification actually causing bugs? |
| "Best practices say..." | Best practices are context-dependent. What's the concrete cost of the current approach? |
| "It's only a small refactor" | Measure: how many files change? How many tests rewrite? What's the review burden? |
| "The tech lead / architect said so" | Authority is not evidence. What file:line problem does the pattern solve? |
| "I already started the refactor" | Sunk cost. Evaluate the remaining cost vs. value, not time already spent. |
| "Three if/elif branches is a code smell" | Three similar branches is a list, not a smell. Smell requires demonstrated harm. |
| "Clean Architecture requires this" | Clean Architecture is a tool, not a religion. Apply the parts that solve your problems. |

## Common Misapplications

- Strategy pattern on 2-3 branches with identical shapes and no runtime pluggability need
- Factory pattern wrapping a single constructor with no variation
- Observer pattern where a simple callback suffices
- Repository pattern over an ORM that already provides the abstraction
- Microservices for a team that can't build a working monolith

## See Also

- `complexity-scoring` — Objective metrics for measuring the pain that justifies a pattern
- `code-anti-patterns` — Taxonomy of real code smells that DO warrant pattern application
- `design-patterns` — Orchestrator that delegates to this skill as a guardrail gate
