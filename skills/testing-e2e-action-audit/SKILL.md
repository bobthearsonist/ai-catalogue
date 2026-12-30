---
name: testing-e2e-action-audit
description: Use before answering which end-to-end or browser tests to cut, merge, move to a lower layer or delete, how to find them, or whether one such test is redundant, even for a short answer. Also when asked to audit, trim or budget a slow Playwright, Cypress or Selenium suite, or what a browser test costs or defends. Counts browser actions, helpers included, against what each test defends, and can produce a ledger of every test. Not for writing one new test.
---

# E2E browser-action audit

Costs a browser test suite in **browser actions** — the only genuinely expensive thing an
E2E test does — and produces a per-test ledger of what each action buys, plus a page the
team can argue with.

It exists because E2E suites invert the test pyramid *silently*. Nobody adds a wasteful
browser test on purpose. They accumulate: a helper grows an extra click, a test copies its
neighbour's setup, an assertion outlives the behaviour it was written for. The suite gets
slower and no one can say which parts got safer.

## Be honest about what this is

State these caveats in the output. They are load-bearing, not boilerplate.

- **The criteria are not derived from any published standard.** This is a working method,
  not an industry practice with a citation behind it.
- **The 2.0 threshold is calibrated, not universal.** It came from one feature area.
  Re-derive it per suite — measure the current distribution first, then set the line where
  the well-shaped files sit.
- **It has been used on a feature area, not on a whole suite.** Treat suite-wide
  extrapolation as untested.
- **If the team already has E2E guidance, that guidance wins.** This method yields to it.

## Definitions — use these exactly

A **BROWSER ACTION** is: navigation, click, dblclick, fill, press, hover, drag,
selectOption, check, upload. Anything that simulates user input. Nothing else counts.

**FREE** means: reading the DOM, reading a captured network payload, any assertion, and
API/fixture setup. These cost nothing and must be harvested rather than paid for again.

> **Page-object and helper methods MUST be opened and counted.**
> A single helper call routinely hides five or more actions, so an audit that treats a helper
> as one action can be wrong by a factor of five or six, and every consolidation ranked from
> it is misranked.

**FEATURE-INVARIANT** describes an assertion or test that would still pass if the behaviour
it names were removed. It pays full price and defends nothing. These are the worst rows in
any ledger — worse than expensive tests, because expensive tests at least buy something.

Decide the sub-cases up front and state them, so the total is auditable: mouse primitives
inside a drag count as one; wheel events inside a scroll helper count as one; sleeps and
fixture re-runs are **wall clock**, reported separately, never as actions.

## The rule

> A browser action ships only if it is the sole way to reach a state nothing else can
> produce — and once that state exists, every free observation against it must be harvested
> before another action is spent.

**Reviewer's test.** For each action in a diff, name the assertion that fails if you delete
*only that action*. If the answer is "the helper's own wait", "something another test
already asserts after the same open", or "a unit test", the action does not ship.

**Smell threshold.** Below **2.0 assertions per browser action**, the PR description must
justify the test. Re-calibrate this number per suite — see the honesty section.

**Corollary — assertion redundancy is not action redundancy.** This is the mistake the
method exists to prevent. A test whose assertions are entirely subsumed by a helper's own
wait may still hold the only coverage of a *state transition*. Delete the invariant
assertions; **keep the transition** and give it an observation the helper does not already
make. Deleting the whole test silently drops the edge.

**The acid test, applied to every assertion you propose adding:** would this fail if the
fix or behaviour were reverted? An assertion that would not is worthless. Remove it — do
not keep it "for completeness".

## Running the audit

The work is fan-out over spec files with adversarial verification. The refutation phase is
not optional theatre: it is where wrong action counts and lost coverage get caught.

- **Claude Code, when the user has agreed to a multi-agent run:** use the Workflow tool with
  [assets/audit-workflow.template.js](assets/audit-workflow.template.js). Adapt the CONFIG
  block and the probe list; keep the phase structure.
- **Otherwise:** run the same phases with subagents, or one after another yourself. The
  template's prompts and schemas still apply.

| Phase | What it does |
|---|---|
| **1 Inventory** | One probe per spec file — split very large files in half. Each returns structured per-test rows via a JSON schema: name, line, TRUE action count, action list, assertion count, what it defends, whether a lower layer already proves it, whether it is feature-invariant, merge candidate. |
| **1b Inverse index** | One additional probe maps the **lower** test layer (unit/component) against each behaviour, marking it covered at lower / at E2E / BOTH / NEITHER. This serves the E2E goal — it is how deletion candidates and gaps are found — not a separate workstream. |
| **2 Verify** | Hand each probe's top consolidation claims to adversarial refuters. Tell them to **REFUTE**, and to default to `refuted=true` on thin evidence. |
| **3 Strategy** | Synthesize the surviving claims into the output contract below. |

The refuters' brief must specifically hunt for:

- coverage lost by a proposed merge that the inventory probe did not notice
- action counts undercounted because a helper was never opened
- tests that look mergeable but need **different fixture configurations**
- serial/parallel or tag constraints that make the merge impossible
- "a unit test already covers this" claims where the unit test is actually weaker, or
  exercises a different code path

**Workflow script constraints:** plain JS only — no TypeScript annotations. `Date.now()`,
`Math.random()` and argless `new Date()` are unavailable.

Run the probes **read-only**. No edits, no test runs, no reading `.env`.

## Output contract

Produce all eight, numbered, in this order.

1. **THE NUMBER** — true current action total vs proposed, the reduction, and how many
   savings are **unblocked today** vs **blocked** behind lower-layer work. Per-spec table.
2. **THE PRINCIPLE** — the enforceable rule restated for *this* suite, derived from
   whichever file already scores best.
3. **THE LEDGER** — every test: file, test, actions now, actions after, verdict
   (`KEEP` / `MERGE INTO x` / `MOVE DOWN A LAYER` / `DELETE`), one-line reason. Sorted by
   actions saved, descending. Every row, not a sample.
4. **FEATURE-INVARIANT TESTS** — each with **what it should assert instead**. A row that
   only says "delete" is incomplete.
5. **GAPS** — behaviour covered at NEITHER layer. **State that these matter more than the
   savings**, and rank them first within the section.
6. **WHAT MOVES DOWN A LAYER** — grouped, with the refactor each needs and whether that
   refactor is justified. "Not justified, stays at the browser tier" is a valid verdict and
   should be used when jsdom or a mock makes the lower layer strictly weaker.
7. **SEQUENCING** — phased, explicitly separating what belongs in the current PR from what
   must be a separate PR. **Warn that bundling a suite-wide consolidation into a defect fix
   makes the PR unreviewable** — the reviewer cannot tell the fix from the cleanup.
8. **Assertion-density table** per spec file, against the threshold.

Every claim carries `file:line` that you actually read. Where you could not verify
something, write **UNVERIFIED** and say what would settle it. Do not paper over it: what
an audit can't settle is often among its most useful findings.

## The page

A ledger nobody opens changes nothing. Make it a page.

1. If your client has guidance or a skill for page design, load it **before** writing any
   markup.
2. Build the page from [assets/ledger.template.html](assets/ledger.template.html).
3. Publish it as a private page if your client can (Claude calls this an artifact), or save
   it as a file. Sharing it with others is the user's call.

The template carries properties that are easy to lose:

- token-based theming — palette as custom properties on `:root`, redefined under
  `@media (prefers-color-scheme: dark)` **and** under `:root[data-theme="dark"]` /
  `:root[data-theme="light"]`, so the viewer's own toggle wins in both directions
- `font-variant-numeric: tabular-nums` everywhere digits align
- wide tables inside their own `overflow-x: auto` container, so the body never scrolls
  sideways
- semantic colour (saved / cost / undefended) kept **separate** from the accent hue
- verdict chips, the client-side verdict filter, the metrics band, the density bar chart,
  the phased sequence
- self-contained only — no external fonts, scripts or styles, because a published page may
  block them
- a `<title>`, but no `<!DOCTYPE>` / `<html>` / `<head>` / `<body>` tags. Add them if your
  publishing tool asks for a whole document

**Re-choose the palette and type per subject.** The template marks where to re-derive; treat
the shipped hues as a worked example, not a house style.

## Pitfalls

[references/worked-example.md](references/worked-example.md) shows four mistakes on an invented
app: helpers that hide most of the actions, an assertion that can't fail, a route matcher that
never matches so its counter stays at zero, and the case behind "assertion redundancy is not
action redundancy". Read it before the first probe; each one is a shape you will meet again.
