---
name: skill-tooling
description: >-
  Skill folder structure, file layout, registration in local.yaml and
  external-skills.yaml, and syncing with sync.sh. Use when creating skill
  files, registering a skill, choosing which repo a skill belongs in,
  troubleshooting skill loading, or understanding the symlink-based skill
  system. Triggers on "skill folder", "skill structure", "register skill",
  "sync skills", "local.yaml skills", "SKILL.md format", "skill file layout".
tags: [skills, tooling, structure, registration, sync]
---

# Skill Tooling

How skills are structured, where they live, and how they get registered and synced.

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

Optional fields: `tags`, `allowed-tools`, `context`, `agent`, `effort`.

### SKILL.md Body

The body is markdown instructions that get loaded when the skill triggers. Keep it focused — if it grows past ~500 lines, split heavy reference material into `references/` files and point to them.

## Where Skills Live

Skills live in source repos and get symlinked into `~/AI/skills/` by `sync.sh`. **Never create skills directly in `~/AI/skills/`.**

| Skill type | Source location | Configured in |
|-----------|---------------|--------------|
| **Internal** (framework) | `~/AI/skills/<name>/` | `external-skills.yaml` as `type: internal` |
| **Git-fetched** | Remote repo → `.external-cache/` | `external-skills.yaml` as `type: git` |
| **Private** (personal) | `private-skills/skills/<name>/` | `local.yaml` → `collections.private.skills` |
| **Work** (company) | Work skills repo | `local.yaml` → `collections.work.skills` |

### Choosing the Right Repo

| If the skill is... | Put it in... |
|--------------------|-------------|
| Personal / cross-project | `private-skills/skills/<name>/` |
| Company work-specific | Work skills repo (path from `local.yaml` → `work.skills_path`) |
| AI framework (repo mgmt, syncing) | `~/AI/skills/<name>/` directly |
| From a remote git repo | Remote repo, configured in `external-skills.yaml` |

## Registering a Skill

After creating the skill folder, register it so `sync.sh` creates the symlink.

### Private or work skills — add to `local.yaml`

```yaml
collections:
  private:
    skills:
      - skill-name           # Simple: dir name = symlink name
      # OR with rename:
      - source: dir-name
        name: symlink-name
```

### Internal skills — add to `external-skills.yaml`

```yaml
skills:
  - name: skill-name
    type: internal
    description: Brief description
```

### Git-fetched skills — add to `external-skills.yaml`

```yaml
skills:
  - name: skill-name
    type: git
    source: https://github.com/org/repo.git
    branch: main
    path: skills/skill-name
    target: skills/skill-name
```

## Syncing

After registering, run:

```bash
cd ~/AI && ./scripts/sync.sh
```

This reads both `external-skills.yaml` and `local.yaml`, then creates symlinks in `~/AI/skills/`.

### Validation

```bash
# Check for broken symlinks
find ~/AI/skills/ -maxdepth 1 -type l ! -exec test -e {} \; -print

# List all registered skills
yq '.skills[].name' ~/AI/external-skills.yaml
yq '.collections[].skills[]' ~/AI/local.yaml
```

## Troubleshooting

| Problem | Fix |
|---------|-----|
| Skill not loading | Check symlink: `ls -la ~/AI/skills/<name>` |
| Symlink missing | Verify listed in `local.yaml` or `external-skills.yaml`, then re-run `sync.sh` |
| Sync failing | Ensure `yq` is installed; on Windows `MSYS=winsymlinks:nativestrict` is set automatically |
| Git-fetched skill missing | Network access needed for first clone |
