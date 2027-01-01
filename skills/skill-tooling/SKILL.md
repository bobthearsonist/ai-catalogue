---
name: skill-tooling
description: >-
  Structure, validate, package, register, and deliver AI agent skills. Use
  before answering questions or making changes involving SKILL.md directory
  layout, frontmatter name/description limits, canonical source vs synced
  copies, helper scripts in scripts/, standalone vs plugin packaging, symlink
  shadowing or double-loading, local discovery sync, or publishing skills.
---

# Skill Tooling

Structure, validate, package, register, and deliver skills from their canonical
source.

## Lay out and validate frontmatter

Place each skill in its own `<name>/SKILL.md` directory (at the repo's
configured skill root, e.g., `skills/<name>/SKILL.md`) with optional
`references/`, `scripts/`, and `assets/` siblings.

- `name`: 1–64 lowercase letters, digits, and single hyphens (no leading,
  trailing, or consecutive hyphens); must match the folder name.
- `description`: 1–1024 characters (cross-client cap). Put every trigger and
  exclusion in the first 500, because some clients cut off the rest.
- Optional YAML keys: supported fields only (`license`, `allowed-tools`,
  `metadata`).

## Author in the canonical source

- Edit only the canonical source repository; never edit synced client
  directories (e.g., `.claude/skills/`) or generated plugin copies.
- Trace supporting files from the canonical source and re-sync after edits.

## Choose portable scripts

- Write `scripts/` helpers in cross-platform Python by default; use bash/POSIX
  sh only where POSIX shells are guaranteed.
- Avoid `.ps1`/`.psm1` unless the skill is strictly Windows-only.
- Validate required runtimes and env vars up front and fail fast with an
  actionable message.

## Package independently

- Package reusable skills independently so consumers can install them directly
  without pulling in an unrelated workflow plugin.
- Bundle a skill in a plugin only when that plugin owns it and direct
  installation remains available.
- Treat standalone packages, plugin packages, and organization bundles as
  separate delivery decisions.

## Prevent double-loading and shadowing

- Register each skill per client via either source-directory registration or
  plugin installation—never both in the same client.
- For source-synced client paths, require canonical links (symlinks or
  junctions). Before removing a shadowing physical copy, confirm the path is a
  source-sync target (not a plugin-managed snapshot), diff it against the
  canonical source, and port or preserve any unique local edits first. Leave
  plugin-managed snapshots to the plugin manager.
- Verify discovery in a fresh process or session after registration changes.

## Route and verify delivery

| Channel | Owner |
|---|---|
| Local discovery sync | Active repo's local sync adapter (e.g., `ai-repo-management` if installed) |
| Plugin / marketplace / repo publication | Source repo delivery workflow |
| Organization bundle | Repo or CI workflow |
| Standalone skill package | `skill-creator` when installed and requested |

Local sync establishes discovery only—never publication. Require explicit user
authorization for that action before outward publication or delivery. Done when:
1. YAML frontmatter parses cleanly, meets `name`/`description` caps, and passes
   the repo validator (or `skill-creator` if installed when none exists).
2. Actual plugin/registration topology is verified: one route per client,
   source-synced paths are canonical links, and a fresh process loads the
   intended copy.
3. Generated artifacts are clean-built (and committed if tracked) and every
   requested delivery channel is verified.
