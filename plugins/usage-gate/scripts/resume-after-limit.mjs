#!/usr/bin/env node
// Nudges Claude Code sessions that stopped on a 5-hour usage limit once that limit has reset.
//
// Claude Code only auto-continues interactive sessions; background sessions stay paused until
// someone sends them a message. This script finds idle sessions that stopped on the limit and
// whose limit has since reset, then has a small headless session send each one a cross-session
// message. A message to an idle session starts a new turn, and the session resumes its own
// subagents and background work from there.
//
// A session stops on the limit in one of three ways, and all are detected:
//   - hard stop: the turn fails with an API error that states the reset time;
//   - wrap-up:   Claude Code warns the session that only a grace allowance remains and it ends
//                its turn normally. Nothing in the transcript states the reset time;
//   - gate stop: the usage-gate plugin blocks it before the limit. The plugin records the session
//                and the reset time, and drops the record when the session goes on or the user
//                unlocks it, so an unlocked session is never nudged.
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
const FIVE_HOURS_MS = 5 * 3600_000;
const HEADROOM_PCT = 90;            // do not nudge into a 5-hour window fuller than this
const WEEKLY_HEADROOM_PCT = 98;
const KEEP_STOPS_MS = 7 * 24 * 3600_000; // then a session that never came back is forgotten

const home = os.homedir();
const dir = path.join(home, '.claude', 'usage-resume');
const statePath = path.join(dir, 'state.json');
const logPath = path.join(dir, 'resume.log');
const projects = path.join(home, '.claude', 'projects');
// Written by the usage-gate plugin's status line script: 5-hour percent and reset time (epoch
// seconds), weekly percent and reset time, organization.
const usagePath = path.join(home, '.claude', 'usage-gate', 'state');
// One file per session the gate stopped: when it stopped and when the limit resets (epoch seconds).
const gateStops = path.join(home, '.claude', 'usage-gate', 'stopped');
const localClaude = path.join(home, '.local', 'bin', process.platform === 'win32' ? 'claude.exe' : 'claude');
const claude = fs.existsSync(localClaude) ? localClaude : 'claude';

const fmt = (d) => d.toLocaleString('sv-SE');

function log(msg) {
  const line = `${fmt(new Date())} ${msg}`;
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

// Returns { uuid, hitAt, resetAt } when the conversation ended on a usage limit. resetAt is null
// for a wrap-up stop, where the transcript does not say when the limit resets.
function findPause(file) {
  const size = fs.statSync(file).size;
  const len = Math.min(size, TAIL_BYTES);
  const buf = Buffer.alloc(len);
  const fd = fs.openSync(file, 'r');
  fs.readSync(fd, buf, 0, len, size - len);
  fs.closeSync(fd);

  let last = null;
  let lastUser = null;
  for (const line of buf.toString('utf8').split('\n')) {
    if (!line.includes('"type":"user"') && !line.includes('"type":"assistant"')) continue;
    let o;
    try { o = JSON.parse(line); } catch { continue; } // first line of the tail is usually cut off
    if (o.isSidechain || (o.type !== 'user' && o.type !== 'assistant')) continue;
    last = o;
    if (o.type === 'user') lastUser = o;
  }
  if (!last || last.type !== 'assistant') return null;

  if (!last.isApiErrorMessage) {
    // Wrap-up stop: the usage-limit note is the last thing the session was told, and everything
    // after it is the session's own closing message.
    if (!lastUser?.usageLimitNote) return null;
    return { uuid: lastUser.uuid, hitAt: new Date(lastUser.timestamp), resetAt: null };
  }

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

function readGateStop(sessionId) {
  let fields;
  try { fields = fs.readFileSync(path.join(gateStops, sessionId), 'utf8').trim().split(/\s+/).map(Number); } catch { return null; }
  if (fields.length !== 2 || !fields.every(Number.isFinite)) return null;
  return { hitAt: new Date(fields[0] * 1000), resetAt: new Date(fields[1] * 1000) };
}

// Same shape as findPause, for a session that the usage gate stopped.
function findGateStop(sessionId) {
  const stop = readGateStop(sessionId);
  if (!stop || stop.resetAt - stop.hitAt > MAX_WINDOW_MS) return null; // a weekly stop, as above
  return { uuid: `gate:${stop.hitAt.getTime()}`, ...stop, gate: true };
}

// The gate would stop the session again at once if the new window is already nearly full.
function gateHasRoom() {
  const u = readUsage();
  return !u || (u.fiveHourPct < HEADROOM_PCT && u.weeklyPct < HEADROOM_PCT);
}

// Current usage as { fiveHourPct, weeklyPct, windowStart }, or null when no session has reported
// one in the current 5-hour window. The plugin merges the sessions' readings and replaces the file
// in one step, so a single read is enough.
function readUsage() {
  let fields;
  try { fields = fs.readFileSync(usagePath, 'utf8').trim().split(/\s+/).slice(0, 4).map(Number); } catch { return null; }
  if (fields.length < 4 || !fields.every(Number.isFinite)) return null;
  const [fiveHourPct, fiveHourReset, weeklyPct, weeklyReset] = fields;
  const now = Date.now();
  if (fiveHourReset * 1000 <= now) return null;
  return {
    fiveHourPct,
    weeklyPct: weeklyReset * 1000 > now ? weeklyPct : 0, // a week that has ended no longer counts
    windowStart: fiveHourReset * 1000 - FIVE_HOURS_MS,
  };
}

// A wrap-up stop is over once a new 5-hour window has started since the stop and that window
// still has room; nudging into a nearly full window only makes the session wrap up again. The
// weekly figure is checked too, since the note does not say which limit was hit.
let usage; // read once per run, on first need
function windowReopenedSince(hitAt) {
  if (usage === undefined) usage = readUsage();
  return !!usage && usage.windowStart >= hitAt.getTime()
    && usage.fiveHourPct < HEADROOM_PCT && usage.weeklyPct < WEEKLY_HEADROOM_PCT;
}

function nudge(session) {
  const prompt = [
    `Call ListAgents. If exactly one session is named "${session.name}", use SendMessage to send it the message below, verbatim.`,
    'If there is no such session or more than one, send nothing.',
    'Reply with one line: SENT, MISSING or AMBIGUOUS, plus any error text.',
    '',
    'Message:',
    'Automated notice from the usage-limit resume checker that the user set up on this machine: the 5-hour usage limit that stopped this session has reset. Continue the work you were doing when the limit hit, including any subagents or background work you paused. If nothing was left unfinished, say so in one line and stop.',
  ].join('\n');
  const r = spawnSync(claude, ['-p', '--model', 'haiku', '--allowedTools', 'SendMessage,ListAgents'], {
    input: prompt, cwd: dir, encoding: 'utf8', timeout: 180_000, windowsHide: true,
  });
  // The sender inherits the user's output style and may wrap its verdict in other text, so look
  // for the verdict anywhere in the reply, not on a particular line.
  const lines = `${r.stdout || ''}`.split('\n').map((l) => l.trim()).filter(Boolean);
  const verdict = lines.find((l) => /\b(SENT|MISSING|AMBIGUOUS)\b/.test(l));
  return {
    ok: r.status === 0 && /\bSENT\b/.test(verdict || ''),
    out: (verdict || lines.pop() || `${r.stderr || r.error || ''}`.trim()).slice(0, 200),
  };
}

// Diagnostic: report what the detector sees in one transcript, then exit.
const checkAt = process.argv.indexOf('--check');
if (checkAt > -1) {
  const p = findPause(process.argv[checkAt + 1]);
  if (!p) console.log('not paused on a usage limit');
  else if (p.resetAt) console.log(`paused: hit ${fmt(p.hitAt)}, resets ${fmt(p.resetAt)}`);
  else {
    const ready = windowReopenedSince(p.hitAt);
    const seen = usage
      ? `5-hour window from ${fmt(new Date(usage.windowStart))} at ${usage.fiveHourPct}%, weekly ${usage.weeklyPct}%`
      : 'no usage reading';
    console.log(`paused: wrapped up at the limit ${fmt(p.hitAt)}; ${seen}; ready to nudge: ${ready}`);
  }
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
  let pause = findGateStop(s.sessionId);
  if (!pause) {
    const file = findTranscript(s.sessionId);
    pause = file && findPause(file);
  }
  if (!pause) continue;
  paused++;

  const label = `"${s.name}" (${s.id})`;
  const hit = pause.resetAt
    ? `${pause.gate ? 'stopped by the usage gate' : 'limit hit'} ${fmt(pause.hitAt)}, resets ${fmt(pause.resetAt)}`
    : `wrapped up at the limit ${fmt(pause.hitAt)}`;
  const ready = pause.resetAt
    ? now >= pause.resetAt.getTime() + GRACE_MS && (!pause.gate || gateHasRoom())
    : windowReopenedSince(pause.hitAt);
  if (!ready) {
    if (DRY_RUN) log(`WAITING ${label}: ${hit}`);
    continue;
  }
  if (state[s.sessionId] === pause.uuid) {
    if (DRY_RUN) log(`ALREADY NUDGED ${label}: ${hit}`);
    continue;
  }
  if (DRY_RUN) { log(`WOULD NUDGE ${label}: ${hit}`); continue; }

  const r = nudge(s);
  log(`${r.ok ? 'NUDGED' : 'NUDGE FAILED'} ${label}: ${hit} | ${r.out}`);
  if (r.ok) {
    state[s.sessionId] = pause.uuid; // a failed nudge is left unrecorded so the next run retries it
    fs.writeFileSync(statePath, JSON.stringify(state, null, 2));
  }
}
if (!DRY_RUN && fs.existsSync(gateStops)) {
  for (const id of fs.readdirSync(gateStops)) {
    const stop = readGateStop(id);
    if (stop && now - stop.resetAt.getTime() > KEEP_STOPS_MS) fs.rmSync(path.join(gateStops, id), { force: true });
  }
}
if (DRY_RUN) log(`dry run complete: ${sessions.length} sessions listed`);
// Quiet runs log nothing, so this heartbeat is the only sign the scheduled task is alive.
else fs.writeFileSync(path.join(dir, 'last-run.txt'),
  `${new Date().toLocaleString('sv-SE')} ${sessions.length} sessions listed, ${paused} paused on a limit\n`);
