# Microservices

## Intent

Decompose a system into independently deployable services, each owning a bounded business capability with its own data store, enabling teams to develop, deploy, and scale services autonomously.

## Structure

| Component | Role |
|-----------|------|
| **Service** | Independently deployable unit owning a single business capability |
| **API Gateway** | Single entry point routing external requests to appropriate services |
| **Service Registry** | Discovery mechanism so services can locate each other |
| **Message Broker** | Asynchronous communication channel between services (optional) |
| **Per-Service Data Store** | Each service owns its data — no shared databases |

### Communication Styles

- **Synchronous**: REST, gRPC, GraphQL — request/response between services
- **Asynchronous**: Message queues, event streams — decoupled, fire-and-forget or pub/sub

## Signals

How to detect this pattern in a codebase:

- Multiple independently runnable service processes (separate `main`/entrypoints)
- Service-to-service HTTP/gRPC calls (client libraries, Feign, RestTemplate, gRPC stubs)
- Per-service configuration files (separate docker-compose services, separate deployment manifests)
- Separate data stores per service (distinct connection strings, database names)
- API gateway configuration (routes, load balancing rules)
- Service discovery configuration (Consul, Eureka, DNS-based, k8s Services)
- Inter-service authentication (JWT propagation, mTLS, service accounts)

## When to Use

- **Team scale**: Multiple teams (>5 developers each) need to deploy independently without coordinating release schedules
- **Mixed scaling requirements**: Some capabilities need horizontal scaling while others don't
- **Technology heterogeneity**: Different services benefit from different languages/frameworks/data stores
- **Blast radius isolation**: A failure in one business capability must not bring down others
- **Deployment frequency**: Individual services need to ship multiple times per day

## When NOT to Use

- **Small team (< 5 developers)**: Distributed system overhead exceeds team capacity. Build a modular monolith first.
- **Unclear domain boundaries**: If you can't draw service boundaries, you'll draw them wrong. Get the domain model right in a monolith, then split.
- **No deployment pain**: If coordinated releases work fine, the complexity of independent deployment isn't buying you anything.
- **Shared data model**: If most services need to query each other's data, you don't have bounded contexts — you have a distributed monolith.
- **Greenfield with unknown requirements**: Don't architect for scale you haven't measured.

## Pitfalls

- **Distributed monolith**: Services that must deploy together, share databases, or have synchronous call chains defeat the purpose. If service A can't function without service B running, they're not independent.
- **Data consistency**: No ACID transactions across services. Must use Saga pattern or accept eventual consistency.
- **Network reliability assumptions**: Inter-service calls fail. Implement retries, timeouts, circuit breakers, and idempotency from the start.
- **Premature decomposition**: Splitting too early creates wrong boundaries. Extract services from a working monolith along proven seams.
- **Observability gap**: Debugging across services requires distributed tracing, centralized logging, and correlation IDs. Budget for this from day one.

## Related Patterns

- **Saga** — Manages distributed transactions that span multiple services
- **Circuit Breaker** — Protects services from cascading failures in inter-service calls
- **Sidecar** — Attaches cross-cutting infrastructure concerns to each service
- **Bulkhead** — Isolates failure domains within and between services
- **API Gateway** — Routes and aggregates requests to microservices
- **Event-Driven Architecture** — Enables asynchronous, loosely-coupled service communication
