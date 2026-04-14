# Clean Architecture

## Intent

Separate business logic from infrastructure concerns using concentric dependency layers. The innermost layer (Entities/Domain) knows nothing about the outer layers (Frameworks, UI, DB). All dependency arrows point inward.

Originated by Uncle Bob ("Uncle Bob"). Related to Onion Architecture (Jeffrey Palermo) and the broader family of "ports and adapters" thinking.

## Structure

Four concentric layers (inside-out):

1. **Entities** -- enterprise-wide business rules and domain objects. No dependencies on anything external.
2. **Use Cases (Application)** -- application-specific business rules. Orchestrates entities to fulfill a use case. Depends only on Entities.
3. **Interface Adapters** -- converts data between use case format and external format (controllers, presenters, gateways). Depends on Use Cases.
4. **Frameworks & Drivers** -- the outermost layer: web frameworks, databases, UI, external APIs. Depends on Interface Adapters.

**The Dependency Rule**: Source code dependencies must only point inward. Nothing in an inner layer can know anything about an outer layer -- no names, types, or functions.

## Signals (how to detect in a codebase)

- Directory structure mirrors layers: `domain/`, `application/`, `adapters/`, `infrastructure/` (or similar naming)
- Inner modules have zero imports from outer modules
- Interfaces defined in inner layers, implemented in outer layers
- Use case classes/functions orchestrate domain objects without referencing HTTP, DB, or UI
- Dependency injection wires outer implementations to inner interfaces at startup

## When to Use

- Applications where business logic is the primary complexity (not just CRUD)
- Systems that need to outlive their frameworks -- business rules survive UI or DB swaps
- Teams that want testable business logic without spinning up infrastructure
- Projects where multiple delivery mechanisms share the same core (API + CLI + queue consumers)

## When NOT to Use

- Simple CRUD applications where the "business logic" is just data shuffling -- the layer overhead isn't justified
- Prototypes or throwaway projects where speed matters more than structure
- Very small codebases (< 5k LOC) where the layer ceremony exceeds the complexity it manages
- Teams unfamiliar with the pattern -- partial adoption creates confusion worse than no adoption

## Pitfalls

- **Layer leakage**: Inner layers accidentally import from outer layers (especially ORM entities leaking into domain)
- **Over-abstraction**: Creating interfaces for everything even when there's only one implementation and no testing benefit
- **Anemic domain**: Entities become data bags with all logic in Use Cases -- misses the point of a rich domain model
- **DTO explosion**: Excessive data transfer objects at every boundary when a simpler approach would suffice
- **Rigid layer mapping**: Forcing every request through all four layers when some are pass-through

## Related Patterns

| Pattern | Relationship |
|---|---|
| **Hexagonal Architecture** | Shares the same core principle (isolate business logic); Hexagonal focuses on ports/adapters, Clean focuses on concentric layers |
| **DDD** | Clean Architecture's Entity layer maps naturally to DDD's domain model |
| **Repository** | Common implementation of the data access interface defined in the Use Case layer |
| **CQRS** | Can be applied within Clean Architecture's Use Case layer to separate read/write paths |
| **Facade (GoF)** | Interface Adapter layer often acts as a facade over Use Cases |
| **Adapter (GoF)** | Outer layer adapters implement inner layer interfaces |
