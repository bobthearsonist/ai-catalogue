#!/bin/bash
# Claude Code Status Line - Full Dashboard
# Shows: Model | Ctx% | Cost | 5h%/reset | 7d%/reset | Credits (past 100%) | Branch | Workspace | Account | Sid | Tokens

input=$(cat)

# Set CLAUDE_STATUSLINE_DEBUG=1 to dump latest stdin JSON for schema inspection.
# printf '%s' (not echo) so Windows backslash paths aren't mangled.
[ -n "$CLAUDE_STATUSLINE_DEBUG" ] && printf '%s' "$input" > "${TMPDIR:-/tmp}/claude-statusline-last.json"

# --- Single jq pass: every field at once (one process, not ~7) --------------
# Process spawns dominate render time (worst on Windows/Git Bash), so ALL stdin
# parsing happens in ONE jq call (plus the account file via --slurpfile),
# emitting one field per line. A while-read loop into an array preserves empty
# fields by position — unlike `read` with IFS=tab, where tab is IFS-whitespace
# and collapses empty fields, shifting later columns — and works on bash 3.2
# (macOS /bin/bash), unlike mapfile. jq on Windows emits CRLF, so `tr -d '\r'`
# strips it (a harmless no-op on macOS/Linux). Raw values come out of jq;
# number formatting is done below with printf -v (a builtin — no fork per field).
CLAUDE_JSON="$HOME/.claude.json"; [ -f "$CLAUDE_JSON" ] || CLAUDE_JSON=/dev/null
F=()
while IFS= read -r _line; do F+=("$_line"); done < <(
  printf '%s' "$input" | jq -r --slurpfile acct "$CLAUDE_JSON" '
    [ (.model.display_name // "?"),
      (.context_window.used_percentage
        // .context_window.current_context_used_percentage
        // (.exceeds_200k_tokens | if . == true then 100 else 0 end) // 0),
      (.cost.total_cost_usd // .cost.cost // 0),
      (.rate_limits.five_hour.used_percentage // 0),
      (.rate_limits.seven_day.used_percentage // 0),
      ((.workspace.current_dir // .workspace.project_dir // .cwd // "")
        | gsub("\\\\"; "/") | sub("/$"; "") | split("/") | last // ""),
      (.session_id // ""),
      (.context_window.total_input_tokens // 0),
      (.context_window.total_output_tokens // 0),
      ($acct[0].oauthAccount.emailAddress // ""),
      (.rate_limits.five_hour.resets_at // 0),
      (.rate_limits.seven_day.resets_at // 0)
    ] | .[]' | tr -d '\r'
)
MODEL=${F[0]:-?}; WS=${F[5]}; SID=${F[6]}
TOKENS_IN=${F[7]:-0}; TOKENS_OUT=${F[8]:-0}; EMAIL=${F[9]}

# Format numbers with builtins (printf -v assigns in place — no subshell fork).
printf -v CONTEXT_PCT "%.0f" "${F[1]:-0}"
printf -v COST        "%.4f" "${F[2]:-0}"
printf -v RL5         "%.0f" "${F[3]:-0}"
printf -v RL7         "%.0f" "${F[4]:-0}"

# --- Account: @domain-only (e.g. @example) from ~/.claude.json -------------
EMAIL_DOMAIN="${EMAIL#*@}"
ACCOUNT="@${EMAIL_DOMAIN%%.*}"
[ "$ACCOUNT" = "@" ] && ACCOUNT=""

# --- Git branch (from current dir) ------------------------------------------
GIT_BRANCH=$(git branch --show-current 2>/dev/null || echo "")

# --- Colors -----------------------------------------------------------------
ORANGE='\033[38;5;208m'
RED='\033[31m'
CYAN='\033[36m'
GREEN='\033[32m'
YELLOW='\033[33m'
MAGENTA='\033[35m'
BLUE='\033[34m'
GRAY='\033[37m'
DIM='\033[2m'
RESET='\033[0m'

# --- Helpers ----------------------------------------------------------------
# Format a token count as e.g. 1.2M / 89.0K. Pure integer math + `printf -v "$2"`
# (assigns to the var named by $2 — bash 3.1+, no nameref) — no awk, no fork.
format_tokens() { # $1=count  $2=target var name
    local n=$1
    if [ "$n" -ge 1000000 ]; then
        printf -v "$2" "%d.%dM" "$(( n / 1000000 ))" "$(( (n % 1000000) * 10 / 1000000 ))"
    elif [ "$n" -ge 1000 ]; then
        printf -v "$2" "%d.%dK" "$(( n / 1000 ))" "$(( (n % 1000) * 10 / 1000 ))"
    else
        printf -v "$2" "%d" "$n"
    fi
}

# Cross-platform epoch -> local strftime. GNU date (Linux, Git Bash) takes
# `-d @EPOCH`; BSD date (macOS) takes `-r EPOCH`. Detect GNU via --version
# (BSD date has no --version). Callers use portable %I (BSD lacks GNU's %-I).
if date --version >/dev/null 2>&1; then _DATE_GNU=1; else _DATE_GNU=; fi
fmt_epoch() { # $1=epoch  $2=strftime fmt
    if [ -n "$_DATE_GNU" ]; then date -d "@$1" +"$2" 2>/dev/null; else date -r "$1" +"$2" 2>/dev/null; fi
}
SEP=" ${DIM}│${RESET} "

format_tokens "$TOKENS_IN"  TOKENS_IN_FMT
format_tokens "$TOKENS_OUT" TOKENS_OUT_FMT

# --- Rate-limit reset countdowns (from the official resets_at epochs) --------
# The statusline JSON carries resets_at (epoch secs) for each window, so a
# countdown is just resets_at - now — no ccusage, no cache, no subprocess, and
# it matches the % shown. 5h shows the reset time-of-day (e.g. 2:20pm); 7d is
# days out so it shows weekday + time (e.g. Wed 11:00am). tr lowercases %p.
_now=$(date +%s)
RL5_LEFT=""; RL5_WALL=""; RL7_LEFT=""; RL7_WALL=""
_r5=${F[10]:-0}; _r5=${_r5%.*}
_r7=${F[11]:-0}; _r7=${_r7%.*}
if [ "${_r5:-0}" -gt "$_now" ] 2>/dev/null; then
    _s=$(( _r5 - _now )); _h=$(( _s / 3600 )); _m=$(( (_s % 3600) / 60 ))
    if [ "$_h" -gt 0 ]; then printf -v RL5_LEFT "%dh%02dm" "$_h" "$_m"; else printf -v RL5_LEFT "%dm" "$_m"; fi
    RL5_WALL=$(fmt_epoch "$_r5" '%I:%M%p' | tr 'APM' 'apm'); RL5_WALL=${RL5_WALL#0}
fi
if [ "${_r7:-0}" -gt "$_now" ] 2>/dev/null; then
    _s=$(( _r7 - _now )); _d=$(( _s / 86400 )); _h=$(( (_s % 86400) / 3600 ))
    if [ "$_d" -gt 0 ]; then printf -v RL7_LEFT "%dd%02dh" "$_d" "$_h"; else printf -v RL7_LEFT "%dh" "$_h"; fi
    RL7_WALL=$(fmt_epoch "$_r7" '%a %I:%M%p' | tr 'APM' 'apm'); RL7_WALL=${RL7_WALL/ 0/ }
fi

# --- Publish rate-limit state for the UserPromptSubmit gate ------------------
# ~/.claude/hooks/usage-gate.sh reads this instead of recomputing usage itself.
# The statusline is the only place that receives rate_limits.* from Claude Code,
# and it already re-renders on a timer, so it is the natural producer. Fields:
#   five_hour_pct  seven_day_pct  five_hour_resets_at_epoch  written_at_epoch
# printf is a builtin and the redirect is shell-level, so this costs no fork.
printf '%s %s %s %s\n' "${RL5:-0}" "${RL7:-0}" "${_r5:-0}" "$_now" > "$HOME/.claude/rate-limit-state" 2>/dev/null

# --- Usage-credit spend (only once a plan limit is used up) -------------------
# Past 100% of the 5h or 7d window, work bills to usage credits. The statusline
# JSON has no field for that on claude.ai seats, so ask the CLI through its
# `get_usage` control request: not a prompt, so it costs no tokens, and the CLI
# does its own auth. It takes seconds, so it runs detached and renders only read
# the cache. The figure is the calendar month's spend, as /usage shows it.
#   usage-credits          used  limit(0=none)  currency  fetched_at_epoch
#   usage-credits.attempt  epoch of the last fetch, successful or not
CREDITS_FILE="$HOME/.claude/usage-credits"
CREDITS_TTL=300

fetch_credits() {
    local out tmp="$CREDITS_FILE.$$"
    # stdin, not an argument: Git Bash rewrites arguments that start with a slash.
    out=$(printf '%s\n' '{"type":"control_request","request_id":"credits","request":{"subtype":"get_usage","skip_behaviors":true}}' |
        claude -p --safe-mode --strict-mcp-config --no-session-persistence --max-budget-usd 0.01 \
            --input-format stream-json --output-format stream-json --verbose |
        jq -r --arg now "$_now" 'select(.type == "control_response")
            | .response.response.rate_limits.extra_usage
            | select(.used_credits != null)
            | pow(10; .decimal_places // 2) as $unit
            | "\(.used_credits / $unit) \((.monthly_limit // 0) / $unit) \(.currency // "USD") \($now)"' |
        tr -d '\r')
    [ -n "$out" ] && printf '%s\n' "$out" > "$tmp" && mv -f "$tmp" "$CREDITS_FILE"
    rmdir "$CREDITS_FILE.lock"
}

CREDITS=""
if [ "${RL5:-0}" -ge 100 ] || [ "${RL7:-0}" -ge 100 ]; then
    _attempt=0; [ -f "$CREDITS_FILE.attempt" ] && read -r _attempt < "$CREDITS_FILE.attempt"
    _age=$(( _now - ${_attempt:-0} ))
    if [ "$_age" -ge "$CREDITS_TTL" ]; then
        # A lock that outlived two intervals belongs to a fetch that was killed.
        [ "$_age" -ge $(( CREDITS_TTL * 2 )) ] && [ -d "$CREDITS_FILE.lock" ] && rmdir "$CREDITS_FILE.lock" 2>/dev/null
        if mkdir "$CREDITS_FILE.lock" 2>/dev/null; then
            printf '%s\n' "$_now" > "$CREDITS_FILE.attempt"
            # Every stream is redirected so Claude Code doesn't wait on the child.
            fetch_credits </dev/null >/dev/null 2>&1 &
        fi
    fi
    if [ -f "$CREDITS_FILE" ]; then
        read -r _used _limit _cur _fetched < "$CREDITS_FILE"
        _sym="$_cur "; [ "$_cur" = "USD" ] && _sym='$'
        printf -v CREDITS "credits:%s%.2f" "$_sym" "$_used"
        if [ "${_limit%.*}" -gt 0 ] 2>/dev/null; then
            printf -v _limit_fmt "%.0f" "$_limit"
            CREDITS+="/${_sym}${_limit_fmt} ($(( (${_used%.*} * 100 + ${_limit%.*} / 2) / ${_limit%.*} ))%)"
        fi
        _old=$(( (_now - _fetched) / 60 ))
        [ "$_old" -ge 15 ] && CREDITS+=" ${_old}m old"
    else
        CREDITS="credits:…"
    fi
fi

# --- Assemble the line ------------------------------------------------------
STATUS=""
STATUS+="${ORANGE}${MODEL}${RESET}"
STATUS+="${SEP}${CYAN}ctx:${CONTEXT_PCT}%${RESET}"
STATUS+="${SEP}${GREEN}\$${COST}${RESET}"
STATUS+="${SEP}${YELLOW}5h:${RL5}%"
[ -n "$RL5_LEFT" ] && STATUS+=" (${RL5_LEFT}→${RL5_WALL})"
STATUS+=" 7d:${RL7}%"
[ -n "$RL7_LEFT" ] && STATUS+=" (${RL7_LEFT}→${RL7_WALL})"
STATUS+="${RESET}"
[ -n "$CREDITS" ]      && STATUS+="${SEP}${RED}${CREDITS}${RESET}"
[ -n "$GIT_BRANCH" ]   && STATUS+="${SEP}${MAGENTA}${GIT_BRANCH}${RESET}"
[ -n "$WS" ]           && STATUS+="${SEP}${BLUE}${WS}${RESET}"
[ -n "$ACCOUNT" ]      && STATUS+="${SEP}${GRAY}${ACCOUNT}${RESET}"
[ -n "$SID" ]          && STATUS+="${SEP}${DIM}${SID}${RESET}"
STATUS+="${SEP}${YELLOW}↓${TOKENS_IN_FMT} ↑${TOKENS_OUT_FMT}${RESET}"

echo -e "$STATUS"
