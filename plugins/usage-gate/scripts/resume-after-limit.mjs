#!/usr/bin/env node
// Nudges Claude Code sessions that stopped on a 5-hour usage limit once that limit has reset.
//
// Claude Code only auto-continues interactive sessions; background sessions stay paused until
// someone sends them a message. This script finds idle sessions whose transcript ends with the
// limit error and whose stated reset time has passed, then has a small headless session send
// each one a cross-session message. A message to an idle session starts a new turn, and the
// session resumes its own subagents and background work from there.
//
// Usage: node resume-after-limit.mjs [--dry-run] [--check <transcript.jsonl>]

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

const DRY_RUN = process.argv.includes('--dry-run');
const GRACE_MS = 90_000;            // wait this long past the stated reset before nudging
const TAIL_BYTES = 8 * 1024 * 1024; // transcripts run to hundreds of MB; the pause is at the end
const MAX_WINDOW_MS = 5.25 * 3600_000;

const home = os.homedir();
const dir = path.join(home, '.claude', 'usage-resume');
const statePath = path.join(dir, 'state.json');
const logPath = path.join(dir, 'resume.log');
const projects = path.join(home, '.claude', 'projects');
const localClaude = path.join(home, '.local', 'bin', process.platform === 'win32' ? 'claude.exe' : 'claude');
const claude = fs.existsSync(localClaude) ? localClaude : 'claude';

function log(msg) {
  const line = `${new Date().toLocaleString('sv-SE')} ${msg}`;
  console.log(line);
  if (!DRY_RUN) fs.appendFileSync(logPath, line + '\n');
}

function findTranscript(sessionId) {
  for (const d of fs.readdirSync(projects)) {
    const f = path.join(projects, d, `${sessionId}.jsonl`);
    if (fs.existsSync(f)) return f;
  }
  return null;
}

function textOf(entry) {
  const c = entry.message?.content;
  if (typeof c === 'string') return c;
  return Array.isArray(c) ? c.map((x) => x.text || '').join(' ') : '';
}

// Returns { uuid, hitAt, resetAt } when the conversation's last entry is a 5-hour limit error.
function findPause(file) {
  const size = fs.statSync(file).size;
  const len = Math.min(size, TAIL_BYTES);
  const buf = Buffer.alloc(len);
  const fd = fs.openSync(file, 'r');
  fs.readSync(fd, buf, 0, len, size - len);
  fs.closeSync(fd);

  let last = null;
  for (const line of buf.toString('utf8').split('\n')) {
    if (!line.includes('"type":"user"') && !line.includes('"type":"assistant"')) continue;
    let o;
    try { o = JSON.parse(line); } catch { continue; } // first line of the tail is usually cut off
    if (o.isSidechain || (o.type !== 'user' && o.type !== 'assistant')) continue;
    last = o;
  }
  if (!last || last.type !== 'assistant' || !last.isApiErrorMessage) return null;

  const text = textOf(last);
  if (!/5-hour limit/i.test(text)) return null; // weekly limits reset days out; leave those alone
  const m = /resets\s+(\d{1,2})(?::(\d{2}))?\s*(am|pm)/i.exec(text);
  if (!m) return null;

  // The message gives a clock time only, so take its first occurrence after the error.
  const hitAt = new Date(last.timestamp);
  let hour = Number(m[1]) % 12;
  if (m[3].toLowerCase() === 'pm') hour += 12;
  const resetAt = new Date(hitAt);
  resetAt.setHours(hour, Number(m[2] || 0), 0, 0);
  if (resetAt < hitAt) resetAt.setDate(resetAt.getDate() + 1);
  if (resetAt - hitAt > MAX_WINDOW_MS) return null;

  return { uuid: last.uuid, hitAt, resetAt };
}

function nudge(session) {
  const prompt = [
    `Call ListAgents. If exactly one session is named "${session.name}", use SendMessage to send it the message below, verbatim.`,
    'If there is no such session or more than one, send nothing.',
    'Reply with one line: SENT, MISSING or AMBIGUOUS, plus any error text.',
    '',
    'Message:',
    'Automated notice from the usage-limit resume checker that the user set up on this machine: the 5-hour usage limit that stopped this session has reset. Continue the work you were doing when the limit hit, including any subagents or background work you paused.',
  ].join('\n');
  const r = spawnSync(claude, ['-p', '--model', 'haiku', '--allowedTools', 'SendMessage,ListAgents'], {
    input: prompt, cwd: dir, encoding: 'utf8', timeout: 180_000, windowsHide: true,
  });
  const out = `${r.stdout || ''}`.trim().split('\n').pop() || '';
  return { ok: r.status === 0 && /\bSENT\b/.test(out), out: out || `${r.stderr || r.error || ''}`.trim().slice(0, 200) };
}

// Diagnostic: report what the detector sees in one transcript, then exit.
const checkAt = process.argv.indexOf('--check');
if (checkAt > -1) {
  const p = findPause(process.argv[checkAt + 1]);
  console.log(p
    ? `paused: hit ${p.hitAt.toLocaleString('sv-SE')}, resets ${p.resetAt.toLocaleString('sv-SE')}`
    : 'not paused on a 5-hour limit');
  process.exit(0);
}

fs.mkdirSync(dir, { recursive: true });
let state = {};
try { state = JSON.parse(fs.readFileSync(statePath, 'utf8')); } catch { /* first run */ }

const listing = spawnSync(claude, ['agents', '--json'], { encoding: 'utf8', timeout: 60_000, windowsHide: true });
let sessions;
try { sessions = JSON.parse(listing.stdout); } catch {
  log(`ERROR could not list sessions: ${`${listing.stderr || listing.error || ''}`.trim().slice(0, 200)}`);
  process.exit(1);
}

const now = Date.now();
let paused = 0;
for (const s of sessions) {
  if (s.status !== 'idle' || !s.sessionId) continue;
  const file = findTranscript(s.sessionId);
  const pause = file && findPause(file);
  if (!pause) continue;
  paused++;

  const label = `"${s.name}" (${s.id})`;
  const resetStr = pause.resetAt.toLocaleString('sv-SE');
  if (now < pause.resetAt.getTime() + GRACE_MS) {
    if (DRY_RUN) log(`WAITING ${label} paused on limit, resets ${resetStr}`);
    continue;
  }
  if (state[s.sessionId] === pause.uuid) {
    if (DRY_RUN) log(`ALREADY NUDGED ${label} for the limit that reset ${resetStr}`);
    continue;
  }
  if (DRY_RUN) { log(`WOULD NUDGE ${label}, limit reset ${resetStr}`); continue; }

  const r = nudge(s);
  log(`${r.ok ? 'NUDGED' : 'NUDGE FAILED'} ${label}, limit reset ${resetStr} | ${r.out}`);
  if (r.ok) {
    state[s.sessionId] = pause.uuid; // a failed nudge is left unrecorded so the next run retries it
    fs.writeFileSync(statePath, JSON.stringify(state, null, 2));
  }
}
if (DRY_RUN) log(`dry run complete: ${sessions.length} sessions listed`);
// Quiet runs log nothing, so this heartbeat is the only sign the scheduled task is alive.
else fs.writeFileSync(path.join(dir, 'last-run.txt'),
  `${new Date().toLocaleString('sv-SE')} ${sessions.length} sessions listed, ${paused} paused on a limit\n`);
