---
name: qdrant-search
description: >-
  Use before answering requests to find similar code, search meeting notes or
  past decisions, choose a Qdrant tool or collection, or decide what to try after
  an empty vector search. Use for dry-run search plans too, even when no services
  or files may be inspected. To fix an index that is stale or lacks data, follow
  the indexer's own documentation. Not for vector math or general Qdrant concepts.
---

# Qdrant RAG Search

**Route by corpus and scope.** Use the available MCP tool descriptions or the
deployment's Qdrant routing inventory to match the source and scope the user
asked for. Use the published tool and collection names as-is. For implementation
and rationale, search code and notes separately, with a natural-language query
for each.

For a dry run, use the inventory supplied by the user or already in context.
Read a supplied inventory file only if permitted. Do not probe services or
unrelated files to write a plan. If the mapping is unavailable, name the corpus
you would search and say which identifier you cannot confirm; don't guess.

Skill registration is not Qdrant routing. Use the deployment's routing config
to map tools to collections and `GET /collections` on its Qdrant API to check
which collections exist. Neither a collections list nor a skill registry tells
you which tool serves a corpus.

For actual semantic exploration, search the relevant collection before broad
grep. A miss is not proof the source is absent: search the checkout or notes
directly and check the relevant indexer's logs or last successful refresh if
you suspect stale results.
