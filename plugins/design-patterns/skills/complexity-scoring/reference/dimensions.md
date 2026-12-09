# Complexity Dimensions

Each dimension is scored independently on a 1-5 scale. This document defines what each score looks like using **language-agnostic indicators** -- adapt the specific metrics to the language, framework, and project conventions at hand.

---

## Size (1-5)

Measures the **volume** of a code unit. Responsibility count is a secondary signal for Size (the primary signal for responsibility separation is Cohesion). When volume anchors and responsibility indicators disagree, **prefer the volume-based anchor** to avoid double-counting with Cohesion.

| Score | Indicator | What it looks like |
|-------|-----------|-------------------|
| 1 | Minimal | Short unit, single responsibility, easy to read top-to-bottom in one screen |
| 2 | Contained | Slightly larger but still focused; a few closely related functions/methods |
| 3 | Moderate | Multiple sections of logic; you need to scroll to understand the full picture |
| 4 | Large | Many functions/methods; starts to feel like it does "too much"; hard to summarize in one sentence |
| 5 | Excessive | Very large unit with many responsibilities; would take significant time to understand fully |

**Language-agnostic signals:**
- How many distinct responsibilities can you name?
- Can you summarize what this unit does in one sentence without using "and"?
- How many public entry points does it expose?
- Would a new team member need the whole file to understand any single function?

**Typical anchors (calibrate per ecosystem):**
- Score 1: < 100 lines, 1-2 functions/methods
- Score 3: 200-400 lines, 5-10 functions/methods
- Score 5: > 500 lines, 15+ functions/methods, or a class with 10+ public methods

---

## Coupling (1-5)

Measures how dependent a unit is on other modules, services, or concrete types.

| Score | Indicator | What it looks like |
|-------|-----------|-------------------|
| 1 | Isolated | 0-2 external dependencies; communicates through well-defined interfaces/abstractions |
| 2 | Low | A few dependencies, mostly through abstractions; changes elsewhere rarely affect this unit |
| 3 | Moderate | Several dependencies; some concrete type references; changes in dependencies sometimes cascade here |
| 4 | High | Many imports/dependencies; references concrete implementations directly; fragile to external changes |
| 5 | Entangled | Deep dependency web; modifying this unit requires understanding many other modules; circular or near-circular dependencies |

**Language-agnostic signals:**
- How many external modules/packages does this unit import or reference?
- Are dependencies injected or hardcoded?
- Does it reference concrete types or abstractions (interfaces, protocols, traits)?
- If you changed an upstream module's API, how many lines here would break?
- Are there circular dependency chains involving this unit?

**Typical anchors:**
- Score 1: 0-2 imports, all through interfaces
- Score 3: 5-7 imports, mix of abstract and concrete references
- Score 5: 10+ imports, mostly concrete types, possible circular dependencies

---

## Cohesion (1-5)

Measures how focused a unit is on a single purpose and how related its internal elements are to each other.

| Score | Indicator | What it looks like |
|-------|-----------|-------------------|
| 1 | Focused | Single clear responsibility; every function/method serves the same purpose |
| 2 | Mostly focused | One primary purpose with minor supporting logic that directly serves it |
| 3 | Mixed | Two or three related concerns living in the same unit; could be split but there's a logical connection |
| 4 | Diffuse | Multiple concerns (3+) that are loosely related or unrelated; methods/functions that don't interact with each other; "utility" feel |
| 5 | Scattered | No unifying purpose; a grab-bag of unrelated functionality; methods share no data or control flow |

**Language-agnostic signals:**
- Can you name the single responsibility this unit owns?
- Do all methods/functions operate on the same data or concept?
- If you removed one function, would the rest still form a coherent unit?
- Are there clusters of methods that never interact with other clusters?
- Does the name of the unit accurately describe everything it does?

**Typical anchors:**
- Score 1: All methods operate on the same core data structure or concept
- Score 3: Two related concerns (e.g., validation + persistence for the same entity)
- Score 5: 5+ unrelated functions that happen to be in the same file

---

## Testability (1-5)

Measures how easily a unit can be tested in isolation, without requiring its full runtime environment.

| Score | Indicator | What it looks like |
|-------|-----------|-------------------|
| 1 | Trivial | Pure functions or easily mockable dependencies; unit tests are straightforward |
| 2 | Easy | Minor setup needed; dependencies are injectable; side effects are contained and mockable |
| 3 | Moderate | Some dependencies are hard to mock; requires test fixtures or setup helpers; partial integration needed |
| 4 | Difficult | Tightly coupled to infrastructure (DB, filesystem, network); requires significant test harness |
| 5 | Impractical | Cannot test without running the full application stack; embedded side effects throughout; no dependency injection |

**Language-agnostic signals:**
- Can you instantiate/call this unit in a test without standing up infrastructure?
- Are side effects (I/O, network, state mutation) isolated behind injectable boundaries?
- Does it use dependency injection or an equivalent pattern?
- How much test setup/teardown boilerplate would you need?
- Are there hidden dependencies (singletons, globals, ambient state)?

**Typical anchors:**
- Score 1: Pure functions, or all dependencies injected via constructor/parameter
- Score 3: Some direct infrastructure access but partially mockable
- Score 5: Requires full database, network services, or application container to exercise
