# Hexagonal Architecture (Ports & Adapters)

## Intent

Isolate the application core from external systems (databases, APIs, UI, message queues) by defining explicit **ports** (interfaces) at the boundary and **adapters** (implementations) that connect external systems to those ports. The core knows only about ports, never about adapters.

Originated by Alistair Cockburn (2005). The hexagonal shape is a visual metaphor -- the number of sides is arbitrary; what matters is that every external interaction goes through a port.

## Structure

Three zones:

1. **Application Core** -- business logic and domain model. Defines ports (interfaces) for everything it needs from the outside world. Has no knowledge of any specific technology.
2. **Ports** -- interfaces that define how the outside world interacts with the core:
   - **Driving ports** (primary/inbound): How external actors invoke the application (e.g., `OrderService` interface)
   - **Driven ports** (secondary/outbound): How the application reaches external systems (e.g., `OrderRepository` interface, `PaymentGateway` interface)
3. **Adapters** -- concrete implementations that connect ports to real systems:
   - **Driving adapters**: REST controller, CLI handler, message consumer (call driving ports)
   - **Driven adapters**: PostgreSQL repository, Stripe payment client, SMTP email sender (implement driven ports)

**Key invariant**: The core depends on ports (abstractions). Adapters depend on ports. Adapters never appear in core code.

## Signals (how to detect in a codebase)

- Explicit `ports/` and `adapters/` directories (or `inbound/`, `outbound/`)
- Interfaces defined in the core module, implementations in adapter modules
- Core module has zero imports from framework, database, or HTTP libraries
- Multiple adapter implementations for the same port (e.g., `InMemoryOrderRepo` for tests, `PostgresOrderRepo` for production)
- Dependency injection at the composition root wires adapters to ports
- Test suites run against the core using stub/fake adapters without real infrastructure

## When to Use

- Systems with multiple external integrations that may change independently (swap DB, add new messaging system)
- Applications requiring high testability -- core logic testable without any infrastructure
- Microservices where the transport layer (HTTP, gRPC, message queue) should be swappable
- Projects where different teams own the core vs. the infrastructure adapters

## When NOT to Use

- Simple applications with one database and one API -- the port/adapter ceremony adds overhead without benefit
- Systems where the core logic is trivial (thin wrappers around external APIs)
- Rapid prototypes where you need to move fast and refactor later
- When the team doesn't enforce the boundary -- partial adoption leads to "ports that leak"

## Pitfalls

- **Port proliferation**: Defining too many fine-grained ports creates interface noise
- **Adapter complexity**: Adapters become mini-applications themselves when translation logic is complex
- **Leaky abstractions**: Port interfaces that mirror the shape of a specific technology (e.g., a `Repository` port with SQL-like method signatures)
- **Testing false confidence**: Testing core with fake adapters but never integration-testing the real adapters
- **Hexagonal cargo cult**: Directory structure follows the pattern but dependencies still flow the wrong way

## Related Patterns

| Pattern | Relationship |
|---|---|
| **Clean Architecture** | Clean is a superset -- its Interface Adapter layer maps to Hexagonal's adapter zone |
| **Adapter (GoF)** | Each driven adapter IS a GoF Adapter: wraps an external system behind a port interface |
| **Strategy (GoF)** | Swappable adapters for the same port are effectively interchangeable strategies |
| **Repository** | A common driven port/adapter pair for data access |
| **DDD** | Hexagonal's core naturally houses DDD aggregates and domain services |
| **Abstract Factory (GoF)** | Composition root that wires adapters to ports can use factory patterns |
