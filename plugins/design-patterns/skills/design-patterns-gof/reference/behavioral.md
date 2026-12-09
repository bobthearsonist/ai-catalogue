# Behavioral Patterns Reference

Language-agnostic documentation for all 11 behavioral GoF patterns. Each entry includes canonical structure, key signals, common pitfalls, and language-specific idioms.

---

## Chain of Responsibility

**Intent**: Pass request along a chain of handlers until one handles it.

**When to use**: Multiple handlers possible, handler unknown at design time. Dynamic handler composition. Middleware pipelines, event bubbling, approval workflows.

**Canonical structure**:
```
Handler (interface)
  - next: Handler
  + setNext(Handler)
  + handle(request)          [if can handle: handle; else: next.handle()]

ConcreteHandler1 implements Handler
ConcreteHandler2 implements Handler

// Chain: h1.setNext(h2).setNext(h3)
// Client: h1.handle(request)
```

**Key signals**: Linked handlers, `handle()`/`process()`, middleware, `setNext()`.

**Common pitfalls**:
- Request falls through without being handled (need default handler)
- Long chains degrade performance
- Hard to trace which handler acted
- Confusing with Decorator (CoR finds ONE handler; Decorator applies ALL)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | Django/Flask middleware. List of handlers with loop often simpler than linked list. |
| Go | `http.Handler` middleware is canonical CoR. Functions returning `http.Handler`. |
| Rust | `impl Fn` chains, iterator pipelines. Trait objects for heterogeneous handlers. |
| Java | Servlet filters. Command-line argument parsing chains. |
| C# | ASP.NET Core middleware pipeline. `IMiddleware` interface. |
| TypeScript/Express | `app.use((req, res, next) => { ... next() })` is textbook CoR. |

---

## Command

**Intent**: Encapsulate a request as an object for queuing, undo/redo, and parameterization.

**When to use**: Undo/redo, operation queuing/scheduling/logging, parameterizing UI actions, transactional rollback, macro recording.

**Canonical structure**:
```
Command (interface)
  + execute()
  + undo()              [optional]

ConcreteCommand implements Command
  - receiver: Receiver
  - state: saved state
  + execute()           [calls receiver.action(), saves state]
  + undo()              [reverts using saved state]

Invoker
  - commandHistory: list of Command
  + executeCommand()
  + undoLastCommand()
```

**Key signals**: `execute()`/`run()`/`invoke()`, undo/redo, command history, receiver delegation.

**Common pitfalls**:
- Too much state in command objects (memory with large undo histories)
- Command class proliferation
- Business logic creeping into Command (belongs in Receiver)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | Functions as first-class commands. `functools.partial` parameterizes. Callables. |
| Go | Closures ARE commands. `func()` stored in slice for queuing. |
| Rust | `Box<dyn Fn()>` or enum variants for typed command pattern matching. |
| Java | `Runnable`, `Callable`, `Consumer` + lambdas. |
| C# | `Action`/`Func` delegates. `ICommand` in WPF/MVVM. |
| TypeScript | Functions/callable objects. Redux actions are Command variant. |

---

## Interpreter

**Intent**: Define a grammar representation and interpreter for a simple language.

**When to use**: Interpret sentences in a simple, well-defined language. Expression languages, query builders, configuration DSLs, rule engines. Efficiency not critical.

**Canonical structure**:
```
AbstractExpression (interface)
  + interpret(context) -> result

TerminalExpression implements AbstractExpression
  + interpret(context)           [leaf — literal or variable lookup]

NonTerminalExpression implements AbstractExpression
  - left, right: AbstractExpression
  + interpret(context)           [recursive — interprets sub-expressions]

Context
  - variables: map<name, value>
```

**Key signals**: Expression tree, `interpret()`/`evaluate()`, terminal/non-terminal expressions, grammar rules.

**Common pitfalls**:
- Complex grammars yield unmanageable class hierarchies
- Performance on deeply nested expressions
- For complex grammars, use parser generators instead (ANTLR, PEG, nom)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `ast` module, `pyparsing` library. `eval()` for trusted input. |
| Go | Recursive descent parsers manually implemented. |
| Rust | Parser combinators (`nom`, `pest`). Pattern matching on AST enums. |
| Java | Parser generators (ANTLR). Visitor pairs well with Interpreter. |
| C# | LINQ expression trees (`Expression<T>`). |
| TypeScript | Template literal types enable compile-time interpreters (4.1+). |

---

## Iterator

**Intent**: Access elements of a collection sequentially without exposing underlying structure.

**When to use**: Uniform traversal interface across different collection types. Lazy evaluation. Custom traversal without exposing internals.

**Canonical structure**:
```
Iterator (interface)
  + hasNext() -> boolean
  + next() -> element

Aggregate (interface)
  + createIterator() -> Iterator

ConcreteCollection implements Aggregate
  + createIterator() -> ConcreteIterator
```

**Key signals**: `next()`/`hasNext()` protocol, custom traversal, generators/yield.

**Common pitfalls**:
- Modifying collection during iteration (undefined behavior)
- Reinventing built-in language iterators
- Using Iterator for random access (it's sequential by design)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `__iter__`/`__next__` protocol. Generators (`yield`). `for x in iterable` uses Iterator automatically. Fundamental to the language. |
| Go | `range` on slices/maps. `iter.Seq` (1.22+). Channel-based iterators. |
| Rust | `Iterator` trait with `next() -> Option<T>`. Zero-cost abstractions. `IntoIterator`, `FromIterator`. |
| Java | `Iterable<T>`/`Iterator<T>`, for-each. Java 8+ Streams for lazy pipelines. |
| C# | `IEnumerable<T>`/`IEnumerator<T>`. `yield return` for lazy iterators. LINQ built on top. |
| TypeScript | `Symbol.iterator`, generators (`function*`). `Iterable<T>` protocol. |

---

## Mediator

**Intent**: Centralize complex communications between related objects.

**When to use**: Many objects communicate in complex, tangled ways. Reusing a component is hard because it references many others. Chat rooms, event bus, form validation, dialog UI coordination.

**Canonical structure**:
```
Mediator (interface)
  + notify(sender, event)

ConcreteMediator implements Mediator
  - colleague1, colleague2
  + notify(sender, event)       [routes events, coordinates]

Colleague
  - mediator: Mediator
  + doSomething()               [calls mediator.notify(this, "event")]
```

**Key signals**: Central coordinator, colleagues only communicate through mediator, `notify()`/`send()`/`dispatch()`.

**Common pitfalls**:
- Mediator becomes God Object (knows and controls everything)
- Overcentralizing logic better kept distributed
- Performance bottleneck
- Confusing with Observer (Mediator has explicit knowledge; Observer is decoupled)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | Event dispatch (`blinker`, `PyDispatcher`). GUI controller/presenter. |
| Go | Channels + `select` for goroutine coordination. Event bus packages. |
| Rust | `std::sync::mpsc` channels. Actor frameworks (`actix`). |
| Java | Guava `EventBus`, Spring `ApplicationEventPublisher`. |
| C# | **MediatR** library is dominant. `INotification`/`IRequest`. |
| TypeScript | Event emitters, RxJS subjects. Redux store as state mediator. |

---

## Memento

**Intent**: Capture and restore object state without violating encapsulation.

**When to use**: Undo/redo, snapshots, checkpointing. Need to save object state externally without exposing internals.

**Canonical structure**:
```
Originator
  - state
  + createMemento() -> Memento
  + restoreMemento(Memento)

Memento
  - state: snapshot              [opaque to others]

Caretaker
  - history: list of Memento
  + saveState(Originator)
  + undo(Originator)
```

**Key signals**: State snapshots, `save()`/`restore()`/`createMemento()`, undo history, caretaker.

**Common pitfalls**:
- Memory consumption from large state histories
- Partial state captures (memento only captures part of what's needed)
- Shallow copying when deep copy needed
- Confusing with Prototype (Prototype creates new objects; Memento saves/restores existing state)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `copy.deepcopy()`, `pickle`. `__getstate__`/`__setstate__`. |
| Go | Struct copying (value semantics). JSON marshaling for complex state. |
| Rust | `Clone` trait. `serde` for serialization. Immutable data with structural sharing. |
| Java | Serialization. Inner class Memento accesses private Originator state. |
| C# | `System.Text.Json`. Records with `with` for immutable snapshots. |
| TypeScript | Spread (shallow), `structuredClone()` (deep). JSON round-trip. |

---

## Observer

**Intent**: Define one-to-many dependency so dependents are notified of state changes automatically.

**When to use**: Object change should trigger updates in unknown number of dependents. Event-driven UI, pub/sub, MVC, reactive programming.

**Canonical structure**:
```
Subject (Observable)
  - observers: list of Observer
  + attach(Observer)
  + detach(Observer)
  + notify()                  [calls update() on all observers]

ConcreteSubject extends Subject
  - state
  + setState(state)           [modifies state, calls notify()]

Observer (interface)
  + update(subject)
```

**Key signals**: `subscribe`/`attach`/`on`/`addListener`, `notify()`/`emit()`/`publish()`, observer list.

**Common pitfalls**:
- Memory leaks from undetached observers (especially GUI/event systems)
- Cascading updates (observer A triggers observer B triggers A again)
- No guaranteed notification order
- Thread safety under concurrent modification
- Too many fine-grained notifications (performance)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `blinker` signals, Django signals, `property` setters. RxPY `Observable`. |
| Go | Channels for fan-out. No built-in event system. |
| Rust | `tokio::sync::broadcast`. `Arc<Mutex<Vec<Box<dyn Observer>>>>` for sync. |
| Java | RxJava, Reactor. `PropertyChangeListener` (deprecated `Observer`/`Observable`). |
| C# | **`event` keyword + delegates** is language-level Observer. `IObservable<T>` for Rx.NET. |
| TypeScript | DOM `EventTarget`, Node.js `EventEmitter`, RxJS `Observable`. |

---

## State

**Intent**: Allow an object to alter behavior when its internal state changes. Object appears to change class.

**When to use**: Behavior depends on state and changes at runtime. `if`/`switch` on state spreading through code. Traffic lights, vending machines, connection states, order lifecycle.

**Canonical structure**:
```
Context
  - state: State
  + setState(State)
  + request()                 [delegates to state.handle(this)]

State (interface)
  + handle(context: Context)

ConcreteStateA implements State
  + handle(context)           [may call context.setState(new StateB())]
```

**Key signals**: State interface with `handle()`, context delegates, `setState()` transitions.

**Common pitfalls**:
- States knowing too much about other states
- Transition logic split inconsistently between Context and State
- Creating state objects on every transition (prefer flyweight if stateless)
- Confusing with Strategy (State self-transitions; Strategy is set externally)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `transitions` library. `match` statement (3.10+). `getattr` dispatch. |
| Go | Interface field + function values returning next state function. |
| Rust | **Enum `match`** is idiomatic. **Typestate pattern** encodes states in generic parameters at compile time. |
| Java | State machine libraries (Squirrel, Spring State Machine). Enums with abstract methods. |
| C# | Stateless library. `switch` expressions. |
| TypeScript | **XState** for statecharts. Discriminated union types. |

---

## Strategy

**Intent**: Define interchangeable algorithms encapsulated behind a common interface.

**When to use**: Multiple algorithm variants needed. Algorithm uses data clients shouldn't know about. Conditional statements selecting algorithm behavior.

**Canonical structure**:
```
Strategy (interface)
  + execute(data) -> result

ConcreteStrategyA implements Strategy
ConcreteStrategyB implements Strategy

Context
  - strategy: Strategy
  + setStrategy(Strategy)
  + performOperation(data)    [delegates to strategy.execute()]
```

**Key signals**: Algorithm interface, context holds strategy, `setStrategy()`, algorithm selection.

**Common pitfalls**:
- Over-engineering single-variant cases (wait until there are two)
- Clients needing to know all strategies defeats decoupling
- Confusing with Template Method (Strategy varies whole algorithm via composition; Template Method varies parts via inheritance)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | **First-class functions** as strategies. `lambda`, `functools.partial`. |
| Go | **Function types**: `type SortFn func(a, b int) bool`. Store as struct field or parameter. |
| Rust | Trait objects (`Box<dyn Strategy>`) or **generics** with trait bounds (zero-cost). Closures. |
| Java | Functional interfaces + lambdas. `Comparator.comparing()` chains. |
| C# | `Func<T, TResult>` delegates. Method groups. |
| TypeScript | Functions as strategies. Interface with single method for complex cases. |

---

## Template Method

**Intent**: Define algorithm skeleton in base method; let subclasses override specific steps.

**When to use**: Invariant algorithm parts with customizable steps. Avoid code duplication in related subclasses. Framework skeleton with plugin details.

**Canonical structure**:
```
AbstractClass
  + templateMethod()          [final — defines skeleton]
    step1()                   [concrete — invariant]
    step2()                   [abstract — must override]
    hook()                    [concrete default — may override]

ConcreteClass extends AbstractClass
  + step2()                   [specific implementation]
  + hook()                    [optionally override]
```

**Key signals**: Base method with abstract/virtual step calls, hook methods with defaults, invariant skeleton.

**Common pitfalls**:
- Too many abstract steps (rigid)
- Liskov substitution violations
- Confusing with Strategy (Template Method uses inheritance; Strategy uses composition)

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `abc.abstractmethod`. Duck typing means template can call methods subclasses implement without formal abstract. |
| Go | **No inheritance** — use composition: pass struct with "hook" functions. Function parameters as overridable steps. |
| Rust | **Default trait method implementations** = template methods. Required methods = abstract steps. |
| Java | Classical. JUnit test lifecycle, Spring `JdbcTemplate`. |
| C# | Abstract/virtual methods. `sealed` on template method to prevent override. |
| TypeScript | Abstract classes. But composition is more idiomatic than class hierarchy. |

---

## Visitor

**Intent**: Define new operations on object structure without changing element classes.

**When to use**: Many distinct operations on an object structure. Operations added frequently but structure rarely changes. AST traversal, report generation, compiler passes.

**Canonical structure**:
```
Visitor (interface)
  + visitConcreteElementA(ConcreteElementA)
  + visitConcreteElementB(ConcreteElementB)

ConcreteVisitor1 implements Visitor
  + visitConcreteElementA(elem)
  + visitConcreteElementB(elem)

Element (interface)
  + accept(Visitor)

ConcreteElementA implements Element
  + accept(visitor)              [calls visitor.visitConcreteElementA(this)]
```

**Key signals**: `accept(visitor)`, `visit*(element)` (double dispatch), AST traversal, `*Visitor` naming.

**Common pitfalls**:
- Adding new element type requires changing every Visitor (breaking change)
- Double dispatch is non-obvious
- Breaks encapsulation (visitors often need element internals)
- Overuse when simple polymorphism would suffice

**Language idioms**:
| Language | Idiomatic Approach |
|----------|-------------------|
| Python | `singledispatch` for multiple dispatch. `match` (3.10+) reduces formal Visitor need. |
| Go | Type switches or `interface{}` with assertions. `func(Node) bool` for tree traversal (`ast.Inspect`). |
| Rust | **`match` on enum variants** is the idiomatic alternative. `syn` crate visitor for AST. |
| Java | Classical. `javax.lang.model` for annotation processing. ASM/ByteBuddy for bytecode. |
| C# | Pattern matching with `switch` expressions. Source generators as compile-time visitors. |
| TypeScript | Discriminated unions with `switch` on `kind`. `ts-morph` for AST traversal. |

---

## Pattern Confusion Matrix

| Pair | Key Distinction |
|------|----------------|
| Decorator vs Proxy | Decorator ADDS behavior; Proxy CONTROLS access. Proxy manages lifecycle. |
| Strategy vs Template Method | Strategy = WHOLE algorithm via COMPOSITION. Template Method = PARTS via INHERITANCE. |
| State vs Strategy | State SELF-TRANSITIONS. Strategy set externally, doesn't self-change. |
| CoR vs Decorator | CoR finds ONE handler. Decorator applies ALL wrappers. |
| Mediator vs Observer | Mediator EXPLICIT knowledge. Observer decoupled. |
| Factory Method vs Abstract Factory | Factory Method = ONE method. Abstract Factory = FAMILIES. |
| Composite vs Decorator | Composite = STRUCTURE (tree). Decorator = RESPONSIBILITY (wrapping). |
| Command vs Strategy | Command = REQUEST (undo). Strategy = ALGORITHM. |
| Prototype vs Memento | Prototype = NEW objects. Memento = EXISTING state. |
| Adapter vs Bridge | Adapter = after the fact. Bridge = upfront. |
| Adapter vs Facade | Adapter = ONE object interface. Facade = SUBSYSTEM simplification. |
