---
name: opencode-setup
description: OpenCode AI coding agent configuration, permissions, agents, and troubleshooting. Use when configuring opencode.json, setting up bash/PowerShell permissions, creating custom agents, debugging permission issues, or understanding OpenCode's architecture.
---

# OpenCode Setup & Configuration

## Overview

OpenCode is an AI coding agent for the terminal, owned by Anomaly (anomalyco). Source at github.com/anomalyco/opencode.

## Key Paths

| Item | Location |
|------|----------|
| Config file | `~/.config/opencode/opencode.json` |
| Session storage | `~/.local/share/opencode/storage/session/global/` |
| Agents | `~/.config/opencode/agent/*.md` or `~/ai/agents/opencode/*.md` |
| Skills | `.opencode/skill/*/SKILL.md` or `~/.config/opencode/skill/*/SKILL.md` |
| Commands | `.opencode/commands/*.md` or `~/.config/opencode/commands/` |

## Permission System

### Configuration Format

In `opencode.json` under the `permission` key:

```json
{
  "permission": {
    "read": "allow",
    "glob": "allow",
    "grep": "allow",
    "task": "allow",
    "bash": "allow",
    "edit": "ask"
  }
}
```

Actions: `allow` (auto-approve), `ask` (prompt user), `deny` (block)

### Granular Bash Permissions

For fine-grained control over bash commands:

```json
{
  "permission": {
    "bash": {
      "*": "ask",
      "ls*": "allow",
      "cat*": "allow",
      "pwd*": "allow",
      "git status*": "allow",
      "rm*": "ask",
      "sudo*": "deny"
    }
  }
}
```

### Critical Permission Rules

1. **Last matching rule wins** - Put catch-all `"*"` pattern FIRST, specific patterns AFTER
2. **Pattern format** - Use `command*` (no space) for single commands, `git *` (with space) for commands with subcommands
3. **Agent permissions override user config** - Agent frontmatter permissions merge AFTER `opencode.json`

**WRONG** (catch-all at end wins for everything):
```json
{ "ls*": "allow", "*": "ask" }
```

**CORRECT** (specific patterns override default):
```json
{ "*": "ask", "ls*": "allow" }
```

### Permission Merge Order

1. Default permissions (built-in)
2. User config (`opencode.json`) 
3. Agent permissions (from agent `.md` frontmatter) - **LAST, these win!**

To let agents inherit global permissions, do NOT specify `bash` or `edit` in agent frontmatter - only specify what you want to override.

## Agent Configuration

Agents are defined in `.md` files with YAML frontmatter:

```yaml
---
description: Agent description for selection
mode: primary  # or 'subagent'
model: github-copilot/claude-opus-4.6
temperature: 0.3
permission:
  task:
    '*': 'allow'
  # Omit bash/edit to inherit from global config
tools:
  write: true
  edit: true
  bash: true
  task: true
---

Agent instructions in markdown...
```

### Agent Frontmatter Fields

| Field | Description |
|-------|-------------|
| `description` | Shown in agent picker |
| `mode` | `primary` (user-selectable) or `subagent` (invoked by other agents) |
| `model` | LLM model to use |
| `temperature` | Sampling temperature |
| `permission` | Permission overrides (avoid unless necessary) |
| `tools` | Enable/disable specific tools |

### Agent Model Configuration

The `model` field uses the format `provider/model-id`. Model IDs are **provider-specific** — there is no provider-agnostic model name.

**Common provider model ID formats:**

| Provider | Format | Example |
|----------|--------|---------|
| GitHub Copilot | `github-copilot/<model>` | `github-copilot/claude-sonnet-4.5` |
| Anthropic | `anthropic/<model>` | `anthropic/claude-sonnet-4-20250514` |
| OpenCode Zen | `opencode/<model>` | `opencode/claude-sonnet-4` |

**If `model` is omitted** from a subagent, it inherits the model of the primary agent that invoked it. This is the most portable option but means all agents use the same model.

**ProviderModelNotFoundError**: This error means the model ID doesn't match any model available from the active provider. Common causes:
- Using a bare model name like `claude-sonnet-4` instead of `github-copilot/claude-sonnet-4.5`
- Using one provider's format with a different provider (e.g., `anthropic/...` with GitHub Copilot)

**Known limitation**: Agent files with provider-specific model IDs must be updated when switching providers. Feature requests tracking provider-agnostic model aliases:
- [#16009](https://github.com/anomalyco/opencode/issues/16009) - Provider/model normalization (assigned to thdxr)
- [#14739](https://github.com/anomalyco/opencode/issues/14739) - Model de-duplication/grouping + provider routing (assigned to thdxr)

## Shell Configuration

On Windows, OpenCode defaults to Git Bash (found relative to git.exe).

Shell selection order:
1. `$SHELL` environment variable
2. Git Bash (if git installed)
3. `COMSPEC`
4. `cmd.exe`

To use PowerShell, set `$SHELL` to `powershell.exe` or `pwsh.exe` path.

## Troubleshooting

### Permissions Not Working

1. **Check agent config** - Search agent `.md` files for `bash:` or `permission:` overrides
2. **Verify rule order** - Catch-all `"*"` must be FIRST in granular configs
3. **Check merge order** - Agent permissions override user config

Debug command to find agent permission overrides:
```bash
grep -r "bash" ~/.config/opencode/agent/
grep -r "bash" ~/ai/agents/opencode/
```

### "Always Allow" Patterns

OpenCode's "Always Allow" button generates patterns like `pwd*`, `cat*` (command + asterisk, no space). These appear at the END of the ruleset, so they work because last-match wins.

## Orchestrator/Subagent Delegation Pattern

To create an orchestrator that delegates work to subagents (instead of doing work itself):

### The Problem

If an orchestrator has `write`, `edit`, and `bash` tools enabled, the model often chooses to do work directly rather than delegating - even with explicit instructions to delegate. The model makes this decision based on available capabilities.

### The Solution

**Orchestrator agent** - Only read-only tools + task:
```yaml
tools:
  write: false
  edit: false
  bash: false
  task: true
  glob: true
  grep: true
  read: true
```

**Subagents** - Execution tools + no task:
```yaml
mode: subagent
tools:
  write: true
  edit: true
  bash: true
  task: false  # subagents don't delegate further
```

### Why This Works

- Orchestrator CAN'T write code, so it MUST delegate
- Orchestrator CAN read/search files to understand context before delegating
- Subagents CAN execute but CAN'T spawn more subagents (prevents recursion)
- This mirrors OpenCode's built-in `plan` agent pattern

### Required Permissions

The orchestrator needs permission to invoke subagents:
```yaml
permission:
  task:
    '*': 'allow'
    'orchestrator-*': 'allow'
```

### Complete Tool Matrix for Agent Roles

**CRITICAL**: All agents need `glob`, `grep`, `read` to explore the codebase. Without these, they are blind!

| Agent Role | write | edit | bash | task | glob | grep | read | skill |
|------------|-------|------|------|------|------|------|------|-------|
| **Orchestrator** | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Architect** | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ |
| **Implementer** | ✅ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ | ✅ |
| **Tester** | ✅ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ | ✅ |
| **Reviewer** | ❌ | ❌ | ✅ | ❌ | ✅ | ✅ | ✅ | ✅ |
| **Domain Expert** | ✅ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ | ✅ |

**Key principles:**
- Orchestrator: Only `task` + read-only tools (forces delegation)
- Architect/Reviewer: Read-only (analyze, don't modify)
- Implementer/Tester/Experts: Full tools (do the work)
- ALL agents: Need glob/grep/read to explore code
- ALL agents: Need skill to load domain procedures

## Recommended Permission Config

For non-destructive operations auto-allowed:

```json
{
  "permission": {
    "read": "allow",
    "glob": "allow",
    "grep": "allow",
    "skill": "allow",
    "task": "allow",
    "bash": {
      "*": "ask",
      "ls*": "allow",
      "cat*": "allow",
      "pwd*": "allow",
      "head*": "allow",
      "tail*": "allow",
      "wc*": "allow",
      "file*": "allow",
      "which*": "allow",
      "git status*": "allow",
      "git log*": "allow",
      "git diff*": "allow",
      "git branch*": "allow",
      "git show*": "allow"
    }
  }
}
```
