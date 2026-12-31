---
name: qdrant-indexer
description: Run and configure the Qdrant repository and Obsidian indexers from ai-infrastructure, which feed semantic search. Use when adding or removing an indexed repository, changing which collection a vault folder goes to, indexing again, setting the indexers up on another machine or GPU, or when the index is known to be stale or to lack data. To search, or after an empty search, use qdrant-search.
---

# Qdrant Indexer

The code and its documentation are in
[ai-infrastructure](https://github.com/bobthearsonist/ai-infrastructure), `mcps/qdrant-mcp/`. Read
its `README.md` before changing setup, embedding hardware, MCP servers or watchers.

## Where to edit

What a machine indexes is private, so git ignores those files. They are next to their `*.example`
files in `mcps/qdrant-mcp/`, unless `mcps/qdrant-mcp/.env` names another place:
`QDRANT_CONFIG_DIR` for the folder with the YAML files, `QDRANT_MCP_CONFIG` for `servers.json`. The
mounts in `docker inspect <container>` show the files in use without opening `.env`.

| Change | File |
|---|---|
| Vault folder to collection routing | `indexer.yaml` |
| Repositories in code search | `repos-public.yaml` or `repos-work.yaml` |
| MCP servers over the collections | `servers.json` |
| Code, compose files, examples, docs | ai-infrastructure `mcps/qdrant-mcp/` |

ai-infrastructure is public: never put employer, vault, folder or private repository names in it.

## Collections

The README's table lists them all, each with the MCP server that searches it. `notes-personal` is
searched through `qdrant-notes-personal`, but a server's name doesn't always give the collection:
the code collections have a suffix that their servers lack. `COLLECTION_NAME` in `servers.json`
decides.

- `notes-work` holds the vault folders that `indexer.yaml` routes to it, and `notes-personal` holds
  every other note.
- `repos-work.yaml` and `repos-public.yaml` each fill a code collection of their own.

A machine can have only some of them. Check live names with
`curl -s http://localhost:6333/collections`.

## Run

From `mcps/qdrant-mcp/indexer/`, always through `run.sh`:

```bash
./run.sh obsidian
REPOS_CONFIG=repos-public.yaml ./run.sh repos
```

- `run.sh repos` indexes the **work** repositories unless `REPOS_CONFIG` says otherwise. Always set
  it on a machine without work repositories.
- Never run a bare `docker compose up -d`: it also starts watchers that this machine has no config
  for. Name the services.
- Runs are incremental, and the watchers start them on their own: within a couple of minutes for
  notes, about 15 for code. Add `--dry-run` to preview.
- After changing vault routing, run `./run.sh obsidian`. It moves the affected notes between
  collections; `--force` is not needed.
- After adding a repository, run the indexer for it, then restart that watcher, which reads its
  repository list only at startup. After changing `servers.json`, restart `qdrant-mcp` and
  then what follows it in the README's recovery order.
- Removing a repository from the config keeps its points. Delete them from the collection by
  `metadata.repo`, with the user's OK.
- Ask before using `--force`: it embeds everything again, which can take hours for code on a CPU.
- `INDEXER_ACCEL=cpu|nvidia|intel` in `mcps/qdrant-mcp/.env` sets what a machine embeds on. It has no
  default; if compose reports it missing, ask the user which to use, and let them edit that file.

Restarting or recreating these containers affects every session on the machine. If the
`resource-coordination` skill is installed, load it and claim `qdrant-mcp:` first.

## Stale results

Each watcher can freeze on its own while the others look healthy, so check the one behind the
collection concerned. `lockfile present` in its log is normal while a run is in progress. Follow the
README's section on frozen lanes to tell a stale lock from a live one before removing it.
