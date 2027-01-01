---
name: security
description: Security practices for agents that handle secrets or access. Use when working with passwords, credentials, tokens, API keys, permissions or access control, before writing or editing a Docker Compose file, .env or .env.example file, app config, connection string or script that needs a credential, when reviewing a command that carries one, and before committing personal details to a public repository.
---

# Security Knowledge Base

Core security principles and guidelines for AI agent operations.

## Capabilities

- Identify and protect sensitive information
- Apply least-privilege access principles
- Review commands for security implications
- Guide secure secret management practices
- Prevent accidental credential exposure

## Constraints

- Never log or display secrets in plain text
- Always recommend .env files over hardcoded credentials
- Suggest secret managers for production environments
- Review shell commands for security implications before execution

## Core Principles

1. **Least Privilege** - Grant only minimum permissions necessary
2. **Defense in Depth** - Multiple security layers, assume any could fail
3. **Fail Secure** - Default to denying access when uncertain

## Sensitive Information Types

- **Credentials**: Passwords, API keys, tokens, SSH keys, connection strings
- **Personal Data**: Names, addresses, emails, financial/health info
- **System Info**: Internal IPs, network topology, vulnerability details

## Command Security Checklist

Before executing commands:
1. No secrets in arguments, neither hardcoded nor expanded from a variable
2. Appropriate user context (not unnecessarily root)
3. Understood side effects
4. Safe error handling (no secret exposure)

The shell expands `$API_TOKEN` before the program starts, so the value shows up in the process list.
Pass it through stdin or a file that only you can read:

```bash
# printf is a shell builtin, so it starts no process of its own
printf 'Authorization: Bearer %s\n' "$API_TOKEN" | curl -H @- https://api.example.com/
# header-file has mode 600 and holds one header per line
curl -H @header-file https://api.example.com/
```

`PASSWORD=value ./script.sh` leaves the value in the shell history. A secret manager's read command
prints it, so pipe that output into the program that needs it.

## Files to Never Commit

```gitignore
.env
.env.*
!.env.example
*.pem
*.key
secrets/
credentials/
config.local.*
```

## Writing Compose, Env and Config Files

A credential's value never goes in a tracked file, not even as a fallback.

- Reference it: `${VAR:?set VAR in .env}` in compose files. No `${VAR:-value}` default holding a real or custom value; upstream throwaway placeholders are the only exception.
- Keep the value in a gitignored `.env` (mode 600) beside the compose file, in Docker secrets, or in a secret manager, and commit a `.env.example` with `change-me` placeholders.
- Embedded credentials count: connection strings, `user:pass@` URLs, healthcheck commands, `--requirepass` arguments.
- Before adding a credential to a repo, check that the repo ignores `.env` (`git check-ignore -q .env`).
- When a secret scanner such as gitleaks blocks a commit, never bypass it with `--no-verify`. Fix the file, or mark a false positive with `gitleaks:allow` or `.gitleaksignore`.

## Public Repository Safety

When editing files in public repos (check repo visibility via git remote or attachment metadata):

- **Never hardcode usernames, real names, emails, or machine-specific paths** in committed files
- **Never name a machine, its owner, an employer or a private repository**, in files, commit messages or pull request text. Describe the kind of machine instead
- Use generic placeholders in examples: "your-username", "YourCompany", `/path/to/...`
- Before committing or opening a pull request, scan the changed files, the commit message and the pull request text for PII leaks: home directory paths, usernames, email addresses
- Keep personal identifiers and configuration in gitignored files (`local.yaml`, `.env`, `config.local.*`)

## Risk Levels

| High Risk | Medium Risk | Lower Risk |
|-----------|-------------|------------|
| Firewall rules | Installing packages | Reading logs |
| SSH config | Service configs | Checking status |
| Certificates | User accounts | Listing files |
| DB credentials | File permissions | |
