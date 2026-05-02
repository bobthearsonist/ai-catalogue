#!/bin/bash
# Claude Code Status Line - Full Dashboard
# Shows: Model | Context% | Cost | Git Branch | Tokens

input=$(cat)

# Parse JSON fields
MODEL=$(echo "$input" | jq -r '.model.display_name // "Unknown"')
CONTEXT_PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | awk '{printf "%.0f", $1}')
COST=$(echo "$input" | jq -r '.cost.cost // 0' | awk '{printf "%.4f", $1}')
TOKENS_IN=$(echo "$input" | jq -r '.context_window.total_input_tokens // 0')
TOKENS_OUT=$(echo "$input" | jq -r '.context_window.total_output_tokens // 0')
GIT_BRANCH=$(git branch --show-current 2>/dev/null || echo "")

# ANSI colors
ORANGE='\033[38;5;208m'
CYAN='\033[36m'
GREEN='\033[32m'
YELLOW='\033[33m'
MAGENTA='\033[35m'
DIM='\033[2m'
RESET='\033[0m'

# Format tokens (K/M)
format_tokens() {
    local n=$1
    if [ "$n" -ge 1000000 ]; then
        printf "%.1fM" $(echo "$n / 1000000" | bc -l)
    elif [ "$n" -ge 1000 ]; then
        printf "%.1fK" $(echo "$n / 1000" | bc -l)
    else
        printf "%d" "$n"
    fi
}

TOKENS_IN_FMT=$(format_tokens "$TOKENS_IN")
TOKENS_OUT_FMT=$(format_tokens "$TOKENS_OUT")

# Build status line
STATUS="${ORANGE}${MODEL}${RESET}"
STATUS+=" ${DIM}│${RESET} "
STATUS+="${CYAN}ctx:${CONTEXT_PCT}%${RESET}"
STATUS+=" ${DIM}│${RESET} "
STATUS+="${GREEN}\$${COST}${RESET}"

if [ -n "$GIT_BRANCH" ]; then
    STATUS+=" ${DIM}│${RESET} "
    STATUS+="${MAGENTA}${GIT_BRANCH}${RESET}"
fi

STATUS+=" ${DIM}│${RESET} "
STATUS+="${YELLOW}↓${TOKENS_IN_FMT} ↑${TOKENS_OUT_FMT}${RESET}"

echo -e "$STATUS"
