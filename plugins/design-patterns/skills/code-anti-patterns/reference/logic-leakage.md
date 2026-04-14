# Logic Leakage

## Definition

Business rules and domain logic positioned in the wrong architectural layer -- typically leaked into controllers, UI components, infrastructure code, or data access layers instead of living in a dedicated domain/service layer.

Also known as: Fat Controller, Smart UI, Business Logic in the View.

## Symptoms (language-agnostic)

- HTTP route handlers contain calculations, conditional business rules, or validation beyond input parsing
- UI components perform data transformations, enforce business constraints, or compute derived values
- Database queries embed business rules (complex WHERE clauses that encode policy, not just data retrieval)
- Business logic duplicated across API and CLI entry points because it lives in the controller, not a shared service
- Changing a business rule requires editing controllers, views, or infrastructure code
- Tests for business rules require spinning up HTTP servers or rendering UI

## Detection Heuristics

- **Queries in controllers**: SQL/ORM queries directly inside HTTP handlers or route files
- **Conditionals in views**: Business-rule `if/else` in template or UI component code
- **Calculation in handlers**: Arithmetic, date math, or financial calculations in controller layer
- **Validation beyond format**: Business constraint validation (e.g., "max 3 items per order") in API/controller layer instead of domain layer
- **Layer-crossing imports**: Domain/business modules imported into UI/infra code, or infra modules imported into domain code

See also: `signatures/detection-heuristics.yaml` for regex-level rules.

## Typical Causes

- **No service layer**: Application lacks a clear domain/service layer, so logic goes where it's convenient
- **Framework coupling**: Framework conventions encourage putting logic in controllers/handlers (e.g., Rails "fat controllers")
- **Rapid prototyping**: Quick iteration puts logic wherever it works first
- **Unclear boundaries**: Team has no shared mental model of which layer owns what
- **Insufficient abstraction**: "It's only one line" grows into ten lines of business logic in the wrong place

## Remediation Direction

1. **Extract service/domain layer**: Create a module that owns the business rules, independent of transport (HTTP, CLI, queue)
2. **Apply Clean Architecture boundaries**: Enforce dependency direction (domain knows nothing about infra/UI)
3. **Move validation inward**: Business validation belongs in the domain layer; controllers only parse and forward
4. **Apply Repository pattern**: Abstract data access behind an interface so business logic doesn't depend on query details
5. **Apply Facade or Application Service**: Provide a use-case-oriented entry point that controllers call

## Related Patterns

| Pattern | How It Helps |
|---|---|
| **Facade** | Thin controller delegates to a facade that orchestrates domain logic |
| **Strategy** | Extracts business rule variations from controllers into interchangeable strategies |
| **Template Method** | Defines algorithmic skeleton in domain layer; subclasses fill in steps |
| **Repository** | Abstracts data access, preventing query logic from leaking into business layer |
