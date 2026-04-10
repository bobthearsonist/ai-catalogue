# Structural Patterns Reference

Language-agnostic documentation for all 7 structural GoF patterns. Each entry includes canonical structure, key signals, common pitfalls, and language-specific idioms.

---

## Adapter

**Intent**: Convert one interface to another that clients expect. Lets incompatible classes work together.

**When to use**: Existing class with wrong interface (legacy code, third-party library). Consolidating multiple incompatible APIs.

**Canonical structure**:
```
Target (interface expected by client)
  + request()

Adaptee (existing, incompatible interface)
  + specificRequest()

Adapter implements Target
  - adaptee: Adaptee              [Object Adapter — composition]
  + request()                     [translates to adaptee.specificRequest()]
```

**Key signals**:
- Wrapper implementing target interface, delegating to adaptee
- Third-party or legacy integration layer
- Multiple classes doing similar things with different method names

**Common pitfalls**:
- Adapter doing business logic (should only translate)
- Class Adapter (via inheritance) is inflexible and language-limited; prefer Object Adapter (composition)
- Wrapping adapters with adapters indicates fundamental interface mismatch
- Two-way adaptation is complex; prefer separate adapters for each direction

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | Duck typing makes adapters often unnecessary. `__getattr__` proxies unknown calls. |
| Go | Interfaces are implicit; wrapper struct delegates to adaptee. Function adapters for single-method interfaces. |
| Rust | Newtype pattern: `struct Wrapper(Adaptee)` then `impl Target for Wrapper`. |
| Java | Object Adapter with composition. Widely used for legacy API integration. |
| C# | Extension methods as lightweight adapters. Interface implementations on wrapper classes. |
| TypeScript | Mapped types or wrapper classes. `Proxy` object for dynamic adaptation. |

---

## Bridge

**Intent**: Decouple an abstraction from its implementation so both vary independently.

**When to use**: Class and behavior vary along two independent dimensions. Using only inheritance would cause combinatorial explosion.

**Canonical structure**:
```
Abstraction
  - impl: Implementor               [composition]
  + operation()                      [delegates to impl.operationImpl()]

RefinedAbstraction extends Abstraction
  + operation()

Implementor (interface)
  + operationImpl()

ConcreteImplementorA implements Implementor
ConcreteImplementorB implements Implementor
```

**Key signals**:
- Two orthogonal dimensions that vary independently (shape + renderer, control + platform)
- Composition replacing combinatorial subclass explosion
- `impl`/`platform`/`driver`/`renderer` fields
- Runtime implementation switching

**Common pitfalls**:
- Confusing with Adapter (Adapter reconciles after the fact; Bridge is designed upfront)
- Over-engineering when one dimension is actually fixed
- 1:1 delegation adds no value; reconsider if abstraction just passes through

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | DI of implementation object. Lightweight due to duck typing. |
| Go | Interface field for Implementor. No abstract base class needed. Preferred approach. |
| Rust | Trait objects (`Box<dyn Impl>`) or generics with trait bounds. |
| Java/C# | Classical. IoC containers inject implementor automatically. |
| TypeScript | Interfaces for both dimensions. Generics for type-safe composition. |

---

## Composite

**Intent**: Compose objects into tree structures to represent part-whole hierarchies. Treat individual and composite objects uniformly.

**When to use**: Hierarchies where individual objects and groups should be treated the same (file systems, UI widget trees, expression trees, org charts).

**Canonical structure**:
```
Component (interface)
  + operation()
  + add(Component)        [optional — may only be on Composite]
  + remove(Component)
  + getChild(i)

Leaf implements Component
  + operation()           [actual work, no children]

Composite implements Component
  - children: list of Component
  + operation()           [delegates to all children]
  + add(Component)
  + remove(Component)
```

**Key signals**:
- Recursive tree structure
- Uniform interface for leaf and container
- `children`/`add`/`remove` methods
- Recursive `operation()` traversal

**Common pitfalls**:
- Child management methods on Component makes Leaf awkward (must throw or no-op)
- Not handling cycles (composite containing itself)
- Performance: recursive traversal on large trees without caching

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | Lists and recursion. `__iter__` on Composite. `abc.ABC` for Component. |
| Go | Interfaces + recursive struct embedding. Common in expression evaluators. |
| Rust | `Vec<Box<dyn Component>>` — recursive types need `Box<T>` for known size. |
| Java | Classical — Swing (`JComponent`), XML DOM. |
| C# | LINQ enables elegant recursive queries over composite trees. |
| TypeScript | Discriminated unions distinguish Leaf from Composite at type level. |

---

## Decorator

**Intent**: Attach additional responsibilities dynamically as a flexible alternative to subclassing.

**When to use**: Add behavior to individual objects without affecting others. Subclassing leads to class explosion. Stack/compose behaviors (logging + caching + retry).

**Canonical structure**:
```
Component (interface)
  + operation() -> result

ConcreteComponent implements Component
  + operation()                    [base behavior]

Decorator implements Component
  - wrapped: Component             [composition]
  + operation()                    [delegates to wrapped, adds behavior before/after]

ConcreteDecoratorA extends Decorator
  + operation()                    [adds behavior A, calls super/wrapped]

// Chaining: new DecoratorB(new DecoratorA(new ConcreteComponent()))
```

**Key signals**:
- Wraps same interface, delegates to inner component
- Stacked behaviors (logging + caching + retry)
- `wrapped`/`inner`/`delegate` field

**Common pitfalls**:
- Order of decoration matters (wrapping order affects behavior)
- Identity comparison breaks (decorated object ≠ `instanceof` original)
- Must implement full Component interface even for unchanged methods
- Confusing with Proxy (Decorator adds behavior; Proxy controls access)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `@decorator` syntax is language-native for functions. `functools.wraps` preserves metadata. Class decorators possible. |
| Go | **HTTP middleware** is canonical Decorator. Functions returning functions or structs wrapping interfaces. Very idiomatic. |
| Rust | Newtype wraps type + re-implements trait with added behavior. Closures for function decoration. |
| Java | `java.io` streams (BufferedReader wrapping FileReader) are the textbook example. |
| C# | Extension methods, AOP (PostSharp, Castle). `DynamicProxy` for runtime decoration. |
| TypeScript | Method decorators (Stage 3). Higher-order functions as functional equivalent. |

---

## Facade

**Intent**: Provide a simplified interface to a complex subsystem.

**When to use**: Subsystem has many components with complex interdependencies. Clients need "easy mode" for common tasks.

**Canonical structure**:
```
Facade
  - subsystem1: SubsystemClass1
  - subsystem2: SubsystemClass2
  + simpleOperation1()       [orchestrates multiple subsystem calls]
  + simpleOperation2()

// Client uses Facade; subsystem classes remain accessible for power users
```

**Key signals**:
- Aggregates multiple subsystem calls into simple operations
- High fan-out to subsystem classes
- `*Service`/`*Manager`/`*API` naming

**Common pitfalls**:
- Facade becoming a god object
- Hiding necessary flexibility (sometimes clients legitimately need subsystem access)
- Facade as substitute for proper subsystem design
- Single point of change bottleneck

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `__init__.py` as package facade. Module-level functions over complex internals. |
| Go | Exported package functions = facade. Internal implementation hidden via unexported types. |
| Rust | `pub use` re-exports create clean API surface. Module `pub` exports form facade. |
| Java/C# | Service classes. Application layer in DDD. |
| TypeScript | Barrel files (`index.ts`) re-exporting selected items. |

---

## Flyweight

**Intent**: Use sharing to efficiently support large numbers of fine-grained objects.

**When to use**: System needs huge number of objects (thousands to millions). High memory cost due to object quantity. Most state can be externalized.

**Canonical structure**:
```
Flyweight (interface)
  + operation(extrinsicState)     [extrinsic state passed in, not stored]

ConcreteFlyweight implements Flyweight
  - intrinsicState                [shared, immutable]
  + operation(extrinsicState)

FlyweightFactory
  - flyweights: map<key, Flyweight>
  + getFlyweight(key) -> Flyweight [returns existing or creates new]
```

**Key signals**:
- Shared immutable objects, factory with cache/pool
- Extrinsic state passed as parameters
- Text rendering (glyphs), particle systems, game tiles

**Common pitfalls**:
- Premature optimization (only apply when object count is genuinely problematic)
- Accidentally storing mutable extrinsic state in flyweight
- Thread safety (shared state must be immutable or synchronized)
- Complex client code managing extrinsic state

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `sys.intern()` for strings. `__slots__` reduces per-instance memory. |
| Go | Pointer receivers + shared data. String interning is automatic. |
| Rust | `Arc<T>` / `Rc<T>` for reference-counted sharing. `&str` slices share underlying data. |
| Java | String pool is built-in flyweight. Integer cache (-128 to 127). `intern()`. |
| C# | String interning. Flyweight mostly applies to reference types. |
| JavaScript | Object references naturally shared; explicit flyweight rare. |

---

## Proxy

**Intent**: Provide a surrogate to control access to another object.

**When to use**: Direct access undesirable — resource cost (virtual), access control (protection), remote location (remote), cross-cutting concerns (smart/logging/caching).

**Canonical structure**:
```
Subject (interface)
  + request()

RealSubject implements Subject
  + request()                     [actual implementation]

Proxy implements Subject
  - realSubject: RealSubject      [may be lazy-initialized]
  + request()                     [controls access, may delegate]
```

**Variants**: Virtual (lazy init), Protection (permissions), Remote (marshaling), Caching, Logging/Smart.

**Key signals**:
- Same interface as subject
- Controls access or lifecycle
- `*Proxy`/`*Wrapper` naming

**Common pitfalls**:
- Confusing with Decorator (same structure, different intent — Proxy controls access; Decorator adds behavior)
- Silently hiding errors from RealSubject
- Performance overhead of proxying many fine-grained calls

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `__getattr__` for transparent proxying. `unittest.mock.Mock` is a dynamic proxy. |
| Go | Struct implementing same interface, delegates to real subject. No reflection needed. |
| Rust | Smart pointers (`Box`, `Rc`, `Arc`, `RefCell`) ARE proxy patterns. Custom `Deref` for transparent proxies. |
| Java | `java.lang.reflect.Proxy` for dynamic proxies. Spring AOP, Hibernate lazy loading. |
| C# | `DispatchProxy` for dynamic proxies. Roslyn source generators for compile-time. |
| JavaScript/TypeScript | ES6 `Proxy` object with configurable traps for all operations. |
