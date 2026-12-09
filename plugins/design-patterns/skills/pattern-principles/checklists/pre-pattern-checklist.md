# Pre-Pattern Checklist

**Purpose:** Hard gate before recommending any design pattern. Complete ALL items. If ANY gate fails, **STOP** — the pattern is not justified.

---

## Gate 1: Pain Identification (Law 1)

Answer every question. "I think so" is not an answer — provide evidence or answer "No."

- [ ] **Can you name the specific problem?** State it in one sentence without using the pattern name.
- [ ] **Can you point to `file:line` evidence?** Cite the exact location(s) where the problem manifests.
- [ ] **Is the problem current, not hypothetical?** "We might need X later" fails this gate.
- [ ] **Is there a bug, test failure, merge conflict, or operational issue?** Link to it.
- [ ] **Have you ruled out simpler fixes?** (rename, extract function, add parameter, use a dict/map)

> **If ANY answer is "No" → STOP.** You do not have sufficient evidence to recommend a pattern. Return to code analysis.

---

## Gate 2: Complexity Measurement (Law 2)

Evaluate the current code against these three tests:

- [ ] **Does the current code fail the "works" test?** (bugs, incorrect behavior, unhandled edges)
- [ ] **Does the current code fail the "testable" test?** (excessive mocking, brittle test setup)
- [ ] **Does the current code fail the "readable" test?** (new team member can't understand in 5 minutes)

> **If the code passes ALL THREE tests → STOP.** Working, testable, readable code does not need a pattern, regardless of how "inelegant" it looks.

If at least one test fails, quantify:

- [ ] **What is the modification frequency?** (`git log --oneline <file> | wc -l` over last 6 months)
- [ ] **What is the blast radius?** How many files must change for a single logical modification?
- [ ] **What is the complexity score?** Use `complexity-scoring` skill if available (target: score > 14/20 before pattern is warranted)

---

## Gate 3: Scope Constraint (Law 3)

Before proceeding with the pattern:

- [ ] **Does the change affect ONE module?** If more than one, split into separate changes.
- [ ] **Can it ship in ONE PR?** If the PR would touch > 10 files, scope down.
- [ ] **Is it ONE pattern?** If you're combining patterns (Strategy + Factory + Observer), apply them sequentially in separate PRs.
- [ ] **Have you defined a rollback plan?** What happens if the pattern makes things worse?

> **If scope exceeds one module / one PR / one pattern → STOP.** Narrow scope until all three constraints are met.

---

## Gate 4: Rationalization Check

Before finalizing your recommendation, check yourself against these red flags. If you catch yourself using any of these arguments, you are rationalizing — not reasoning:

- [ ] "We might need this later" — **YAGNI.** Come back when "might" becomes "will."
- [ ] "Best practices say..." — **Context matters.** What's the cost of NOT applying the pattern in THIS codebase?
- [ ] "It violates [SOLID principle]" — **Principles are heuristics.** Is the violation causing harm?
- [ ] "The code is getting long" — **Length is not complexity.** Measure readability, not line count.
- [ ] "A senior person recommended it" — **Authority is not evidence.** What `file:line` problem does it solve?
- [ ] "I already started the refactor" — **Sunk cost.** Evaluate remaining cost vs. value.
- [ ] "It's only a small change" — **Measure it.** How many files? How many tests rewrite?
- [ ] "Three branches is a code smell" — **Three similar things is a list.** Smell requires demonstrated harm.

> **If you checked ANY box above → STOP.** You are rationalizing. Return to Gate 1 and demand concrete evidence.

---

## All Gates Passed

If you reached this point with all gates satisfied:

1. **State the pattern** you recommend and why it addresses the specific, evidenced problem
2. **Cite the file:line** evidence that justifies it
3. **Define the scope** — which single module, in which single PR
4. **Estimate the cost** — files changed, tests affected, review burden
5. **Define success criteria** — how will you measure if the pattern helped? (e.g., fewer bugs in this module, reduced modification blast radius, improved test isolation)

Proceed with pattern application.
