# Design Patterns Claude Plugin

`design-patterns` is a Claude-format plugin for language-agnostic pattern
detection, refactoring suggestions, implementation evaluation, anti-pattern
diagnosis, complexity scoring, and design-principle guidance.

## Bundled skills

| Skill | Purpose |
| --- | --- |
| `design-patterns` | Orchestrates detection, suggestion, and evaluation modes across the bundle. |
| `design-patterns-gof` | Detects and evaluates the 23 Gang of Four patterns. |
| `design-patterns-architecture` | Covers Clean Architecture, Hexagonal Architecture, DDD, Repository, and CQRS. |
| `design-patterns-system` | Covers Microservices, Saga, Circuit Breaker, Sidecar, and Bulkhead patterns. |
| `code-anti-patterns` | Diagnoses common code smells and recommends targeted corrections. |
| `complexity-scoring` | Scores size, coupling, cohesion, and testability on a 20-point scale. |
| `pattern-principles` | Gates pattern adoption on demonstrated pain and maintainability. |

## Install

Clone the catalogue and load the plugin directory directly with Claude Code:

```bash
git clone https://github.com/bobthearsonist/ai-catalogue.git
cd ai-catalogue
claude --plugin-dir ./plugins/design-patterns
```

For a sparse checkout, include `plugins/design-patterns`:

```bash
git sparse-checkout set plugins/design-patterns
```

## Use

Ask Claude to analyze patterns, diagnose a code smell, score complexity, or
evaluate a proposed refactoring. For broad analysis, invoke `design-patterns`;
the workflow draws on the six specialized companion skills as needed. Individual
skills can also be named directly, for example `code-anti-patterns`,
`complexity-scoring`, or `design-patterns-system`.

The plugin is read-only: it reports findings and recommendations for explicit
approval before code changes are made.
