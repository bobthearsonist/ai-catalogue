---
name: design-patterns
description: >-
  Use for design advice, pattern named or not: if/else or switch chains growing
  per new type; copy-pasted variants; sprawling constructors or awkward object
  setup; over-engineered factories or wrappers; judging if an abstraction or
  encapsulation is good; structuring or refactoring so changes stay local;
  antipatterns; clean code, maintainability or readability reviews;
  finding or rating patterns. Recommends simpler structure. Read-only: never
  edits code; in-place cleanup belongs to clean-code.
allowed-tools: Read, Grep, Glob
effort: high
tags: [design-patterns, refactoring, architecture, language-agnostic]
---

> **Attribution**:
> - Workflow structure and operating modes adapted from [FlorianBruniaux/ccboard](https://github.com/FlorianBruniaux/ccboard/blob/main/.claude/skills/design-patterns/SKILL.md) by [Florian Bruniaux](https://github.com/FlorianBruniaux)
> - Cross-cutting scoring, anti-pattern taxonomy, and Iron Laws methodology sourced from [VoDaiLocz/Design-Patterns](https://github.com/VoDaiLocz/Design-Patterns/blob/main/skills/design-patterns/SKILL.md) by [VoDaiLocz](https://github.com/VoDaiLocz)
> - Language-agnostic generalization and skill decomposition: bobthearsonist/ai-catalogue

**Purpose**: Give direct design advice, and orchestrate design pattern detection, suggestion, and evaluation across any codebase. This is a **workflow skill** — pattern catalogs and cross-cutting analysis live in dedicated sibling skills.

## Operating Modes

### Quick Advice (default)

**Trigger**: Any request that does not explicitly ask for a report, scan, audit or score, including advice about code the user pasted, described or pointed to
**Output**: Direct answer at the requested length and format; no JSON or Markdown report

- Recommend a concrete structure or simplification for the code in question.
- Prefer a language-native idiom when one fits.
- Before proposing an abstraction, say briefly what to verify (e.g. how many variants exist, how often they change). Add no layer without demonstrated pain.
- Read or search the repository only when the user points to code there or asks about their codebase, and only as far as the answer needs.
- Load a sibling skill only when it adds something specific to the answer.

Skip the Methodology phases and Output Formats below; they serve Modes 1-3, used only when the user explicitly asks for a report, scan, audit or score.

### Mode 1: Detection

**Trigger**: User explicitly requests a pattern detection scan or report over files or a codebase
**Output**: JSON report of patterns found with confidence scores and stack context

```
1. Language & Stack Detection (project files, build configs, imports)
2. Pattern Search (Glob for candidates -> Grep for signatures -> Read for validation)
3. Classification (native to language/framework vs custom implementations)
4. Confidence Scoring (0.0-1.0 based on detection rules)
5. JSON Report Generation
```

### Mode 2: Suggestion

**Trigger**: User explicitly requests a refactoring report or audit of files or a codebase
**Output**: Markdown report with prioritized suggestions and language-adapted examples

```
1. Code Smell Detection (anti-pattern heuristics)
2. Pattern Matching (map smell -> applicable patterns)
3. Language & Framework Adaptation (native equivalents)
4. Priority Ranking (impact x feasibility)
5. Markdown Report with Language-Specific Examples
```

### Mode 3: Evaluation

**Trigger**: User explicitly requests a scored or audit-style pattern quality assessment
**Output**: JSON report with scores per evaluation criterion and recommendations

```
1. Pattern Identification
2. Criteria Assessment (correctness, testability, SOLID, documentation)
3. Issue Detection (common mistakes, anti-patterns)
4. Scoring (0-10 per criterion, weighted overall)
5. JSON Report with Recommendations
```

Mode selection guide: `checklists/mode-selection.md`

## Methodology

### Phase 1: Language & Stack Detection

Detect language from project files, build configs, and file extensions. Detect framework from indicators and dependencies.

**Output**: Language, version, paradigm, framework, secondary tools, confidence score, idiom notes.

### Phase 2: Pattern Detection

Consult catalog skill(s) for pattern signatures and reference data:
- **GoF patterns**: `design-patterns-gof` (23 patterns — detection rules, stack patterns, evaluation criteria)
- **Architecture patterns**: `design-patterns-architecture` (Clean, Hexagonal, DDD, Repository, CQRS)
- **System patterns**: `design-patterns-system` (Microservices, Saga, Circuit Breaker, Sidecar, Bulkhead)

Workflow: Glob for candidates -> Grep for signatures -> Read for validation -> Confidence scoring.

### Phase 3: Code Smell Detection

Consult cross-cutting skills for smell detection and complexity assessment:
- **Anti-patterns**: `code-anti-patterns` (God Object, Shotgun Surgery, Feature Envy, Primitive Obsession, Logic Leakage, Tight Coupling, Spaghetti Code)
- **Complexity metrics**: `complexity-scoring` (Size/Coupling/Cohesion/Testability, composite score /20)

Map detected smells to applicable patterns from the catalog skills.

### Phase 4: Language-Aware Suggestions

```
IF custom pattern AND language has native equivalent:
  SUGGEST native idiom (from catalog's stack-patterns data)

ELSE IF code smell detected AND pattern missing:
  IF framework provides pattern: suggest framework-native
  ELSE: suggest idiomatic implementation for detected language

ELSE IF pattern implemented incorrectly:
  PROVIDE refactoring steps (from catalog's evaluation criteria)
```

### Phase 5: Quality Evaluation

Consult `pattern-principles` for Iron Laws compliance, then evaluate against catalog criteria:
1. **Correctness (0-10)**: Matches canonical structure?
2. **Testability (0-10)**: Dependencies mockable/injectable?
3. **Single Responsibility (0-10)**: One purpose per participant?
4. **Open/Closed (0-10)**: Extensible without modification?
5. **Documentation (0-10)**: Intent clear, naming descriptive?

**Overall** = `(correctness * 0.25) + (testability * 0.25) + (srp * 0.2) + (ocp * 0.2) + (docs * 0.1)`

## Delegation Map

In Modes 1-3, load each sibling with the Skill tool before its phase. Installed as a plugin they are namespaced, e.g. `design-patterns:design-patterns-gof`.

| Phase | Skill | What it provides |
|-------|-------|------------------|
| Phase 2 (Pattern Detection) | `design-patterns-gof` | 23 GoF patterns: detection rules, signatures, stack patterns |
| Phase 2 (Pattern Detection) | `design-patterns-architecture` | Architecture patterns: Clean, Hexagonal, DDD, Repository, CQRS |
| Phase 2 (Pattern Detection) | `design-patterns-system` | System patterns: Microservices, Saga, Circuit Breaker, Sidecar, Bulkhead |
| Phase 3 (Smell Detection) | `code-anti-patterns` | Anti-pattern taxonomy and detection heuristics |
| Phase 3 (Complexity) | `complexity-scoring` | Size/Coupling/Cohesion/Testability metrics (1-5 each, /20 composite) |
| Phase 5 (Evaluation) | `pattern-principles` | Iron Laws of pattern application |
| Phase 5 (Evaluation) | `design-patterns-gof` | Pattern evaluation criteria and scoring template |

## Output Formats

### Detection Mode (JSON)

```json
{
  "metadata": { "scan_date": "...", "scope": "src/", "files_scanned": 147 },
  "stack_detected": {
    "language": "typescript", "framework": "react", "confidence": 0.95
  },
  "patterns_found": {
    "singleton": [{ "file": "...", "lines": "...", "confidence": 0.85, "type": "custom" }]
  },
  "summary": { "total_patterns": 7, "by_category": { "creational": 2, "structural": 3, "behavioral": 2 } },
  "recommendations": ["..."]
}
```

### Suggestion Mode (Markdown)

Prioritized suggestions with language-adapted code examples, impact estimates, and effort ratings.

### Evaluation Mode (JSON)

```json
{
  "file": "...", "pattern": "singleton", "language": "typescript",
  "scores": { "correctness": 8, "testability": 4, "single_responsibility": 9, "open_closed": 7, "documentation": 6, "overall": 6.8 },
  "recommendations": [{ "priority": "high", "suggestion": "...", "rationale": "..." }]
}
```

## Constraints

- **Read-Only Analysis**: This skill only analyzes and suggests, never modifies code
- **User Decision**: All suggestions require explicit user approval before implementation
- **Language Coverage**: Best coverage for Python, Go, Rust, Java, C#, TypeScript/JavaScript; partial for Ruby, Kotlin, Swift, C++, PHP

## See Also

- `design-patterns-gof` -- GoF pattern catalog (23 patterns)
- `design-patterns-architecture` -- architecture pattern catalog
- `design-patterns-system` -- system pattern catalog
- `pattern-principles` -- Iron Laws governing pattern application
- `code-anti-patterns` -- anti-pattern taxonomy and detection
- `complexity-scoring` -- code complexity metrics

## Version

**Skill Version**: 3.0.0
**Based On**: [FlorianBruniaux/ccboard design-patterns skill v1.0.0](https://github.com/FlorianBruniaux/ccboard/blob/main/.claude/skills/design-patterns/SKILL.md)
**Last Updated**: 2026-04-10
