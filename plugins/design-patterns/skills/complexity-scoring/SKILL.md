---
name: complexity-scoring
description: >-
  Use when assessing code complexity for refactoring decisions, code reviews,
  architecture evaluations, or pattern application. Applies to any language or
  paradigm. Trigger on symptoms like growing files, tangled dependencies,
  unclear module boundaries, or difficulty writing tests. Also useful as a
  before/after metric when evaluating the impact of a refactor or pattern
  introduction.
---

# Complexity Scoring

> **Attribution**:
> - Scoring methodology adapted from [VoDaiLocz/Design-Patterns](https://github.com/VoDaiLocz/Design-Patterns/blob/main/skills/design-patterns/SKILL.md) by [VoDaiLocz](https://github.com/VoDaiLocz)
> - Generalized language-agnostic rubrics and extensions: bobthearsonist/ai-catalogue

## Overview

A four-dimension rubric for quantifying code complexity. Each dimension is scored 1 (healthy) to 5 (critical), producing a composite score out of 20. The composite maps to actionable thresholds that guide whether code is healthy, needs review, or requires immediate refactoring.

**Core principle:** Complexity is multi-dimensional. A file can be small yet tightly coupled, or large yet perfectly cohesive. Score each axis independently, then let the composite tell the story.

## Dimensions (scored 1-5 each)

| Dimension | Measures | 1 = Healthy | 5 = Critical |
|-----------|----------|-------------|--------------|
| **Size** | Volume and responsibility count | Small, single-purpose | Large, many responsibilities |
| **Coupling** | External dependencies | Few, well-abstracted | Many concrete dependencies |
| **Cohesion** | Internal focus | Single clear purpose | Mixed unrelated concerns |
| **Testability** | Isolation for testing | Trivially unit-testable | Requires full system to test |

Full scoring criteria with language-agnostic indicators: `reference/dimensions.md`

## Composite Thresholds

| Score | Level | Action |
|-------|-------|--------|
| 4-8 | Healthy | No action needed |
| 9-14 | Review | Consider refactoring; investigate highest-scoring dimensions |
| 15-20 | Critical | Refactor before adding features |

Detailed threshold guidance with next-action playbooks: `reference/thresholds.md`

## Quick Scoring Flow

1. Identify the unit to score (file, class, module)
2. Score each of the 4 dimensions independently (1-5)
3. Sum the scores (range: 4-20)
4. Map composite to threshold level
5. If Review or Critical: drill into highest-scoring dimensions for targeted action

Step-by-step walkthrough: `checklists/scoring-checklist.md`
Machine-readable rubric: `signatures/scoring-rules.yaml`

## See Also

- `code-anti-patterns` -- anti-pattern taxonomy; high complexity scores often correlate with known anti-patterns
- `design-patterns` -- pattern workflow; complexity scores inform pattern selection and validate refactor outcomes
- `pattern-principles` -- design principles that reduce complexity when applied correctly
