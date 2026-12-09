---
name: design-patterns-architecture
description: Use when analyzing, detecting, evaluating, or recommending architecture-level design patterns in a codebase. Triggers include questions about layer boundaries, dependency direction, domain modeling, data access abstraction, or read/write separation. Covers Clean Architecture, Hexagonal Architecture (Ports & Adapters), Domain-Driven Design (DDD), Repository Pattern, and CQRS. Useful during architecture review, greenfield design, major refactoring, or evaluating whether a codebase follows established architectural boundaries.
---

# Architecture Design Patterns

> **Attribution**:
> - Architecture pattern catalog adapted from [VoDaiLocz/Design-Patterns](https://github.com/VoDaiLocz/Design-Patterns/blob/main/skills/design-patterns/SKILL.md) by [VoDaiLocz](https://github.com/VoDaiLocz)
> - Extensions and integration: bobthearsonist/ai-catalogue

## Overview

A catalog of architecture-level design patterns that govern how systems are structured at the layer, boundary, and module level. These are coarser-grained than GoF patterns -- they shape the overall topology of an application rather than individual class relationships.

This is a **reference skill** -- look things up, don't follow a workflow.

## Pattern Index

| Pattern | Core Idea | Key Signal |
|---|---|---|
| [Clean Architecture](reference/clean-architecture.md) | Concentric dependency layers; business logic at center | Dependency arrows all point inward |
| [Hexagonal (Ports & Adapters)](reference/hexagonal.md) | Core isolated by ports; adapters handle I/O | Interfaces at boundaries, swappable implementations |
| [Domain-Driven Design](reference/ddd.md) | Explicit domain model with bounded contexts | Ubiquitous language, aggregates, value objects |
| [Repository + CQRS](reference/repository-cqrs.md) | Data access abstraction + separated read/write models | Collection-like data interfaces; split query/command paths |

## When to Use

- **Architecture review**: Assess whether a codebase follows established boundaries
- **Greenfield design**: Choose the right architectural foundation for a new system
- **Major refactoring**: Migrate from ad-hoc structure toward a named architecture
- **Pattern detection**: Identify which architectural pattern a codebase already uses (or partially uses)
- **Evaluating tradeoffs**: Compare architectures for a given set of constraints

## Machine-Readable Resources

- `reference/patterns-index.yaml` -- structured index with signals, when-to-use, when-NOT
- `signatures/detection-rules.yaml` -- file/folder structure signals, naming conventions, import patterns

## See Also

- `design-patterns` -- orchestrator (workflow, modes, delegation)
- `design-patterns-gof` -- GoF patterns (class/object level)
- `design-patterns-system` -- system-level patterns (microservices, saga, circuit breaker)
- `pattern-principles` -- Iron Laws and design philosophy
- `code-anti-patterns` -- anti-pattern detection (what architecture patterns fix)
- `complexity-scoring` -- quantitative metrics (Size/Coupling/Cohesion/Testability)
