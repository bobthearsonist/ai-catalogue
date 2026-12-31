---
name: opencode-setup
description: Configure OpenCode and find out why a setting has no effect. Use when editing opencode.json, setting bash or PowerShell permissions, writing or debugging an agent file, choosing an agent's model, making an agent delegate instead of doing the work itself, or when OpenCode asks for approval although a rule allows it, uses the wrong shell, or reports ProviderModelNotFoundError.
---

# OpenCode setup

The [official docs](https://opencode.ai/docs/) own the syntax and the file locations:
[config](https://opencode.ai/docs/config/), [permissions](https://opencode.ai/docs/permissions/),
[agents](https://opencode.ai/docs/agents/), [skills](https://opencode.ai/docs/skills/). Read the page for what you're changing, because names
and defaults have changed between versions. This skill covers what goes wrong.

## Check the version

`opencode --version` decides which names are right. The docs above describe version 2; version 1 has
[its own](https://opencode.ai/v1/docs/). The examples here use the version 1 names. Version 2 still
reads them, but version 1 doesn't know the new ones:

| Version 1 | Version 2 |
|---|---|
| `permission`, a map per tool | `permissions`, one ordered list of `action`, `resource` and `effect` |
| `bash` | `shell` |
| `task` | `subagent` |

Never mix both in one agent file: version 2 then ignores the old fields.

## Files

- Config files are merged, not replaced, so a setting can come from another file than the one you
  are reading.
- Folder names are plural (`agents/`, `commands/`, `skills/`), but the old singular ones still load.
  A forgotten `agent/` folder can hold another copy of the agent you are editing.
- Skills also load from `~/.claude/skills/` and the project's `.claude/skills/`.
- Sessions are in `~/.local/share/opencode/opencode.db`. Never edit it.

## Permissions

- **The last matching rule wins.** Put `"*"` first and the exceptions after it.

  ```json
  { "permission": { "bash": { "*": "ask", "ls*": "allow", "git status*": "allow", "sudo*": "deny" } } }
  ```

  With `"*"` last, every other rule is dead.
- **An agent's own rules beat the global ones.** They are added after `opencode.json`. Leave `bash`
  and `edit` out of an agent file unless that agent needs something different.
- **`"grep"` matches only the bare command.** Use `"grep*"` or `"grep *"` to match it with arguments.
- **`edit` covers every file change**, including `write` and `patch`.
- **Use `permission`, not `tools`.** The old `tools: { write: false }` switches still work but are
  deprecated.

When a rule seems to be ignored, check in this order: where `"*"` stands, the agent file's
`permission` and `tools`, then the other config files that get merged in.

## Models

`model` is `provider/model-id`, and the id is the provider's own: the same model has a different id
at another provider. `ProviderModelNotFoundError` means that the active provider has no model with
that id, usually because the provider prefix is missing or belongs to another provider. List what is
there with `opencode models`.

A subagent without `model` uses the model of the agent that called it. That is the choice that
survives a change of provider.

## An agent that delegates

An agent that can edit files tends to do the work itself, whatever its instructions say. Take the
ability away:

```yaml
# the agent that hands out work
mode: primary
permission:
  edit: deny
  bash: deny
  task:
    "*": deny
    "worker-*": allow
```

```yaml
# each worker
mode: subagent
permission:
  task: deny   # workers don't hand work on
```

- Leave `read`, `grep`, `glob` and `skill` allowed for all of them. An agent that can't look at the
  code briefs its workers badly.
- Agents that only review or plan get `edit: deny`. A reviewer that runs tests still needs `bash`.

## Shell on Windows

OpenCode uses `$SHELL` if it is set, then PowerShell 7 (`pwsh`), Windows PowerShell, Git Bash and
`cmd.exe`. Permission rules written for Bash commands don't fit PowerShell, so set `SHELL` to the
`bash.exe` of Git if yours are. `OPENCODE_GIT_BASH_PATH` names a Git Bash that it can't
find by itself.
