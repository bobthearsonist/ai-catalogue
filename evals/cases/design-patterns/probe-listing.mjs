// Factorial trigger probe for the design-patterns skill.
//
// The ai-evals engine stages one skill (plus its dependencies) in a listing that
// always fits Claude Code's skill-listing budget, so the description is always
// visible there. A real installation can overflow that budget; Claude Code then
// keeps descriptions only for the highest-usage skills and lists the rest by
// name alone. This probe runs the installed `claude` CLI and changes one factor
// per arm, so a change in trigger rate can be attributed to listing visibility,
// the skill's own frontmatter, or the rest of a real installation.
//
// Each session gets a throwaway CLAUDE_CONFIG_DIR and HOME, so it neither reads
// nor updates the real skillUsage counters it is trying to explain.

import { spawn } from 'node:child_process';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { homedir } from 'node:os';
import { basename, dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { parseArgs } from 'node:util';

const here = dirname(fileURLToPath(import.meta.url));
const evalsRoot = resolve(here, '..', '..');
const pluginRoot = resolve(evalsRoot, '..', 'plugins', 'design-patterns');

export const PLUGIN = 'design-patterns';
export const TARGET = 'design-patterns';
export const FAMILY = new Set(['design-patterns', 'design-patterns-gof', 'design-patterns-architecture',
  'design-patterns-system', 'pattern-principles', 'code-anti-patterns', 'complexity-scoring']);

// SLASH_COMMAND_TOOL_CHAR_BUDGET overrides the listing budget. 200000 fits the
// whole plugin, so every description is shown; 1 leaves names only, which is
// what a rarely used skill gets in a crowded listing. The production arm sets
// no budget and lets Claude Code compute it from the replayed installation.
export const ARMS = {
  visible: { plugin: 'main', budget: 200000 },
  'name-only': { plugin: 'main', budget: 1 },
  'inline-visible': { plugin: 'inline', budget: 200000 },
  production: { replica: true },
  // The budget a 200K-context session computes (200000 x 4 x 0.01), with real usage priorities.
  'production-8k': { replica: true, budget: 8000 },
};

// Settings that shape the skill listing or the model's behaviour. Everything
// else (hooks, status line, telemetry env, plugin enablement) stays behind.
const REPLICA_SETTINGS = ['skillListingMaxDescChars', 'skillListingBudgetFraction', 'outputStyle', 'effortLevel', 'autoMemoryEnabled'];

const LISTING_PROMPT = 'Do not use any tools. Look at your list of available skills and find the entry for '
  + `design-patterns from the ${PLUGIN} plugin. If any text follows its name, copy that text exactly. `
  + 'If only the name is listed, reply with exactly NAME-ONLY.';

export const bare = (name) => (typeof name === 'string' && name.startsWith(`${PLUGIN}:`)
  ? name.slice(PLUGIN.length + 1) : name);

const textOf = (content) => (typeof content === 'string' ? content
  : Array.isArray(content) ? content.map((part) => part?.text ?? '').join('') : '');

// Reduces a stream-json transcript to the evidence the probe grades. Skill calls
// made inside a forked skill carry a parent_tool_use_id; they show what the
// skill did once loaded, not whether the model recognised it.
export function summarize(stdout) {
  const events = stdout.split(/\r?\n/).filter((line) => line.trim()).flatMap((line) => {
    try { return [JSON.parse(line)]; } catch { return []; }
  });
  const init = events.find((event) => event.type === 'system' && event.subtype === 'init');
  const results = new Map();
  const calls = [];
  const nested = [];
  for (const event of events) {
    const parts = Array.isArray(event.message?.content) ? event.message.content : [];
    for (const part of parts) {
      if (event.type === 'assistant' && part.type === 'tool_use' && part.name === 'Skill') {
        const call = { id: part.id, skill: bare(part.input?.skill ?? part.input?.command ?? null) };
        (event.parent_tool_use_id ? nested : calls).push(call);
      }
      if (event.type === 'user' && part.type === 'tool_result') {
        results.set(part.tool_use_id, { isError: part.is_error === true, text: textOf(part.content).slice(0, 600) });
      }
    }
  }
  for (const call of [...calls, ...nested]) Object.assign(call, results.get(call.id) ?? { isError: null, text: null });
  const result = events.findLast((event) => event.type === 'result');
  return {
    model: init?.model ?? null,
    initSkills: Array.isArray(init?.skills) ? init.skills : null,
    calls,
    nested: nested.map(({ skill, isError }) => ({ skill, isError })),
    complete: result !== undefined && result.is_error !== true,
    answer: typeof result?.result === 'string' ? result.result : '',
    turns: result?.num_turns ?? null,
    costUsd: result?.total_cost_usd ?? null,
  };
}

// Skills from the real home or from another plugin mean the session was not isolated.
export function contamination(initSkills, userSkillNames) {
  if (!Array.isArray(initSkills)) return ['init event listed no skills'];
  const user = new Set(userSkillNames);
  return initSkills.filter((name) => user.has(name) || (name.includes(':') && !name.startsWith(`${PLUGIN}:`)));
}

// Which outcome counts as recognition. A sibling hit means the family was
// recognised but the orchestrator lost to a narrower catalog skill.
export function outcome(summary, shouldTrigger) {
  const skills = summary.calls.map((call) => call.skill);
  const family = skills.some((skill) => FAMILY.has(skill));
  if (shouldTrigger) {
    if (skills.includes(TARGET)) return 'target';
    if (family) return 'sibling';
    return skills.length ? 'other-skill' : 'none';
  }
  return family ? 'false-trigger' : 'quiet';
}

export const passed = (label) => label === 'target' || label === 'quiet';

// The opening words of the current description, so that rewriting it cannot leave this check stale.
function descriptionOpening() {
  const text = readFileSync(join(pluginRoot, 'skills', TARGET, 'SKILL.md'), 'utf8');
  const description = /^description:[ \t]*(?:[>|][+-]?)?\s*(\S[^\r\n]*(?:\r?\n[ \t]+[^\r\n]*)*)/m.exec(text)?.[1];
  if (!description) throw new Error(`no description in the ${TARGET} frontmatter`);
  const words = description.split(/\s+/).slice(0, 7);
  return new RegExp(words.map((word) => word.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('\\s+'), 'i');
}

export function listingSeen(answer) {
  if (descriptionOpening().test(answer)) return 'description';
  if (/NAME-ONLY/.test(answer)) return 'name-only';
  return 'unclear';
}

// Resolves where each enabled plugin loads from: in place for a directory
// marketplace with a relative source, otherwise its installed cache path.
export function resolvePluginDirs(settings, installed, markets, readJson) {
  const dirs = [];
  const skipped = [];
  for (const [key, enabled] of Object.entries(settings.enabledPlugins ?? {})) {
    if (!enabled) continue;
    const at = key.lastIndexOf('@');
    const [name, market] = [key.slice(0, at), key.slice(at + 1)];
    const source = markets[market]?.source;
    let dir;
    if (source?.source === 'directory') {
      try {
        const entry = readJson(join(source.path, '.claude-plugin', 'marketplace.json')).plugins?.find((plugin) => plugin.name === name);
        if (typeof entry?.source === 'string') dir = resolve(source.path, entry.source);
      } catch { /* fall back to the installed copy */ }
    }
    dir ??= (installed[key] ?? []).find((install) => install.scope === 'user')?.installPath;
    if (dir) dirs.push(dir); else skipped.push(key);
  }
  return { dirs, skipped };
}

function replicaPlan(realHome = homedir()) {
  const readJson = (path) => JSON.parse(readFileSync(path, 'utf8'));
  const config = join(realHome, '.claude');
  const settings = readJson(join(config, 'settings.json'));
  const { dirs, skipped } = resolvePluginDirs(settings,
    readJson(join(config, 'plugins', 'installed_plugins.json')).plugins ?? {},
    readJson(join(config, 'plugins', 'known_marketplaces.json')), readJson);
  const missing = dirs.filter((dir) => !existsSync(dir));
  const instructions = join(config, 'CLAUDE.md');
  return {
    settings: Object.fromEntries(REPLICA_SETTINGS.filter((key) => key in settings).map((key) => [key, settings[key]])),
    pluginDirs: dirs.filter((dir) => existsSync(dir)),
    skipped: [...skipped, ...missing],
    skillUsage: readJson(join(realHome, '.claude.json')).skillUsage ?? {},
    skillsDir: existsSync(join(config, 'skills')) ? realpathSync(join(config, 'skills')) : null,
    instructions: existsSync(instructions) ? readFileSync(instructions, 'utf8') : null,
    // The user CLAUDE.md imports @~/AI/AGENTS.md, which resolves against the throwaway home.
    agentsMd: existsSync(join(realHome, 'AI', 'AGENTS.md')) ? readFileSync(join(realHome, 'AI', 'AGENTS.md'), 'utf8') : null,
  };
}

function oauthToken() {
  if (process.env.CLAUDE_CODE_OAUTH_TOKEN) return process.env.CLAUDE_CODE_OAUTH_TOKEN;
  const file = join(process.env.CLAUDE_CONFIG_DIR || join(homedir(), '.claude'), '.credentials.json');
  const oauth = JSON.parse(readFileSync(file, 'utf8')).claudeAiOauth;
  if (typeof oauth?.accessToken !== 'string' || !(oauth.expiresAt > Date.now() + 10 * 60_000)) {
    throw new Error('Claude OAuth token is missing or expires within 10 minutes; refresh it in the native client first.');
  }
  return oauth.accessToken;
}

function removeQuietly(path) {
  try { rmSync(path, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 }); return true; } catch { return false; }
}

function runSession({ prompt, pluginDirs, budget, replica, model, maxTurns, timeoutMs, workDir, token, exe, tools }) {
  const home = mkdtempSync(join(workDir, 'home-'));
  const config = join(home, '.claude');
  const cwd = join(home, 'work');
  for (const dir of [config, cwd, join(home, 'AppData', 'Roaming'), join(home, 'AppData', 'Local')]) {
    mkdirSync(dir, { recursive: true });
  }
  const settings = JSON.stringify({ ...replica?.settings, disableAllHooks: true });
  writeFileSync(join(config, 'settings.json'), settings);
  if (replica) {
    // Each session starts from the recorded counters; a trigger in one session
    // must not raise the skill's priority for the next.
    writeFileSync(join(config, '.claude.json'), JSON.stringify({ hasCompletedOnboarding: true, skillUsage: replica.skillUsage }));
    // Copied, never linked: a recursive delete of a Windows junction can follow it into the source.
    if (replica.skillsDir) cpSync(replica.skillsDir, join(config, 'skills'), { recursive: true, dereference: true });
    if (replica.instructions) writeFileSync(join(config, 'CLAUDE.md'), replica.instructions);
    if (replica.agentsMd) {
      mkdirSync(join(home, 'AI'));
      writeFileSync(join(home, 'AI', 'AGENTS.md'), replica.agentsMd);
    }
  }
  // The parent session's own CLAUDE_* variables would leak its identity and config into the child.
  const inherited = Object.fromEntries(Object.entries(process.env)
    .filter(([key]) => !/^(CLAUDE|ANTHROPIC|OTEL_)/i.test(key) || /^CLAUDE_CODE_GIT_BASH_PATH$/i.test(key)));
  const env = {
    ...inherited,
    HOME: home,
    USERPROFILE: home,
    APPDATA: join(home, 'AppData', 'Roaming'),
    LOCALAPPDATA: join(home, 'AppData', 'Local'),
    CLAUDE_CONFIG_DIR: config,
    CLAUDE_CODE_OAUTH_TOKEN: token,
    DISABLE_AUTOUPDATER: '1',
    ...(budget ? { SLASH_COMMAND_TOOL_CHAR_BUDGET: String(budget) } : {}),
  };
  const args = ['-p', '--output-format', 'stream-json', '--verbose', '--model', model,
    '--max-turns', String(maxTurns), ...pluginDirs.flatMap((dir) => ['--plugin-dir', dir]), '--tools', tools,
    '--allowedTools', tools, '--strict-mcp-config', '--no-session-persistence', '--settings', settings];
  return new Promise((done) => {
    let stdout = '';
    let stderr = '';
    let timedOut = false;
    const child = spawn(exe, args, { cwd, env, stdio: ['pipe', 'pipe', 'pipe'], windowsHide: true });
    const timer = setTimeout(() => { timedOut = true; child.kill(); }, timeoutMs);
    child.stdout.on('data', (chunk) => { stdout += chunk; });
    child.stderr.on('data', (chunk) => { stderr += chunk; });
    child.on('error', (error) => { stderr += error.message; });
    child.on('close', (code) => {
      clearTimeout(timer);
      // On Windows a lingering grandchild or a scanner can hold the directory open;
      // a leftover temporary home must not abort the remaining sessions.
      removeQuietly(home);
      done({ code, timedOut, stdout, stderr: stderr.slice(-2000) });
    });
    child.stdin.end(prompt);
  });
}

async function pool(items, limit, work) {
  const queue = [...items];
  await Promise.all(Array.from({ length: Math.min(limit, queue.length) }, async () => {
    while (queue.length) await work(queue.shift());
  }));
}

async function loadCases(selected) {
  const engineRoot = process.env.AI_EVALS_ROOT ?? evalsRoot;
  const requireFromEngine = createRequire(join(engineRoot, 'package.json'));
  const { loadSuite } = await import(pathToFileURL(requireFromEngine.resolve('@bobthearsonist/ai-evals/suite')).href);
  const cases = loadSuite(here);
  const unknown = selected.filter((id) => !cases.some((item) => item.id === id));
  if (unknown.length) throw new Error(`unknown case: ${unknown.join(', ')}`);
  return selected.length ? cases.filter((item) => selected.includes(item.id)) : cases;
}

function buildRecord(job, run, userSkillNames) {
  const summary = summarize(run.stdout);
  const foreign = contamination(summary.initSkills, userSkillNames);
  const listing = job.kind === 'listing';
  const record = {
    arm: job.arm, case: job.id, repeat: job.repeat, kind: job.kind,
    exitCode: run.code, timedOut: run.timedOut, stderr: run.stderr || undefined,
    model: summary.model, contamination: foreign, turns: summary.turns, costUsd: summary.costUsd,
    calls: summary.calls, nested: summary.nested,
    ...(listing
      ? { seen: listingSeen(summary.answer), answer: summary.answer.slice(0, 600) }
      : { shouldTrigger: job.item.shouldTrigger, outcome: outcome(summary, job.item.shouldTrigger) }),
  };
  // The production arm replays the user's installation, so foreign skills are expected there.
  const isolated = !ARMS[job.arm]?.replica;
  record.valid = run.code === 0 && !run.timedOut && summary.complete && (!isolated || foreign.length === 0);
  return record;
}

function writeReport(runDir, records, model) {
  const arms = [...new Set(records.map((record) => record.arm))];
  const report = { generatedAt: new Date().toISOString(), model, arms: {}, records };
  for (const arm of arms) {
    const mine = records.filter((record) => record.arm === arm && record.kind === 'case' && record.valid);
    const positives = mine.filter((record) => record.shouldTrigger);
    const controls = mine.filter((record) => !record.shouldTrigger);
    const targetCalls = positives.flatMap((record) => record.calls.filter((call) => call.skill === TARGET));
    report.arms[arm] = {
      listing: records.find((record) => record.arm === arm && record.kind === 'listing')?.seen ?? 'not checked',
      recognition: `${positives.filter((record) => record.outcome === 'target').length}/${positives.length}`,
      siblingOnly: positives.filter((record) => record.outcome === 'sibling').length,
      otherSkill: positives.filter((record) => record.outcome === 'other-skill').length,
      falseTriggers: `${controls.filter((record) => record.outcome === 'false-trigger').length}/${controls.length}`,
      targetCallErrors: `${targetCalls.filter((call) => call.isError).length}/${targetCalls.length}`,
      invalid: records.filter((record) => record.arm === arm && !record.valid).length,
      costUsd: Number(records.filter((record) => record.arm === arm)
        .reduce((sum, record) => sum + (record.costUsd ?? 0), 0).toFixed(4)),
    };
  }
  writeFileSync(join(runDir, 'report.json'), `${JSON.stringify(report, null, 2)}\n`);
  console.table(report.arms);
  console.log(`Report: ${join(runDir, 'report.json')}`);
}

const userSkillNames = () => {
  try { return readdirSync(join(homedir(), '.claude', 'skills')); } catch { return []; }
};

// Rebuilds report.json from the traces of an interrupted run.
async function regrade(runDir) {
  const cases = await loadCases([]);
  const names = userSkillNames();
  const records = [];
  for (const arm of readdirSync(join(runDir, 'traces'))) {
    for (const file of readdirSync(join(runDir, 'traces', arm)).filter((name) => name.endsWith('.jsonl'))) {
      const match = /^(.*)-(\d+)\.jsonl$/.exec(basename(file));
      const listing = match[1] === 'listing-check';
      const item = cases.find((candidate) => candidate.id === match[1]);
      if (!listing && !item) continue;
      const stdout = readFileSync(join(runDir, 'traces', arm, file), 'utf8');
      records.push({ ...buildRecord({ arm, id: match[1], repeat: Number(match[2]), kind: listing ? 'listing' : 'case', item },
        { code: 0, timedOut: false, stdout, stderr: '' }, names), regraded: true });
    }
  }
  writeReport(runDir, records, records.find((record) => record.model)?.model ?? null);
}

async function main() {
  const { values } = parseArgs({ options: {
    arms: { type: 'string', default: 'visible,name-only' },
    case: { type: 'string', multiple: true, default: [] },
    runs: { type: 'string', default: '1' },
    model: { type: 'string', default: 'haiku' },
    'max-turns': { type: 'string', default: '4' },
    'timeout-ms': { type: 'string', default: '300000' },
    concurrency: { type: 'string', default: '3' },
    plugin: { type: 'string', multiple: true, default: [] },
    'check-listing': { type: 'boolean', default: false },
    'approve-sessions': { type: 'string' },
    exe: { type: 'string', default: 'claude' },
    regrade: { type: 'string' },
  } });
  if (values.regrade) return regrade(resolve(values.regrade));
  const plugins = { main: pluginRoot, ...Object.fromEntries(values.plugin.map((pair) => pair.split(/=(.*)/s, 2))) };
  const arms = values.arms.split(',').map((name) => name.trim()).filter(Boolean);
  for (const arm of arms) {
    if (!ARMS[arm]) throw new Error(`unknown arm "${arm}"; choose from ${Object.keys(ARMS).join(', ')}`);
    if (!ARMS[arm].replica && !plugins[ARMS[arm].plugin]) throw new Error(`arm "${arm}" needs --plugin ${ARMS[arm].plugin}=<plugin dir>`);
  }
  const replica = arms.some((arm) => ARMS[arm].replica) ? replicaPlan() : null;
  if (replica) {
    console.log(`Production replica: ${replica.pluginDirs.length} plugins, ${Object.keys(replica.skillUsage).length} skillUsage entries, `
      + `settings ${JSON.stringify(replica.settings)}${replica.skipped.length ? `; not loadable: ${replica.skipped.join(', ')}` : ''}`);
  }
  const cases = await loadCases(values.case);
  const runs = Number(values.runs);
  const jobs = [];
  for (const arm of arms) {
    if (values['check-listing']) jobs.push({ arm, kind: 'listing', id: 'listing-check', repeat: 1 });
    for (const item of cases) for (let repeat = 1; repeat <= runs; repeat++) jobs.push({ arm, kind: 'case', id: item.id, item, repeat });
  }
  if (Number(values['approve-sessions']) !== jobs.length) {
    console.log(`Plan: ${jobs.length} sessions (${arms.length} arms x ${cases.length} cases x ${runs} runs`
      + `${values['check-listing'] ? ' + listing checks' : ''}) on model ${values.model}.`);
    console.log(`Re-run with --approve-sessions ${jobs.length} to execute.`);
    process.exitCode = 2;
    return;
  }

  const token = oauthToken();
  const names = userSkillNames();
  const runDir = join(evalsRoot, '.work', 'design-patterns-probe', new Date().toISOString().replace(/[:.]/g, '-'));
  const workDir = join(runDir, 'homes');
  mkdirSync(workDir, { recursive: true });
  const records = [];
  await pool(jobs, Number(values.concurrency), async (job) => {
    const spec = ARMS[job.arm];
    const listing = job.kind === 'listing';
    const run = await runSession({
      prompt: listing ? LISTING_PROMPT : job.item.prompt,
      pluginDirs: spec.replica ? replica.pluginDirs : [plugins[spec.plugin]],
      budget: spec.budget, replica: spec.replica ? replica : null, model: values.model,
      maxTurns: listing ? 1 : Number(values['max-turns']), timeoutMs: Number(values['timeout-ms']),
      // The skill listing is only sent alongside the Skill tool, so the listing check keeps it.
      workDir, token, exe: values.exe, tools: listing ? 'Skill' : 'Skill,Read,Grep,Glob',
    });
    const traceDir = join(runDir, 'traces', job.arm);
    mkdirSync(traceDir, { recursive: true });
    writeFileSync(join(traceDir, `${job.id}-${job.repeat}.jsonl`), run.stdout);
    const record = buildRecord(job, run, names);
    records.push(record);
    const label = listing ? `listing=${record.seen}` : `${record.outcome}${record.calls.length ? ` [${record.calls.map((c) => `${c.skill}${c.isError ? '!err' : ''}`).join(', ')}]` : ''}`;
    console.log(`${record.valid ? '   ' : 'BAD'} ${job.arm.padEnd(15)} ${job.id.padEnd(22)} #${job.repeat} ${label}`);
  });
  if (!removeQuietly(workDir)) console.warn(`Could not remove every temporary home under ${workDir}; delete it later.`);
  writeReport(runDir, records, values.model);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch((error) => { console.error(error.message); process.exitCode = 1; });
}
