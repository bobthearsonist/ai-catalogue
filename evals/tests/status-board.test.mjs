import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const evalsRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
// The engine is this package's pinned dependency unless AI_EVALS_ROOT names another install.
const requireFromEngine = createRequire(join(process.env.AI_EVALS_ROOT ?? evalsRoot, 'package.json'));
const loadEngine = (name) => import(pathToFileURL(requireFromEngine.resolve(`@bobthearsonist/ai-evals/${name}`)).href);
const { loadSuite } = await loadEngine('suite');
const { validateCase, gradeSample } = await loadEngine('contract');
const cases = loadSuite(join(evalsRoot, 'cases', 'status-board'));

test('suite keeps its negative controls and valid cases', () => {
  assert.deepEqual(cases.filter((item) => !item.shouldTrigger).map(({ id }) => id).toSorted(),
    ['one-fix-merged', 'order-of-steps', 'trend-chart']);
  for (const item of cases) assert.deepEqual(validateCase(item), [], item.id);
});

for (const item of cases) {
  test(`${item.id} distinguishes passing and failing samples`, () => {
    for (const answer of item.samples.pass) assert.ok(gradeSample(item, answer).passed, `should pass: ${answer}`);
    for (const answer of item.samples.fail) assert.ok(!gradeSample(item, answer).passed, `should fail: ${answer}`);
  });
}
