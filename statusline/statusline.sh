#!/bin/bash
# Claude Code Status Line - Full Dashboard
# Shows: Model | Ctx% | Cost | Branch | Workspace | Account | Sid | Tokens

input=$(cat)

# Set CLAUDE_STATUSLINE_DEBUG=1 to dump latest stdin JSON for schema inspection.
[ -n "$CLAUDE_STATUSLINE_DEBUG" ] && echo "$input" > "${TMPDIR:-/tmp}/claude-statusline-last.json"

# --- Parse known Claude Code fields (verified-from-input) -------------------
MODEL=$(echo "$input" | jq -r '.model.display_name // "?"')
SID=$(echo "$input" | jq -r '.session_id // ""')
WS_DIR=$(echo "$input"  | jq -r '.workspace.current_dir // .workspace.project_dir // .cwd // ""')
WS=$(basename "$WS_DIR" 2>/dev/null)

# --- Parse fields we're not 100% sure exist (defensive `// 0`) --------------
# If any of these stay 0/empty forever, /tmp/claude-statusline-last.json will
# tell us the real key to use.
COST=$(echo "$input" | jq -r '.cost.total_cost_usd // .cost.cost // 0' | awk '{printf "%.4f", $1}')
CONTEXT_PCT=$(echo "$input" | jq -r '
  .context_window.used_percentage //
  .context_window.current_context_used_percentage //
  .exceeds_200k_tokens // 0
' | awk '{ if ($1 == "true") print 100; else if ($1 == "false") print 0; else printf "%.0f", $1 }')
TOKENS_IN=$(echo "$input"  | jq -r '.context_window.total_input_tokens // 0')
TOKENS_OUT=$(echo "$input" | jq -r '.context_window.total_output_tokens // 0')

# Rate limits — five-hour window + rolling seven-day window
RL5=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // 0' | awk '{printf "%.0f", $1}')
RL7=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // 0' | awk '{printf "%.0f", $1}')

# --- Account: from ~/.claude.json, NOT the statusline JSON ------------------
# Email-domain-only display: @example, @gmail, etc.
EMAIL=$(jq -r '.oauthAccount.emailAddress // ""' "$HOME/.claude.json" 2>/dev/null)
EMAIL_DOMAIN="${EMAIL#*@}"
ACCOUNT="@${EMAIL_DOMAIN%%.*}"
[ "$ACCOUNT" = "@" ] && ACCOUNT=""

# --- Git branch (from current dir) ------------------------------------------
GIT_BRANCH=$(git branch --show-current 2>/dev/null || echo "")

# --- Colors -----------------------------------------------------------------
ORANGE='\033[38;5;208m'
CYAN='\033[36m'
GREEN='\033[32m'
YELLOW='\033[33m'
MAGENTA='\033[35m'
BLUE='\033[34m'
GRAY='\033[37m'
DIM='\033[2m'
RESET='\033[0m'

# --- Helpers ----------------------------------------------------------------
format_tokens() {
    local n=$1
    if [ "$n" -ge 1000000 ]; then
        awk -v n="$n" 'BEGIN { printf "%.1fM", n/1000000 }'
    elif [ "$n" -ge 1000 ]; then
        awk -v n="$n" 'BEGIN { printf "%.1fK", n/1000 }'
    else
        printf "%d" "$n"
    fi
}
SEP=" ${DIM}│${RESET} "

TOKENS_IN_FMT=$(format_tokens "$TOKENS_IN")
TOKENS_OUT_FMT=$(format_tokens "$TOKENS_OUT")

# --- TODO(user): assemble the line ------------------------------------------
# All variables ready. Pick the order, decide what to drop if it gets long.
# See LAYOUT CHOICE in the next message — fill this section in.
STATUS=""
STATUS+="${ORANGE}${MODEL}${RESET}"
STATUS+="${SEP}${CYAN}ctx:${CONTEXT_PCT}%${RESET}"
STATUS+="${SEP}${GREEN}\$${COST}${RESET}"
STATUS+="${SEP}${YELLOW}5h:${RL5}% 7d:${RL7}%${RESET}"
[ -n "$GIT_BRANCH" ]   && STATUS+="${SEP}${MAGENTA}${GIT_BRANCH}${RESET}"
[ -n "$WS" ]           && STATUS+="${SEP}${BLUE}${WS}${RESET}"
[ -n "$ACCOUNT" ]      && STATUS+="${SEP}${GRAY}${ACCOUNT}${RESET}"
[ -n "$SID" ]          && STATUS+="${SEP}${DIM}${SID}${RESET}"
STATUS+="${SEP}${YELLOW}↓${TOKENS_IN_FMT} ↑${TOKENS_OUT_FMT}${RESET}"

echo -e "$STATUS"
