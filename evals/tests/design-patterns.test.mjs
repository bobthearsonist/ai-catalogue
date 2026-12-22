import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { contamination, listingSeen, outcome, passed, resolvePluginDirs, summarize } from '../cases/design-patterns/probe-listing.mjs';

const suite = 'design-patterns';
const evalsRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const config = JSON.parse(readFileSync(join(evalsRoot, `${suite}-evals.json`), 'utf8'));
// The engine is this package's pinned dependency unless AI_EVALS_ROOT names another install.
const engineRoot = process.env.AI_EVALS_ROOT ?? evalsRoot;
const requireFromEngine = createRequire(join(engineRoot, 'package.json'));
const loadEngine = (name) => import(pathToFileURL(requireFromEngine.resolve(`@bobthearsonist/ai-evals/${name}`)).href);
const { loadSuite } = await loadEngine('suite');
const { validateCase, gradeSample } = await loadEngine('contract');
const cases = loadSuite(join(evalsRoot, config.casesDir, suite));
const roots = config.skillsRoots.map((dir) => resolve(evalsRoot, dir));

test('suite stages the skill and every dependency from this repository', () => {
  for (const name of [suite, ...config.skillDependencies[suite]]) {
    assert.ok(roots.some((root) => existsSync(join(root, name, 'SKILL.md'))), name);
  }
});

test('suite has positive cases and negative controls', () => {
  assert.deepEqual(cases.map(({ id }) => id).toSorted(), ['boolean-state-flags', 'clean-code-review',
    'copy-pasta-followup', 'fan-out-on-ship', 'git-rebase', 'growing-conditionals', 'in-place-cleanup',
    'long-constructors', 'maintainability-pass', 'over-engineering', 'pattern-audit', 'strategy-followup',
    'strategy-switch', 'string-reverse', 'undo-history',
    'vendor-sdks']);
  assert.equal(cases.filter((item) => !item.shouldTrigger).length, 3);
  for (const item of cases) assert.deepEqual(validateCase(item), [], item.id);
});

for (const item of cases) {
  test(`${item.id} distinguishes passing and failing samples`, () => {
    assert.ok(item.samples.pass.length && item.samples.fail.length);
    for (const answer of item.samples.pass) assert.ok(gradeSample(item, answer).passed, `${item.id} should pass: ${answer}`);
    for (const answer of item.samples.fail) assert.ok(!gradeSample(item, answer).passed, `${item.id} should fail: ${answer}`);
  });
}

const line = (event) => JSON.stringify(event);
const stream = [
  line({ type: 'system', subtype: 'init', model: 'claude-haiku', skills: ['design-patterns:design-patterns', 'update-config'] }),
  line({ type: 'assistant', parent_tool_use_id: null, message: { content: [
    { type: 'tool_use', id: 't1', name: 'Skill', input: { skill: 'design-patterns:design-patterns' } }] } }),
  line({ type: 'assistant', parent_tool_use_id: 't1', message: { content: [
    { type: 'tool_use', id: 't2', name: 'Skill', input: { skill: 'design-patterns:design-patterns-gof' } }] } }),
  line({ type: 'user', message: { content: [{ type: 'tool_result', tool_use_id: 't2', content: 'loaded' }] } }),
  line({ type: 'user', message: { content: [
    { type: 'tool_result', tool_use_id: 't1', is_error: true, content: [{ type: 'text', text: 'Agent type specialist not found' }] }] } }),
  'not json',
  line({ type: 'result', subtype: 'success', is_error: false, result: 'Strategy.', num_turns: 2, total_cost_usd: 0.01 }),
].join('\n');

test('summarize separates top-level recognition from calls made inside a forked skill', () => {
  const summary = summarize(stream);
  assert.deepEqual(summary.calls.map(({ skill, isError }) => ({ skill, isError })), [{ skill: 'design-patterns', isError: true }]);
  assert.match(summary.calls[0].text, /specialist not found/);
  assert.deepEqual(summary.nested, [{ skill: 'design-patterns-gof', isError: false }]);
  assert.equal(summary.complete, true);
  assert.equal(summary.answer, 'Strategy.');
});

test('outcome grades exact target, sibling and quiet controls', () => {
  const calls = (...skills) => ({ calls: skills.map((skill) => ({ skill })) });
  assert.equal(outcome(calls('design-patterns'), true), 'target');
  assert.equal(outcome(calls('pattern-principles'), true), 'sibling');
  assert.equal(outcome(calls('security'), true), 'other-skill');
  assert.equal(outcome(calls(), true), 'none');
  assert.equal(outcome(calls('code-anti-patterns'), false), 'false-trigger');
  assert.equal(outcome(calls('git-commit-style'), false), 'quiet');
  assert.ok(passed('target') && passed('quiet') && !passed('sibling'));
});

test('contamination flags real-home skills and foreign plugins only', () => {
  assert.deepEqual(contamination(['design-patterns:design-patterns', 'update-config'], ['dev-utilities']), []);
  assert.deepEqual(contamination(['design-patterns:x', 'dev-utilities', 'obsidian:defuddle'], ['dev-utilities']),
    ['dev-utilities', 'obsidian:defuddle']);
  assert.deepEqual(contamination(null, []), ['init event listed no skills']);
});

test('production replica loads directory-marketplace plugins in place and others from the cache', () => {
  const settings = { enabledPlugins: { 'mine@local': true, 'theirs@remote': true, 'off@remote': false, 'gone@remote': true } };
  const installed = {
    'theirs@remote': [{ scope: 'project', installPath: 'P' }, { scope: 'user', installPath: 'C:\\cache\\theirs' }],
    'mine@local': [{ scope: 'user', installPath: 'C:\\cache\\mine' }],
  };
  const markets = { local: { source: { source: 'directory', path: 'C:\\Repos' } }, remote: { source: { source: 'github' } } };
  const readJson = () => ({ plugins: [{ name: 'mine', source: './mine' }] });
  const { dirs, skipped } = resolvePluginDirs(settings, installed, markets, readJson);
  assert.deepEqual(dirs, [resolve('C:\\Repos', './mine'), 'C:\\cache\\theirs']);
  assert.deepEqual(skipped, ['gone@remote']);
});

test('listing check reads the manipulated listing deterministically', () => {
  assert.equal(listingSeen('use for design advice,  pattern named\nor not: if/else or switch chains that grow'), 'description');
  assert.notEqual(listingSeen('Orchestrates catalog and cross-cutting skills'), 'description');
  assert.equal(listingSeen('NAME-ONLY'), 'name-only');
  assert.equal(listingSeen('I am not sure.'), 'unclear');
});
