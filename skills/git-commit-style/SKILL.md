---
name: git-commit-style
description: Git commit messages in the repository's own style, or in Conventional Commits where it has none. Use when creating commits, writing commit messages, or reviewing commit history for style consistency.
---

# Git commit style

## Which style

Look in the repository that holds the change, which may not be the folder you started in. Use the first one that applies, also when you review a history:

1. What the user asks for in this conversation.
2. What the repository documents: a contributing guide, commit template, commit lint config or agent instructions.
3. What its history shows. Read the subjects of the last 20 or so commits, without merges and bot commits. If most share a format, match its prefix, ticket number, case and tense. A `(#123)` that the host adds at a merge isn't part of it.
4. Conventional Commits, when the history is new, mixed or already uses them.

A format in the user's global instructions is their default for step 4, unless they say that it overrides a repository's own style.

Don't add a type to a style that has none; describe a breaking change in the body. If the style needs a ticket number you don't have, ask for it.

The rest of this skill is only about Conventional Commits.

## Conventional Commits

**Spec:** [conventionalcommits.org](https://www.conventionalcommits.org/)

### Format

```
<type>(<optional scope>): <description>

[optional body]

[optional footer(s)]
```

### Types

| Type       | When to Use                                 |
| ---------- | ------------------------------------------- |
| `feat`     | New feature                                 |
| `fix`      | Bug fix                                     |
| `chore`    | Maintenance, dependencies, config           |
| `refactor` | Code restructuring (no behavior change)     |
| `docs`     | Documentation only                          |
| `test`     | Adding or updating tests                    |
| `ci`       | CI/CD changes                               |
| `style`    | Formatting, whitespace (not CSS)            |
| `perf`     | Performance improvement                     |
| `build`    | Build system or external dependency changes |
| `revert`   | Reverting a previous commit                 |

### Rules

- Type is **required**, scope is optional
- Description must be lowercase, imperative mood ("add" not "added" or "adds")
- Keep the first line under 72 characters
- Use body for additional context when needed
- Add `BREAKING CHANGE:` footer or `!` after type for breaking changes

### Examples

```
feat(auth): add OAuth2 login flow
fix: resolve null reference in user lookup
chore: update dependency versions
refactor(api): extract validation into middleware
docs: add setup instructions to README
feat!: drop support for Node 14
```
