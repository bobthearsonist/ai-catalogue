# Feature Envy

## Definition

A method or function that uses another module's data and behavior more than its own. The logic "envies" the features of a different class -- it would be more at home somewhere else.

## Symptoms (language-agnostic)

- Method calls getters/accessors on another object 3+ times while using few or none of its own fields
- Function receives an object and picks apart its internals rather than asking the object to do the work
- Long chains of property access: `order.customer.address.city.zipCode`
- Module's import list is dominated by a single other module
- Method could be moved to the other class with fewer parameters and simpler logic
- "Tell, Don't Ask" principle is violated -- code asks for data, then computes, rather than telling the object to compute

## Detection Heuristics

- **Foreign reference ratio**: Method references another module's members more than its own (> 3:1 ratio)
- **Parameter drilling**: Function takes an object only to access its sub-properties repeatedly
- **Getter chains**: 3+ chained property accesses (`a.b.c.d`)
- **Concentrated imports**: One module contributes > 60% of a method's external references
- **Law of Demeter violations**: Method accesses objects returned by other objects (navigating the object graph)

See also: `signatures/detection-heuristics.yaml` for regex-level rules.

## Typical Causes

- **Misplaced logic**: Behavior was written in the wrong module during initial development
- **Anemic domain model**: Domain objects expose data but contain no behavior
- **Procedural thinking**: Developer thinks in terms of "get data, process it" rather than "ask object to do it"
- **Gradual drift**: Logic accumulates in a convenient location rather than the correct one
- **Incomplete refactoring**: Data was moved but behavior wasn't moved with it

## Remediation Direction

1. **Move Method**: Relocate the method to the class whose data it primarily uses
2. **Extract and Move**: If only part of the method envies the other class, extract that part and move it
3. **Enrich the domain object**: Add behavior to the data-holding class so callers can tell rather than ask
4. **Apply Visitor** (GoF): If the envious logic legitimately varies independently from the data structure, formalize it as a visitor
5. **Introduce delegation**: Have the owning class expose a higher-level operation instead of raw data

## Related Patterns

| Pattern | How It Helps |
|---|---|
| **Strategy** | Encapsulates algorithm that was envying another object's data |
| **Visitor** | Formalizes external operations over a stable data structure |
| **Command** | Encapsulates an operation with the data it needs |
