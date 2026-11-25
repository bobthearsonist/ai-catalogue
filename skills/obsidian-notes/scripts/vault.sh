#!/usr/bin/env bash
# List or resolve Obsidian vaults defined by ~/ai/local.yaml.
#
# Schema (under `obsidian`):
#   vault_path: <root folder that holds every vault>
#   default_vault: <vault folder name under vault_path>
#
# Every vault is a folder directly under vault_path that contains `.obsidian/`.
# Legacy single-vault configs (no default_vault) treat vault_path itself as the
# only vault, so older machines keep working until their local.yaml is updated.
#
# Usage:
#   vault.sh                # TSV: <name>\t<absolute path>\t<default|-> per vault
#   vault.sh <name>         # absolute path of that vault
#   vault.sh --default      # absolute path of the default vault
#   vault.sh --root         # absolute path of vault_path
#   vault.sh --help
#
# Exit codes:
#   0  success
#   1  config file missing
#   2  obsidian.vault_path missing, or root does not exist
#   3  named vault not found

set -euo pipefail

CONFIG="${AI_LOCAL_YAML:-$HOME/ai/local.yaml}"

die() { echo "vault.sh: $1" >&2; exit "$2"; }

case "${1:-}" in
  -h|--help)
    sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
esac

[[ -f "$CONFIG" ]] || die "config not found: $CONFIG" 1

field() { local v; v="$(yq e ".obsidian.$1 // \"\"" "$CONFIG")"; [[ "$v" == "null" ]] && v=""; printf '%s' "$v"; }

root="$(field vault_path)"
[[ -n "$root" ]] || die "obsidian.vault_path not set in $CONFIG" 2
root="${root/#\~/$HOME}"
[[ -d "$root" ]] || die "vault root does not exist: $root" 2
default="$(field default_vault)"

# Legacy: no default_vault means vault_path is the vault itself.
if [[ -z "$default" ]]; then
  case "${1:-}" in
    "")               printf '%s\t%s\tdefault\n' "$(basename "$root")" "$root" ;;
    --root|--default) printf '%s\n' "$root" ;;
    *)                [[ "$1" == "$(basename "$root")" ]] || die "vault '$1' not found (single-vault config: $root)" 3
                      printf '%s\n' "$root" ;;
  esac
  exit 0
fi

list() {
  local d
  for d in "$root"/*/; do
    d="${d%/}"
    if [[ -d "$d/.obsidian" ]]; then printf '%s\n' "$(basename "$d")"; fi
  done
}

case "${1:-}" in
  "")
    list | while IFS= read -r name; do
      printf '%s\t%s\t%s\n' "$name" "$root/$name" "$([[ "$name" == "$default" ]] && echo default || echo -)"
    done
    ;;
  --root)    printf '%s\n' "$root" ;;
  --default) [[ -d "$root/$default" ]] || die "default_vault '$default' not found under $root" 3
             printf '%s\n' "$root/$default" ;;
  *)         [[ -d "$root/$1/.obsidian" ]] || die "vault '$1' not found under $root (have: $(list | tr '\n' ' '))" 3
             printf '%s\n' "$root/$1" ;;
esac
