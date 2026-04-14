# Creational Patterns Reference

Language-agnostic documentation for all 5 creational GoF patterns. Each entry includes canonical structure, key signals, common pitfalls, and language-specific idioms.

---

## Singleton

**Intent**: Ensure a class has only one instance with a global access point.

**When to use**: Shared resource coordination (logging, configuration, connection pools, registries). Multiple instances would cause incorrect behavior or resource contention.

**Canonical structure**:
```
Singleton
  - instance: Singleton       [static, private]
  - Singleton()               [private constructor]
  + getInstance() -> Singleton [static, lazy on first call]
  + businessMethod()
```

**Key signals**:
- Private/hidden constructor, static instance field, `getInstance()`/`shared`/`instance`
- Thread-safety mechanisms (locks, once-init), lazy initialization

**Common pitfalls**:
- Thread safety: lazy init without locking creates race conditions in concurrent environments
- Testability: global state makes unit testing hard; prefer DI of the single instance
- Subclassing Singletons is problematic (static instance ties to one type)
- Overuse as disguised global variable leads to tight coupling

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | Module-level variable (module is loaded once). `@lru_cache(maxsize=None)` on no-arg function. Class-based via `__new__` is rare. |
| Go | Package-level variable + `sync.Once` for thread-safe init. No class needed. |
| Rust | `static` with `OnceLock` (std 1.70+) or `once_cell::Lazy`. Global mutable state needs `Mutex`. Actively discouraged. |
| Java | Enum-based singleton (handles serialization, reflection). Double-checked locking with `volatile`. |
| C# | `Lazy<T>` or static constructor for thread-safe lazy init. |
| TypeScript | Module export: `export const instance = new MyService()`. ES modules are singletons by design. |
| Ruby | `Singleton` module from stdlib. Module methods. |
| Kotlin | `object` keyword creates singleton directly. |

---

## Factory Method

**Intent**: Define a creation interface, let subclasses decide which class to instantiate.

**When to use**: A class cannot anticipate the type of objects it creates. Subclasses should control which objects are created. Decouples creator from product.

**Canonical structure**:
```
Creator (abstract)
  + factoryMethod() -> Product    [abstract or default]
  + someOperation()               [uses factoryMethod() internally]

ConcreteCreatorA extends Creator
  + factoryMethod() -> ConcreteProductA

Product (interface)
  + operation()

ConcreteProductA implements Product
```

**Key signals**:
- Method returning interface/abstract/base type
- `create*`/`make*`/`new*`/`build*` naming
- Parallel class hierarchies (creator <-> product)
- `switch`/`if-else` on type to select instantiation

**Common pitfalls**:
- Confusing with Abstract Factory (Factory Method = one method for one product; Abstract Factory = families)
- Creating a subclass just to override factory method when a parameter would suffice
- Making factory method overly complex (it should just create and return)
- In many languages, a static factory method (`ClassName.create()`) is simpler

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `@classmethod` or standalone function. `__new__` can act as factory. No subclassing required (duck typing). |
| Go | Factory functions `NewFoo() Foo` returning interface. Function types for swappable creation. |
| Rust | Associated functions `Type::new()`. `impl Trait` return types. Trait objects for runtime polymorphism. |
| Java | Static factory methods on the product (`Optional.of()`). Classical subclass pattern. |
| C# | DI containers often replace this. Extension methods add factory behavior without subclassing. |
| TypeScript | Function overloads or conditional types for type-safe factories. |
| Kotlin | Companion object functions. `sealed class` with `when` for factory selection. |

---

## Abstract Factory

**Intent**: Create families of related objects without specifying concrete classes.

**When to use**: System must be independent of how objects are created. Need to enforce that related objects from the same family are used together (e.g., UI widgets for a specific theme).

**Canonical structure**:
```
AbstractFactory
  + createProductA() -> AbstractProductA
  + createProductB() -> AbstractProductB

ConcreteFactory1 implements AbstractFactory
  + createProductA() -> ConcreteProductA1
  + createProductB() -> ConcreteProductB1

Client uses AbstractFactory and AbstractProduct interfaces only
```

**Key signals**:
- Interface with multiple `create*` methods for related products
- Product families (theme, OS, database dialect, rendering backend)
- Platform/environment switching code scattered across creation points

**Common pitfalls**:
- Adding new product type requires changing every factory (violates OCP)
- Over-engineering when a single Factory Method suffices
- Conflating with Builder (Abstract Factory creates families; Builder assembles one complex object step-by-step)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | Duck typing; factory classes/functions. `@classmethod` factories. |
| Go | Interfaces returning interfaces. Factory passed as `func() Product`. |
| Rust | Traits with associated types for type-safe product families. Enums for product variants. |
| Java/C# | Classical interfaces/abstract classes. DI containers often replace explicit factories. |
| TypeScript | Interfaces + generic types for type-safe creation. |
| Ruby | Duck typing; factories are objects responding to the right methods. |

---

## Builder

**Intent**: Separate complex object construction from representation so the same process can create different representations.

**When to use**: Complex object with many steps. Avoids "telescoping constructor" with many optional parameters. Construction algorithm independent of parts.

**Canonical structure**:
```
Builder (interface)
  + buildPartA()
  + buildPartB()
  + getResult() -> Product

ConcreteBuilder implements Builder
  - product: Product
  + buildPartA()
  + buildPartB()
  + getResult() -> Product

Director
  - builder: Builder
  + construct()             [calls builder steps in sequence]

Product
  - partA, partB, partC
```

**Key signals**:
- Fluent method chains returning `self`/`this`
- `build()` terminal method
- Constructor has many parameters, many optional
- Objects that should be immutable after construction

**Common pitfalls**:
- Director is often unnecessary (clients call builder steps directly)
- Fluent interface makes partial objects hard to detect
- Missing validation before `build()` returns
- Using Builder when a simple constructor or named constructor suffices

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `dataclasses` with `__init__` defaults. `attrs` library. Fluent builders returning `self`. |
| Go | **Functional options pattern**: `WithOption(val) func(*Config)`. Struct literals with named fields often suffice. |
| Rust | Very common due to ownership. **Consuming builders** (take `self`, return `Self`). `derive_builder` crate. |
| Java | Lombok `@Builder`. Inner static `Builder` class is standard. |
| C# | Object initializers (`new Foo { A = 1 }`). Records reduce need. Fluent builders in test frameworks. |
| TypeScript | Object spread + optional properties. Useful for complex async init or validation chains. |
| Kotlin | Named arguments + default values reduce Builder need. DSL builders using `apply {}`. |

---

## Prototype

**Intent**: Create new objects by cloning a prototypical instance.

**When to use**: Object initialization is expensive (DB calls, network, complex computation). Need copies with slight variations. Types determined at runtime.

**Canonical structure**:
```
Prototype (interface)
  + clone() -> Prototype

ConcretePrototype implements Prototype
  - field1, field2
  + clone() -> ConcretePrototype   [deep or shallow copy]

Client
  - prototype: Prototype
  + operation() -> uses prototype.clone()
```

**Key signals**:
- `clone()`/`copy()`/`dup()` methods, copy constructors
- Expensive initialization avoided via cloning
- Object types not known until runtime
- Snapshots with variations (overlap with Memento for state)

**Common pitfalls**:
- **Shallow vs deep copy**: shared mutable references cause subtle bugs
- Circular references make deep copy complex
- Missing fields in custom clone (newly added fields forgotten)
- Conflating with Memento (Prototype creates new objects; Memento saves/restores state)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `copy.copy()` (shallow), `copy.deepcopy()` (deep). `__copy__`/`__deepcopy__` dunder methods. Rarely a formal pattern. |
| Go | Struct assignment copies value types. Must manually clone slices/maps/pointers. Value semantics reduce need. |
| Rust | `Clone` + `Copy` traits, `#[derive(Clone)]`. Ownership model makes "expensive copy" less common. |
| Java | Avoid `Cloneable` (broken). Prefer copy constructors or factory methods accepting original. |
| C# | `MemberwiseClone()` for shallow. Records with `with` expressions for immutable cloning. |
| JavaScript/TypeScript | `structuredClone()` (modern deep), spread `{...obj}` (shallow). Class instances lose methods with spread. |
