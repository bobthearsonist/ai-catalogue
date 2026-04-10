# Pattern Quality Evaluation Checklist

Criteria and scoring guidelines for assessing GoF pattern implementations.

---

## Evaluation Criteria

### 1. Correctness (0-10)

Does the implementation match the canonical pattern structure?

| Score | Description |
|-------|-------------|
| 9-10 | All participants present, relationships correct, follows canonical form exactly |
| 7-8 | Structure correct with minor deviations (e.g., simplified Director in Builder) |
| 5-6 | Core idea present but missing key participants or relationships |
| 3-4 | Partially implemented — some structural elements but significant gaps |
| 0-2 | Misidentified pattern or fundamentally incorrect structure |

**Check for**:
- All required participants/roles present
- Relationships match (inheritance, composition, delegation)
- Interface contracts respected
- Pattern intent achieved (not just surface resemblance)

### 2. Testability (0-10)

Can dependencies be mocked/stubbed/faked easily?

| Score | Description |
|-------|-------------|
| 9-10 | All dependencies injectable, easy to test in isolation, no global state |
| 7-8 | Mostly testable, minor friction (e.g., one hard-coded dependency) |
| 5-6 | Testable with effort (requires setup, partial mocking) |
| 3-4 | Difficult to test (global state, static coupling, hidden dependencies) |
| 0-2 | Untestable without major refactoring |

**Check for**:
- Dependencies injected (constructor, method, or property injection)
- No hard-coded `new` of collaborators inside pattern
- Interfaces/abstractions used for dependencies
- No reliance on global mutable state
- Test reset/cleanup possible

### 3. Single Responsibility (0-10)

Does each pattern participant do one thing only?

| Score | Description |
|-------|-------------|
| 9-10 | Each class/module has one clear purpose, no mixed concerns |
| 7-8 | Mostly focused, minor secondary responsibility |
| 5-6 | Some mixed concerns but manageable |
| 3-4 | Multiple unrelated responsibilities in key classes |
| 0-2 | God class — pattern participant does everything |

**Check for**:
- Each participant focused on its role
- No business logic in structural participants (e.g., Adapter doing computation)
- No UI/IO concerns mixed with domain logic
- Clear separation between pattern mechanics and application logic

### 4. Open/Closed Principle (0-10)

Can the pattern be extended without modifying existing code?

| Score | Description |
|-------|-------------|
| 9-10 | New variants added by creating new classes/functions, zero existing code changes |
| 7-8 | Extension requires minimal changes (e.g., adding to a registry) |
| 5-6 | Some modifications needed but contained |
| 3-4 | Extension requires changes to multiple existing files |
| 0-2 | Can't add variants without rewriting core logic |

**Check for**:
- New strategies/states/handlers/visitors can be added independently
- No switch/if-else in pattern core that grows with new types
- Registration or discovery mechanism for new variants
- Existing tests don't break when adding new variants

### 5. Documentation (0-10)

Is the pattern's intent and usage clear?

| Score | Description |
|-------|-------------|
| 9-10 | Pattern named and documented, rationale explained, usage examples present |
| 7-8 | Named correctly, basic documentation present |
| 5-6 | Recognizable but rationale unclear |
| 3-4 | No documentation, pattern discoverable only by reading code |
| 0-2 | Misleading names or documentation |

**Check for**:
- Pattern explicitly named (in comments, docs, or naming convention)
- Rationale documented (WHY this pattern, not just WHAT)
- Usage examples or entry points clear
- Descriptive naming (CreditCardPaymentStrategy, not Strategy1)

---

## Common Implementation Issues

### Cross-Pattern Issues
- **Hard-coded dependencies**: Singleton with `new` inside `getInstance`, Factory creating concrete types directly
- **God classes**: Facade or Mediator taking on too many responsibilities
- **Leaky abstractions**: Pattern exposing internal structure to clients
- **Missing error handling**: Pattern not addressing failure scenarios
- **Poor naming**: Generic names (Handler1, Strategy2) instead of descriptive (LoggingHandler, CreditPaymentStrategy)

### Pattern-Specific Anti-Patterns

| Pattern | Anti-Pattern | Fix |
|---------|-------------|-----|
| Singleton | Untestable global state | Use DI; provide reset for tests |
| Factory | Switch growing with each new type | Use registry/map instead of switch |
| Builder | No validation before build() | Validate required fields in build() |
| Adapter | Business logic in adapter | Adapter should only translate |
| Decorator | Order-dependent bugs | Document decoration order; test combinations |
| Facade | Facade becomes god object | Split into focused facades by subdomain |
| Observer | Memory leaks (undetached observers) | Use weak references or explicit lifecycle management |
| State | States tightly coupled to each other | States should only know about Context, not peer states |
| Strategy | Client must know all strategies | Provide discovery or configuration mechanism |
| Command | No undo when needed later | Design for undo from the start |
| Visitor | Breaks when adding element types | Only use when element hierarchy is stable |
| Chain of Responsibility | Unhandled requests silently dropped | Add default/fallback handler at end of chain |
| Mediator | Mediator knows too much | Limit mediator to routing; keep logic in colleagues |

---

## Language-Specific Anti-Patterns

| Language | Anti-Pattern | Idiomatic Alternative |
|----------|-------------|----------------------|
| Python | Class-based Singleton via `__new__` | Module-level instance variable |
| Python | Formal interface classes for Strategy | First-class functions / callables |
| Go | Class-based patterns with inheritance | Composition + interfaces + function types |
| Go | Singleton via mutex-guarded global | `sync.Once` + package-level var |
| Rust | Global mutable Singleton | `OnceLock` or pass state explicitly |
| Rust | Inheritance-based patterns | Trait composition + enum dispatch |
| Java | Raw `Cloneable` for Prototype | Copy constructors or factory methods |
| C# | Overusing class-based Strategy | `Func<T>` / `Action<T>` delegates |
| TypeScript | Heavy class hierarchies for patterns | Functions, discriminated unions, composition |

---

## Scoring Summary Template

```json
{
  "file": "<file path>",
  "pattern": "<pattern name>",
  "lines": "<line range>",
  "language": "<detected language>",
  "scores": {
    "correctness": 0,
    "testability": 0,
    "single_responsibility": 0,
    "open_closed": 0,
    "documentation": 0,
    "overall": 0.0
  },
  "details": {
    "<criterion>": {
      "score": 0,
      "rationale": "<why this score>",
      "issues": ["<specific issue>"],
      "suggestions": ["<improvement>"]
    }
  },
  "recommendations": [
    {
      "priority": "high|medium|low",
      "suggestion": "<what to do>",
      "rationale": "<why>"
    }
  ]
}
```

**Overall score** = weighted average: `(correctness * 0.25) + (testability * 0.25) + (srp * 0.2) + (ocp * 0.2) + (documentation * 0.1)`
