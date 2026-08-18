---
name: qdrant-search
description: >-
  RAG semantic search across Qdrant collections for code and Obsidian content.
  Use when searching indexed repos, Obsidian notes, or project context before
  broad codebase exploration. Triggers on "search qdrant", "rag search",
  "search code", "search notes", "find in qdrant", "semantic search",
  "search work notes", "search personal notes".
---

# Qdrant RAG Search

Search Qdrant vector indexes before broad codebase exploration (grep/glob).

## Available tools and what they search

Verified against the live API and `mcps/qdrant-mcp/routing-inventory.json` on 2026-08-18.

| MCP tool | Collection | Contents |
|---|---|---|
| `query-builds_qdrant-find` | `code-builds` | example-company repo source (sample, platform, data-platform, integrations, api-service, ...) |
| `query-examples_qdrant-find` | `code-examples` | Personal/public repos (ai, index-service, opencode, ...) |
| `query-archives_qdrant-find` | `archives` | Obsidian `work-vault` -- captain's log, session/meeting/project notes |
| `query-notes_qdrant-find` | `personal` | Personal vault notes -- **empty on this machine (0 points)** |

Each server also exposes a sample `..._qdrant-store` tool.

> **Do NOT read `local-catalogue.yaml` to discover collections.** There is no `qdrant.collections` key.
> That file *does* have an unrelated top-level `collections:` key listing **skills** from the
> `private-content` repo — it has nothing to do with Qdrant, and reading it will send you to
> collections that do not exist.

To confirm what actually exists right now:

```bash
inspect the configured collections endpoint
```

The authoritative tool-to-collection mapping is
`local-repositories\index-service\mcps\qdrant-mcp\routing-inventory.json`.

Collections named `code`, `work`, `code-work`, and `code-public` may appear in the API listing or in
older docs. `code` and `work` do not exist; `code-work` / `code-public` are orphaned pre-migration
MiniLM indexes that nothing reads. Use the `__jina` collections via the tools above.

## Search Guidelines

- Use semantic natural language queries, not exact keyword matches
  - Good: "authentication middleware for REST API"
  - Bad: "auth"
- Search **before** broad grep/glob across unfamiliar code
- Combine results from multiple collections when context spans code and notes
- If a collection isn't available on this machine, fall back to grep/file search

## When to Search

| Situation | Tool |
|---|---|
| How a example-company feature or component works | `query-builds_qdrant-find` |
| A pattern in your own AI tooling / scripts | `query-examples_qdrant-find` |
| Architecture decisions, meeting or session context | `query-archives_qdrant-find` |
| Past work context or captain's log entries | `query-archives_qdrant-find` |
| Need both implementation and rationale | `query-builds` + `query-archives` |

## Freshness caveat

These are point-in-time indexes maintained by watcher containers, not live views. If a search
returns nothing for code you know exists, the index may be stale — check
`docker logs --tail 30 index-watcher` for a healthy `triggering reindex` / `reindex complete`
cycle, and fall back to grep rather than concluding the code isn't there.
