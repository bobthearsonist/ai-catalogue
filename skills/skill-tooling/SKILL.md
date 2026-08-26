---
name: skill-tooling
description: >-
  Universal AI skill authoring companion for folder structure, SKILL.md layout,
  trigger metadata, validation, and release-path classification. Always load
  alongside skill-creator when creating, editing, reviewing, moving, packaging,
  registering, syncing, or troubleshooting any skill. Distinguishes local
  discovery sync, source-repository publication, organization bundles, and
  standalone skill exports, then routes to ai-repo-management or the
  repository-specific publishing workflow.
---

# Skill Tooling

Structure, validate, and route skill changes to the correct delivery mechanism.

## Skill File Layout

Every skill is a folder containing at minimum a `SKILL.md`:

```
skills/<name>/
├── SKILL.md              # Required — YAML frontmatter + instructions
└── references/           # Optional — heavy docs loaded on demand
└── scripts/              # Optional — executable tools
└── assets/               # Optional — templates, icons, etc.
```

### SKILL.md Frontmatter

Required fields:

```yaml
---
name: skill-name
description: >-
  When to trigger and what it does. This is the primary matching mechanism.
  Be slightly pushy — lean toward activating when relevant.
---
```

Optional fields: `license`, `allowed-tools`, and `metadata`.

### SKILL.md Body

The body is markdown instructions that get loaded when the skill triggers. Keep it focused — if it grows past ~500 lines, split heavy reference material into `references/` files and point to them.

## Route Every Change

1. **Find the canonical source repository.** Never edit a synced client copy or
   a generated plugin copy.
2. **Author and validate the skill.** Use `skill-creator` for content and
   validation; use `skill-design` when scope or trigger boundaries are unclear.
3. **Classify delivery.** Determine which channels the request actually needs.
4. **Load the owner.** Use `ai-repo-management` for shared registration and
   local client discovery. Use repository instructions and a
   repository-specific publishing skill for release artifacts.
5. **Verify the requested channels.** Do not declare success because one channel
   completed while another required channel remains unpublished.

## Delivery Channels

| Channel | Purpose | Owner |
|---|---|---|
| Local discovery sync | Make source skills visible to local clients | `ai-repo-management` |
| Source-repository publication | Build and publish repo-specific artifacts | Repository publishing workflow |
| Organization bundle | Provision skills through an admin-controlled channel | Repository or CI workflow |
| Standalone skill package | Produce a portable artifact for direct sharing | `skill-creator`, only when requested |

Local sync is not publication. A marketplace plugin is not an organization
bundle. A standalone package is not automatically required by either one.

## Validation

- Validate `SKILL.md` with the `skill-creator` tooling.
- Confirm the canonical source and any requested supporting files are present.
- Follow repository instructions for generated artifacts and clean-build checks.
- For newly registered skills, load `ai-repo-management` and confirm client
  discovery separately.

## Troubleshooting

| Problem | Fix |
|---------|-----|
| Skill content is wrong | Fix and validate the canonical source |
| Skill is not visible locally | Load `ai-repo-management` and inspect registration/sync |
| Published artifact is stale | Load the source repository's publishing workflow |
| Unsure whether to package | Package only when the requested delivery channel needs it |
