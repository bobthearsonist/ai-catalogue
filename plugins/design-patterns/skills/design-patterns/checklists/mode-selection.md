# Mode Selection Guide

How to pick the right operating mode for a user request.

---

## Quick Decision

| User wants to... | Mode |
|-------------------|------|
| Get advice on code they pasted or described | **Quick Advice** (default) |
| Know what patterns exist in the code | **Detection** |
| Get refactoring suggestions based on code smells | **Suggestion** |
| Assess quality of an existing pattern implementation | **Evaluation** |

---

## Quick Advice Mode

**Choose when:**
- "Is this good design?" (with a snippet)
- "How would you structure this?" (a described situation)
- "Two or three sentences: should this be an interface?"
- "Brief answer, no edits"

**Output:** Direct answer at the requested length; no report

**Workflow:** Read the code or situation given -> Recommend a structure or simplification -> State what to verify before adding an abstraction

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
- "Report how to improve this module"
- "Analyze this messy file and tell me what patterns would help"
- "Suggest refactoring for src/payment/"
- "Audit the switch statements in src/ and prioritize fixes"

**Output:** Markdown report with prioritized suggestions and language-adapted code examples

**Workflow:** Code smell detection -> Pattern matching -> Language/framework adaptation -> Priority ranking -> Report with examples

---

## Evaluation Mode

**Choose when:**
- "Audit our Singleton implementation"
- "Rate the quality of our Observer pattern"
- "Review the pattern implementation in src/events/"
- "Score the testability of our Factory"

**Output:** JSON report with scores per criterion (correctness, testability, SRP, OCP, documentation) and recommendations

**Workflow:** Pattern identification -> Criteria assessment -> Issue detection -> Scoring -> Report with recommendations

---

## Ambiguous Requests

If the code is pasted or described and no report is requested, use Quick Advice. Otherwise:

1. **"Look at this code"** -- Ask: "Would you like me to detect existing patterns, suggest new ones, or evaluate an implementation?"
2. **"Help with patterns"** -- Default to Detection first (understand what exists), then offer Suggestion
3. **"Review this"** -- If a specific pattern is named, use Evaluation. Otherwise, start with Detection
4. **Multiple concerns** -- Run modes sequentially: Detection -> Suggestion -> Evaluation
