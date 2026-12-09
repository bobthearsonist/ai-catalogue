# Shotgun Surgery

## Definition

A single logical change requires simultaneous edits across many files or modules. The knowledge or responsibility is scattered, so even small modifications ripple through the codebase.

Opposite of: Divergent Change (one module changes for many reasons). Shotgun Surgery: one reason causes changes in many modules.

## Symptoms (language-agnostic)

- Adding a field to a domain concept requires editing 5+ files (model, serializer, validator, controller, test, migration, docs)
- Renaming a concept triggers find-and-replace across many modules
- Feature flags or configuration changes touch multiple layers
- Identical logic is duplicated across several locations with minor variations
- "Forgot to update X" bugs appear regularly after changes
- Code reviews frequently catch missed files

## Detection Heuristics

- **Change coupling**: Commits frequently touch the same set of 5+ files together
- **Duplicated logic**: Same conditional, calculation, or mapping appears in 3+ locations
- **Scattered constants**: Magic strings or values for the same concept appear in multiple files
- **Parallel structures**: Arrays, enums, or switch cases that must stay synchronized across files
- **Grep reveals scatter**: Searching for a domain term hits 10+ files across multiple directories

See also: `signatures/detection-heuristics.yaml` for regex-level rules.

## Typical Causes

- **Missing abstraction**: No single module owns the concept being changed
- **Copy-paste reuse**: Developers duplicate logic rather than extracting shared code
- **Anemic domain model**: Domain objects are data-only; logic is scattered across services, controllers, helpers
- **Over-layering**: Too many architectural layers, each requiring its own representation of the same concept
- **No DRY enforcement**: Code reviews don't catch duplication

## Remediation Direction

1. **Identify the scattered concept**: What single idea is spread across files?
2. **Extract to single module**: Consolidate logic, constants, and validation for that concept
3. **Apply Move Method/Field**: Relocate logic to the module that owns the data
4. **Introduce domain object**: If a concept is represented as primitives everywhere, create a proper type (see also: Primitive Obsession)
5. **Use Observer or Event system**: If changes need to propagate, make it explicit rather than manual

## Related Patterns

| Pattern | How It Helps |
|---|---|
| **Observer** | Replaces manual update loops with subscribe/notify |
| **Mediator** | Centralizes coordination that was scattered across modules |
| **Facade** | Provides single entry point for cross-cutting operations |
| **Factory Method** | Centralizes creation logic that was duplicated |
