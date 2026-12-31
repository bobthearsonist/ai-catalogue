---
name: obsidian-links
description: >-
  Format every Obsidian note, canvas, base or vault file mentioned in chat as a
  clickable link: one short file link in a terminal, elsewhere an obsidian://open
  link plus an https link that opens it on a phone. Load whenever citing,
  summarizing, creating, editing, opening or linking to an Obsidian note, daily log,
  session summary, project hub, search result from a vault, or vault path in chat,
  and never output raw paths or [[wikilinks]] there.
---

# Obsidian Links

In chat, link every Obsidian vault item, with a readable label without `.md` (or `Title — Heading`). Keep `[[wikilinks]]` for *inside* notes only. Resolve the vault first, then pick the form by where the user reads the reply:

| Where | Form |
| --- | --- |
| **A terminal**, such as Claude Code started from a shell | `[Label](file:///<vault folder>/<path>.md)`: one link and nothing after it |
| **Anywhere else**, such as Claude Desktop, claude.ai or the Claude iOS app | `[Label](obsidian://open?vault=<vault>&file=<path>) · [📱](https://bobthearsonist.github.io/obsidian-open/#vault=<vault>&file=<path>)`, with the same encoded query in both links |

What the user says about where they read comes first. If nothing tells you, `$CLAUDE_CODE_ENTRYPOINT` is `cli` when Claude Code runs in a terminal. If you still don't know, use the second form.

## Vault & Path (`~/ai/local.yaml`, `obsidian:`)

- **Vault**: explicit vault in request → `contexts.<name>.vault` → `default_vault` → basename of `vault_path`. If none, stop and ask — emit no link and never guess.
- **Vault folder**: `<vault_path>/<vault>` when the config has a `default_vault`; without one, `vault_path` is itself the only vault it knows.
- **Absolute path**: strip vault root, convert `\` to `/`, use vault folder basename as `vault`.

## In a terminal

Terminals such as Windows Terminal and the one in VS Code don't open `obsidian://` links, and a terminal without link support prints every URL in full. One `file:` link stays short and opens.

- Write the folder with forward slashes: `file:///C:/…` on Windows, `file:///home/…` elsewhere.
- A `file:` link can't jump to a heading or block. Put the heading in the label and leave it out of the URL.
- If you don't know the vault's folder, give the `obsidian://` link alone. Never guess a folder.
- The link opens in the computer's default app for `.md`, which may not be Obsidian. If the user wants Obsidian itself, give the `obsidian://` link alone.

## On a phone

The Claude iOS app opens only `https` links, so the `📱` link is the one that works there: its static page hands everything after `#` to `obsidian://open` on the device. Keep the query after `#`, never `?`: browsers never send the fragment, so the page's host never sees the note.

## Percent-Encoding

- Encode spaces as `%20` (never `+`) and `()[]&+?%#^` as `%28 %29 %5B %5D %26 %2B %3F %25 %23 %5E`.
- **`obsidian://` and `📱` links** (`vault` and `file`): also encode every `/` as `%2F` (no leading `/`). Omit `.md`; keep non-Markdown extensions (`.canvas`, `.base`, `.pdf`). Append `#Heading` or `#^block` to `file` before encoding.
- **`file:` links**: keep `/`, the drive's `:` and every extension, `.md` too.

Examples:

- Terminal: `[Spec (v1) — Overview](file:///C:/Users/Demo/Obsidian/My%20Vault/Notes/Spec%20%28v1%29.md)`
- Elsewhere: `[Spec (v1) — Overview](obsidian://open?vault=My%20Vault&file=Notes%2FSpec%20%28v1%29%23Overview) · [📱](https://bobthearsonist.github.io/obsidian-open/#vault=My%20Vault&file=Notes%2FSpec%20%28v1%29%23Overview)`
- Elsewhere: `[Flow.canvas](obsidian://open?vault=My%20Vault&file=Maps%2FFlow.canvas) · [📱](https://bobthearsonist.github.io/obsidian-open/#vault=My%20Vault&file=Maps%2FFlow.canvas)`
