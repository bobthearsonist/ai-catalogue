---
name: keeper-commander
description: Keeper Commander CLI for secret management - how the vault is organized (folder/service/account records, tokens as hidden fields), storing and reading secrets without exposing them, and running Commander in Docker. Use when working with keeper, commander, passwords, API tokens or credentials, when creating or updating a Keeper record, when storing a token or key someone generated, when referencing a secret from automation (keeper://UID/field), or for Docker/container secret retrieval.
---

# Keeper Commander

Keeper Commander CLI: the vault's organization, secret-safe reads and writes, and
container use.

## Vault organization

Records are organized **folder → service → account**:

- **Folder** groups an area (`services`, ...).
- **One record per account.** Title = the service's short name (`Example App`,
  `Example API`), `login` = the account name, `url` = the service URL. Accounts of the same
  service share the title; Keeper's description (`login @ url`) tells them apart.
- **A token or API key belongs to the account it authenticates as.** Store it on that
  account's record as a hidden field (custom field type `secret`) labelled `API Auth Token`.
  Not a separate record, and not the `password` field unless it is the account's real
  password. Other machine secrets for the account (password digests, recovery material) are
  labelled `secret` fields on the same record.
- **Never create "<service> <account> token" records.** Search first
  (`keeper search <service> --format json`) and update the account's record if it exists.
- **Automation references records by UID**, `keeper://<UID>/<field label>`, never by title:
  titles repeat by design.
- **Vault writes need the user's explicit OK.** Claude Code's auto mode blocks `record-add` and
  `record-update` until the user approves the specific change.

Secret-safe add, update and move recipes, the JSON shapes, and how to tell an expired session
from an empty result: [references/vault-organization.md](references/vault-organization.md).

## Capabilities

- Vault organization and secret-safe record writes (above)
- Docker container setup for Keeper Commander
- API key authentication patterns
- Secret retrieval automation
- Docker Compose sidecar patterns
- Troubleshooting container issues

## Essential Commands

```bash
# Authentication
keeper login --api-key="$KEEPER_API_KEY"
keeper whoami

# Get secrets
keeper get <uid> --format=json | jq -r '.password'
keeper search "term" --format=json

# Health check
keeper whoami >/dev/null 2>&1 && echo "OK" || echo "FAIL"
```

## Docker Setup

```yaml
volumes:
  - /srv/keeper/config:/data/config:rw
  - /srv/keeper/cache:/data/cache:rw

environment:
  - KEEPER_API_KEY=${KEEPER_API_KEY}
  - KEEPER_SERVER=keepersecurity.com
```

## Best Practices

1. **Use API keys** - Never use passwords in containers
2. **Persistent cache** - Mount cache volume for session persistence
3. **JSON output** - Use `--format=json` for programmatic access
4. **Health checks** - Always verify authentication status

## References

- [Vault organization](references/vault-organization.md) - folder/service/account layout, secret-safe add/update/move, session checks
- [Full knowledge base](references/knowledge.md) - Docker setup, environment variables, security settings
- [Authentication procedures](references/authentication.md) - Login, session management, debugging
- [Automation patterns](references/automation-patterns.md) - CI/CD, sidecars, init containers
- [Troubleshooting](references/troubleshooting.md) - Common issues and fixes

## Documentation Links

- [Command Reference](https://docs.keeper.io/en/keeperpam/commander-cli/command-reference)
- [Installation Guide](https://docs.keeper.io/en/keeperpam/commander-cli/commander-installation-setup)
