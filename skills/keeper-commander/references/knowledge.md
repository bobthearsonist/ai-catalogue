# Keeper Commander Knowledge

Container-specific implementation rules for Keeper Commander CLI in Docker environments.

## Command Reference

**Always refer to official docs for command syntax:**
[Keeper Commander Command Reference](https://docs.keeper.io/en/keeperpam/commander-cli/command-reference)

## Docker Container Setup

### Environment Variables

```bash
# Authentication (API key preferred)
KEEPER_API_KEY="your-api-key-here"           # Preferred for automation
KEEPER_SERVER="keepersecurity.com"           # Default or enterprise server

# Container paths
KEEPER_CONFIG_DIR="/data/config"             # Config persistence
KEEPER_CACHE_DIR="/data/cache"               # Session cache
KEEPER_DEBUG="1"                             # Enable debug logging
```

### Volume Mappings

```yaml
volumes:
  - /srv/keeper/config:/data/config:rw
  - /srv/keeper/cache:/data/cache:rw
  - /srv/keeper/exports:/data/exports:rw
```

### Security Settings

```yaml
security_opt:
  - no-new-privileges:true
user: '1000:1000' # Non-root user
read_only: true # Read-only filesystem
tmpfs:
  - /tmp:rw,noexec,nosuid,size=100m
```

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

# Sync vault
keeper sync-down
```

## Best Practices

1. **Use API keys** - Never use passwords in containers
2. **Persistent cache** - Mount cache volume for session persistence
3. **Health checks** - Always verify authentication status
4. **Error handling** - Use `set -euo pipefail` in scripts
5. **Least privilege** - Run as non-root with minimal permissions
6. **JSON output** - Use `--format=json` for programmatic access
7. **Secure outputs** - Mask sensitive values in logs

## Documentation Links

- [Command Reference](https://docs.keeper.io/en/keeperpam/commander-cli/command-reference)
- [Installation Guide](https://docs.keeper.io/en/keeperpam/commander-cli/commander-installation-setup)
- [Docker Hub](https://hub.docker.com/u/keepersecurity)
