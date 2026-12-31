#!/bin/bash
# Keeps a copy of the scripts at a path that survives plugin updates, and says so when nothing
# feeds the gate: a gate without readings looks just like one with room to spare.
[ -n "${COPILOT_PLUGIN_ROOT:-}" ] && exit 0

CONFIG="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
DIR="$CONFIG/usage-gate"

mkdir -p "$DIR"
for source in "${BASH_SOURCE[0]%/*}"/../scripts/*; do
  copy="$DIR/${source##*/}"
  cmp -s "$source" "$copy" || { cp "$source" "$copy.$$" && mv -f "$copy.$$" "$copy"; }
done

grep -q 'usage-gate/statusline.sh' "$CONFIG/settings.json" 2>/dev/null && exit 0
# A status line script of the user's own can call ours, so a current reading also counts.
RESET_7D=0
[ -r "$DIR/state" ] && read -r _ _ _ RESET_7D _ < "$DIR/state"
[ "${RESET_7D:-0}" -gt "$(date +%s)" ] 2>/dev/null && exit 0
printf '{"systemMessage":"usage-gate is installed but gets no usage readings, so it will not stop anything. Run /usage-gate:usage-gate to connect it to your status line."}\n'
