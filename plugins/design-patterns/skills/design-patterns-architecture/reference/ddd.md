# Domain-Driven Design (DDD)

## Intent

Model complex business domains explicitly in code using a shared vocabulary (Ubiquitous Language) between developers and domain experts. Organize the system around bounded contexts that encapsulate distinct domain models, and use tactical patterns (aggregates, entities, value objects, domain events) to express domain rules clearly.

Originated by Eric Evans (2003). DDD is both a strategic approach (bounded contexts, context mapping) and a tactical toolkit (aggregates, repositories, domain events).

## Structure

### Strategic Patterns

- **Bounded Context**: A boundary within which a particular domain model is defined and applicable. Different contexts may use the same term differently (e.g., "Account" in Billing vs. Identity).
- **Context Map**: Documents how bounded contexts relate -- shared kernel, customer-supplier, conformist, anti-corruption layer, etc.
- **Ubiquitous Language**: Domain experts and developers use identical terms in conversation, documentation, and code.

### Tactical Patterns

- **Entity**: An object defined by its identity (not attributes). Two entities with the same attributes but different IDs are different objects. Has a lifecycle.
- **Value Object**: An object defined by its attributes, not identity. Immutable. Two value objects with the same attributes are equal (e.g., `Money(100, "USD")`).
- **Aggregate**: A cluster of entities and value objects treated as a single unit for data changes. One entity is the **aggregate root** -- all external access goes through it.
- **Domain Event**: A record of something that happened in the domain. Decouples bounded contexts and enables eventual consistency.
- **Domain Service**: Business logic that doesn't naturally belong to any single entity or value object.
- **Repository**: Provides collection-like access to aggregates (see Repository + CQRS reference).
- **Factory**: Encapsulates complex aggregate creation.

## Signals (how to detect in a codebase)

- Directory structure organized by domain concept, not technical layer (e.g., `ordering/`, `shipping/`, `billing/` instead of `models/`, `services/`, `controllers/`)
- Classes named after domain concepts using the ubiquitous language (not generic technical names)
- Value objects that enforce invariants in their constructor (e.g., `EmailAddress` validates format)
- Aggregate roots that protect internal consistency -- no direct access to child entities from outside
- Domain events published when significant state changes occur
- Anti-corruption layers at boundaries between contexts

## When to Use

- Complex business domains where rules are the primary source of difficulty (fintech, healthcare, logistics, insurance)
- Systems where domain experts and developers need to communicate precisely
- Large codebases (50k+ LOC) that benefit from explicit boundaries between subdomains
- Teams building long-lived systems where the domain model will evolve over years
- Microservice architectures where each service owns a bounded context

## When NOT to Use

- CRUD-heavy applications with trivial business rules -- DDD adds ceremony without payoff
- Technical infrastructure projects (CI/CD tools, monitoring, logging) where there's no "domain" to model
- Small teams with simple domains -- the overhead of formal modeling isn't justified
- Early-stage startups where the domain is still being discovered -- premature DDD can lock in the wrong model
- When the team lacks access to domain experts to validate the ubiquitous language

## Pitfalls

- **DDD cargo cult**: Using DDD vocabulary (aggregate, bounded context) without actually modeling the domain -- just renaming existing code
- **Anemic domain model**: Entities and value objects are pure data containers; all logic lives in services. Misses the core benefit of DDD.
- **Aggregate oversize**: Making aggregates too large, leading to contention and performance issues. Aggregates should be as small as consistency rules allow.
- **Premature context splitting**: Defining bounded contexts before understanding the domain well enough -- creates artificial boundaries that make things harder
- **Ignoring strategic DDD**: Jumping to tactical patterns (entities, repositories) without doing strategic work (context mapping) first
- **Ubiquitous language drift**: Code terms diverge from domain expert terminology over time

## Related Patterns

| Pattern | Relationship |
|---|---|
| **Clean Architecture** | DDD's domain model maps to Clean Architecture's Entity layer |
| **Hexagonal** | DDD aggregates live in the hexagonal core; repositories are driven ports |
| **Repository** | The canonical data access abstraction for DDD aggregates |
| **CQRS** | Commonly paired with DDD to separate read models from aggregate write models |
| **Factory Method / Abstract Factory (GoF)** | Used for complex aggregate construction |
| **Observer (GoF)** | Domain events are a domain-level application of the observer pattern |
| **Strategy (GoF)** | Domain services with interchangeable business rules |
