---
name: security
description: Security best practices for AI agents handling sensitive operations. Use when working with security, secrets, passwords, credentials, tokens, API keys, permissions, or access control, and before writing or editing a Docker Compose file, .env or .env.example file, app config, connection string, or script that needs a credential. Capabilities include identifying/protecting sensitive info, applying least-privilege, reviewing command security, and preventing credential exposure. Dependencies include memory-mcp for secure context handling.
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
1. No hardcoded secrets in arguments
2. Appropriate user context (not unnecessarily root)
3. Understood side effects
4. Safe error handling (no secret exposure)

## Files to Never Commit

```gitignore
.env
.env.*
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
- A global gitleaks pre-commit hook blocks commits that contain secrets. Never bypass it with `--no-verify`; fix the file, or mark a false positive with `gitleaks:allow` or `.gitleaksignore`.

## Public Repository Safety

When editing files in public repos (check repo visibility via git remote or attachment metadata):

- **Never hardcode usernames, real names, emails, or machine-specific paths** in committed files
- Use `local.yaml` (gitignored) for personal identifiers
- Use generic placeholders in examples: "your-username", "YourCompany", `/path/to/...`
- Before committing, scan changed files for PII leaks: home directory paths, usernames, email addresses
- Keep personal configuration in gitignored files (`local.yaml`, `.env`, `config.local.*`)

## Risk Levels

| High Risk | Medium Risk | Lower Risk |
|-----------|-------------|------------|
| Firewall rules | Installing packages | Reading logs |
| SSH config | Service configs | Checking status |
| Certificates | User accounts | Listing files |
| DB credentials | File permissions | |

## References

- [Full security knowledge base](references/knowledge.md) - Complete security guidelines, anti-patterns, and examples
