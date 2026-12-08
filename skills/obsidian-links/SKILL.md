---
name: obsidian-links
description: >-
  Format every Obsidian note, canvas, base, or vault file mentioned in chat as
  a clickable obsidian://open Markdown link. Use whenever citing, summarizing,
  searching, creating, editing, or referencing any Obsidian note, daily log,
  session summary, project hub, Qdrant notes-work hit, or vault path in chat —
  never output raw paths or unclickable [[wikilinks]] in chat.
---

# Obsidian Links in Chat

Link every Obsidian vault item mentioned in chat as:

`[Label](obsidian://open?vault=<vault>&file=<path>)`

Use `[[wikilinks]]` only *inside* Obsidian notes (`obsidian-markdown`, `obsidian-notes`); in chat, always use `obsidian://open` with a human-readable label (title or filename without `.md`, or `Title — Heading`).

## Resolve `vault` and `file`

Read `~/ai/local.yaml` (`obsidian:`): never hardcode a vault name or path.

- **Vault name**: explicit vault named in the request → `contexts.<name>.vault` → `default_vault` → basename of `vault_path` (single-vault configs).
- **Absolute path**: strip the vault root prefix, replace `\` with `/`, and use the vault folder basename as `vault`.
- **Missing config**: if neither the request nor `~/ai/local.yaml` names the vault, ask the user instead of guessing or falling back to `[[wikilinks]]`.

## Encoding

Percent-encode both `vault` and `file`:

- Spaces → `%20` (never `+`); `/` → `%2F` (no leading `/`).
- Encode `(` `%28`, `)` `%29`, `[` `%5B`, `]` `%5D`, `&` `%26`, `+` `%2B`, `?` `%3F`, `%` `%25`, `#` `%23`, `^` `%5E`.
- Omit `.md` on Markdown notes; keep extensions on other files (`.canvas`, `.base`, `.pdf`, images).
- Append `#Heading` or `#^block-id` to `file` *before* encoding so `#` becomes `%23`.

## Examples

- `[Spec (v1) — Overview](obsidian://open?vault=My%20Vault&file=Notes%2FSpec%20%28v1%29%23Overview)`
- `[Flow.canvas](obsidian://open?vault=My%20Vault&file=Maps%2FFlow.canvas)`
