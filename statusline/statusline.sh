#!/bin/bash
# Claude Code status line
# Row 1: Model·Effort·Ultra | Workspace | Worktree or folder | Branch | Account | Session
# Row 2: Context | 5h/reset | Week/reset | Credits (past 100%) | Cost | Tokens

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
    def folder: gsub("\\\\"; "/") | sub("/$"; "") | split("/") | last // "";
    [ (.model.display_name // "?"),
      (.context_window.used_percentage
        // .context_window.current_context_used_percentage
        // (.exceeds_200k_tokens | if . == true then 100 else 0 end) // 0),
      (.cost.total_cost_usd // .cost.cost // 0),
      (.rate_limits.five_hour.used_percentage // 0),
      (.rate_limits.seven_day.used_percentage // 0),
      (.workspace.current_dir // .workspace.project_dir // .cwd // "" | folder),
      (.session_id // ""),
      (.context_window.total_input_tokens // 0),
      (.context_window.total_output_tokens // 0),
      ($acct[0].oauthAccount.emailAddress // ""),
      (.rate_limits.five_hour.resets_at // 0),
      (.rate_limits.seven_day.resets_at // 0),
      (.effort.level // ""),
      (.transcript_path // ""),
      (.workspace.project_dir // .workspace.current_dir // .cwd // "" | folder),
      (if .workspace.git_worktree then "worktree" else "folder" end)
    ] | .[]' | tr -d '\r'
)
MODEL=${F[0]:-?}; FOLDER=${F[5]}; SID=${F[6]}
TOKENS_IN=${F[7]:-0}; TOKENS_OUT=${F[8]:-0}; EMAIL=${F[9]}
EFFORT=${F[12]}; TRANSCRIPT=${F[13]}; WORKSPACE=${F[14]}; FOLDER_LABEL=${F[15]}

# Format numbers with builtins (printf -v assigns in place — no subshell fork).
printf -v CONTEXT_PCT "%.0f" "${F[1]:-0}"
printf -v COST        "%.2f" "${F[2]:-0}"
printf -v RL5         "%.0f" "${F[3]:-0}"
printf -v RL7         "%.0f" "${F[4]:-0}"

# --- Account: @domain-only (e.g. @example) from ~/.claude.json --------------
EMAIL_DOMAIN="${EMAIL#*@}"
ACCOUNT="@${EMAIL_DOMAIN%%.*}"
[ "$ACCOUNT" = "@" ] && ACCOUNT=""

# --- Git branch (from current dir) ------------------------------------------
GIT_BRANCH=$(git branch --show-current 2>/dev/null || echo "")

# --- Colors -----------------------------------------------------------------
ORANGE='\033[38;5;208m'
RED='\033[31m'
CYAN='\033[36m'
PURPLE='\033[38;5;135m'
GREEN='\033[32m'
YELLOW='\033[33m'
MAGENTA='\033[35m'
BLUE='\033[34m'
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

format_tokens "$TOKENS_IN"  TOKENS_IN_FMT
format_tokens "$TOKENS_OUT" TOKENS_OUT_FMT

# --- Rate-limit reset times (from the official resets_at epochs) --------------
# 5h shows the time of day (e.g. 2:20pm); the week is days out, so it shows the
# weekday too (e.g. Wed 11:00am). tr lowercases %p.
_now=$(date +%s)
RL5_WALL=""; RL7_WALL=""
_r5=${F[10]:-0}; _r5=${_r5%.*}
_r7=${F[11]:-0}; _r7=${_r7%.*}
if [ "${_r5:-0}" -gt "$_now" ] 2>/dev/null; then
    RL5_WALL=$(fmt_epoch "$_r5" '%I:%M%p' | tr 'APM' 'apm'); RL5_WALL=${RL5_WALL#0}
fi
if [ "${_r7:-0}" -gt "$_now" ] 2>/dev/null; then
    RL7_WALL=$(fmt_epoch "$_r7" '%a %I:%M%p' | tr 'APM' 'apm'); RL7_WALL=${RL7_WALL/ 0/ }
fi

# --- Usage-credit spend (only while a plan limit is used up) ------------------
# Past 100% of the 5h or 7d window, work bills to usage credits. The statusline
# JSON has no field for that on claude.ai seats, so ask the CLI through its
# `get_usage` control request: not a prompt, so it costs no tokens, and the CLI
# does its own auth. It takes seconds, so it runs detached and renders only read
# the cache. The figure is the calendar month's spend, as /usage shows it.
# Cache line, one file per account: used  limit(0=none)  currency  fetched_at_epoch
# where used is "-" when the account has no credit data and "?" when the fetch failed.
CREDITS_FILE="$HOME/.claude/usage-credits-${EMAIL//[^A-Za-z0-9@._-]/_}"
CREDITS_TTL=300

# macOS has no `timeout`, but ships perl; an alarm survives exec.
run_bounded() { # $1=seconds, rest=command
    if command -v timeout >/dev/null; then timeout "$@"; else perl -e 'alarm shift; exec @ARGV' "$@"; fi
}

fetch_credits() {
    local out tmp="$CREDITS_FILE.tmp.$$"
    # The bound must stay below CREDITS_TTL so that fetches can't overlap.
    out=$(printf '%s\n' '{"type":"control_request","request_id":"credits","request":{"subtype":"get_usage","skip_behaviors":true}}' |
        run_bounded 60 claude -p --safe-mode --strict-mcp-config --no-session-persistence --max-budget-usd 0.01 \
            --input-format stream-json --output-format stream-json --verbose |
        jq -r --arg now "$_now" 'select(.type == "control_response" and .response.subtype == "success")
            | .response.response.rate_limits | select(. != null) | .extra_usage
            | if .used_credits == null then "- 0 - \($now)" else
                pow(10; .decimal_places // 2) as $unit
                | "\(.used_credits / $unit) \((.monthly_limit // 0) / $unit) \(.currency // "USD") \($now)"
              end' |
        tr -d '\r')
    # A failed fetch keeps the last known figure, which renders with its age.
    if [ -z "$out" ]; then
        [ -f "$CREDITS_FILE" ] && return
        out="? 0 - $_now"
    fi
    printf '%s\n' "$out" > "$tmp" && mv -f "$tmp" "$CREDITS_FILE"
}

# Old payloads re-render on the timer, so a 100% only counts until its reset time.
CREDITS=""
if { [ "${RL5:-0}" -ge 100 ] && [ "${_r5:-0}" -gt "$_now" ]; } ||
   { [ "${RL7:-0}" -ge 100 ] && [ "${_r7:-0}" -gt "$_now" ]; }; then
    # mkdir is atomic, so one render across all sessions claims each time slot.
    # Slots expire by name, so a killed fetch leaves no lock to clean up.
    _slot="$CREDITS_FILE.slot.$(( _now / CREDITS_TTL ))"
    if mkdir "$_slot" 2>/dev/null; then
        for _d in "$CREDITS_FILE".slot.*; do [ "$_d" = "$_slot" ] || rmdir "$_d" 2>/dev/null; done
        # Every stream is redirected so Claude Code doesn't wait on the child.
        fetch_credits </dev/null >/dev/null 2>&1 &
    fi
    _used="…"; [ -f "$CREDITS_FILE" ] && read -r _used _limit _cur _fetched < "$CREDITS_FILE"
    case "$_used" in
        -)     ;;
        "?"|…) CREDITS="$_used" ;;
        *)
            _sym="$_cur "; [ "$_cur" = "USD" ] && _sym='$'
            printf -v CREDITS "%s%.2f" "$_sym" "$_used"
            if [ "${_limit%.*}" -gt 0 ] 2>/dev/null; then
                printf -v _limit_fmt "%.0f" "$_limit"
                CREDITS+="/${_sym}${_limit_fmt} ($(( (${_used%.*} * 100 + ${_limit%.*} / 2) / ${_limit%.*} ))%)"
            fi
            _old=$(( (_now - _fetched) / 60 ))
            [ "$_old" -ge 15 ] && CREDITS+=" ${_old}m old"
            ;;
    esac
fi

# --- Ultracode --------------------------------------------------------------
# It has no status line field. The transcript records each time it goes on or off
# (an internal format, so it can change), and the latest record wins. The pattern
# needs unescaped quotes, so conversation text can't match it. Before the first
# record, the user setting decides.
ULTRA=""
[ -f "$TRANSCRIPT" ] &&
    ULTRA=$(LC_ALL=C grep -oE '"attachment":\{"type":"ultra_effort_(enter|exit)"' "$TRANSCRIPT" | tail -n 1)
if [ -z "$ULTRA" ] && [ -f "$HOME/.claude/settings.json" ]; then
    _on='"ultracode"[[:space:]]*:[[:space:]]*true'
    [[ $(<"$HOME/.claude/settings.json") =~ $_on ]] && ULTRA=enter
fi
case "$ULTRA" in
    *enter*) ULTRA="${PURPLE}ultra ●${RESET}" ;;
    *)       ULTRA="${DIM}ultra ○${RESET}" ;;
esac

# --- Assemble the rows ------------------------------------------------------
# Each item is a dim label and its value. Wide gaps between items and a single
# space inside them show what belongs together.
ROW=""
item() { # $1=label  $2=color  $3=value
    [ -n "$ROW" ] && ROW+="    "
    ROW+="${DIM}$1${RESET} $2$3${RESET}"
}

# Ten blocks, one per 10%, rounded to the nearest.
meter() { # $1=label  $2=percent  $3=reset time
    local color=$GREEN full=$(( ($2 + 5) / 10 )) on="" off="" i
    if [ "$2" -ge 90 ]; then color=$RED; elif [ "$2" -ge 70 ]; then color=$YELLOW; fi
    for (( i = 0; i < 10; i++ )); do
        if [ "$i" -lt "$full" ]; then on+="▰"; else off+="▱"; fi
    done
    item "$1" "$color" "${on}${RESET}${DIM}${off}${RESET} ${color}$2%"
    [ -n "$3" ] && ROW+=" ${DIM}resets${RESET} $3"
}

DOT="${DIM}·${RESET}"
ROW="${ORANGE}${MODEL}${RESET}${DOT}${EFFORT:+${EFFORT}${DOT}}${ULTRA}"
item workspace       "$BLUE"    "${WORKSPACE:-none}"
item "$FOLDER_LABEL" "$CYAN"    "${FOLDER:-none}"
item branch          "$MAGENTA" "${GIT_BRANCH:-none}"
[ -n "$ACCOUNT" ] && item account "$DIM" "$ACCOUNT"
[ -n "$SID" ]     && item session "$DIM" "$SID"
echo -e "$ROW"

ROW=""
meter context "$CONTEXT_PCT"
meter 5h      "$RL5" "$RL5_WALL"
meter week    "$RL7" "$RL7_WALL"
[ -n "$CREDITS" ] && item credits "$RED" "$CREDITS"
item cost   "$DIM" "\$${COST}"
item tokens "$DIM" "↓${TOKENS_IN_FMT} ↑${TOKENS_OUT_FMT}"
echo -e "$ROW"
