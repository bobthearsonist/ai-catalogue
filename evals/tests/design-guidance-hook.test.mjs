import test from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const hooks = fileURLToPath(new URL('../../plugins/design-patterns/hooks/', import.meta.url));
const guidance = readFileSync(join(hooks, 'design-guidance.md'), 'utf8').trim();

function harness(t) {
  const temp = mkdtempSync(join(tmpdir(), 'design-hook-test-'));
  t.after(() => rmSync(temp, { recursive: true, force: true }));
  return (event) => {
    const input = typeof event === 'string' ? event : JSON.stringify(event);
    const run = spawnSync(process.execPath, [join(hooks, 'design-guidance.mjs')], {
      input, encoding: 'utf8', env: { ...process.env, TEMP: temp, TMP: temp, TMPDIR: temp },
    });
    assert.equal(run.status, 0, run.stderr);
    return run.stdout ? JSON.parse(run.stdout).hookSpecificOutput : null;
  };
}
const touch = (file_path, extra = {}) => ({ hook_event_name: 'PostToolUse', session_id: 's1', tool_name: 'Read', tool_input: { file_path }, ...extra });

test('sends the guidance once per session for source files', (t) => {
  const send = harness(t);
  assert.equal(send(touch('C:\\repo\\notes.md')), null);
  assert.deepEqual(send(touch('C:\\repo\\Widget.cs')), { hookEventName: 'PostToolUse', additionalContext: guidance });
  assert.equal(send(touch('/repo/app.ts')), null);
  assert.ok(send(touch('/repo/app.ts', { session_id: 's2' })));
});

test('sends it separately to each subagent', (t) => {
  const send = harness(t);
  assert.ok(send(touch('/repo/app.ts')));
  assert.ok(send(touch('/repo/app.ts', { agent_id: 'a1' })));
  assert.equal(send(touch('/repo/app.ts', { agent_id: 'a1' })), null);
});

test('sends it again after compaction, for that session only', (t) => {
  const send = harness(t);
  send(touch('/repo/app.ts'));
  send(touch('/repo/app.ts', { session_id: 's2' }));
  assert.equal(send({ hook_event_name: 'SessionStart', source: 'compact', session_id: 's1' }), null);
  assert.ok(send(touch('/repo/app.ts')));
  assert.equal(send(touch('/repo/app.ts', { session_id: 's2' })), null);
});

test('stays silent on unusable input', (t) => {
  const send = harness(t);
  for (const event of ['', 'not json', {}, touch(undefined), { hook_event_name: 'SessionStart', session_id: 's1' }]) assert.equal(send(event), null);
});

test('guidance stays short', () => assert.ok(guidance.length <= 1600, `${guidance.length} characters`));
