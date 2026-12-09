# AI Catalogue

`bobthearsonist/ai-catalogue` is an opt-in public catalogue of portable AI
skills, agents, and co-located synthetic evals.

## Catalogue

| Component | Type | Description |
| --- | --- | --- |
| `git-bash-windows-interop` | Skill | Cross-shell patterns for PowerShell, cmd, and gsudo commands launched from Git Bash. |
| `git-commit-style` | Skill | Portable Conventional Commits guidance with synthetic offline evals. |
| `git-interactive-rebase` | Skill | Interactive rebase workflow and planning template for agent-assisted history edits. |
| `qdrant-search` | Skill | Portable routing guidance for semantic Qdrant searches, with synthetic offline evals. |
| `skill-design` | Skill | Portable principles for scoping, composing, and reviewing agent skills. |
| `skill-orchestrator` | Skill | Delivery and review orchestration for multi-skill changes. |
| `skill-tooling` | Skill | Portable skill structure, validation, and publication guidance. |

## Standalone Use

The catalogue does not require
[`bobthearsonist/ai`](https://github.com/bobthearsonist/ai). Clone only the
desired path with sparse checkout:

```bash
git clone --filter=blob:none --no-checkout git@github.com:bobthearsonist/ai-catalogue.git
cd ai-catalogue
git sparse-checkout init --cone
git sparse-checkout set skills/qdrant-search
git checkout main
```

Then copy `skills/qdrant-search/` into the skill location used by your AI
client. A normal clone and manual copy work as well.

## Optional Toolkit Integration

To use the catalogue with `bobthearsonist/ai`, add an opt-in collection to
the machine-local `local.yaml`:

```yaml
collections:
  ai-catalogue:
    path: ~/Repositories/ai-catalogue
    skills:
      - qdrant-search
```

For a detached published checkout, create a flat sibling worktree and pin the
collection to `origin/main`:

```bash
git -C ~/Repositories/ai-catalogue worktree add --detach \
  ~/Repositories/ai-catalogue-published origin/main
```

```yaml
collections:
  ai-catalogue:
    path: ~/Repositories/ai-catalogue-published
    ref: origin/main
    skills:
      - qdrant-search
```

Run the toolkit's `scripts/sync.sh` after changing `local.yaml`.

## Evals

The `evals/` package pins the shared `ai-evals` engine and validates the
co-located Gherkin cases and offline samples:

```bash
cd evals
npm install --ignore-scripts
npm run validate
npm run test
```

Run `npm run dry-run` to plan paired eval sessions without executing live
inference.

## License

Content in this repository is licensed under the
[PolyForm Noncommercial License 1.0.0](LICENSE).
