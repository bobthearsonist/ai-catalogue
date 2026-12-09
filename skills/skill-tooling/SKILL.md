---
name: skill-tooling
description: >-
  Use when creating or editing SKILL.md; validating frontmatter name or
  description limits; choosing a canonical source instead of synced copies;
  selecting languages for scripts/; packaging reusable skills as plugins or
  standalone artifacts; diagnosing symlink shadowing or double-loading;
  configuring local discovery sync; or publishing skill packages. Use this
  skill to structure, validate, package, register, and deliver AI skills.
---

# Skill Tooling

Structure, validate, package, and deliver skill changes through the requested
channels.

## Lay Out the Skill

Keep each skill in `skills/<name>/` with:

```text
SKILL.md        # Required: YAML frontmatter and instructions
references/     # Optional: material loaded only when needed
scripts/        # Optional: executable helpers
assets/         # Optional: templates, icons, or other resources
```

Write lean, imperative runtime instructions. Move heavy detail into directly
linked `references/` only when the extra material is needed on demand.

## Validate Frontmatter

Require valid YAML frontmatter:

```yaml
---
name: skill-name
description: >-
  Trigger situations first, followed by what the skill does.
---
```

- Keep `name` to 1-64 lowercase letters, digits, and hyphens; disallow leading,
  trailing, or consecutive hyphens; match the containing folder exactly.
- Keep `description` to 1-1024 characters, including for existing skills.
  Treat 1024 as the Copilot cap. Put trigger situations first because clients
  may shorten listings.
- Keep optional fields limited to supported keys such as `license`,
  `allowed-tools`, and `metadata`.

## Choose Portable Scripts

- Default bundled `scripts/` helpers to cross-platform Python or bash.
- Do not add `.ps1` or `.psm1` files unless the skill is strictly Windows-only.
- State and enforce any runtime assumptions required by a bundled helper.

## Author in the Canonical Source

1. Find and edit the canonical source repository.
2. Never edit a synced client directory or generated plugin copy.
3. Use `skill-creator` to author and validate content; load `skill-design` when
   scope or trigger boundaries are unclear.
4. Trace supporting files from the canonical source before treating a skill as
   complete.

## Package Independently

- Package reusable skills independently so consumers can install them without
  pulling in an unrelated workflow plugin.
- Bundle a skill inside a plugin only when that plugin is its intended owner
  and consumers do not lose direct installation access.
- Keep standalone packaging, plugin packaging, and organization bundles as
  separate delivery decisions.

## Prevent Double-Loading and Shadowing

- Register each skill in a given client through either source-directory
  registration or plugin installation — never enable both routes for the same
  skill in the same client.
- For source-directory synced client paths, require canonical symlinks and
  remove physical copies that can shadow the symlink or mask edits to the
  source. Leave plugin-managed snapshots to the plugin manager.
- Re-run discovery in a fresh process or session before claiming the skill is
  installed correctly.
- Fix content in the canonical source, then re-sync; do not repair generated or
  client copies in place.

## Route Delivery

| Channel | Use | Owner |
|---|---|---|
| Local discovery sync | Make source skills visible to local clients | `ai-repo-management` |
| Plugin or marketplace | Distribute an intentional plugin-owned package | Repository delivery workflow |
| Repository publication | Build and publish source-repository artifacts | Repository publishing workflow |
| Organization bundle | Provision through an admin-controlled channel | Repository or CI workflow |
| Standalone skill package | Install a reusable skill directly | `skill-creator` when requested |

Treat local sync as distinct from publication, and do not infer one package
type merely because another is used.

## Verify Before Shipping

1. Confirm the actual plugin, marketplace, and delivery topology.
2. Parse the YAML frontmatter and re-check the `name` and `description` limits.
3. Validate the skill and any scripts with the repository's tooling.
4. Verify only the requested registration route is active, synced paths are
   canonical symlinks, and a fresh process discovers the intended copy.
5. Clean-build required generated artifacts and commit them when the repository
   tracks them.
6. Verify every requested delivery channel; do not declare done when any
   required publication remains stale or unpublished.

## Troubleshoot

| Symptom | Fix |
|---|---|
| Content is wrong | Edit and validate the canonical source |
| Local discovery is wrong | Load `ai-repo-management` and inspect sync and symlinks |
| Published artifacts are stale | Run the repository publishing workflow |
| A skill appears twice or ignores edits | Remove one registration route and any shadowing physical copy, then test in a fresh process |
| Packaging is unclear | Classify the requested delivery channels before building artifacts |
