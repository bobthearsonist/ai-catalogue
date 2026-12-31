// Run with: node --test plugins/usage-gate/tests/resume-after-limit.test.mjs
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { after, before, beforeEach, test } from 'node:test';
import { fileURLToPath } from 'node:url';

const script = fileURLToPath(new URL('../scripts/resume-after-limit.mjs', import.meta.url));
const HOUR = 3600;
const now = Math.floor(Date.now() / 1000);
let home;
let gate;

// The checker runs `claude agents --json`. A copy of node named claude runs the file `agents` in
// the working directory instead, so that file stands in for the session list.
before(() => {
  home = fs.mkdtempSync(path.join(os.tmpdir(), 'usage-resume-'));
  gate = path.join(home, '.claude', 'usage-gate');
  fs.mkdirSync(path.join(home, '.claude', 'projects'), { recursive: true });
  const bin = path.join(home, '.local', 'bin');
  fs.mkdirSync(bin, { recursive: true });
  const fake = path.join(bin, process.platform === 'win32' ? 'claude.exe' : 'claude');
  try { fs.linkSync(process.execPath, fake); } catch { fs.copyFileSync(process.execPath, fake); }
});
after(() => fs.rmSync(home, { recursive: true, force: true }));
beforeEach(() => fs.rmSync(gate, { recursive: true, force: true }));

function run({ stopped, status = 'idle', usage, args = ['--dry-run'] }) {
  fs.mkdirSync(path.join(gate, 'stopped'), { recursive: true });
  if (stopped) fs.writeFileSync(path.join(gate, 'stopped', 'sid-1'), `${stopped.join(' ')}\n`);
  if (usage) fs.writeFileSync(path.join(gate, 'state'), `${usage.join(' ')} org\n`);
  const sessions = [{ sessionId: 'sid-1', id: 'sid', name: 'work', status }];
  fs.writeFileSync(path.join(home, 'agents'), `console.log(${JSON.stringify(JSON.stringify(sessions))})`);
  const r = spawnSync(process.execPath, [script, ...args], {
    cwd: home, encoding: 'utf8', env: { ...process.env, HOME: home, USERPROFILE: home },
  });
  assert.equal(r.status, 0, r.stderr);
  return r.stdout;
}

const ended = [now - 3 * HOUR, now - 600];

test('nudges a session the gate stopped, once its limit has reset', () => {
  assert.match(run({ stopped: ended }), /WOULD NUDGE "work" \(sid\): stopped by the usage gate/);
  assert.match(run({ stopped: ended, usage: [12, now + 4 * HOUR, 40, now + 90 * HOUR] }), /WOULD NUDGE/);
});

test('waits until the reset, and while the new window is nearly full', () => {
  assert.match(run({ stopped: [now - HOUR, now + HOUR] }), /WAITING/);
  assert.match(run({ stopped: ended, usage: [93, now + 4 * HOUR, 40, now + 90 * HOUR] }), /WAITING/);
  assert.match(run({ stopped: ended, usage: [12, now + 4 * HOUR, 91, now + 90 * HOUR] }), /WAITING/);
});

test('leaves other sessions alone', () => {
  for (const options of [{}, { stopped: ended, status: 'busy' }, { stopped: [now - 60 * HOUR, now - 600] }]) {
    assert.doesNotMatch(run(options), /NUDGE|WAITING/);
  }
});

test('forgets a session that never came back', () => {
  run({ stopped: [now - 200 * HOUR, now - 197 * HOUR], status: 'busy', args: [] });
  assert.equal(fs.existsSync(path.join(gate, 'stopped', 'sid-1')), false);
  run({ stopped: ended, status: 'busy', args: [] });
  assert.equal(fs.existsSync(path.join(gate, 'stopped', 'sid-1')), true);
});
