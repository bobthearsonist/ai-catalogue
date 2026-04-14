# Circuit Breaker

## Intent

Prevent cascading failures in distributed systems by detecting when a downstream service is unhealthy and failing fast instead of waiting for timeouts. The circuit breaker wraps calls to an external dependency and trips open after a threshold of failures, redirecting subsequent calls to a fallback or immediate error response until the dependency recovers.

## Structure

| Component | Role |
|-----------|------|
| **Circuit Breaker** | State machine wrapping calls to a downstream dependency |
| **Protected Resource** | The downstream service, API, or database being called |
| **Fallback** | Alternative response when the circuit is open (cached data, default, error) |
| **Health Monitor** | Tracks success/failure rates to determine state transitions |

### Three States

```
CLOSED (normal) → failures exceed threshold → OPEN (fail fast)
OPEN → timeout expires → HALF-OPEN (probe)
HALF-OPEN → probe succeeds → CLOSED
HALF-OPEN → probe fails → OPEN
```

- **Closed**: All requests pass through. Failures are counted. When failure count/rate exceeds threshold within a time window, transitions to Open.
- **Open**: All requests immediately fail or return fallback. No calls to downstream. After a configurable timeout, transitions to Half-Open.
- **Half-Open**: A limited number of probe requests pass through. If they succeed, transitions back to Closed. If they fail, transitions back to Open.

## Signals

How to detect this pattern in a codebase:

- Circuit breaker libraries or annotations (Resilience4j `@CircuitBreaker`, Polly, Hystrix, Istio outlier detection)
- State tracking fields: `OPEN`, `CLOSED`, `HALF_OPEN` enums or state machines
- Failure counters with threshold configuration (failure rate, consecutive failures, sliding window)
- Timeout-based state transitions (open duration before half-open probe)
- Fallback methods or default responses when circuit is open
- Health check endpoints or readiness probes that reflect circuit state
- Service mesh configuration (Envoy outlier detection, Linkerd failure accrual)

## When to Use

- **Remote service calls**: Any HTTP, gRPC, or database call to an external dependency that can fail or slow down
- **Cascading failure risk**: When one slow/failing service causes thread pool exhaustion, memory pressure, or timeout storms in callers
- **Degraded service is better than no service**: The system can provide a useful (if partial) response with fallback data
- **Downstream recovery is expected**: The dependency will come back — you just need to stop hammering it while it recovers

## When NOT to Use

- **In-process calls**: Circuit breakers add overhead (state tracking, synchronization). Don't wrap local function calls.
- **Failures that won't self-resolve**: If the downstream is permanently broken (wrong URL, auth revoked), a circuit breaker just adds delay before the same permanent failure. Fix the configuration.
- **Fire-and-forget operations**: If the caller doesn't need a response, a retry queue or dead-letter queue is more appropriate than a circuit breaker.

## Pitfalls

- **Threshold misconfiguration**: Too sensitive (trips on a single timeout) causes false opens during normal latency spikes. Too lenient (needs 500 failures) provides no protection. Calibrate to your service's baseline error rate.
- **Missing fallback**: An open circuit that throws an exception with no fallback is just a different failure mode. Always define what happens when the circuit opens.
- **Shared circuit for independent calls**: One circuit breaker wrapping calls to multiple endpoints trips when ANY endpoint fails, blocking calls to healthy endpoints. Use separate circuits per dependency/endpoint.
- **No observability**: Circuit state changes (open/close transitions) are critical operational events. Log and alert on them.
- **Half-open stampede**: When the circuit transitions to half-open, limiting probe requests to 1-2 prevents overwhelming a recovering service.

## Related Patterns

- **Bulkhead** — Isolates resource pools so a tripped circuit in one dependency doesn't exhaust resources needed for others
- **Retry** — Retries failed calls; combine with circuit breaker so retries stop when circuit opens
- **Timeout** — Sets upper bound on call duration; timeout expiry contributes to circuit breaker failure count
- **Fallback** — Provides degraded response when circuit is open
- **Health Check** — External monitoring that can inform circuit breaker state
