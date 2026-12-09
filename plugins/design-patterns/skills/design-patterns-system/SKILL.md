---
name: design-patterns-system
description: >-
  Use when detecting, evaluating, or recommending system-level design patterns
  in distributed architectures. Covers Microservices, Saga, Circuit Breaker,
  Sidecar, and Bulkhead patterns. Use when reviewing service decomposition,
  distributed transaction handling, fault tolerance strategies, or
  infrastructure-level deployment patterns.
---

> **Attribution**:
> - System pattern catalog adapted from [VoDaiLocz/Design-Patterns](https://github.com/VoDaiLocz/Design-Patterns/blob/main/skills/design-patterns/SKILL.md) by [VoDaiLocz](https://github.com/VoDaiLocz)
> - Extensions and integration: bobthearsonist/ai-catalogue

# System Design Patterns Catalog

Patterns for distributed systems: service decomposition, transaction coordination, fault isolation, and infrastructure deployment.

## Pattern Coverage

| Pattern | Problem Domain | Reference |
|---------|---------------|-----------|
| Microservices | Service decomposition and independent deployment | `reference/microservices.md` |
| Saga | Distributed transaction consistency | `reference/saga.md` |
| Circuit Breaker | Cascading failure prevention | `reference/circuit-breaker.md` |
| Sidecar | Cross-cutting infrastructure concerns | `reference/sidecar-bulkhead.md` |
| Bulkhead | Failure domain isolation | `reference/sidecar-bulkhead.md` |

## When to Use This Catalog

- Reviewing architecture that spans multiple services or processes
- Evaluating fault tolerance and resilience strategies
- Detecting system-level patterns in infrastructure configs (docker-compose, k8s manifests, service mesh configs)
- Recommending patterns for distributed transaction coordination
- Assessing whether a monolith-to-microservices migration is warranted

## When NOT to Use

- Single-process applications — use `design-patterns-gof` instead
- Application-layer architectural patterns (Clean, Hexagonal, DDD) — use `design-patterns-architecture`
- The system "might become distributed someday" — apply `pattern-principles` first

## Key Principle

> "If you can't build a monolith, you can't build microservices." — VoDaiLocz

System patterns add operational complexity (networking, observability, deployment orchestration). Only adopt them when the complexity they solve exceeds the complexity they introduce.

## Detection Signals

See `signatures/detection-rules.yaml` for infrastructure-level signals that indicate these patterns are present or needed.

## See Also

- `design-patterns` — Orchestrator workflow that delegates to this catalog
- `design-patterns-gof` — Gang of Four patterns (single-process)
- `design-patterns-architecture` — Application-layer architectural patterns
- `pattern-principles` — Iron Laws gate: no pattern without evidence of pain
- `code-anti-patterns` — Code smell taxonomy
- `complexity-scoring` — Objective complexity measurement
