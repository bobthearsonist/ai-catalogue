# Primitive Obsession

## Definition

Using primitive types (strings, integers, floats, booleans) to represent domain concepts that deserve their own type. The result is scattered validation, implicit formats, and meaningless variable names.

## Symptoms (language-agnostic)

- Email addresses, phone numbers, money amounts, or IDs are plain strings/ints throughout the codebase
- Same validation logic (format checking, range checking) appears in multiple places
- Function signatures contain multiple parameters of the same type (`fn transfer(string, string, int, int)` -- which string is source? target?)
- Comments or variable names carry meaning that the type system should carry: `// must be ISO 8601`, `emailStr`, `priceInCents`
- Bugs from type confusion: passing a user ID where a product ID was expected (both are ints)
- No central place defines what a valid `email` or `currency_amount` looks like

## Detection Heuristics

- **Repeated validation**: Same regex or range check for a concept appears in 3+ locations
- **Primitive parameters**: Functions with 3+ parameters of the same primitive type
- **Comment-as-type**: Comments describing the format or constraints of a primitive variable
- **Stringly-typed APIs**: Strings used for status, type, or mode values instead of enums
- **Missing type definitions**: Core business terms (email, money, SKU, coordinates) have no corresponding type/class

See also: `signatures/detection-heuristics.yaml` for regex-level rules.

## Typical Causes

- **"Just a string"**: Developer underestimates the complexity of a domain concept
- **Language friction**: Type creation is verbose in some languages, so developers skip it
- **Prototyping residue**: Quick hack used primitives; nobody upgraded them
- **Lack of domain modeling**: No up-front thinking about domain vocabulary
- **Misplaced pragmatism**: "It's not worth a whole class for this"

## Remediation Direction

1. **Introduce Value Object**: Create a type that encapsulates the primitive + its validation and behavior (e.g., `EmailAddress`, `Money`, `UserId`)
2. **Replace Type Code with Class/Enum**: Convert string/int status codes and type flags to proper enumerations
3. **Extract Class**: When a group of primitives always travel together (e.g., `latitude` + `longitude`), extract a `Coordinates` type
4. **Centralize validation**: Move format/range checks into the value object constructor (validate once, trust everywhere)
5. **Apply Builder** (GoF): If construction of the domain type is complex, use a builder to handle validation and assembly

## Related Patterns

| Pattern | How It Helps |
|---|---|
| **Builder** | Manages complex construction of domain value objects |
| **Factory Method** | Encapsulates creation of typed domain objects from raw data |
| **Strategy** | Replaces primitive-based branching with polymorphic behavior |
