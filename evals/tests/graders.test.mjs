import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const evalsRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const requireFromEngine = createRequire(join(process.env.AI_EVALS_ROOT ?? evalsRoot, 'package.json'));
const loadEngine = (name) => import(pathToFileURL(requireFromEngine.resolve(`@bobthearsonist/ai-evals/${name}`)).href);
const { loadSuite } = await loadEngine('suite');
const { validateCase, validateSamples } = await loadEngine('contract');

const negativeControls = {
  'agent-sessions': ['negative-control', 'service-fleet'],
  'skill-design': ['cache-benchmark-control', 'readme-intro-control'],
  security: ['negative-control'],
  'ui-fix-evidence': ['backend-rename'],
  'testing-e2e-action-audit': ['write-one-test'],
  'ai-session-recovery': ['negative-branch-done', 'negative-mcp-config'],
  'keeper-commander': ['negative-control'],
  'machine-rollout': ['commit-message'],
  'live-deploy': ['compose-question', 'own-deploy-tool'],
  'obsidian-links': ['non-obsidian-web-link-control'],
  'obsidian-notes': ['callout-syntax'],
  'opencode-setup': ['other-tool'],
  'work-tracking': ['commit-message', 'handoff-steps'],
};

for (const [suite, controls] of Object.entries(negativeControls)) {
  const config = JSON.parse(readFileSync(join(evalsRoot, `${suite}-evals.json`), 'utf8'));
  const cases = loadSuite(join(evalsRoot, config.casesDir, suite));

  test(`${suite}: cases are valid and keep their negative control`, () => {
    for (const item of cases) assert.deepEqual(validateCase(item), [], item.id);
    assert.deepEqual(cases.filter((item) => !item.shouldTrigger).map(({ id }) => id).toSorted(), controls);
  });

  // `ai-evals validate` checks structure only, so the graders are proven here.
  test(`${suite}: checks accept every pass sample and reject every fail sample`, () => {
    assert.deepEqual(validateSamples(cases), []);
  });
}
