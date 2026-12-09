---
name: code-anti-patterns
description: Use when reviewing code for structural problems, deciding whether to refactor, identifying why a module is hard to change or test, or teaching developers to recognize common design failures. Triggers include classes that do too much, changes that ripple across many files, modules that envy other modules' data, overuse of primitives for domain concepts, business logic in wrong layers, concrete dependencies without abstractions, and tangled control flow. Useful during code review, refactoring planning, architecture assessment, and onboarding.
---

# Code Anti-Patterns

> **Attribution**:
> - Anti-pattern taxonomy and naming adapted from [VoDaiLocz/Design-Patterns](https://github.com/VoDaiLocz/Design-Patterns/blob/main/skills/design-patterns/SKILL.md) by [VoDaiLocz](https://github.com/VoDaiLocz)
> - Detection heuristics migrated and reframed from [FlorianBruniaux/ccboard](https://github.com/FlorianBruniaux/ccboard) code-smells.yaml by [Florian Bruniaux](https://github.com/FlorianBruniaux)
> - Integration and extensions: bobthearsonist/ai-catalogue

## Overview

A named catalog of structural anti-patterns with language-agnostic detection heuristics. Each anti-pattern has a definition, observable symptoms, detection rules, typical root causes, and remediation direction pointing toward known design patterns.

This is a **reference skill** -- look things up, don't follow a workflow.

## Anti-Pattern Index

| Anti-Pattern | Category | Severity Range | Quick Signal |
|---|---|---|---|
| [God Object](reference/god-object.md) | Structural | High--Critical | One class/module does everything |
| [Shotgun Surgery](reference/shotgun-surgery.md) | Coupling | Medium--High | One change touches 5+ files |
| [Feature Envy](reference/feature-envy.md) | Cohesion | Medium--High | Method uses another module's data more than its own |
| [Primitive Obsession](reference/primitive-obsession.md) | Type Design | Low--Medium | Strings/ints for domain concepts (email, money, ID) |
| [Logic Leakage](reference/logic-leakage.md) | Architecture | High--Critical | Business rules in controllers/UI/infra layers |
| [Tight Coupling](reference/tight-coupling.md) | Coupling | Medium--Critical | Direct dependency on concrete implementations |
| [Spaghetti Code](reference/spaghetti.md) | Structural | Medium--Critical | Tangled control flow, high cyclomatic complexity |

## When to Use

- **Code review**: Spot anti-patterns before they merge
- **Refactoring decisions**: Name the problem before choosing a solution
- **Architecture assessment**: Identify systemic issues across a codebase
- **Teaching/onboarding**: Give developers vocabulary for design problems
- **Pre-pattern analysis**: Understand what's broken before reaching for a GoF pattern

## Machine-Readable Resources

- `reference/anti-patterns-index.yaml` -- structured index of all anti-patterns with categories, severities, and related smells
- `signatures/detection-heuristics.yaml` -- language-agnostic detection rules organized by anti-pattern

## See Also

- `design-patterns-gof` -- GoF patterns (the remediation targets)
- `pattern-principles` -- Iron Laws and design philosophy
- `complexity-scoring` -- Quantitative metrics (Size/Coupling/Cohesion/Testability)
