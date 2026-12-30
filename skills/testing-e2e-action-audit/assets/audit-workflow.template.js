/**
 * E2E browser-action audit — Workflow template.
 *
 * Adapt the CONFIG block and PROBES list. Keep the three-phase structure:
 * fan-out inventory -> adversarial refutation -> synthesis.
 *
 * CONSTRAINTS (workflow scripts):
 *   - Plain JS only. No TypeScript annotations.
 *   - Date.now(), Math.random() and argless new Date() are UNAVAILABLE.
 *   - Primitives available: phase(), agent(), pipeline(), parallel(), log().
 */

export const meta = {
  name: '<suite>-e2e-action-audit',
  description:
    'Audit <N> <suite> browser tests for browser-action cost vs coverage, and produce a suite-wide strategy',
  phases: [
    { title: 'Inventory', detail: 'one probe per spec file plus the lower-layer inverse index' },
    { title: 'Verify', detail: 'refute the highest-stakes consolidation claims' },
    { title: 'Strategy', detail: 'suite-wide plan with an action budget' },
  ],
}

// ─────────────────────────────────────────────────────────────────────────────
// CONFIG — everything subject-specific lives here.
// ─────────────────────────────────────────────────────────────────────────────

const REPO = 'C:\\path\\to\\repo'
const SPECS = REPO + '\\<path>\\<to>\\specs' // browser specs under audit
const POM = REPO + '\\<path>\\<to>\\page-objects' // helper / page-object dir
const LOWER = REPO + '\\<path>\\<to>\\unit-tests' // the layer below (jest/vitest/etc.)

/**
 * MEASURED SURFACE — count these BEFORE the workflow runs and paste them in.
 * Giving probes a shared, already-verified baseline stops five agents from
 * re-deriving (and disagreeing about) the same line/test counts.
 *
 * The two numbers that matter: direct interactions in the spec, and interaction
 * sites inside helpers. The gap between them is the undercount the audit exists
 * to close.
 */
const SURFACE = `
  <specA>.spec.ts   <n> tests | <n> direct interactions | <n> assertions | <n> lines
  <specB>.spec.ts   ...
  TOTAL <N> tests, <n> direct interactions plus <n> interaction sites inside helpers.
Helpers with hidden interactions: ${POM}\\<HelperA>.ts (<n>), <HelperB>.ts (<n>).
`

/**
 * PRIOR FINDINGS — anything already established. Tell probes to build on it, not
 * redo it. Include known expensive helpers with their true expansion, any
 * auto-fixture every test silently pays, and any rot a previous pass found.
 */
const PRIOR = `
  - <helper>() at <file:line> is really <n> actions: <list them>.
  - <navigate>() is an auto-fixture at <file:line> — every test pays 1 navigation.
  - Each distinct <fixture> configuration forces a <setup + clear + re-run>. Expensive
    WALL CLOCK, not a browser action; report it separately.
  - A prior audit found <spec>'s <n> browser actions buy ZERO coverage of <behaviour>.
    Assume similar rot exists elsewhere; look for it.
  - The lower layer lives at ${LOWER} and currently passes <n> tests.
`

const CONTEXT = `
REPO ROOT: ${REPO}
Subject: <feature / story / PR under audit>.

THE ASK: pick the MINIMAL number of BROWSER ACTIONS that assert the MAXIMUM number of
acceptance criteria. This is a strategy for the WHOLE suite, not a single finding.

DEFINITIONS - use these exactly:
- BROWSER ACTION = navigation, click, dblclick, fill, press, hover, drag, selectOption,
  check, or file upload. Anything that simulates user input.
- FREE = reading the DOM, reading a captured network payload, any assertion, and
  fixture/API setup. These cost nothing.
- A page-object/helper call may hide SEVERAL browser actions. You MUST open the helper
  and count what is really inside it. Do NOT count a helper as one action.
- FEATURE-INVARIANT = the assertion would still pass if the behaviour it nominally guards
  were removed. Worst offenders: full action cost, zero defensive value.

MEASURED SURFACE (already counted, trust it):${SURFACE}

ALREADY ESTABLISHED (do not redo, build on it):${PRIOR}

RULES:
- READ ONLY. Make no edits.
- Ground every claim in file:line you actually read. Open the helpers.
- Say "UNVERIFIED" rather than guessing.
- Do not read or print any .env file. Do not run any test suite.
`

// ─────────────────────────────────────────────────────────────────────────────
// SCHEMAS — structure is what makes the rows mergeable across probes.
// ─────────────────────────────────────────────────────────────────────────────

const INVENTORY_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['file', 'totalBrowserActions', 'tests', 'observations'],
  properties: {
    file: { type: 'string' },
    totalBrowserActions: {
      type: 'number',
      description: 'true count including actions hidden in helpers',
    },
    tests: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['name', 'line', 'browserActions', 'proves'],
        properties: {
          name: { type: 'string' },
          line: { type: 'number' },
          browserActions: { type: 'number' },
          actionList: {
            type: 'string',
            description: 'what the actions are, incl. those inside helpers',
          },
          assertionCount: { type: 'number' },
          proves: { type: 'string', description: 'the behaviour this test actually defends' },
          lowerLayerDuplicate: {
            type: 'string',
            description: 'file:line of lower-layer coverage that already proves this, or NONE',
          },
          featureInvariant: {
            type: 'boolean',
            description: 'true if it would pass with the behaviour removed',
          },
          mergeCandidate: { type: 'string', description: 'test it could merge with, or NONE' },
        },
      },
    },
    observations: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['claim', 'evidence', 'savingActions'],
        properties: {
          claim: { type: 'string' },
          evidence: { type: 'string' },
          savingActions: { type: 'number', description: 'browser actions saved if adopted' },
        },
      },
    },
  },
}

const VERDICT_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['claim', 'refuted', 'reasoning'],
  properties: {
    claim: { type: 'string' },
    refuted: { type: 'boolean' },
    reasoning: { type: 'string' },
  },
}

// ─────────────────────────────────────────────────────────────────────────────
// PROBES — one per spec file. Split a very large file in half and tell each
// half exactly which range it owns, or the two will overlap and double-count.
// ─────────────────────────────────────────────────────────────────────────────

const TASK_TAIL = `
For EVERY test in your assigned file(s) produce a row with: name, line, TRUE browser-action
count (open every helper it calls and count inside), assertion count, what behaviour it
actually defends, whether the lower layer already proves the same thing (cite file:line or
NONE), whether it is FEATURE-INVARIANT, and whether it could merge with a sibling test.

Then give observations: concrete consolidations, each with how many browser actions it
saves. Look specifically for:
  - several tests paying a full multi-action setup to assert one thing each, where the
    assertions could share one setup
  - assertions that only read the DOM or a captured payload and therefore did not need
    their own test at all
  - tests whose entire content is already proven at the lower layer
  - tests that force a distinct fixture configuration (and thus a setup + clear + re-run)
    for a difference that does not actually need new data
  - FEATURE-INVARIANT assertions: they cost actions and defend nothing
`

const PROBES = [
  {
    key: 'bigSpec-a',
    prompt: `${CONTEXT}

YOUR FILE: ${SPECS}\\<bigSpec>.spec.ts — the FIRST HALF of its tests
(top of file to roughly line <N>; state exactly which tests you covered).
${TASK_TAIL}`,
  },
  {
    key: 'bigSpec-b',
    prompt: `${CONTEXT}

YOUR FILE: ${SPECS}\\<bigSpec>.spec.ts — the SECOND HALF of its tests
(from roughly line <N> to the end; state exactly which tests you covered).

<Seed any specific suspicion here. Naming a suspected feature-invariant test and
asking for a definitive answer is the single highest-yield thing you can add.>
${TASK_TAIL}`,
  },
  {
    key: 'midSpecs',
    prompt: `${CONTEXT}

YOUR FILES:
  ${SPECS}\\<specB>.spec.ts
  ${SPECS}\\<specC>.spec.ts

<Note anything anomalous. A spec with very few direct interactions but many assertions
is either genuinely cheap or hiding its cost in auto-fixtures and helpers — say which.>
${TASK_TAIL}`,
  },
  {
    key: 'smallSpecs',
    prompt: `${CONTEXT}

YOUR FILES (all remaining):
  ${SPECS}\\<specD>.spec.ts
  ${SPECS}\\<specE>.spec.ts

<Name the best-shaped spec in the suite and ask WHY it scores well and whether the
pattern transfers. That answer becomes THE PRINCIPLE — it is the most valuable output
of the inventory phase.>
${TASK_TAIL}`,
  },
  {
    // Serves the E2E goal: without the inverse index you cannot tell a redundant
    // browser test from the only coverage of a behaviour. Not a side quest.
    key: 'lower-layer',
    prompt: `${CONTEXT}

YOUR QUESTION: what does the LOWER test layer already cover, and which browser tests are
therefore paying actions for something already proven for free?

1. List every test file under ${LOWER}. For each, summarise what behaviour it covers.
2. Build the INVERSE INDEX: for each significant BEHAVIOUR of the feature (<enumerate:
   sorting, filtering, selection, expansion, error states, ...>), say whether it is
   covered at the lower layer, at E2E, at BOTH (duplication), or NEITHER (gap).
3. Identify the biggest DUPLICATIONS — prime deletion candidates at the E2E layer.
4. Identify the biggest GAPS — behaviour covered at NEITHER layer.
5. Assess testability: is the unit under test broadly reachable from the lower layer
   (constructor + public methods), so more could move down WITHOUT a refactor? Cite the
   existing pattern if one exists. Where a mock or jsdom makes the lower layer strictly
   weaker, say so — "stays at the browser tier" is a valid verdict.

Output using the same schema: per-file findings in 'tests' (line = the file's test count,
browserActions = 0), duplication/gap analysis in 'observations'.`,
  },
]

// ─────────────────────────────────────────────────────────────────────────────
// PHASE 1 + 2 — inventory, then refute each probe's top claims.
// ─────────────────────────────────────────────────────────────────────────────

phase('Inventory')

const TOP_CLAIMS_PER_PROBE = 2

const results = await pipeline(
  PROBES,
  (probe) =>
    agent(probe.prompt, {
      label: 'probe:' + probe.key,
      phase: 'Inventory',
      schema: INVENTORY_SCHEMA,
    }),
  (result, probe) => {
    if (!result) return null
    const top = (result.observations || [])
      .slice()
      .sort((a, b) => (b.savingActions || 0) - (a.savingActions || 0))
      .slice(0, TOP_CLAIMS_PER_PROBE)
    if (top.length === 0) return { probe: probe.key, result, verdicts: [] }
    return parallel(
      top.map((o) => () =>
        agent(
          `${CONTEXT}

Adversarial verification. An agent auditing "${probe.key}" claims this consolidation:

CLAIM: ${o.claim}
EVIDENCE: ${o.evidence}
CLAIMED SAVING: ${o.savingActions} browser actions

REFUTE it. Open the cited files. Look for:
- coverage that would be LOST by the consolidation which the agent did not notice
- an action count that is wrong because a helper hides more than they counted
- tests that look mergeable but need different fixture configurations (a merge would force
  a setup + clear + re-run mid-test, or is simply impossible)
- serial/parallel or tag constraints that prevent the merge
- a "the lower layer already covers this" claim where that test is actually weaker or
  exercises a different code path

Set refuted=true if it does not hold. Otherwise refuted=false with what convinced you.
Default to refuted=true on thin evidence.`,
          { label: 'refute:' + probe.key, phase: 'Verify', schema: VERDICT_SCHEMA },
        ).then((v) => ({ observation: o, verdict: v })),
      ),
    ).then((verdicts) => ({ probe: probe.key, result, verdicts: verdicts.filter(Boolean) }))
  },
)

const clean = results.filter(Boolean)

// ─────────────────────────────────────────────────────────────────────────────
// PHASE 3 — synthesis into the output contract.
// ─────────────────────────────────────────────────────────────────────────────

phase('Strategy')

const rolled = clean.map((r) => ({
  probe: r.probe,
  file: r.result.file,
  totalBrowserActions: r.result.totalBrowserActions,
  tests: r.result.tests,
  survivingObservations: r.verdicts
    .filter((v) => v.verdict && !v.verdict.refuted)
    .map((v) => v.observation),
  refutedObservations: r.verdicts
    .filter((v) => v.verdict && v.verdict.refuted)
    .map((v) => ({ claim: v.observation.claim, why: v.verdict.reasoning })),
  otherObservations: (r.result.observations || []).slice(TOP_CLAIMS_PER_PROBE),
}))

const totalActions = rolled.reduce((s, r) => s + (r.totalBrowserActions || 0), 0)
const invariant = rolled.flatMap((r) => (r.tests || []).filter((t) => t.featureInvariant))
log(`True action total: ${totalActions}. Feature-invariant tests found: ${invariant.length}`)

const verdict = await agent(
  `${CONTEXT}

Full audit of all <N> browser tests plus the lower layer, adversarially filtered:

${JSON.stringify(rolled, null, 2)}

Write THE SUITE-WIDE TEST STRATEGY. The reader wants a reusable principle, not a one-off
cleanup. Structure — all eight, numbered, in this order:

1. THE NUMBER - true current browser-action total across all specs (including actions
   hidden in helpers), versus the proposed total. State the reduction, and split it into
   what is UNBLOCKED today versus BLOCKED behind lower-layer work.
2. THE PRINCIPLE - the rule to apply to every future test in this suite, in 2-3 sentences
   a reviewer could enforce in a PR. Derive it from whichever file already scores best.
3. THE LEDGER - a table of EVERY test: file | test | actions now | actions after | verdict
   (KEEP / MERGE INTO x / MOVE DOWN A LAYER / DELETE) | one-line reason. Sorted by actions
   saved, descending. Every row, not a sample.
4. FEATURE-INVARIANT TESTS - costing actions, defending nothing. Highest priority. Be
   specific about what each should assert INSTEAD.
5. GAPS - behaviour covered at NEITHER layer. State plainly that these matter MORE than
   the savings.
6. WHAT MOVES DOWN A LAYER - grouped, with any refactor required and whether it is
   justified. "Not justified, stays at the browser tier" is a valid verdict.
7. SEQUENCING - phased. Explicitly separate what belongs in the CURRENT PR from what must
   be a SEPARATE PR; bundling a suite-wide consolidation into a defect fix makes the PR
   unreviewable.
8. ASSERTION DENSITY per spec file, against the threshold.

Be concrete and terse. file:line throughout. Flag UNVERIFIED rather than papering over it.
If the audit data is incomplete for some tests, say which and do not invent rows.`,
  { label: 'synthesize', phase: 'Strategy' },
)

return { verdict, actionTotal: totalActions, rolled }
