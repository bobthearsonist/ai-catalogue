# Scoring Checklist

Step-by-step procedure for scoring a code unit's complexity.

---

## Prerequisites

- Identify the **unit** to score: a file, class, module, or service boundary
- Have the source code accessible (or a thorough understanding of it)
- One unit at a time -- do not blend scores across multiple units

---

## Step 1: Establish Scope

- [ ] Define the unit boundary clearly (file? class? module?)
- [ ] If the unit is ambiguous (e.g., a file with multiple classes), decide whether to score the file as a whole or each class separately
- [ ] Note the language and ecosystem -- this calibrates your anchors for Size and Coupling

## Step 2: Score Size (1-5)

- [ ] Count or estimate: lines of code, number of functions/methods, number of public entry points
- [ ] Ask: "Can I summarize what this unit does in one sentence without using 'and'?"
- [ ] Assign score based on `reference/dimensions.md` Size table
- [ ] Record score and brief justification

## Step 3: Score Coupling (1-5)

- [ ] Count or estimate: imports, external references, injected vs. hardcoded dependencies
- [ ] Ask: "If I changed an upstream module's interface, how many lines here would break?"
- [ ] Check for circular dependencies
- [ ] Check whether dependencies are abstractions (interfaces/protocols) or concrete types
- [ ] Assign score based on `reference/dimensions.md` Coupling table
- [ ] Record score and brief justification

## Step 4: Score Cohesion (1-5)

- [ ] List the distinct responsibilities or concerns this unit handles
- [ ] Ask: "Do all methods/functions operate on the same data or concept?"
- [ ] Ask: "If I removed one function, would the rest still form a coherent unit?"
- [ ] Look for clusters of methods that never interact with each other
- [ ] Assign score based on `reference/dimensions.md` Cohesion table
- [ ] Record score and brief justification

## Step 5: Score Testability (1-5)

- [ ] Ask: "Can I instantiate or call this unit in a test without infrastructure?"
- [ ] Check for dependency injection or equivalent patterns
- [ ] Identify hidden dependencies: singletons, globals, ambient state, static calls
- [ ] Estimate the setup/teardown boilerplate needed for a test
- [ ] Assign score based on `reference/dimensions.md` Testability table
- [ ] Record score and brief justification

## Step 6: Compute Composite

- [ ] Sum all four dimension scores
- [ ] Map to threshold level using `reference/thresholds.md`:
  - **4-8**: Healthy
  - **9-14**: Review
  - **15-20**: Critical

## Step 7: Interpret and Act

- [ ] If **Healthy**: document the score; no action required
- [ ] If **Review**: identify which dimension(s) are 3+ and driving the composite up; recommend targeted refactoring
- [ ] If **Critical**: flag for dedicated refactoring; recommend specific strategies per the highest-scoring dimensions
- [ ] If scoring before/after a refactor: compare composites and individual dimension changes

---

## Output Format (suggested)

```
Unit: [name]
Language: [language/framework]

| Dimension    | Score | Justification |
|-------------|-------|---------------|
| Size        | X     | ...           |
| Coupling    | X     | ...           |
| Cohesion    | X     | ...           |
| Testability | X     | ...           |
| **Composite** | **XX/20** | **[Healthy/Review/Critical]** |

Recommendation: [next action based on threshold]
```
