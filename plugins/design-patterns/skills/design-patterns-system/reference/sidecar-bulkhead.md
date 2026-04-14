# Sidecar and Bulkhead

Two complementary deployment and isolation patterns. Sidecar attaches infrastructure concerns to services; Bulkhead isolates failure domains between them.

---

## Sidecar

### Intent

Deploy auxiliary infrastructure functionality (logging, monitoring, networking, configuration) as a separate process alongside the primary service, rather than embedding it in the service code. The sidecar shares the service's lifecycle, network namespace, and (optionally) filesystem.

### Structure

| Component | Role |
|-----------|------|
| **Primary Service** | The application container handling business logic |
| **Sidecar** | Co-deployed process handling cross-cutting infrastructure concerns |
| **Shared Namespace** | Network (localhost communication), filesystem, or lifecycle coupling between primary and sidecar |

Common sidecar responsibilities:
- **Proxy / Service Mesh**: Traffic routing, mTLS termination, load balancing (Envoy, Linkerd-proxy)
- **Logging / Monitoring**: Log collection, metrics export, trace propagation (Fluentd, Datadog agent)
- **Configuration**: Config injection, secret management, certificate rotation
- **Security**: Auth token validation, rate limiting, WAF rules

### Signals

- Multi-container pod definitions (container orchestrators with co-located containers sharing network)
- Service mesh proxy injection annotations or init containers
- Sidecar container images (envoy, fluentd, datadog-agent, vault-agent)
- Localhost communication between containers in the same deployment unit
- Shared volume mounts between primary and auxiliary containers

### When to Use

- **Heterogeneous service fleet**: Multiple services in different languages need the same infrastructure capabilities (logging, auth, tracing). A sidecar provides these uniformly without language-specific library integrations.
- **Platform-level concerns**: The infrastructure team wants to manage networking/observability independently of application teams.
- **Retrofit existing services**: Adding observability or security to services that can't easily adopt new libraries.

### When NOT to Use

- **Single-service deployment**: If you run one service on a VM, a sidecar is just another process to manage. Use a library.
- **Tight latency requirements**: Sidecar proxies add network hops (typically <1ms, but measurable). For ultra-low-latency paths, in-process is better.
- **Simple deployments**: If your deployment model doesn't support co-located processes (e.g., plain serverless functions), sidecars don't fit.

### Pitfalls

- **Resource overhead**: Every service instance gets its own sidecar. Multiply sidecar memory/CPU by instance count — it adds up.
- **Lifecycle coupling**: If the sidecar crashes, the service may lose logging, networking, or auth. Health checks must cover both.
- **Configuration sprawl**: Sidecar configuration per service can diverge silently. Use centralized configuration management.
- **Debugging complexity**: Network issues may be in the sidecar proxy, not the service. Operators need to know where to look.

---

## Bulkhead

### Intent

Isolate components into separate failure domains so that a failure in one domain does not exhaust shared resources and cascade into others. Named after ship bulkheads — watertight compartments that prevent a single hull breach from sinking the entire vessel.

### Structure

| Component | Role |
|-----------|------|
| **Resource Pool** | Dedicated set of resources (threads, connections, memory) for a specific dependency or workload |
| **Isolation Boundary** | Mechanism preventing one pool's exhaustion from affecting others |
| **Fallback / Rejection Handler** | Response when a pool is exhausted (queue, reject, degrade) |

### Isolation Strategies

**Thread Pool Isolation**: Each downstream dependency gets its own thread pool. If the payment service is slow, only payment threads are exhausted — order processing threads are unaffected.

**Connection Pool Isolation**: Separate database connection pools per query type or per downstream. A slow-query workload can't starve fast-query workloads of connections.

**Process / Container Isolation**: Separate processes or containers for different workloads. Strongest isolation — a memory leak in one can't affect others.

**Rate Limiting per Tenant**: In multi-tenant systems, per-tenant resource limits prevent one tenant's traffic spike from degrading service for others.

### Signals

- Separate thread pools or executors per dependency or workload
- Per-dependency connection pool configuration (separate pool sizes, timeouts)
- Container resource limits (CPU/memory limits per container)
- Queue depth limits with rejection policies
- Per-tenant rate limiting or resource quotas
- Resilience library bulkhead configuration (Resilience4j `@Bulkhead`, Polly Bulkhead)

### When to Use

- **Multiple downstream dependencies**: Service calls several external APIs with different reliability profiles. Isolate so a slow API doesn't exhaust resources needed for reliable APIs.
- **Mixed workload criticality**: Some requests are critical (payment processing), others are best-effort (analytics). Dedicate resources to critical paths.
- **Multi-tenant systems**: Prevent noisy-neighbor problems where one tenant's load degrades service for others.
- **Known failure modes**: A dependency has a history of degradation. Contain its blast radius.

### When NOT to Use

- **Single dependency**: If your service calls only one downstream, bulkheading adds management overhead with no isolation benefit.
- **Uniform workload**: If all requests have similar cost and priority, uniform resource sharing is simpler and wastes less capacity.
- **Overhead-sensitive environments**: Separate thread/connection pools consume more total resources than a shared pool. If resources are tight and failures are rare, shared pools may be acceptable.

### Pitfalls

- **Over-partitioning**: Too many small pools waste resources (each pool reserves its minimum). Find the right granularity — per-dependency, not per-endpoint.
- **Starvation of non-critical pools**: If critical pools are oversized, non-critical workloads may be starved even during normal operation. Right-size pools based on measured load, not guesses.
- **Missing monitoring**: Pool exhaustion events are critical signals. Alert when any pool approaches its limit — that's a leading indicator of downstream trouble.
- **Static sizing**: Fixed pool sizes can't adapt to changing load. Consider adaptive sizing with upper bounds.

---

## How Sidecar and Bulkhead Work Together

Sidecar handles **cross-cutting infrastructure** (routing, observability, auth). Bulkhead handles **failure isolation** (resource partitioning, blast radius containment). In a service mesh:

- The sidecar proxy routes traffic and enforces timeouts
- The bulkhead isolates thread/connection pools per downstream
- Circuit breaker (often in the sidecar) stops traffic to failing downstreams
- Together they prevent a single degraded dependency from taking down the service fleet

## Related Patterns

- **Circuit Breaker** — Complements bulkhead: circuit breaker stops calls to a failing service; bulkhead prevents that failure from consuming shared resources
- **Sidecar ↔ Bulkhead** — Sidecar provides the infrastructure; bulkhead provides the isolation
- **Microservices** — Both patterns are typically applied in microservice architectures
- **Rate Limiting** — A form of bulkhead applied at the API boundary
