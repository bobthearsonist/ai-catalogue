# AI Catalogue

**Skills, plugins and scripts for AI coding agents that work for anyone, on any machine.** Take one by copying its
folder, or let the [`ai`](https://github.com/bobthearsonist/ai) toolkit bring the ones you pick to every client on your
machine.

## Catalogue

### Skills

| Skill | Description |
| --- | --- |
| `agent-sessions` | Routes work to other agent sessions: peer messages, new independent sessions, forks, subagents and handoffs. |
| `ai-session-recovery` | Tells which AI coding sessions are done or still open, and how to resume them after a crash. |
| `architecture-docs` | Architecture docs that lead with three drawings: context, containers and the main flow, as C4 and arc42 define them. |
| `clean-code` | Behaviour-preserving cleanup of comments and identifier names, with synthetic offline evals. |
| `decision-records` | Optional. Records why a costly choice was made and what lost, in the place and format the team or its pipeline already has. |
| `diagrams` | Picks the drawing for the question, gives every drawing one visual language, and checks that it renders and reads well. |
| `doc-style` | How a document in a repository should read: short, visual, one purpose, nothing that drifts. |
| `git-bash-windows-interop` | Cross-shell patterns for PowerShell, cmd, and gsudo commands launched from Git Bash. |
| `git-commit-style` | Portable Conventional Commits guidance with synthetic offline evals. |
| `git-interactive-rebase` | Interactive rebase workflow and planning template for agent-assisted history edits. |
| `keeper-commander` | Reads and writes Keeper records without a secret reaching a command line, a transcript or a log. |
| `live-deploy` | Gets a merged change into the services that run from a local checkout. |
| `machine-rollout` | Tells the user's other machines what a change needs from them, through a plan on the upstream repository. |
| `obsidian-links` | Clickable links in chat to notes in an Obsidian vault, in a terminal, in an app and on a phone. |
| `obsidian-notes` | Session summaries, daily notes, project hubs and Dataview queries in Obsidian vaults that you describe in a config file. |
| `opencode-setup` | OpenCode permissions, agents, models and shell, and why a setting has no effect. |
| `persistent-docs` | Guidance for keeping durable, present-tense facts in repository documentation and routing other information appropriately. |
| `plan-docs` | Implementation plans that open with drawings of the change, stay current while it is built, and are deleted when it is done. |
| `qdrant-search` | Portable routing guidance for semantic Qdrant searches, with synthetic offline evals. |
| `repo-readme` | High-level intro README for one repository: core requirements first, links last. |
| `security` | Keeps credentials and personal details out of files, commands and public repositories. |
| `skill-design` | Portable principles for scoping, composing, and reviewing agent skills. |
| `skill-orchestrator` | Delivery and review orchestration for multi-skill changes. |
| `skill-tooling` | Portable skill structure, validation, and publication guidance. |
| `status-board` | Data-backed status board for a body of work split into pieces, with statuses read from Azure DevOps and GitHub. [How it is built](docs/status-board.md). |
| `testing-e2e-action-audit` | Audits a browser test suite by what each action costs and defends, with a ledger template and a workflow template. |
| `ui-fix-evidence` | Before and after screenshots for fixes that people can see, in the ticket and in the pull request. |
| `work-tracking` | Keeps numbers that the tracker already links out of tickets. |

Seven of them write documentation together: [Documentation skills](docs/documentation-skills.md) shows how they share the
work.

### Plugins and scripts

| Component | Description |
| --- | --- |
| `design-patterns` | [Plugin](plugins/design-patterns/README.md) with seven skills for design pattern detection, anti-pattern diagnosis, complexity scoring, architecture patterns, and design principles. |
| `usage-gate` | Plugin that stops Claude Code at 90% of the 5-hour or weekly usage limit. [How to set it up](plugins/usage-gate/README.md). |
| `statusline` | Claude Code status line with context, cost, usage limits, branch and account. [How to set it up](statusline/README.md). |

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

## Use It Without the Toolkit

Clone only the folder you want, with a sparse checkout:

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
