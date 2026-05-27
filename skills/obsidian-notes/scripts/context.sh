#!/usr/bin/env bash
# List or look up Obsidian contexts defined in ~/ai/local.yaml.
#
# Schema (under `obsidian.contexts`):
#   contexts:
#     <name>:
#       daily_folder: <vault-relative path>
#       ai_session_folders:
#         - <vault-relative path>
#         - ...
#
# Usage:
#   context.sh                  # list context keys, one per line
#   context.sh <name>           # TSV: <field>\t<value> for that context
#                               # (ai_session_folders is repeated per entry)
#   context.sh --help
#
# Exit codes:
#   0  success
#   1  config file missing
#   2  obsidian.contexts missing or empty
#   3  named context not found
#
# Designed for skill-driven enumeration: no args = a list the agent can
# show the user; <name> = machine-parseable folder data for that context.

set -euo pipefail

CONFIG="${AI_LOCAL_YAML:-$HOME/ai/local.yaml}"

die() { echo "context.sh: $1" >&2; exit "$2"; }

case "${1:-}" in
  -h|--help)
    sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
esac

[[ -f "$CONFIG" ]] || die "config not found: $CONFIG" 1

keys="$(yq e '.obsidian.contexts | keys | .[]' "$CONFIG" 2>/dev/null || true)"
[[ -n "$keys" ]] || die "no contexts defined under obsidian.contexts in $CONFIG" 2

if [[ $# -eq 0 ]]; then
  printf '%s\n' "$keys"
  exit 0
fi

name="$1"
grep -qxF "$name" <<<"$keys" || die "context '$name' not found (have: $(tr '\n' ' ' <<<"$keys"))" 3

daily="$(yq e ".obsidian.contexts.\"$name\".daily_folder // \"\"" "$CONFIG")"
[[ -n "$daily" && "$daily" != "null" ]] && printf 'daily_folder\t%s\n' "$daily"

yq e ".obsidian.contexts.\"$name\".ai_session_folders[]?" "$CONFIG" 2>/dev/null \
  | while IFS= read -r folder; do
      [[ -n "$folder" ]] && printf 'ai_session_folders\t%s\n' "$folder"
    done
