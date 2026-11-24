---
name: skill-tooling
description: >-
  Structure and validate AI skills and route their delivery. Use when creating
  or editing SKILL.md, arranging skill resources, validating metadata,
  registering or syncing skills, packaging them, or choosing between local
  discovery and repository publication.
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

Limits from the [Agent Skills specification](https://agentskills.io/specification).
Clients may reject or truncate a skill that breaks them:

- `name`: 1-64 characters of lowercase letters, digits and hyphens, with no
  leading, trailing or consecutive hyphens, and identical to the skill's folder
  name.
- `description`: 1-1024 characters. Put the trigger conditions first, because
  client skill listings may shorten it further.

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
- Check `name` and `description` against the frontmatter limits, including on
  an existing skill you edit; do not rely on a validator to catch them.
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
