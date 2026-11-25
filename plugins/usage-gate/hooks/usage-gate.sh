#!/bin/bash
# usage-gate.sh -- hard-stop everything at a preset % of the 5-hour rate-limit window,
# so the remaining headroom is spent deliberately rather than consumed by whatever
# happened to be running.
#
# Wired to TWO events:
#   UserPromptSubmit : blocks new prompts (main conversation)
#   PreToolUse       : blocks every tool call, which covers BOTH new subagent/workflow
#                      spawns (Agent/Task/Workflow are themselves tools) AND tool calls
#                      made by subagents already in flight. Subagents never submit a
#                      prompt, so UserPromptSubmit alone cannot see them.
#
# Source of truth: ~/.claude/rate-limit-state, written by ~/.claude/statusline.sh on
# every render, carrying rate_limits.five_hour.* straight from Claude Code's own
# statusline payload -- the same numbers /usage reports.
#
# PERFORMANCE: this runs on EVERY tool call, and on Windows a subprocess spawn costs
# ~95ms. Bash 5 uses builtins on the hot path; macOS's bundled Bash 3.2 falls back to
# `date` because it lacks EPOCHSECONDS and printf's %(...)T formatter.
#
# NO EXTERNAL DEPENDENCIES. An earlier version called jq; when jq was absent from the
# hook PATH the script died before printing, and empty stdout reads as "approve".

[ -n "$HOME" ] || HOME="$USERPROFILE"

# The gate measures Claude Code's own 5-hour window. Copilot CLI also runs this
# plugin's hooks and sets COPILOT_PLUGIN_ROOT (Claude Code does not); its work
# must not stop because Claude's quota is nearly spent.
[ -n "${COPILOT_PLUGIN_ROOT:-}" ] && exit 0

THRESHOLD=${CLAUDE_USAGE_GATE_THRESHOLD:-90}
STATE="$HOME/.claude/rate-limit-state"
OFF_SWITCH="$HOME/.claude/usage-gate-off"
GRANT="$HOME/.claude/usage-gate-override"
LOG="$HOME/.claude/usage-gate.log"
GRANT_SECS=1800   # how long one OVERRIDE keeps the gate open
MAX_AGE=300       # only consulted when the state file has no usable resets_at

IFS= read -rd '' input || :

EVENT=UserPromptSubmit
case "$input" in
  *'"hook_event_name":"PreToolUse"'*|*'"hook_event_name": "PreToolUse"'*) EVENT=PreToolUse ;;
esac

NOW=${EPOCHSECONDS:-$(date +%s)}

log() {
  local ts
  if [ -n "$EPOCHSECONDS" ]; then
    printf -v ts '%(%Y-%m-%d %H:%M:%S)T' -1
  else
    ts=$(date '+%Y-%m-%d %H:%M:%S')
  fi
  printf '%s %s: %s\n' "$ts" "$EVENT" "$1" >> "$LOG" 2>/dev/null
}

# Passes are logged only for prompts. PreToolUse fires on every tool call, so logging
# its pass path would both bloat the log and reintroduce I/O on the hot path.
pass() { [ "$EVENT" = UserPromptSubmit ] && log "PASS $1"; exit 0; }

# --- Escape hatches ---------------------------------------------------------
# Durable off switch:  ! touch ~/.claude/usage-gate-off
[ -f "$OFF_SWITCH" ] && pass "off-switch present"

# Time-boxed grant. UserPromptSubmit mints it on seeing OVERRIDE; PreToolUse can only
# consume it. Without this an OVERRIDE prompt would be admitted and then have every
# tool call underneath it denied -- an override that overrides nothing.
if [ -r "$GRANT" ]; then
  read -r GRANT_UNTIL < "$GRANT" 2>/dev/null
  case "$GRANT_UNTIL" in
    ''|*[!0-9]*) ;;
    *) [ "$GRANT_UNTIL" -gt "$NOW" ] && pass "override grant active ($(( (GRANT_UNTIL - NOW) / 60 ))m left)" ;;
  esac
fi

if [ "$EVENT" = UserPromptSubmit ]; then
  case "$input" in
    *OVERRIDE*)
      printf '%s\n' "$(( NOW + GRANT_SECS ))" > "$GRANT" 2>/dev/null
      log "PASS override keyword -- granted $(( GRANT_SECS / 60 ))m"
      exit 0 ;;
  esac
fi

# --- Read state -------------------------------------------------------------
[ -r "$STATE" ] || pass "no state file at $STATE"
read -r RL5 RL7 RESET5 WRITTEN < "$STATE" 2>/dev/null
case "${RL5}${WRITTEN}" in ''|*[!0-9]*) pass "malformed state: '$RL5 $RL7 $RESET5 $WRITTEN'" ;; esac

# --- Is the reading still valid? --------------------------------------------
# Age is the WRONG test. Usage climbs monotonically within a window, so a reading whose
# window has not yet rolled over is a valid LOWER BOUND on current usage, however old it
# is. This is what makes the gate correct on the first prompt of a new session, when the
# statusline has not rendered yet and the state file still holds the last session's write.
case "$RESET5" in
  ''|*[!0-9]*)
    [ $(( NOW - WRITTEN )) -gt "$MAX_AGE" ] && pass "stale (no resets_at, age $(( NOW - WRITTEN ))s)"
    ;;
  *)
    [ "$RESET5" -le "$NOW" ] && pass "window rolled over, reading is void"
    ;;
esac

[ "$RL5" -lt "$THRESHOLD" ] && pass "${RL5}% < ${THRESHOLD}%"

# --- Over the line ----------------------------------------------------------
WHEN=""
if [ "$RESET5" -gt "$NOW" ] 2>/dev/null; then
  SECS=$(( RESET5 - NOW )); H=$(( SECS / 3600 )); M=$(( (SECS % 3600) / 60 ))
  if [ "$H" -gt 0 ]; then WHEN=" Resets in ${H}h${M}m."; else WHEN=" Resets in ${M}m."; fi
fi

# Every character below is JSON-safe (no quotes, no backslashes), so printf suffices.
BASE="USAGE GATE: ${RL5}% of the 5-hour window used (limit ${THRESHOLD}%).${WHEN} 7-day at ${RL7}%."
HOWTO="The user must send a message containing OVERRIDE to unlock for $(( GRANT_SECS / 60 )) minutes, or disable the gate with: ! touch ~/.claude/usage-gate-off"

log "BLOCK ${RL5}% >= ${THRESHOLD}%"

if [ "$EVENT" = PreToolUse ]; then
  # "STOP. Do not retry" matters: a denial is a recoverable error to the model, and an
  # agent that retries or substitutes tools burns the very headroom this gate reserves.
  # Subagents cannot ask the user, so they need the instruction to be explicit.
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s STOP NOW. Do not retry this call, do not substitute another tool, and do not spawn subagents. End your turn immediately and report that the usage gate stopped you. %s"}}\n' "$BASE" "$HOWTO"
else
  printf '{"decision":"block","reason":"%s Your prompt was NOT sent. %s"}\n' "$BASE" "$HOWTO"
fi
exit 0
