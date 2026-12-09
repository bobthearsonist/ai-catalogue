# Spaghetti Code

## Definition

Code with tangled, hard-to-follow control flow where execution jumps unpredictably through nested conditionals, deeply embedded loops, early returns, gotos, exceptions-as-control-flow, or callback chains. No clear structure or decomposition.

## Symptoms (language-agnostic)

- Cyclomatic complexity exceeds 15 for a single function/method
- Nesting depth exceeds 4 levels (if inside if inside loop inside try)
- Multiple early returns, breaks, and continues scattered throughout a function
- Callback chains nested 3+ levels deep ("callback hell" / "pyramid of doom")
- Function body exceeds 50 lines with no extracted helpers
- Control flow requires careful line-by-line reading to understand -- cannot be summarized at a glance
- Developers add a comment "// TODO: refactor this" and never do

## Detection Heuristics

- **Cyclomatic complexity**: Exceeds 15 per function (count of independent execution paths)
- **Nesting depth**: Indentation exceeds 4 levels
- **Function length**: Single function/method > 50 LOC
- **Mixed concerns in flow**: Same function handles input parsing, business logic, error handling, and output formatting
- **Flag-driven logic**: Boolean parameters that switch behavior inside a function (`if (flag) { ... } else { ... }` spanning most of the function body)
- **Exception-as-control-flow**: Catch blocks that control normal execution paths, not just error handling

See also: `signatures/detection-heuristics.yaml` for regex-level rules.

## Typical Causes

- **No decomposition discipline**: Developer writes everything in one function
- **Incremental growth**: Requirements added as `if` branches to existing functions
- **Callback-based async**: Language or framework forces nested callbacks (pre-async/await era)
- **Error handling bolted on**: Try/catch added around existing logic without restructuring
- **Copy-paste modification**: Copied logic modified with flags instead of abstracted
- **Time pressure**: "Ship now, refactor later" -- later never comes

## Remediation Direction

1. **Extract Method**: Break long functions into named sub-functions, each with a single responsibility
2. **Replace nested conditionals with guard clauses**: Early returns for edge cases reduce nesting
3. **Apply Strategy** (GoF): Replace flag-driven branching with polymorphic strategies
4. **Apply Chain of Responsibility** (GoF): Replace nested handler if/else with a processing pipeline
5. **Apply Command** (GoF): Encapsulate operations to flatten callback structures
6. **Flatten async code**: Use async/await, promises, or coroutines to replace callback pyramids
7. **Apply State** (GoF): If control flow is driven by state transitions, make states explicit

## Related Patterns

| Pattern | How It Helps |
|---|---|
| **Strategy** | Replaces conditional branching with interchangeable algorithms |
| **State** | Makes state transitions explicit, replacing state-checking conditionals |
| **Chain of Responsibility** | Flattens nested handler cascades into a pipeline |
| **Command** | Encapsulates operations, enabling queuing and undo instead of inline logic |
| **Template Method** | Defines algorithm skeleton; subclasses fill in varying steps |
| **Decorator** | Replaces nested feature-flag conditionals with stackable wrappers |
