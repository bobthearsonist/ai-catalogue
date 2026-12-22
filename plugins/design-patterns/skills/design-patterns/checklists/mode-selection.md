# Mode Selection Guide

How to pick the right operating mode for a user request.

---

## Quick Decision

| User wants to... | Mode |
|-------------------|------|
| Get advice on or a review of code they pasted, described or pointed to | **Quick Advice** (default) |
| Get a detection scan or report of the patterns in files or a codebase | **Detection** |
| Get a prioritized refactoring report for files or a codebase | **Suggestion** |
| Get a scored or audit-style assessment of a pattern implementation | **Evaluation** |

---

## Quick Advice Mode

**Choose when:**
- "Is this good design?" (with a snippet)
- "How would you structure this?" (a described situation)
- "Two or three sentences: should this be an interface?"
- "How should I restructure src/payment/Processor.cs? Brief answer."
- "Review this"

**Output:** Direct answer at the requested length; no report

**Workflow:** Read the code or situation given, or only as much of the pointed-to code as the answer needs -> Recommend a structure or simplification -> State what to verify before adding an abstraction

---

## Detection Mode

**Choose when:**
- "Report which patterns are in this codebase"
- "Scan src/ for design patterns"
- "Scan for all Singleton usages"
- "Give me a pattern report on this repo's architecture"

**Output:** JSON report with patterns found, confidence scores, classification (native/custom/library/idiomatic)

**Workflow:** Language detection -> Glob for candidates -> Grep for signatures -> Read for validation -> Confidence scoring -> Report

---

## Suggestion Mode

**Choose when:**
- "Report how to improve this module"
- "Write a report on which patterns would help this messy file"
- "Give me a refactoring report for src/payment/"
- "Audit the switch statements in src/ and prioritize fixes"

**Output:** Markdown report with prioritized suggestions and language-adapted code examples

**Workflow:** Code smell detection -> Pattern matching -> Language/framework adaptation -> Priority ranking -> Report with examples

---

## Evaluation Mode

**Choose when:**
- "Audit our Singleton implementation"
- "Rate the quality of our Observer pattern"
- "Audit the pattern implementation in src/events/"
- "Score the testability of our Factory"

**Output:** JSON report with scores per criterion (correctness, testability, SRP, OCP, documentation) and recommendations

**Workflow:** Pattern identification -> Criteria assessment -> Issue detection -> Scoring -> Report with recommendations

---

## Ambiguous Requests

Use Quick Advice unless the user explicitly asks for a report, scan, audit or score.

1. **"Look at this code"** -- Quick Advice: say what stands out and what to change
2. **"Help with patterns"** -- Quick Advice: answer directly, or ask what problem they are solving
3. **"Review this"** -- Quick Advice, even when a pattern is named. Use Evaluation only for a requested score or audit
4. **Several reports requested** -- Run only those modes, in order: Detection -> Suggestion -> Evaluation
