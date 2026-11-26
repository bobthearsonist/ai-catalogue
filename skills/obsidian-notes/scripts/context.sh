#!/usr/bin/env bash
# List or look up Obsidian contexts defined in ~/ai/local.yaml.
#
# Schema (under `obsidian.contexts`):
#   contexts:
#     <name>:
#       vault: <vault folder under obsidian.vault_path>   # optional, defaults to
#                                                         # obsidian.default_vault
#       daily_folder: <vault-relative path>
#       ai_session_folders:
#         - <vault-relative path>
#         - ...
#       hubs:                      # optional project hub conventions
#         folder: <vault-relative path>
#         type: <frontmatter type value that marks a hub>
#         template: <headless Templater template path>      # optional
#         args_global: <window property the template reads>
#         work_item_field: <field>                          # optional
#         status_field: <field>
#         statuses: [<value>, ...]                          # first is the default
#
# Usage:
#   context.sh                  # list context keys, one per line
#   context.sh <name>           # TSV: <field>\t<value> for that context
#                               # vault_dir (absolute) comes first; folders are
#                               # relative to it; ai_session_folders repeats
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

# Resolve this context's vault: contexts.<name>.vault, else default_vault,
# else (legacy single-vault config) vault_path itself. See vault.sh.
vault="$(yq e ".obsidian.contexts.\"$name\".vault // \"\"" "$CONFIG")"
[[ "$vault" == "null" ]] && vault=""
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if [[ -n "$vault" ]]; then
  vault_dir="$("$here/vault.sh" "$vault")" || exit $?
else
  vault_dir="$("$here/vault.sh" --default)" || exit $?
fi
printf 'vault_dir\t%s\n' "$vault_dir"

daily="$(yq e ".obsidian.contexts.\"$name\".daily_folder // \"\"" "$CONFIG")"
[[ -n "$daily" && "$daily" != "null" ]] && printf 'daily_folder\t%s\n' "$daily"

yq e ".obsidian.contexts.\"$name\".ai_session_folders[]?" "$CONFIG" 2>/dev/null \
  | while IFS= read -r folder; do
      [[ -n "$folder" ]] && printf 'ai_session_folders\t%s\n' "$folder"
    done

# Optional hub conventions: one hubs.<key> line per scalar, one per status.
for key in folder type template args_global work_item_field status_field; do
  value="$(yq e ".obsidian.contexts.\"$name\".hubs.$key // \"\"" "$CONFIG")"
  if [[ -n "$value" && "$value" != "null" ]]; then
    printf 'hubs.%s\t%s\n' "$key" "$value"
  fi
done
yq e ".obsidian.contexts.\"$name\".hubs.statuses[]?" "$CONFIG" 2>/dev/null \
  | while IFS= read -r status; do
      if [[ -n "$status" ]]; then
        printf 'hubs.statuses\t%s\n' "$status"
      fi
    done
exit 0
