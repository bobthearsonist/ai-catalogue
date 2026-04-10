---
name: design-patterns
description: Use when analyzing codebase for GoF design patterns, recommending pattern-based refactoring, evaluating pattern implementation quality, or detecting code smells that suggest pattern application — works with any programming language
allowed-tools: Read, Grep, Glob
context: fork
agent: specialist
effort: high
tags: [design-patterns, gof, refactoring, architecture, language-agnostic]
---

> **Attribution**: Adapted from [FlorianBruniaux/ccboard](https://github.com/FlorianBruniaux/ccboard/blob/main/.claude/skills/design-patterns/SKILL.md) — original skill by [Florian Bruniaux](https://github.com/FlorianBruniaux), tailored for TypeScript/JavaScript. This version generalizes to all programming languages while preserving the original's thoroughness and structure.

**Purpose**: Detect, suggest, and evaluate Gang of Four (GoF) design patterns in any codebase with language-aware and framework-aware adaptations.

## Core Capabilities

1. **Language & Stack Detection**: Identify primary language, runtime, and frameworks (any ecosystem)
2. **Pattern Detection**: Find existing implementations of all 23 GoF patterns
3. **Smart Suggestions**: Recommend patterns to fix code smells, using language-native idioms
4. **Quality Evaluation**: Assess pattern implementation quality against best practices

## Operating Modes

### Mode 1: Detection

**Trigger**: User requests pattern detection or analysis
**Output**: JSON report of patterns found with confidence scores and stack context

```
1. Language & Stack Detection (project files, build configs, imports)
2. Pattern Search (Glob for candidates -> Grep for signatures -> Read for validation)
3. Classification (native to language/framework vs custom implementations)
4. Confidence Scoring (0.0-1.0 based on detection rules)
5. JSON Report Generation
```

### Mode 2: Suggestion

**Trigger**: User requests pattern suggestions or refactoring advice
**Output**: Markdown report with prioritized suggestions and language-adapted examples

```
1. Code Smell Detection (from signatures/code-smells.yaml)
2. Pattern Matching (map smell -> applicable patterns)
3. Language & Framework Adaptation (from signatures/stack-patterns.yaml)
4. Priority Ranking (impact x feasibility)
5. Markdown Report with Language-Specific Examples
```

### Mode 3: Evaluation

**Trigger**: User requests pattern quality assessment
**Output**: JSON report with scores per evaluation criterion (from checklists/pattern-evaluation.md)

```
1. Pattern Identification
2. Criteria Assessment (correctness, testability, SOLID, documentation)
3. Issue Detection (common mistakes, anti-patterns)
4. Scoring (0-10 per criterion, weighted overall)
5. JSON Report with Recommendations
```

## Methodology

### Phase 1: Language & Stack Detection

Detect language from project files, build configs, and file extensions. Detect framework from indicators and dependencies. Full detection rules in `signatures/stack-patterns.yaml`.

**Output**: Language, version, paradigm, framework, secondary tools, confidence score, idiom notes.

### Phase 2: Pattern Detection

1. **Glob Phase**: Find candidates by naming convention (from `signatures/detection-rules.yaml` file_patterns)
2. **Grep Phase**: Search for pattern signatures (from `signatures/detection-rules.yaml` signatures)
3. **Read Phase**: Validate structure — parse definitions, verify relationships, check completeness

**Confidence**: 0.9-1.0 (high), 0.7-0.89 (good), 0.5-0.69 (medium), 0.3-0.49 (low), <0.3 (noise)

**Classification**: `native` (language/framework built-in), `custom` (manual), `library` (third-party), `idiomatic` (language convention replacing formal pattern)

### Phase 3: Code Smell Detection

Map code smells to applicable patterns. Full smell definitions and detection heuristics in `signatures/code-smells.yaml`.

Key smells: switch-on-type, long parameter lists (>4), global mutable state, duplicated state conditionals, scattered notifications, complex object creation, tight coupling to concrete types, deep nesting for features, large multi-responsibility classes.

### Phase 4: Language-Aware Suggestions

```
IF custom pattern AND language has native equivalent:
  SUGGEST native idiom (from signatures/stack-patterns.yaml)

ELSE IF code smell detected AND pattern missing:
  IF framework provides pattern: suggest framework-native
  ELSE: suggest idiomatic implementation for detected language

ELSE IF pattern implemented incorrectly:
  PROVIDE refactoring steps (from checklists/pattern-evaluation.md)
```

### Phase 5: Quality Evaluation

Criteria (details in `checklists/pattern-evaluation.md`):
1. **Correctness (0-10)**: Matches canonical structure?
2. **Testability (0-10)**: Dependencies mockable/injectable?
3. **Single Responsibility (0-10)**: One purpose per participant?
4. **Open/Closed (0-10)**: Extensible without modification?
5. **Documentation (0-10)**: Intent clear, naming descriptive?

**Overall** = `(correctness * 0.25) + (testability * 0.25) + (srp * 0.2) + (ocp * 0.2) + (docs * 0.1)`

## Output Formats

### Detection Mode (JSON)

```json
{
  "metadata": {
    "scan_date": "2026-01-21T10:30:00Z",
    "scope": "src/",
    "files_scanned": 147,
    "execution_time_ms": 2341
  },
  "stack_detected": {
    "language": "typescript",
    "version": "5.3",
    "paradigm": ["object-oriented", "functional", "static-typing"],
    "framework": "react",
    "framework_version": "18.2.0",
    "secondary": ["zustand", "prisma"],
    "detection_sources": ["package.json", "tsconfig.json", "37 *.tsx files"],
    "confidence": 0.95
  },
  "patterns_found": {
    "singleton": [
      {
        "file": "src/lib/api-client.ts",
        "lines": "5-28",
        "confidence": 0.85,
        "type": "custom",
        "signals": ["private constructor", "static getInstance", "private static instance"],
        "note": "Consider using React Context instead for better testability"
      }
    ],
    "observer": [
      {
        "file": "src/hooks/useAuth.ts",
        "lines": "12-45",
        "confidence": 0.92,
        "type": "native",
        "implementation": "React useState + useEffect",
        "note": "Correctly using React's built-in observer pattern"
      }
    ],
    "factory": [
      {
        "file": "src/services/notification-factory.ts",
        "lines": "8-67",
        "confidence": 0.78,
        "type": "custom",
        "signals": ["createNotification method", "type discrimination", "returns interface"]
      }
    ]
  },
  "summary": {
    "total_patterns": 7,
    "native_to_stack": 4,
    "custom_implementations": 3,
    "by_category": {
      "creational": 2,
      "structural": 3,
      "behavioral": 2
    },
    "by_confidence": {
      "high": 5,
      "medium": 2,
      "low": 0
    }
  },
  "recommendations": [
    "Consider replacing custom Singleton (api-client.ts) with React Context for better DI",
    "Review Factory pattern (notification-factory.ts) - could be simplified with strategy pattern"
  ]
}
```

### Suggestion Mode (Markdown)

````markdown
# Design Pattern Suggestions

**Scope**: `src/payment/`
**Stack**: React 18 + TypeScript + Stripe
**Date**: 2026-01-21

---

## High Priority

### 1. Strategy Pattern → `src/payment/processor.ts:45-89`

**Code Smell**: Switch statement on payment type (4 cases, 78 lines)

**Current Implementation** (lines 52-87):
```typescript
switch (paymentType) {
  case 'credit':
    // 20 lines of credit card logic
    break;
  case 'paypal':
    // 15 lines of PayPal logic
    break;
  case 'crypto':
    // 18 lines of crypto logic
    break;
  case 'bank':
    // 12 lines of bank transfer logic
    break;
}
```

**Recommended (Stack-adapted Strategy)**:
```typescript
// Define strategy interface
interface PaymentStrategy {
  process: (amount: number) => Promise<PaymentResult>;
}

// Custom hooks as strategies (React-adapted)
const useCreditPayment = (): PaymentStrategy => ({
  process: async (amount) => { /* credit logic */ }
});

// Strategy selection hook
const usePaymentStrategy = (type: PaymentType): PaymentStrategy => {
  const strategies = {
    credit: useCreditPayment(),
    paypal: usePaypalPayment(),
    crypto: useCryptoPayment(),
    bank: useBankPayment(),
  };
  return strategies[type];
};
```

**Impact**:
- **Complexity**: Reduces cyclomatic complexity from 12 to 2
- **Extensibility**: New payment methods = new hook, no modification to existing code
- **Testability**: Each strategy hook can be tested in isolation
- **Effort**: ~2 hours (extract logic into hooks, add tests)

---

## Summary

- **Total suggestions**: 4
- **High priority**: 2 (Strategy, Observer)
- **Medium priority**: 2 (Builder, Facade)
- **Estimated total effort**: ~6 hours
- **Primary benefits**: Reduced complexity, improved testability, stack-native idioms
````

### Evaluation Mode (JSON)

```json
{
  "file": "src/services/config-singleton.ts",
  "pattern": "singleton",
  "lines": "5-34",
  "language": "typescript",
  "scores": {
    "correctness": 8,
    "testability": 4,
    "single_responsibility": 9,
    "open_closed": 7,
    "documentation": 6,
    "overall": 6.8
  },
  "details": {
    "correctness": {
      "score": 8,
      "rationale": "Implements singleton structure correctly with private constructor and static getInstance",
      "issues": ["Missing thread-safety consideration (not critical in JS single-threaded context)"]
    },
    "testability": {
      "score": 4,
      "rationale": "Hard to mock or reset instance in tests",
      "issues": [
        "No reset method for test isolation",
        "Static instance makes dependency injection impossible",
        "Tests must run in specific order or share state"
      ],
      "suggestions": [
        "Add resetInstance() method for tests (with appropriate guards)",
        "Consider using dependency injection instead"
      ]
    }
  },
  "recommendations": [
    {
      "priority": "high",
      "suggestion": "Add test-friendly reset mechanism or refactor to use DI",
      "rationale": "Current implementation makes testing difficult"
    }
  ]
}
```

## Usage Examples

```bash
# Detection
/design-patterns detect src/
/design-patterns detect src/ --category=creational
/design-patterns detect src/ --pattern=singleton

# Suggestions
/design-patterns suggest src/payment/
/design-patterns suggest src/ --smell=switch-on-type
/design-patterns suggest src/ --priority=high

# Evaluation
/design-patterns evaluate src/services/api-client.ts
/design-patterns evaluate src/ --pattern=singleton
/design-patterns evaluate src/ --detailed
```

## Constraints & Guidelines

### Read-Only Analysis
- **No modifications**: This skill only analyzes and suggests, never modifies code
- **No file creation**: Does not generate refactored code files
- **User decision**: All suggestions require explicit user approval before implementation

### Language Coverage
- **Supported**: Any language with class/struct/interface/trait constructs or functional equivalents
- **Best coverage** (full idiom tables): Python, Go, Rust, Java, C#, TypeScript/JavaScript
- **Partial coverage** (detection + some idioms): Ruby, Kotlin, Swift, C++, PHP
- **Functional languages**: Patterns manifest differently (closures as Strategy, modules as Facade); skill adapts detection accordingly

### Pattern Coverage
- **Creational (5)**: Singleton, Factory Method, Abstract Factory, Builder, Prototype
- **Structural (7)**: Adapter, Bridge, Composite, Decorator, Facade, Flyweight, Proxy
- **Behavioral (11)**: Chain of Responsibility, Command, Iterator, Mediator, Memento, Observer, State, Strategy, Template Method, Visitor, Interpreter

### Performance Considerations
- **Large codebases (>500 files)**: Use `--scope` to limit scan to specific directories
- **Parallel search**: Grep searches run independently for each pattern
- **Caching**: Stack detection results cached per session to avoid redundant config reads

## Integration with Other Skills

This skill can be inherited by:
- `refactoring-specialist` → Provides pattern knowledge for refactoring
- `code-reviewer` → Adds pattern detection to review process
- `architecture-advisor` → Informs architectural decisions with pattern usage

## Reference Files

- `reference/patterns-index.yaml` — Machine-readable index of 23 patterns with metadata and confusion pairs
- `reference/creational.md` — Creational patterns: structure, signals, pitfalls, language idioms
- `reference/structural.md` — Structural patterns: structure, signals, pitfalls, language idioms
- `reference/behavioral.md` — Behavioral patterns: structure, signals, pitfalls, language idioms, confusion matrix
- `signatures/detection-rules.yaml` — File patterns, grep signatures, confidence scoring rules
- `signatures/code-smells.yaml` — Code smell definitions, detection heuristics, pattern mappings
- `signatures/stack-patterns.yaml` — Language/framework detection rules and native pattern equivalents
- `checklists/pattern-evaluation.md` — Quality evaluation criteria, scoring guidelines, anti-pattern checklist

## Version

**Skill Version**: 2.0.0
**Based On**: [FlorianBruniaux/ccboard design-patterns skill v1.0.0](https://github.com/FlorianBruniaux/ccboard/blob/main/.claude/skills/design-patterns/SKILL.md)
**Last Updated**: 2026-04-10
