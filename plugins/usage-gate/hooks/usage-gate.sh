#!/bin/bash
# Stops prompts and tool calls once a usage limit is nearly spent.
#   usage-gate.sh prompt    for UserPromptSubmit
#   usage-gate.sh tool      for PreToolUse, which also stops subagents: they never submit a prompt
#
# This runs on every tool call and starting a process is slow on Windows, so the normal path
# uses only shell builtins. It must also work in macOS's Bash 3.2.

# Copilot CLI runs plugin hooks too, but its work doesn't count against Claude's limits.
[ -n "${COPILOT_PLUGIN_ROOT:-}" ] && exit 0

EVENT=$1
DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/usage-gate"
LIMIT_5H=90
LIMIT_7D=90
MISTYPED=""
# Comparing with anything but a whole number is an error, which would count as over the limit and
# stop everything. More than nine digits could overflow, with the same result. The digits are
# spelled out, because in some locales [0-9] also matches characters such as a superscript 2.
LIMIT_RE='^[[:space:]]*([0123456789]{1,9})[[:space:]]*%?[[:space:]]*$'
if [[ ${USAGE_GATE_5H:-90} =~ $LIMIT_RE ]]; then LIMIT_5H=${BASH_REMATCH[1]}
else MISTYPED="$MISTYPED USAGE_GATE_5H is not a whole number from 0 to 999999999, so the gate uses ${LIMIT_5H}%."; fi
if [[ ${USAGE_GATE_7D:-90} =~ $LIMIT_RE ]]; then LIMIT_7D=${BASH_REMATCH[1]}
else MISTYPED="$MISTYPED USAGE_GATE_7D is not a whole number from 0 to 999999999, so the gate uses ${LIMIT_7D}%."; fi
OVERRIDE_MAX=18000   # the length of a 5-hour window
OFF_SECS=86400

# A damaged state file must not stop everything. Comparing a number that is too long is an error,
# which would count as over the limit, and a leading zero makes the arithmetic fail.
is_reading() { # $1=percent used $2=reset time
  case "$1" in ''|*[!0123456789]*|????*) return 1 ;; esac
  case "$2" in ''|0?*|*[!0123456789]*|???????????*) return 1 ;; esac
}

IFS= read -rd '' input || :
NOW=${EPOCHSECONDS:-$(date +%s)}

# Agents may not touch the files that open or close the gate, even while it is open. The user's
# own `!` commands never reach a hook. This stops an agent that reaches for the files, not a
# script that builds their names at run time.
if [ "$EVENT" = tool ]; then
  case "$input" in *usage-gate*|*disableAllHooks*)
    TOOL_RE='"tool_name"[[:space:]]*:[[:space:]]*"([^"]*)"'
    PATH_RE='"(file_path|notebook_path)"[[:space:]]*:[[:space:]]*"([^"]*)"'
    SWITCH_RE='usage-gate[/\\]+(off|override|state|[*?[])|disableAllHooks'
    TOOL=""; TARGET=""
    [[ $input =~ $TOOL_RE ]] && TOOL=${BASH_REMATCH[1]}
    case "$TOOL" in
      Bash|PowerShell|Monitor) TARGET=${input#*\"tool_input\"} ;;
      Write|Edit|MultiEdit|NotebookEdit)
        # The path only, so that files about the gate can still be edited.
        [[ $input =~ $PATH_RE ]] && TARGET=${BASH_REMATCH[2]}
        [[ $TARGET == *settings*json && $input == *disableAllHooks* ]] && TARGET=disableAllHooks ;;
    esac
    if [[ $TARGET =~ $SWITCH_RE ]]; then
      printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"USAGE GATE: only the user can change the files that open or close the gate. Do not look for another way. If a change is needed, give the user the command to run with ! in front. To look at one of these files, use the Read tool."}}\n'
      exit 0
    fi ;;
  esac
fi

# The first run after `touch off` writes the expiry into the file, because reading a file's age
# takes a process. An expired file is deleted, so that the next touch starts a new 24 hours.
if [ -f "$DIR/off" ]; then
  until=""
  read -r until < "$DIR/off"
  case "$until" in
    ''|*[!0-9]*) until=$(( NOW + OFF_SECS )); printf '%s\n' "$until" > "$DIR/off" ;;
  esac
  # A time further ahead than a touch can give was not written by this hook.
  [ "$until" -gt "$NOW" ] && [ "$until" -le $(( NOW + OFF_SECS )) ] && exit 0
  rm -f "$DIR/off"
fi

# An override lasts, or every tool call under the prompt that asked for it would be stopped. It
# holds for one session, and for its subagents, which carry the same session_id.
SESSION=none
ID_RE='"session_id"[[:space:]]*:[[:space:]]*"([A-Za-z0-9_-]+)"'
# Only the start of the input, because a tool's own input can have a session_id too.
[[ ${input:0:2000} =~ $ID_RE ]] && SESSION=${BASH_REMATCH[1]}
GRANTS="$DIR/overrides"
# Holds when this session was stopped and when the limit resets, until the session goes on. A
# stopped session ends its turn normally, so this is the only sign that it is waiting.
STOPPED="$DIR/stopped/$SESSION"

# The word has to start a line. The gate's own message holds it elsewhere, and a stopped
# subagent's report reaches this hook as a prompt.
if [ "$EVENT" = prompt ] && [[ $input == *OVERRIDE* ]]; then
  WORD_RE='("prompt"[[:space:]]*:[[:space:]]*"|\\n)[[:space:]]*OVERRIDE([^A-Za-z0-9_]|$)'
  if [[ $input =~ $WORD_RE ]]; then
    mkdir -p "$GRANTS"
    for f in "$GRANTS"/*; do
      until=""
      [ -f "$f" ] && read -r until < "$f"
      case "$until" in ''|*[!0-9]*) ;; *) [ "$until" -le "$NOW" ] && rm -f "$f" ;; esac
    done
    # Until the 5-hour limit resets, if that is the one in the way. Its reset would not lift
    # a weekly stop, so that gets the full length.
    until=$(( NOW + OVERRIDE_MAX )); PCT_5H=""; RESET_5H=""
    [ -r "$DIR/state" ] && read -r PCT_5H RESET_5H _ < "$DIR/state"
    is_reading "$PCT_5H" "$RESET_5H" && [ "$PCT_5H" -ge "$LIMIT_5H" ] &&
      [ "$RESET_5H" -gt "$NOW" ] && [ "$RESET_5H" -lt "$until" ] && until=$RESET_5H
    printf '%s\n' "$until" > "$GRANTS/$SESSION"
    rm -f "$STOPPED"
    # Without this, a session tends to put its work off until the limit resets.
    printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"The user unlocked the usage gate for this session for %s minutes. That is their approval to spend what is left, and usage credits, on the work in this conversation. Carry on with it now: do not put it off until a limit resets, and do not ask again about usage."}}\n' "$(( (until - NOW) / 60 ))"
    exit 0
  fi
fi
if [ -r "$GRANTS/$SESSION" ]; then
  until=""
  read -r until < "$GRANTS/$SESSION"
  case "$until" in
    ''|*[!0-9]*) ;;
    *) [ "$until" -gt "$NOW" ] && [ "$until" -le $(( NOW + OVERRIDE_MAX )) ] && exit 0 ;;
  esac
fi

[ -r "$DIR/state" ] || exit 0
read -r PCT_5H RESET_5H PCT_7D RESET_7D _ < "$DIR/state"

OVER=""
UNDER=""
RESET=0   # when the last of the limits in the way resets
check() { # $1=name $2=percent used $3=reset time $4=limit
  local left when
  is_reading "$2" "$3" || return
  # Usage only climbs until the reset, so a reading counts until then, however old it is.
  left=$(( $3 - NOW ))
  [ "$left" -gt 0 ] || return
  if [ "$2" -lt "$4" ]; then UNDER="$UNDER The $1 limit is at ${2}%."; return; fi
  if [ "$left" -ge 86400 ]; then when="$(( left / 86400 ))d $(( left % 86400 / 3600 ))h"
  elif [ "$left" -ge 3600 ]; then when="$(( left / 3600 ))h $(( left % 3600 / 60 ))m"
  else when="$(( left / 60 ))m"; fi
  OVER="$OVER ${2}% of the $1 limit is used (the gate is set to ${4}%). It resets in $when."
  if [ "$3" -gt "$RESET" ]; then RESET=$3; fi
}
check 5-hour "$PCT_5H" "$RESET_5H" "$LIMIT_5H"
check weekly "$PCT_7D" "$RESET_7D" "$LIMIT_7D"
if [ -z "$OVER" ]; then
  [ -f "$STOPPED" ] && rm -f "$STOPPED"
  exit 0
fi

if [ "$SESSION" != none ]; then
  [ -d "$DIR/stopped" ] || mkdir -p "$DIR/stopped"
  printf '%s %s\n' "$NOW" "$RESET" > "$STOPPED"
fi

# Nothing below needs JSON escaping.
WHY="USAGE GATE:${OVER}${UNDER}${MISTYPED}"
HOW="To go on in this session for up to $(( OVERRIDE_MAX / 3600 )) hours, the user starts a message with OVERRIDE. To turn the gate off in every session for $(( OFF_SECS / 3600 )) hours, the user runs: ! touch ~/.claude/usage-gate/off"

if [ "$EVENT" = tool ]; then
  # An agent treats a denial as something to work around, and that spends what the gate protects.
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s STOP NOW. Do not retry, use another tool or start a subagent. End your turn and report that the usage gate stopped you. %s"}}\n' "$WHY" "$HOW"
else
  printf '{"decision":"block","reason":"%s Your prompt was not sent. %s"}\n' "$WHY" "$HOW"
fi
