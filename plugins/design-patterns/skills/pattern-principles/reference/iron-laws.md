# The Iron Laws of Pattern Application

These three laws form a hierarchy: Law 1 gates entry, Law 2 demands measurement, Law 3 constrains scope. Violating any one produces over-engineering.

---

## Law 1: No Pattern Without Pain

**Statement:** Do not apply a design pattern unless you can point to a concrete problem in the existing code — with `file:line` evidence — that the pattern solves.

### Rationale

Patterns add indirection. Indirection has costs: more files, more abstractions to trace, more surface area for bugs, higher onboarding burden. These costs are only justified when they solve a real, present problem.

"Don't apply Factory just because textbooks say so. Show the EXACT line where current code breaks." — VoDaiLocz

### What Counts as Pain

- **Demonstrated bugs** caused by the current structure (link to issue or test failure)
- **Merge conflicts** from multiple developers modifying the same code path
- **Shotgun surgery** — a single logical change requiring edits across 5+ files
- **Test brittleness** — tests break when unrelated behavior changes
- **Runtime requirements** — genuine need for pluggability, configuration-driven behavior, or hot-swapping

### What Does NOT Count as Pain

- "This could get complex someday" — speculation is not evidence
- "Best practices recommend this pattern" — authority without context is dogma
- "It violates SOLID principle X" — principles are heuristics, not laws; violation without demonstrated harm is not pain
- "The if/elif chain is getting long" — length alone is not a smell; measure readability, testability, and modification frequency
- "We might add more variants" — "might" is not "will"; refactor when the need materializes

### Example: Correct Application

```
Problem: notification_service.py:15-47 — adding a new channel requires modifying
send(), send_bulk(), and retry_with_backoff(). Last 3 channel additions each caused
a regression in an unrelated channel (issues #142, #167, #189).

Evidence: 3 bugs in 3 months from shotgun surgery across 3 methods.
Pattern: Strategy pattern to encapsulate channel-specific logic.
Justification: Isolates channel implementations so changes to one cannot regress another.
```

### Counter-Example: Misapplication

```
"Problem": payment_processor.py has 3 elif branches for payment methods.
"Justification": Violates Open/Closed Principle.

Reality: Zero bugs. Zero merge conflicts. Touched once per quarter. All tests pass.
The 3 branches are pure arithmetic with identical shapes. Adding a 4th method is
3 lines and 1 test. Strategy pattern would split this across 5+ files for no
measurable benefit.
```

---

## Law 2: Evidence Before Elegance

**Statement:** Measure complexity objectively before proposing a pattern as a solution. If the current code works, is testable, and is readable — leave it alone.

### Rationale

"Elegance" is subjective. What one developer calls elegant, another calls over-abstracted. Measurement removes opinion from the decision.

"Measure complexity before proposing solutions. If current code works, is testable, and is readable: LEAVE IT ALONE." — VoDaiLocz

### The Three-Gate Test

Before proposing a pattern, the current code must fail at least ONE of these gates:

1. **Does it work?** — Are there bugs, incorrect behavior, or unhandled edge cases?
2. **Is it testable?** — Can you write focused unit tests without excessive mocking or setup?
3. **Is it readable?** — Can a new team member understand the logic within 5 minutes?

If the code passes all three gates: **STOP.** No pattern needed. The code's lack of elegance is not a problem to solve.

### Measuring Complexity

When the code does fail a gate, quantify the problem before choosing a solution:

- **Size**: Lines of code, number of branches, cyclomatic complexity
- **Coupling**: How many other modules depend on this? How many does it depend on?
- **Cohesion**: Does the module do one thing or several unrelated things?
- **Modification frequency**: How often is this file changed? (check `git log --oneline <file>`)

Use the `complexity-scoring` skill for a structured assessment (Size/Coupling/Cohesion/Testability, each 1-5, sum /20).

### Counter-Example: Elegance Without Evidence

```
Developer: "This service class has 200 lines. We should extract a Repository pattern."

Questions to ask:
- How often is this file modified? → Once per quarter.
- Are there bugs? → No.
- Are tests difficult? → No, straightforward mocks.
- Does the 200 lines feel long, or IS it long? → It's a single responsibility with
  thorough error handling. Extracting Repository would move 60 lines to a new file
  and add an interface, for zero functional benefit.

Verdict: Evidence says leave it alone. The "200 lines feels long" is not measured pain.
```

---

## Law 3: Incremental Over Revolutionary

**Statement:** Apply one pattern to one module in one PR. Never refactor 20 files in a single changeset.

### Rationale

Large refactors are:
- **Hard to review** — reviewers rubber-stamp 500-line PRs
- **Hard to revert** — if the pattern doesn't work, undoing touches every file
- **Hard to bisect** — when something breaks, `git bisect` points to a 40-file commit
- **Hard to learn from** — the team can't see which specific change caused which improvement

"Never refactor 20 files in one PR. One pattern, one module, one PR." — VoDaiLocz

### The Rule

1. **One pattern** — Don't combine Strategy + Factory + Observer in one refactor
2. **One module** — Apply the pattern to a single bounded area of the codebase
3. **One PR** — Ship, verify, measure. Then decide if the next module needs the same treatment

### Incremental Migration Path

When a pattern IS justified across multiple modules:

```
Sprint 1: Apply Strategy to notification_service.py → Ship → Verify tests green
Sprint 2: Apply Strategy to payment_processor.py → Ship → Verify
Sprint 3: Evaluate — did the pattern help? Measure bug rate, modification ease
Sprint 4: Continue to remaining modules OR stop if evidence doesn't support continuing
```

### Counter-Example: Revolutionary Refactor

```
PR #847: "Refactor all services to use Strategy pattern"
- 23 files changed, 1,847 additions, 1,203 deletions
- Introduces PaymentStrategy, NotificationStrategy, AuthStrategy, LoggingStrategy,
  ValidationStrategy, plus a StrategyRegistry and StrategyFactory
- Review time: 3 days
- Bugs introduced: 4 (found in QA)
- Revert cost: impossible without losing 2 weeks of concurrent work

This should have been 5+ separate PRs, each evaluated independently.
```

---

## Applying the Laws Together

The laws form a sequential gate:

```
Has concrete pain with file:line evidence?
  NO  → STOP. No pattern needed. (Law 1)
  YES ↓

Is complexity measurably high? (works/testable/readable gates fail?)
  NO  → STOP. Pain is real but the fix isn't a pattern. (Law 2)
  YES ↓

Can the pattern be applied to ONE module in ONE PR?
  NO  → STOP. Scope down until it can. (Law 3)
  YES ↓

Proceed with pattern application.
```
