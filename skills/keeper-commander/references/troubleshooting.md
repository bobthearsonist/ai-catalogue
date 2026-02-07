# Keeper Commander Troubleshooting

## Container Health Checks

```bash
# Simple health check
keeper whoami >/dev/null 2>&1 || exit 1

# Full health check
#!/bin/bash
if ! keeper whoami >/dev/null 2>&1; then
    echo "❌ Authentication failed"
    exit 1
fi

if ! keeper sync-down >/dev/null 2>&1; then
    echo "❌ Sync failed"
    exit 1
fi

echo "✅ Keeper healthy"
```

## Common Issues

| Issue             | Solution                                                        |
| ----------------- | --------------------------------------------------------------- |
| Auth failed       | Check `$KEEPER_API_KEY` is set correctly                        |
| Session expired   | Run `keeper logout && keeper login --api-key="$KEEPER_API_KEY"` |
| Network timeout   | Check DNS resolution and firewall rules                         |
| Permission denied | Verify volume mount permissions (1000:1000)                     |
| Cache corruption  | Delete cache: `rm -rf /data/cache/*`                            |

## Container Logging

```bash
# Enable debug logging
export KEEPER_DEBUG=1
export KEEPER_LOG_LEVEL="DEBUG"

# View logs
docker logs keeper-container -f
docker logs keeper-container --since=5m

# Parse for errors
docker logs keeper-container 2>&1 | grep -i error
```
