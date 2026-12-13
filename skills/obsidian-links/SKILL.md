---
name: obsidian-links
description: >-
  Format every Obsidian note, canvas, base, or vault file mentioned in chat as
  a clickable obsidian://open Markdown link plus an https phone link that
  opens it from the Claude iOS app. Always load whenever citing,
  summarizing, creating, editing, opening, or linking to any Obsidian note,
  daily log, session summary, project hub, Qdrant notes-work hit, or vault
  path in chat — never output raw paths or [[wikilinks]] in chat.
---

# Obsidian Links

In chat, link every Obsidian vault item as `[Label](obsidian://open?vault=<vault>&file=<path>) · [📱](https://bobthearsonist.github.io/obsidian-open/#vault=<vault>&file=<path>)` with a readable label without `.md` (or `Title — Heading`) and the same encoded query in both links. Keep `[[wikilinks]]` for *inside* notes only.

The Claude iOS app opens only `https` links, so the `📱` link is the one that works there: its static page hands everything after `#` to `obsidian://open` on the device. Keep the query after `#`, never `?`: browsers never send the fragment, so the page's host never sees the note.

## Vault & Path (`~/ai/local.yaml`, `obsidian:`)

- **Vault**: explicit vault in request → `contexts.<name>.vault` → `default_vault` → basename of `vault_path`. If none, stop and ask — emit no link and never guess.
- **Absolute path**: strip vault root, convert `\` to `/`, use vault folder basename as `vault`.

## Percent-Encoding (`vault` and `file`)

- Encode spaces as `%20` (never `+`), every `/` as `%2F` (no leading `/`), and `()[]&+?%#^` (`%28 %29 %5B %5D %26 %2B %3F %25 %23 %5E`).
- Omit `.md`; keep non-Markdown extensions (`.canvas`, `.base`, `.pdf`). Append `#Heading` or `#^block` to `file` before encoding.

Examples:

- `[Spec (v1) — Overview](obsidian://open?vault=My%20Vault&file=Notes%2FSpec%20%28v1%29%23Overview) · [📱](https://bobthearsonist.github.io/obsidian-open/#vault=My%20Vault&file=Notes%2FSpec%20%28v1%29%23Overview)`
- `[Flow.canvas](obsidian://open?vault=My%20Vault&file=Maps%2FFlow.canvas) · [📱](https://bobthearsonist.github.io/obsidian-open/#vault=My%20Vault&file=Maps%2FFlow.canvas)`
