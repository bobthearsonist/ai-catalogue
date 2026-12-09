---
name: design-patterns-gof
description: >-
  Use when looking up Gang of Four design patterns, needing canonical structure
  or key signals for any of the 23 GoF patterns, detecting pattern
  implementations in code, evaluating pattern quality, or comparing confusable
  pattern pairs. Covers creational, structural, and behavioral categories with
  language-agnostic definitions and language-specific idioms.
---

> **Attribution**:
> - Pattern catalog, detection rules, stack patterns, and evaluation criteria adapted from [FlorianBruniaux/ccboard](https://github.com/FlorianBruniaux/ccboard/blob/main/.claude/skills/design-patterns/SKILL.md) by [Florian Bruniaux](https://github.com/FlorianBruniaux)
> - Language-agnostic generalization and multi-ecosystem idiom tables: bobthearsonist/ai-catalogue

# GoF Design Patterns Catalog

Catalog of all 23 Gang of Four design patterns with language-agnostic detection rules, canonical structures, key signals, common pitfalls, and language-specific idioms.

## Pattern Coverage

| Category | Count | Patterns |
|----------|-------|----------|
| Creational | 5 | Singleton, Factory Method, Abstract Factory, Builder, Prototype |
| Structural | 7 | Adapter, Bridge, Composite, Decorator, Facade, Flyweight, Proxy |
| Behavioral | 11 | Chain of Responsibility, Command, Interpreter, Iterator, Mediator, Memento, Observer, State, Strategy, Template Method, Visitor |

## Reference Files

| File | Contents |
|------|----------|
| `reference/creational.md` | 5 creational patterns: structure, signals, pitfalls, language idioms |
| `reference/structural.md` | 7 structural patterns: structure, signals, pitfalls, language idioms |
| `reference/behavioral.md` | 11 behavioral patterns: structure, signals, pitfalls, language idioms, confusion matrix |
| `reference/patterns-index.yaml` | Machine-readable index of all 23 patterns with metadata and confusion pairs |
| `signatures/detection-rules.yaml` | File naming patterns, grep signatures, confidence scoring rules |
| `signatures/stack-patterns.yaml` | Language/framework detection rules, native pattern equivalents, framework alternatives |
| `checklists/pattern-evaluation.md` | Quality evaluation criteria (correctness, testability, SRP, OCP, documentation), scoring template |

## Delegation

This is a **catalog skill** -- it provides pattern reference data. Workflow orchestration, operating modes, and output formats live in the sibling `design-patterns` skill.

Cross-cutting concerns are handled by dedicated skills:
- `pattern-principles` -- Iron Laws and design philosophy governing when/how to apply patterns
- `code-anti-patterns` -- Named anti-pattern taxonomy and detection heuristics
- `complexity-scoring` -- Code complexity metrics for before/after refactoring assessment

## See Also

- `design-patterns` -- workflow orchestrator (Detection / Suggestion / Evaluation modes)
- `design-patterns-architecture` -- Clean, Hexagonal, DDD, Repository, CQRS patterns
- `design-patterns-system` -- Microservices, Saga, Circuit Breaker, Sidecar, Bulkhead patterns
- `pattern-principles` -- Iron Laws of pattern application
- `code-anti-patterns` -- anti-pattern detection
- `complexity-scoring` -- complexity metrics
