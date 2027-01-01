---
name: live-deploy
description: >-
  Get a merged change into the docker compose or launchd services that run from a
  checkout on this machine. Use before answering or acting when a pull request was
  merged to a repository that such services run from, when asked to take main, pull
  or redeploy a local stack, when that checkout can't be updated because of
  uncommitted changes, or when a service still shows the old version or config after
  a merge or a `docker compose up`. Not for stacks with their own deploy tool.
---

# Live deploy

Some repositories have a **live checkout**: running compose projects and launchd
agents load files straight from its main working tree. A merge reaches them only
when that checkout has `main` and the changed stacks are redeployed.

The session that merges also deploys. The user's go-ahead to merge covers it, so do
not ask again, except where another rule needs the user's OK.

## 1. Decide whether there is anything to deploy

- Confirm the pull request is `MERGED`. `gh pr merge` can fail after merging
  (local branch cleanup) and, with `--auto`, return before merging. If it is
  only queued, watch it, or tell the user the deploy is still outstanding.
- `docker compose ls` shows the folder each running project loads from. For
  launchd bridges, look for a `*.plist.template` in the changed folder.
- Stop here if nothing running loads from the repository, or if the merge only
  changed docs, examples or other files no service reads.

## 2. Update the live checkout

Work in the repository's main working tree, not your worktree.

1. Note the current commit, fetch, and list what `HEAD..origin/main` changes.
   Other merges may be waiting too; deploy those stacks as well. Read
   `plans/` on `origin/main` too, and if a plan asks something of this machine,
   follow it in the order it gives (`machine-rollout`).
2. `git merge --ff-only origin/main`. Git refuses rather than overwrite
   uncommitted edits, and leaves unrelated ones alone.
3. If it refuses, stop and tell the user which files block it. The edits usually
   belong to another session. Never stash, reset, discard or commit them, and
   never copy single files in with `git restore --source`: that leaves the
   checkout on neither version.

## 3. Redeploy each changed stack

If the `resource-coordination` skill is installed, load it first. Claim the stack's
key, give the heads-up it asks for on always-on services, and include the MCP
gateway in the claim if you will have to restart it.

- Skip a stack that has uncommitted edits in its folder, and report it:
  deploying would ship someone's unfinished work.
- Do not start a stack that was not running.

1. **Compose:** run `docker compose up -d --build` with exactly the files
   `docker compose ls` lists for that project. If one is a temporary override
   outside the repository, ask its owner or the user before dropping it.
   **launchd:** use the folder's `manage.sh`, or its README. A changed plist
   template must be rendered and loaded again; a plain restart keeps the old one.
2. **Restart what `up` misses.** `up` ignores changed contents of mounted files.
   Restart a service when it reads the file only at startup, or mounts it as a
   single file: git replaces the file, so the container keeps the old one and
   hot reload stops working.
3. **Restart an MCP gateway** only if the README of a stack that you redeployed asks
   for it, once and last. Some servers need it and others reconnect on their own, and
   a gateway restart cuts every client off from all its servers. If the README says
   nothing, let the check in step 4 decide.

A change to a file shared through compose `include` affects every stack that
includes it.

## 4. Check and report

Prove each stack with a real request, such as an MCP tool call; a running
container is not enough. Release the claims and send the all-clear. Tell the user
what was deployed, and name anything merged but not live, with the reason.
