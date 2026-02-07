# Keeper Commander Authentication Procedures

## API Key Login (Preferred)

```bash
# Container entrypoint
keeper login --api-key="$KEEPER_API_KEY"
keeper whoami || exit 1  # Verify authentication
```

## Session Management

```bash
# Health check pattern
if ! keeper whoami >/dev/null 2>&1; then
    keeper login --api-key="$KEEPER_API_KEY"
fi
keeper sync-down  # Always sync before operations
```

## Debug Authentication

```bash
# Debug authentication
export KEEPER_DEBUG=1
keeper whoami
keeper login --api-key="$KEEPER_API_KEY" --debug

# Clear cache
rm -rf /data/cache/*
```
