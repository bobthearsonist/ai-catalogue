# Composite Score Thresholds

The composite complexity score is the sum of all four dimensions (Size + Coupling + Cohesion + Testability). Range: 4-20.

---

## Healthy (4-8)

**Meaning:** Code is well-structured. Individual dimensions are at or near their best. The unit is maintainable, testable, and unlikely to cause problems during changes.

**Next actions:**
- No refactoring needed
- Safe to add features directly
- Good candidate for use as a reference example for the team
- If scoring as a before/after comparison: this is your target state

**What this typically looks like:** Small, focused units with few dependencies, clear purpose, and easy testability. Most scores are 1-2 across all dimensions.

---

## Review (9-14)

**Meaning:** Code has accumulated complexity that may slow development or introduce risk. Not an emergency, but worth investigating before it worsens.

**Next actions:**
1. **Identify the dominant dimension(s)** -- which scores are 3+ and pulling the composite up?
2. **Assess trajectory** -- is this unit growing or stable? A stable score of 10 is less urgent than a score that was 8 last quarter and is now 12.
3. **Plan targeted refactoring** -- address the highest-scoring dimension first:
   - High Size → Extract classes/modules, split responsibilities
   - High Coupling → Introduce abstractions, dependency injection
   - High Cohesion (low cohesion) → Separate concerns into distinct units
   - High Testability (poor testability) → Isolate side effects, add injection points
4. **Schedule the work** -- this doesn't need to block current features, but should be prioritized in upcoming work cycles

**What this typically looks like:** One or two dimensions at 3-4, others still reasonable. The unit "works" but feels heavier than it should. New team members take longer to understand it. Test coverage may be slipping.

---

## Critical (15-20)

**Meaning:** Code is a significant maintenance burden and active risk. Multiple dimensions are severely degraded. Changes are slow, error-prone, and difficult to test. This unit is likely already causing bugs or blocking work.

**Next actions:**
1. **Stop adding features to this unit** -- new functionality added here will compound the problem
2. **Score each dimension individually** to understand the full picture
3. **Plan a dedicated refactoring effort** -- this is not a "refactor while you work" situation; it needs focused attention
4. **Consider incremental strategies:**
   - Strangler fig: build new functionality alongside, migrate callers gradually
   - Seam-based: identify natural boundaries within the unit and extract along them
   - Test-first: write characterization tests before touching the code
5. **Re-score after refactoring** to verify improvement -- target the Healthy range (4-8)

**What this typically looks like:** Large unit with many responsibilities, deeply coupled to other modules, no clear single purpose, and nearly impossible to test in isolation. Developers avoid modifying it. Bug fixes here frequently introduce regressions.

---

## Using Thresholds for Prioritization

When scoring multiple units in a codebase:

| Priority | Criteria |
|----------|----------|
| **Highest** | Critical score (15-20) AND high change frequency |
| **High** | Critical score AND on a critical path (authentication, payments, core domain) |
| **Medium** | Review score (9-14) AND high change frequency |
| **Lower** | Critical score BUT rarely modified (stable legacy) |
| **Lowest** | Review score AND stable |

Change frequency matters: a complex module that never changes is lower priority than a moderately complex one that gets modified weekly.

---

## Tracking Over Time

Complexity scores are most valuable as a trend metric:
- Score before and after refactoring to quantify improvement
- Track scores of frequently-modified modules over time
- Set team norms (e.g., "no new code above Review threshold without a refactor plan")
- Use in code review: "this change pushes Coupling from 2 to 4 -- can we inject this dependency instead?"
