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

## Setup

Available collections are defined per-machine in `local-catalogue.yaml` under the `qdrant.collections` key. Read that file to discover which collections exist and what they contain.

## Search Guidelines

- Use semantic natural language queries, not exact keyword matches
  - Good: "authentication middleware for REST API"
  - Bad: "auth"
- Search **before** broad grep/glob across unfamiliar code
- Combine results from multiple collections when context spans code and notes
- If a collection isn't available on this machine, fall back to grep/file search

## When to Search

| Situation | Collection type |
|---|---|
| Looking for how a feature or component works | code |
| Need architecture decisions or meeting context | notes |
| User asks about a pattern you haven't seen yet | code |
| Looking for personal project notes or logs | notes |
| Need both implementation and rationale | code + notes |
