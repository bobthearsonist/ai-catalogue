import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const evalsRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const requireFromEngine = createRequire(join(process.env.AI_EVALS_ROOT ?? evalsRoot, 'package.json'));
const loadEngine = (name) => import(pathToFileURL(requireFromEngine.resolve(`@bobthearsonist/ai-evals/${name}`)).href);
const { loadSuite } = await loadEngine('suite');
const { validateSamples } = await loadEngine('contract');

for (const suite of ['diagrams', 'doc-style', 'persistent-docs', 'architecture-docs', 'plan-docs', 'decision-records', 'repo-readme']) {
  const config = JSON.parse(readFileSync(join(evalsRoot, `${suite}-evals.json`), 'utf8'));

  // `ai-evals validate` checks structure only, so the graders are proven here.
  test(`${suite}: checks accept every pass sample and reject every fail sample`, () => {
    const cases = loadSuite(join(evalsRoot, config.casesDir, suite));
    assert.deepEqual(validateSamples(cases, { rejectEmptyAnswer: true }), []);
  });

  // The skills' examples all describe one invented order system. A prompt about the same system would be
  // passed by copying an example instead of using the skill.
  test(`${suite}: no case tells the story of the skills' own examples`, () => {
    const cases = readFileSync(join(evalsRoot, config.casesDir, suite, 'cases.feature'), 'utf8');
    assert.doesNotMatch(cases, /\b(?:outbox|mailer|importer|buyers?|orders)\b/i);
  });

  if (!config.skillDependencies?.[suite]) continue;

  test(`${suite}: every skill it depends on exists and is staged for the evals`, () => {
    const skillsRoot = resolve(evalsRoot, config.skillsRoots[0]);
    const text = readFileSync(join(skillsRoot, suite, 'SKILL.md'), 'utf8');
    const named = [...text.matchAll(/^\| `([\w-]+)` \|.*`skills\/\1\/` \|$/gm)].map((match) => match[1]);
    assert.ok(named.length > 0);
    assert.deepEqual(named.toSorted(), config.skillDependencies[suite].toSorted());
    for (const name of named) assert.ok(existsSync(join(skillsRoot, name, 'SKILL.md')), name);
  });
}
