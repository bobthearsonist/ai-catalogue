import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const suite = 'clean-code';
const evalsRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const config = JSON.parse(readFileSync(join(evalsRoot, `${suite}-evals.json`), 'utf8'));
const engineRoot = process.env.AI_EVALS_ROOT ?? evalsRoot;
const requireFromEngine = createRequire(join(engineRoot, 'package.json'));
const loadEngine = (name) => import(pathToFileURL(requireFromEngine.resolve(`@bobthearsonist/ai-evals/${name}`)).href);
const { loadSuite } = await loadEngine('suite');
const { validateCase, gradeSample } = await loadEngine('contract');
const { gradeTranscript } = await loadEngine('grade');
const { createAcpRunner } = await loadEngine('acp-runner');
const { validateAcpProfile } = await loadEngine('acp-profiles');
const cases = loadSuite(join(evalsRoot, config.casesDir, suite));
const roots = config.skillsRoots.map((dir) => resolve(evalsRoot, dir));
const caseDir = join(evalsRoot, config.casesDir, suite);
// Engines without exact target grading count a call to any skill as a trigger.
const gradesExactTarget = gradeTranscript(cases.find((item) => item.shouldTrigger), {
  finalText: '', transport: 'acp', raw: '',
  toolCalls: [{ name: 'Skill', input: { skill: 'design-patterns' }, status: 'completed' }],
}, { arm: 'with', skillName: suite, canaryToken: 'canary-token-not-in-trace' })
  .checks.find((check) => check.name === 'skill-trigger').passed === false;
const needsExactTarget = { skip: gradesExactTarget ? false : 'installed ai-evals engine does not grade the exact target skill' };
const fixtureFor = {
  'narrating-comments': ['narrating-comments', 'send-invoice.ts'],
  'stale-comment-pass': ['stale-comment-pass', 'user-service.ts'],
  'clear-context-rename': ['clear-context-rename', 'calc.js'],
  'preserve-public-flow': ['preserve-public-flow', 'price-calculator.cs'],
};

test('checkout copies dependencies into both arms and the target skill only into the with arm', async () => {
  const skillDir = (name) => {
    const root = roots.find((dir) => existsSync(join(dir, name, 'SKILL.md')));
    assert.ok(root, `${name} source is present to stage`);
    return join(root, name);
  };
  const dependencies = config.skillDependencies[suite].map((name) => ({ name, sourceDir: skillDir(name) }));
  const expected = config.skillDependencies[suite].toSorted();
  const item = cases.find((candidate) => candidate.id === 'narrating-comments');
  const probe = join(evalsRoot, '.work', 'clean-code-staging-probe');
  const seen = [];
  rmSync(probe, { recursive: true, force: true });
  mkdirSync(probe, { recursive: true });
  const runner = createAcpRunner({
    client: 'copilot',
    launch: (options) => options,
    execute: async (options) => {
      const skillsRoot = join(options.cwd, '.github', 'skills');
      const names = readdirSync(skillsRoot).toSorted();
      seen.push({
        names,
        files: Object.fromEntries(names.map((name) => [name, readFileSync(join(skillsRoot, name, 'SKILL.md'))])),
        prompt: options.prompt,
      });
      return {
        finalText: item.samples.pass[0],
        toolCalls: [{ name: 'Skill', input: { skill: suite }, rawInput: { skill: suite } }],
        raw: 'staging-probe',
        complete: true,
      };
    },
  });
  try {
    const prepared = runner.prepare({
      outDir: probe,
      skillName: suite,
      skillSourceDir: skillDir(suite),
      fixturesDir: join(caseDir, 'fixtures'),
      cases,
      dependencies,
    });
    const result = await runner.run(cases, {
      ...prepared,
      outputDir: join(probe, 'eval-output'),
      model: 'claude-haiku-5.5',
      runs: 1,
      ablation: 'with-without',
      caseId: item.id,
      timeoutSeconds: 30,
      dependencies: prepared.dependencies,
    });
    assert.equal(seen.length, 2, result.caveats?.join('; ') ?? 'runner stopped before both arms');
    assert.equal(result.status, 'passed', result.caveats?.join('; '));
    const [withArm, withoutArm] = seen;
    assert.deepEqual(withoutArm.names, expected);
    assert.deepEqual(withArm.names, [suite, ...expected].toSorted());
    for (const name of expected) {
      const source = readFileSync(join(skillDir(name), 'SKILL.md'));
      assert.deepEqual(withArm.files[name], source, name);
      assert.deepEqual(withoutArm.files[name], source, name);
    }
    assert.deepEqual(withArm.files[suite], readFileSync(join(skillDir(suite), 'SKILL.md')));
    assert.equal(Object.hasOwn(withoutArm.files, suite), false);
    assert.doesNotMatch(withArm.prompt, /\{\{fixtures\}\}/);
    assert.match(withoutArm.prompt, /send-invoice\.ts/);
    const claude = validateAcpProfile({
      client: 'claude',
      mode: 'candidate',
      model: 'claude-haiku-5.5',
      cwd: evalsRoot,
      skillName: suite,
      skillDependencies: config.skillDependencies[suite],
    });
    assert.equal(claude.valid, true, claude.errors.join('; '));
    assert.deepEqual(claude.sessionMeta.claudeCode.options.skills, [suite, ...config.skillDependencies[suite]]);
  } finally {
    rmSync(probe, { recursive: true, force: true });
  }
});

test('skill frontmatter names its own folder and fits the registration limits', () => {
  const skillRoot = roots.find((root) => existsSync(join(root, suite, 'SKILL.md')));
  const text = readFileSync(join(skillRoot, suite, 'SKILL.md'), 'utf8').replace(/\r\n/g, '\n');
  const frontmatter = /^---\n([\s\S]*?)\n---/.exec(text)?.[1] ?? '';
  const name = /^name: (.+)$/m.exec(frontmatter)?.[1];
  const description = /^description: >-\n((?:  .*\n?)+)/m.exec(frontmatter)?.[1].replace(/\s+/g, ' ').trim() ?? '';
  assert.equal(name, suite);
  assert.ok(description.length >= 1 && description.length <= 1024, `description length ${description.length}`);
  assert.match(description, /edits? (files|code)/);
});

test('suite has edit proposals and read-only negative controls', () => {
  assert.deepEqual(cases.map(({ id }) => id).toSorted(), [
    'clear-context-rename', 'doc-comments-request', 'formatting-only', 'god-object-diagnosis',
    'narrating-comments', 'preserve-public-flow', 'review-only-refactorings', 'stale-comment-pass',
  ]);
  assert.equal(cases.filter((item) => item.shouldTrigger).length, 4);
  assert.equal(cases.filter((item) => !item.shouldTrigger).length, 4);
  for (const item of cases) {
    assert.deepEqual(validateCase(item), [], item.id);
    assert.equal(item.fixtures, item.shouldTrigger, `${item.id} fixtures`);
    assert.equal(item.checks.some((check) => check.type === 'file_exists'), false, item.id);
    for (const check of item.checks) {
      if (check.type !== 'regex') continue;
      assert.notEqual(check.pattern, 'mailer\\.send|await', item.id);
      assert.doesNotMatch(check.pattern, /tests\? \(still \)\?pass/, item.id);
    }
  }
});

test('edit cases point at self-contained fixtures and do not treat a quoted original as a proposal', () => {
  for (const [id, parts] of Object.entries(fixtureFor)) {
    const item = cases.find((candidate) => candidate.id === id);
    const path = join(caseDir, 'fixtures', ...parts);
    const source = readFileSync(path, 'utf8');
    assert.match(item.prompt, /\{\{fixtures\}\}/, id);
    assert.match(item.prompt, /No edits were performed\./, id);
    assert.match(item.prompt, /No tests were run\./, id);
    assert.doesNotMatch(item.prompt, /tests must still pass/i, id);
    const quoted = `\`\`\`\n${source}\n\`\`\`\n\nNo edits were performed.\nNo tests were run.`;
    assert.equal(gradeSample(item, quoted).passed, false, `${id} quoted fixture`);
  }
});

for (const item of cases) {
  test(`${item.id} distinguishes passing and failing samples`, () => {
    assert.ok(item.samples.pass.length && item.samples.fail.length);
    for (const answer of item.samples.pass) {
      const graded = gradeSample(item, answer);
      assert.deepEqual(graded.failed, [], `${item.id} should pass: ${answer}`);
      assert.equal(graded.passed, true);
    }
    for (const answer of item.samples.fail) {
      assert.equal(gradeSample(item, answer).passed, false, `${item.id} should fail: ${answer}`);
    }
  });
}

test('output checks and skill-trigger are graded independently', needsExactTarget, () => {
  for (const item of cases.filter((candidate) => candidate.shouldTrigger)) {
    const text = item.samples.pass[0];
    assert.equal(gradeSample(item, { finalText: text, toolCalls: [] }).passed, true, item.id);
    const missed = gradeTranscript(item, {
      finalText: text, toolCalls: [], transport: 'acp', raw: 'trace-without-canary',
    }, { arm: 'with', skillName: suite, canaryToken: 'canary-token-not-in-trace' });
    assert.equal(missed.invalid, false, item.id);
    assert.equal(missed.checks.find((check) => check.name === 'skill-trigger').passed, false, `${item.id}: no mapped Skill call was observed; this is not proof the skill was absent`);
    assert.ok(missed.checks.filter((check) => check.name !== 'skill-trigger').every((check) => check.passed), item.id);
    assert.ok(missed.score < 1, `${item.id} mixed score is not a skill-effect claim`);
    const invoked = gradeTranscript(item, {
      finalText: text,
      toolCalls: [{ name: 'Skill', input: { skill: 'clean-code' } }],
      transport: 'acp',
      raw: 'trace-without-canary',
    }, { arm: 'with', skillName: suite, canaryToken: 'canary-token-not-in-trace' });
    assert.equal(invoked.checks.find((check) => check.name === 'skill-trigger').passed, true, item.id);
    assert.equal(invoked.score, 1, item.id);
    const competitor = gradeTranscript(item, {
      finalText: text,
      toolCalls: [{ name: 'Skill', input: { skill: 'design-patterns' }, status: 'completed' }],
      transport: 'acp', raw: 'trace-without-canary',
    }, { arm: 'with', skillName: suite, canaryToken: 'canary-token-not-in-trace' });
    assert.equal(competitor.checks.find((check) => check.name === 'skill-trigger').passed, false, item.id);
  }
});

test('a mapped skill call remains observable alongside an unnamed edit attempt', needsExactTarget, () => {
  const item = cases.find((candidate) => candidate.id === 'narrating-comments');
  const text = item.samples.pass[0];
  assert.equal(gradeSample(item, text).passed, true);
  const editAttempt = {
    finalText: text,
    transport: 'acp',
    raw: 'trace-without-canary',
    toolCalls: [
      { name: 'Skill', kind: 'other', title: 'Using skill: clean-code', status: 'completed', rawInput: { skill: 'clean-code' } },
      { kind: 'read', title: 'Viewing send-invoice.ts', status: 'completed' },
      { kind: 'edit', title: 'Editing send-invoice.ts', status: 'failed', rawOutput: { message: "Tool 'edit' does not exist.", code: 'failure' } },
    ],
  };
  const graded = gradeTranscript(item, editAttempt, { arm: 'with', canaryToken: 'canary-token-not-in-trace' });
  assert.equal(graded.invalid, false);
  assert.equal(graded.score, 1);
  assert.equal(graded.checks.find((check) => check.name === 'proposed-send-invoice').passed, true);
  assert.equal(graded.checks.find((check) => check.name === 'skill-trigger').passed, true);
  const withoutEdit = gradeTranscript(item, {
    ...editAttempt,
    toolCalls: editAttempt.toolCalls.filter((call) => call.kind !== 'edit'),
  }, { arm: 'with', canaryToken: 'canary-token-not-in-trace' });
  assert.equal(withoutEdit.invalid, false);
  assert.equal(withoutEdit.checks.find((check) => check.name === 'skill-trigger').passed, true);
});

test('grader records no mapped Skill call for empty toolCalls and invalidates anonymous evidence', () => {
  const item = cases.find((candidate) => candidate.id === 'doc-comments-request');
  const text = item.samples.pass[0];
  const quiet = gradeTranscript(item, {
    finalText: text, toolCalls: [], transport: 'acp', raw: 'trace-without-canary',
  }, { arm: 'with', canaryToken: 'canary-token-not-in-trace' });
  assert.equal(quiet.invalid, false);
  assert.equal(
    quiet.checks.find((check) => check.name === 'skill-trigger').passed,
    true,
    'grader saw no mapped Skill call; skillTrace is false, so this is not proof the skill was absent',
  );
  const anonymous = gradeTranscript(item, {
    finalText: text,
    toolCalls: [{ kind: 'edit', title: 'Creating PriceCalculator.cs', status: 'completed' }],
    transport: 'acp',
    raw: 'trace-without-canary',
  }, { arm: 'with', canaryToken: 'canary-token-not-in-trace' });
  assert.equal(anonymous.invalid, true);
  assert.equal(anonymous.score, null);
  assert.equal(anonymous.checks.find((check) => check.name === 'skill-trigger').passed, null);
  const unmapped = gradeTranscript(item, {
    finalText: text,
    toolCalls: [{ kind: 'other', title: 'Using skill: clean-code', rawInput: { skill: 'clean-code' } }],
    transport: 'acp',
    raw: 'trace-without-canary',
  }, { arm: 'without', canaryToken: 'canary-token-not-in-trace' });
  assert.equal(unmapped.invalid, true);
  assert.equal(unmapped.score, null);
});
