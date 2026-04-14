# Saga

## Intent

Manage data consistency across multiple services in a distributed system without distributed transactions (2PC). A saga is a sequence of local transactions where each step publishes an event or command triggering the next, and each step has a compensating action that undoes its effect if a later step fails.

## Structure

| Component | Role |
|-----------|------|
| **Saga Coordinator / Orchestrator** | Central controller that drives the saga sequence (orchestration style) |
| **Saga Participant** | A service that executes a local transaction and its compensating action |
| **Compensating Action** | A rollback operation that semantically undoes a completed local transaction |
| **Saga Log** | Persistent record of saga state for recovery after crashes |

### Two Coordination Styles

**Orchestration** — A central saga coordinator tells each participant what to do:

```
Coordinator → Order Service: "Create order"
Coordinator → Payment Service: "Charge payment"
Coordinator → Inventory Service: "Reserve stock"
On failure at any step → Coordinator invokes compensating actions in reverse
```

- Simpler to reason about: logic lives in one place
- Risk: coordinator becomes a single point of coupling

**Choreography** — Each participant publishes events; next participant reacts:

```
Order Service publishes "OrderCreated"
Payment Service listens → charges → publishes "PaymentCompleted"
Inventory Service listens → reserves → publishes "StockReserved"
On failure → affected service publishes compensation event
```

- More decoupled: no central coordinator
- Risk: harder to trace the full flow; event ordering matters

## Signals

How to detect this pattern in a codebase:

- Compensating transaction methods (e.g., `cancelOrder()`, `refundPayment()`, `releaseInventory()`)
- Saga state machines or step definitions (saga builder DSLs, state enums like `STARTED`, `COMPENSATING`, `COMPLETED`)
- Event/command handlers that chain service operations in sequence
- Saga log tables or event store entries tracking saga progress
- Timeout/retry logic around multi-service workflows
- Libraries: Axon Framework, MassTransit Sagas, Temporal workflows, AWS Step Functions

## When to Use

- **Multi-service transactions**: A business operation spans 2+ services that each own their data (e.g., order → payment → inventory → shipping)
- **Eventual consistency is acceptable**: The business can tolerate brief windows where data is inconsistent across services
- **Each step is independently reversible**: Every local transaction has a meaningful compensating action
- **Long-running processes**: Business workflows that take minutes/hours/days (not milliseconds)

## When NOT to Use

- **Strong consistency required**: If the business demands all-or-nothing atomicity (e.g., financial ledger entries), consider a single service or 2PC if latency permits
- **No compensating actions exist**: If a step can't be undone (e.g., "email sent"), the saga can't fully compensate — consider adding manual intervention steps
- **Simple CRUD across two tables**: If the data could live in one database, it should. Don't distribute a transaction that doesn't need distributing
- **Synchronous request/response expectations**: Sagas are eventually consistent — if callers expect an immediate all-or-nothing response, sagas are a poor fit

## Pitfalls

- **Incomplete compensation logic**: Every forward step MUST have a compensating action. Missing one means the saga can leave data in a partially committed state with no recovery path.
- **Idempotency neglected**: Saga steps and compensations may be retried. If operations aren't idempotent, retries cause duplicates (double charges, double inventory deductions).
- **Lost saga state**: If the saga log isn't durable, a crash mid-saga means you can't determine which steps completed. Use a persistent store, not in-memory state.
- **Compensation ordering**: Compensating actions must execute in reverse order. Compensating step 1 before step 3 may violate business invariants.
- **Observability**: A saga spanning 5 services with choreography is hard to debug without correlation IDs and centralized tracing.

## Related Patterns

- **Microservices** — Sagas exist because microservices need distributed transaction coordination
- **Event-Driven Architecture** — Choreography sagas rely on event-driven communication
- **Circuit Breaker** — Protects saga participants from downstream failures during step execution
- **Outbox Pattern** — Ensures local transaction and event publication are atomic (prevents lost messages)
