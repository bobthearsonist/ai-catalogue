#!/bin/bash
# Status line command that records the account's usage limits for the usage gate. Claude Code
# gives them only to the status line, so a hook can't read them itself.
#
# It then shows your own status line, if its command is in my-statusline.sh next to the state
# file, or a short one with the two limits.

IFS= read -rd '' input || :
CONFIG="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
DIR="$CONFIG/usage-gate"
STATE="$DIR/state"

read_field() { # $1=window $2=field -> VALUE, without decimals
  local window='"'$1'"[[:space:]]*:[[:space:]]*\{([^}]*)\}' field='"'$2'"[[:space:]]*:[[:space:]]*([0-9]+)'
  VALUE=0
  if [[ $input =~ $window ]] && [[ ${BASH_REMATCH[1]} =~ $field ]]; then VALUE=${BASH_REMATCH[1]}; fi
}
read_field five_hour used_percentage; PCT_5H=$VALUE
read_field five_hour resets_at;       RESET_5H=$VALUE
read_field seven_day used_percentage; PCT_7D=$VALUE
read_field seven_day resets_at;       RESET_7D=$VALUE

# Every open session writes the one state file, and an idle session holds an old reading. So the
# later reset wins, and until that reset the higher percentage wins, because usage only climbs.
merge() { # $1=percent $2=reset time $3=recorded percent $4=recorded reset time -> PCT RESET
  PCT=$1; RESET=$2
  # The gate ignores a damaged reading by the same rule, so don't keep one.
  case "$3" in ''|*[!0123456789]*|????*) return ;; esac
  case "$4" in ''|0?*|*[!0123456789]*|???????????*) return ;; esac
  if [ "$4" -gt "$2" ] || { [ "$4" -eq "$2" ] && [ "$3" -gt "$1" ]; }; then PCT=$3; RESET=$4; fi
}

if [ "$RESET_5H" -gt 0 ] || [ "$RESET_7D" -gt 0 ]; then
  # Limits belong to an organization, so a switch to another one starts over.
  account_file="$HOME/.claude.json"
  [ -n "${CLAUDE_CONFIG_DIR:-}" ] && account_file="$CLAUDE_CONFIG_DIR/.claude.json"
  account=$(sed -n '/"oauthAccount"/,/}/s/.*"organizationUuid" *: *"\([^"]*\)".*/\1/p' "$account_file" 2>/dev/null)
  account=${account:-none}

  old_5h=""; old_r5h=""; old_7d=""; old_r7d=""; old_account=""
  [ -r "$STATE" ] && read -r old_5h old_r5h old_7d old_r7d old_account < "$STATE"
  if [ "$old_account" != "$account" ]; then old_r5h=""; old_r7d=""; fi
  merge "$PCT_5H" "$RESET_5H" "$old_5h" "$old_r5h"; line="$PCT $RESET"
  merge "$PCT_7D" "$RESET_7D" "$old_7d" "$old_r7d"; line="$line $PCT $RESET $account"

  if [ "$line" != "$old_5h $old_r5h $old_7d $old_r7d $old_account" ]; then
    # Renamed into place, so that the gate never reads a half-written file.
    mkdir -p "$DIR" && printf '%s\n' "$line" > "$STATE.$$" && mv -f "$STATE.$$" "$STATE"
  fi
fi

if [ -f "$DIR/my-statusline.sh" ]; then
  printf '%s' "$input" | bash "$DIR/my-statusline.sh"
elif [ "$RESET_5H" -gt 0 ] || [ "$RESET_7D" -gt 0 ]; then
  printf '5h %s%% | week %s%%\n' "$PCT_5H" "$PCT_7D"
fi
