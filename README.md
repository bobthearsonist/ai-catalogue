# AI Catalogue

`bobthearsonist/ai-catalogue` is an opt-in public catalogue of portable AI
skills, agents, and co-located synthetic evals.

## Catalogue

| Component | Type | Description |
| --- | --- | --- |
| `agent-sessions` | Skill | Routes work to other agent sessions: peer messages, new independent sessions, forks, subagents and handoffs. |
| `ai-session-recovery` | Skill | Tells which AI coding sessions are done or still open, and how to resume them after a crash. |
| `architecture-docs` | Skill | Architecture docs that lead with three drawings: context, containers and the main flow, as C4 and arc42 define them. |
| `clean-code` | Skill | Behaviour-preserving cleanup of comments and identifier names, with synthetic offline evals. |
| `decision-records` | Skill | Optional. Records why a costly choice was made and what lost, in the place and format the team or its pipeline already has. |
| `design-patterns` | Claude plugin | Seven-skill bundle for design pattern detection, anti-pattern diagnosis, complexity scoring, architecture patterns, and design principles. |
| `diagrams` | Skill | Picks the drawing for the question, gives every drawing one visual language, and checks that it renders and reads well. |
| `doc-style` | Skill | How a document in a repository should read: short, visual, one purpose, nothing that drifts. |
| `git-bash-windows-interop` | Skill | Cross-shell patterns for PowerShell, cmd, and gsudo commands launched from Git Bash. |
| `git-commit-style` | Skill | Portable Conventional Commits guidance with synthetic offline evals. |
| `git-interactive-rebase` | Skill | Interactive rebase workflow and planning template for agent-assisted history edits. |
| `keeper-commander` | Skill | Reads and writes Keeper records without a secret reaching a command line, a transcript or a log. |
| `live-deploy` | Skill | Gets a merged change into the services that run from a local checkout. |
| `machine-rollout` | Skill | Tells the user's other machines what a change needs from them, through a plan on the upstream repository. |
| `obsidian-links` | Skill | Clickable links in chat to notes in an Obsidian vault, in a terminal, in an app and on a phone. |
| `obsidian-notes` | Skill | Session summaries, daily notes, project hubs and Dataview queries in Obsidian vaults that you describe in a config file. |
| `opencode-setup` | Skill | OpenCode permissions, agents, models and shell, and why a setting has no effect. |
| `persistent-docs` | Skill | Guidance for keeping durable, present-tense facts in repository documentation and routing other information appropriately. |
| `plan-docs` | Skill | Implementation plans that open with drawings of the change, stay current while it is built, and are deleted when it is done. |
| `qdrant-search` | Skill | Portable routing guidance for semantic Qdrant searches, with synthetic offline evals. |
| `repo-readme` | Skill | High-level intro README for one repository: core requirements first, links last. |
| `security` | Skill | Keeps credentials and personal details out of files, commands and public repositories. |
| `skill-design` | Skill | Portable principles for scoping, composing, and reviewing agent skills. |
| `skill-orchestrator` | Skill | Delivery and review orchestration for multi-skill changes. |
| `skill-tooling` | Skill | Portable skill structure, validation, and publication guidance. |
| `usage-gate` | Claude plugin | Stops Claude Code at 90% of the 5-hour or weekly usage limit. [How to set it up](plugins/usage-gate/README.md). |
| `status-board` | Skill | Data-backed status board for a body of work split into pieces, with statuses read from Azure DevOps and GitHub. [How it is built](docs/status-board.md). |
| `statusline` | Script | Claude Code status line with context, cost, usage limits, branch and account. [How to set it up](statusline/README.md). |
| `testing-e2e-action-audit` | Skill | Audits a browser test suite by what each action costs and defends, with a ledger template and a workflow template. |
| `ui-fix-evidence` | Skill | Before and after screenshots for fixes that people can see, in the ticket and in the pull request. |
| `work-tracking` | Skill | Keeps numbers that the tracker already links out of tickets. |

### Documentation skills

They draw first and write second. [How they fit together](docs/documentation-skills.md)
shows it in three drawings. Each skill owns one decision:

| Question | Skill |
| --- | --- |
| Does this belong in the repository's docs? | `persistent-docs` |
| How should any page read? | `doc-style` |
| How does this system work? | `architecture-docs` |
| What will this change do, and when does its plan go? | `plan-docs`, optional: the others work without it |
| Why was this chosen, and what lost? | `decision-records`, optional: the others work without it |
| What goes on the repository's front page? | `repo-readme` |
| Which drawing answers this, and how does it look? | `diagrams` |

### `design-patterns` plugin

The [`plugins/design-patterns/`](plugins/design-patterns/) bundle is packaged
with Claude-format `.claude-plugin/plugin.json` metadata. It includes:

- `design-patterns`
- `design-patterns-gof`
- `design-patterns-architecture`
- `design-patterns-system`
- `code-anti-patterns`
- `complexity-scoring`
- `pattern-principles`

See the [plugin README](plugins/design-patterns/README.md) for installation and
usage.

## Standalone Use

The catalogue does not require
[`bobthearsonist/ai`](https://github.com/bobthearsonist/ai). Clone only the
desired path with sparse checkout:

```bash
git clone --filter=blob:none --no-checkout https://github.com/bobthearsonist/ai-catalogue.git
cd ai-catalogue
git sparse-checkout init --cone
git sparse-checkout set skills/qdrant-search
git checkout main
```

Then copy `skills/qdrant-search/` into the skill location used by your AI
client. A normal clone and manual copy work as well.

For the packaged design-patterns skills, use a sparse checkout of
`plugins/design-patterns` and start Claude Code with:

```bash
claude --plugin-dir ./plugins/design-patterns
```

## Use It With the Toolkit

[`bobthearsonist/ai`](https://github.com/bobthearsonist/ai) brings skills and plugins to every AI client on a machine.
**Nothing from the catalogue is on by default.** That goes for skills that are merged later too: each one stays off until
you add it to the machine's `local.yaml`.

Set up the machine and its clients first, with the toolkit's
[Set up or update a machine](https://github.com/bobthearsonist/ai/blob/main/docs/getting-started.md). Clients read from
a second checkout, `-published`, which holds only merged work:

```bash
git clone https://github.com/bobthearsonist/ai-catalogue.git ~/Repositories/ai-catalogue
git -C ~/Repositories/ai-catalogue worktree add --detach ~/Repositories/ai-catalogue-published origin/main
```

Then add what you want to `~/AI/local.yaml`, and leave out the rest:

```yaml
collections:
  # Skills: any name from the table above.
  ai_catalogue:
    path: ~/Repositories/ai-catalogue-published
    ref: origin/main
    skills:
      - qdrant-search
    # The status line for Claude Code.
    links:
      - source: statusline/statusline.sh
        target: ~/.claude/statusline.sh

  # The design-patterns set, which has a folder of its own.
  ai_catalogue_design_patterns:
    path: ~/Repositories/ai-catalogue-published
    ref: origin/main
    skills_dir: plugins/design-patterns/skills
    skills:
      - code-anti-patterns
      - complexity-scoring
      - design-patterns
      - design-patterns-architecture
      - design-patterns-gof
      - design-patterns-system
      - pattern-principles

plugins:
  # The usage gate for Claude Code.
  usage-gate:
    mode: published
    marketplace: bobthearsonist
    marketplace_source: bobthearsonist/ai
```

Apply it:

```bash
cd ~/AI
./scripts/plugins.sh
./scripts/sync.sh
```

- **Status line and usage gate** need one more step in Claude Code:
  [Client setup](https://github.com/bobthearsonist/ai/blob/main/docs/client-support.md#status-line-and-usage-gate).
- **To try unmerged work,** point `path` at your own checkout and leave out `ref`. Every client then loads whatever
  branch is checked out there.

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

## Contributing

[What belongs here](docs/what-belongs-here.md) says which skills this repository takes, which go elsewhere, and how to
move one here from a private repository.

## License

Content in this repository is licensed under the
[Apache License 2.0](LICENSE).
