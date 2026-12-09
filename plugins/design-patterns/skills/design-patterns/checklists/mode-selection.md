# Mode Selection Guide

How to pick the right operating mode for a user request.

---

## Quick Decision

| User wants to... | Mode |
|-------------------|------|
| Know what patterns exist in the code | **Detection** |
| Get refactoring suggestions based on code smells | **Suggestion** |
| Assess quality of an existing pattern implementation | **Evaluation** |

---

## Detection Mode

**Choose when:**
- "What patterns are in this codebase?"
- "Scan src/ for design patterns"
- "Find all Singleton usages"
- "Analyze this repo's architecture"

**Output:** JSON report with patterns found, confidence scores, classification (native/custom/library/idiomatic)

**Workflow:** Language detection -> Glob for candidates -> Grep for signatures -> Read for validation -> Confidence scoring -> Report

---

## Suggestion Mode

**Choose when:**
- "How can I improve this code?"
- "This file is getting messy, what patterns would help?"
- "Suggest refactoring for src/payment/"
- "What pattern fixes this switch statement?"

**Output:** Markdown report with prioritized suggestions and language-adapted code examples

**Workflow:** Code smell detection -> Pattern matching -> Language/framework adaptation -> Priority ranking -> Report with examples

---

## Evaluation Mode

**Choose when:**
- "Is this Singleton implemented correctly?"
- "Rate the quality of our Observer pattern"
- "Review this pattern implementation"
- "How testable is this Factory?"

**Output:** JSON report with scores per criterion (correctness, testability, SRP, OCP, documentation) and recommendations

**Workflow:** Pattern identification -> Criteria assessment -> Issue detection -> Scoring -> Report with recommendations

---

## Ambiguous Requests

If the request doesn't clearly map to one mode:

1. **"Look at this code"** -- Ask: "Would you like me to detect existing patterns, suggest new ones, or evaluate an implementation?"
2. **"Help with patterns"** -- Default to Detection first (understand what exists), then offer Suggestion
3. **"Review this"** -- If a specific pattern is named, use Evaluation. Otherwise, start with Detection
4. **Multiple concerns** -- Run modes sequentially: Detection -> Suggestion -> Evaluation
