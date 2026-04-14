# Repository Pattern + CQRS

These two patterns are presented together because they frequently co-occur and address complementary concerns: **Repository** abstracts data access; **CQRS** separates the read and write sides of that access.

---

## Repository Pattern

### Intent

Provide a collection-like interface for accessing domain objects, hiding the details of data storage and retrieval. Consumers interact with a clean abstraction (`OrderRepository.findById(id)`) without knowing whether data comes from a SQL database, API, cache, or file system.

Originated by GoF and enterprise-pattern literature (Patterns of Enterprise Application Architecture, 2002). Central to DDD's tactical patterns.

### Structure

- **Repository interface**: Defined in the domain/core layer. Expresses operations in domain terms (`findActiveOrders()`, `save(order)`), not storage terms (`SELECT`, `INSERT`).
- **Repository implementation**: Lives in the infrastructure/adapter layer. Maps between domain objects and storage format (ORM, raw SQL, API calls).
- **Aggregate root access**: Each aggregate root typically has one repository. Child entities are accessed through the aggregate root, not their own repositories.

### Signals

- Interfaces named `*Repository` or `*Store` in a domain/core directory
- Implementations in a separate infrastructure/persistence directory
- Methods named in domain language: `findById`, `save`, `findByStatus` -- not `executeQuery`, `runSQL`
- Tests use in-memory or fake implementations without touching a real database
- No SQL, ORM annotations, or storage-specific code in domain modules

### When to Use

- Any application with persistence where you want testable domain logic
- Systems that may switch storage technologies (SQL to NoSQL, local to cloud)
- DDD projects where aggregates need a clean data access abstraction
- Microservices where each service owns its data store

### When NOT to Use

- Trivial CRUD where the repository adds a layer with no benefit (just use the ORM directly)
- When the repository becomes a thin wrapper that mirrors ORM methods 1:1 -- it's adding indirection without abstraction
- Real-time systems where the repository abstraction's overhead matters

### Pitfalls

- **Generic repositories**: `Repository<T>` with `find/save/delete` that doesn't express domain intent -- just wraps the ORM
- **Leaky abstraction**: Repository methods that expose query-builder APIs or return database-specific types
- **Repository bloat**: Too many query methods on one repository -- consider separate read models (CQRS) instead
- **Missing transaction boundaries**: Unclear where transactions begin/end when repositories are composed

---

## CQRS (Command Query Responsibility Segregation)

### Intent

Separate the model that handles write operations (commands) from the model that handles read operations (queries). Each side can be optimized independently -- writes enforce business rules and consistency; reads are optimized for querying and display.

Originated by Greg Young, building on Bertrand Meyer's Command-Query Separation (CQS) principle applied at the architectural level.

### Structure

- **Command side (write model)**: Receives commands (intent to change state), validates against business rules, updates the domain model, persists via repository. Optimized for consistency and invariant enforcement.
- **Query side (read model)**: Handles queries (requests for data), reads from a model optimized for the specific query. May use denormalized views, materialized views, or a separate read database.
- **Synchronization**: The read model is kept in sync with the write model -- can be synchronous (same transaction) or asynchronous (via domain events, event bus, or change data capture).

### Signals

- Separate `commands/` and `queries/` directories or namespaces
- Command handlers that modify state but return void (or just an ID)
- Query handlers that return data but never modify state
- Different data models or even different databases for reads vs. writes
- Event-based synchronization between write and read sides
- Read-optimized views or projections alongside the normalized write model

### When to Use

- Systems with asymmetric read/write loads (many reads, fewer writes -- or vice versa)
- Complex domains where the write model (enforcing rules) and read model (displaying data) have very different shapes
- Applications that need different scaling strategies for reads and writes
- Systems using Event Sourcing (CQRS is the natural complement)
- Analytics-heavy applications where read models are denormalized for query performance

### When NOT to Use

- Simple CRUD where read and write models are identical -- CQRS doubles the surface area for no gain
- Small teams or early-stage projects where the operational complexity of two models isn't justified
- Systems without clear read/write asymmetry
- When eventual consistency between read and write models isn't acceptable for the use case

### Pitfalls

- **Eventual consistency confusion**: Users see stale data after a write because the read model hasn't caught up -- needs UX consideration
- **Premature CQRS**: Adding read/write separation before proving the need -- doubles complexity from day one
- **Sync bugs**: Read model gets out of sync with write model due to missed events or projection errors
- **Over-separation**: Putting CQRS boundaries everywhere instead of only where read/write asymmetry justifies it

---

## How They Work Together

| Concern | Repository | CQRS |
|---|---|---|
| **Write path** | Repository abstracts persistence for the write model (aggregates) | Command handlers orchestrate domain logic and call repository to persist |
| **Read path** | Repository can serve simple reads, but bloats with complex queries | Query handlers read from optimized read models, bypassing the domain model |
| **Boundary** | Repository defined as an interface in the domain | CQRS defines the split between command and query paths |

Common progression: Start with Repository only. When read queries become complex or performance-sensitive, introduce CQRS for those specific areas. Not every bounded context needs CQRS.

## Related Patterns

| Pattern | Relationship |
|---|---|
| **DDD** | Repository is a core DDD tactical pattern; CQRS pairs with aggregates and domain events |
| **Clean Architecture** | Repositories are interfaces in the Use Case layer, implementations in the outer layer |
| **Hexagonal** | Repository interface = driven port; repository implementation = driven adapter |
| **Observer (GoF)** | Event-based CQRS sync uses observer/event patterns |
| **Mediator (GoF)** | Command/query bus acts as a mediator between handlers and callers |
| **Strategy (GoF)** | Different repository implementations are interchangeable strategies |
