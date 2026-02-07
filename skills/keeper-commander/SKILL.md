---
name: keeper-commander
description: Keeper Commander CLI in Docker environments for secret management. Use when working with keeper, commander, passwords, or secret managers in Docker/container contexts. Capabilities include Docker container setup, API key authentication, secret retrieval automation, Docker Compose sidecar patterns, and troubleshooting.
---

# Keeper Commander

Container-specific implementation for Keeper Commander CLI in Docker environments.

## Capabilities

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

- [Full knowledge base](references/knowledge.md) - Docker setup, environment variables, security settings
- [Authentication procedures](references/authentication.md) - Login, session management, debugging
- [Automation patterns](references/automation-patterns.md) - CI/CD, sidecars, init containers
- [Troubleshooting](references/troubleshooting.md) - Common issues and fixes

## Documentation Links

- [Command Reference](https://docs.keeper.io/en/keeperpam/commander-cli/command-reference)
- [Installation Guide](https://docs.keeper.io/en/keeperpam/commander-cli/commander-installation-setup)
