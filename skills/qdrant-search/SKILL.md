---
name: qdrant-search
description: >-
  Use before answering requests for semantic or vector search of work code,
  examples in personal AI tooling repos, work meeting notes, past decisions,
  personal vault notes, Qdrant tool or collection names, or recovery from an
  empty vector search.
  Use for dry-run search plans too, even when no services or files may be
  inspected. Not for vector math or general Qdrant concepts.
---

# Qdrant RAG Search

For a plan or a routing question, **answer from this table**: give the concrete
tool, collection and, when requested, a ready-to-use natural-language query.
Do not inspect files, run commands or contact Qdrant just to write a plan.

| Search intent | MCP tool | Collection |
|---|---|---|
| Work-code implementations and similar examples | `query-builds` | `code-builds` |
| Examples in personal or public AI tooling repositories | `query-examples` | `code-examples` |
| Work meeting notes, decisions, prior sessions and rationale | `query-archives` | `archives` |
| Personal vault notes, if populated | `query-notes` | `personal` |

Use the equivalent client-prefixed name when calling the tool. If the user needs
both implementation and rationale, do a work-code search and a work-notes
search, each with a query describing what would count as a useful result.

**Do not open `local.yaml` for collection discovery.** Its `collections:` block
registers skills, not Qdrant collections. The tool-to-collection mapping is
`index-service`'s `mcps/qdrant-mcp/routing-inventory.json`. For live inventory, use
`GET /collections` on the configured Qdrant API (local default:
`https://qdrant.example/collections`). If asked how to check, give the endpoint
without querying it.

For actual semantic exploration, search the appropriate collection before broad
grep. An empty, stale or unavailable index is not evidence that the code is
missing. Search the checkout directly with `rg` or `git grep`; if known work
code is missing from results, check `index-watcher` logs for a completed
reindex. For an unavailable notes index, fall back to searching the notes.
