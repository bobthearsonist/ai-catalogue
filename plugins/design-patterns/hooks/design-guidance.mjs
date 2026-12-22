// Adds design-guidance.md to an agent's context the first time it touches a
// source file. Reading precedes editing, so the guidance arrives before the edit.
// A path-scoped rule cannot do this: it ignores files outside the folder the
// session was launched from.
import { mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const SOURCE = /\.(cs|fs|vb|java|kt|kts|scala|groovy|js|jsx|mjs|cjs|ts|tsx|mts|cts|vue|svelte|py|rb|php|go|rs|swift|dart|c|h|cc|cpp|cxx|hpp|m|mm|ex|exs|clj|lua|sh|bash|ps1|psm1)$/i;
const safe = (value) => String(value).replace(/[^\w-]/g, '_');

// A hook failure must never get in the way of the tool call it follows.
try {
  const event = JSON.parse(readFileSync(0, 'utf8'));
  const dir = join(tmpdir(), 'design-guidance-hook');
  const session = safe(event.session_id ?? '');
  if (session && event.hook_event_name === 'SessionStart') {
    // Compaction and /clear drop the injected text, so let it be sent again.
    for (const name of readdirSync(dir)) if (name.startsWith(`${session}.`)) rmSync(join(dir, name), { force: true });
  } else if (session && SOURCE.test(event.tool_input?.file_path ?? '')) {
    const guidance = readFileSync(new URL('./design-guidance.md', import.meta.url), 'utf8').trim();
    mkdirSync(dir, { recursive: true });
    // Subagents share the session id but not its context. 'wx' lets only one of
    // several parallel reads send the text.
    writeFileSync(join(dir, `${session}.${safe(event.agent_id ?? 'main')}`), '', { flag: 'wx' });
    process.stdout.write(JSON.stringify({
      hookSpecificOutput: { hookEventName: 'PostToolUse', additionalContext: guidance },
    }));
  }
} catch { /* already sent, or nothing usable on stdin */ }
