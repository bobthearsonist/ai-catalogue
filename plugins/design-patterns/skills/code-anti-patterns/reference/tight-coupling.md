# Tight Coupling

## Definition

Modules depend directly on concrete implementations rather than abstractions, making it impossible to change, test, or reuse one module without dragging in its dependencies. A change in one module's internals forces changes in its dependents.

## Symptoms (language-agnostic)

- Direct instantiation of dependencies inside business logic (`new ConcreteService()`) rather than injection
- No interface or abstraction layer between modules
- Importing concrete implementation classes rather than interfaces/protocols/traits
- Cannot test a module in isolation -- its dependencies must be present or elaborately mocked
- Replacing one dependency (e.g., switching databases, swapping an HTTP client) requires editing many files
- Nested `new` calls: `new Foo(new Bar(new Baz()))` in application code
- Circular dependencies between modules

## Detection Heuristics

- **Nested instantiation**: `new X(new Y(...))` patterns -- constructing dependency chains inline
- **Concrete imports**: Importing from implementation modules rather than interface/contract modules
- **No injection points**: Constructor or initializer takes no parameters -- creates its own dependencies internally
- **Hard-coded infrastructure**: Connection strings, file paths, or service URLs embedded in business logic
- **Change ripple**: Modifying a low-level module's signature requires updating 5+ consumers

See also: `signatures/detection-heuristics.yaml` for regex-level rules.

## Typical Causes

- **No dependency injection**: Framework or team doesn't use DI; dependencies are constructed at point of use
- **Missing abstractions**: No interfaces defined because "there's only one implementation"
- **Premature optimization of simplicity**: "DI is overengineering for this project"
- **Framework lock-in**: Business logic directly uses framework-specific types instead of abstractions
- **Convenience over design**: Importing the concrete class is faster than defining an interface

## Remediation Direction

1. **Introduce interfaces/abstractions**: Define contracts for dependencies (interfaces, protocols, traits, abstract classes)
2. **Apply Dependency Injection**: Pass dependencies through constructors rather than creating them internally
3. **Apply Adapter** (GoF): Wrap concrete dependencies behind an interface to decouple consumers
4. **Apply Bridge** (GoF): When abstraction and implementation need to evolve independently
5. **Apply Dependency Inversion Principle**: High-level modules depend on abstractions; abstractions don't depend on details
6. **Use Factory or Abstract Factory**: Centralize creation of concrete instances behind a factory interface

## Related Patterns

| Pattern | How It Helps |
|---|---|
| **Adapter** | Wraps concrete dependency behind a target interface |
| **Bridge** | Separates abstraction from implementation for independent evolution |
| **Abstract Factory** | Creates families of related objects without coupling to concrete classes |
| **Factory Method** | Defers instantiation to subclasses or factory functions |
| **Observer** | Decouples event producers from consumers |
| **Mediator** | Removes direct references between collaborating objects |
