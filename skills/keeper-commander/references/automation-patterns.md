# Keeper Commander Automation Patterns

## Secret Retrieval

```bash
#!/bin/bash
set -euo pipefail

# Authenticate and sync
keeper login --api-key="$KEEPER_API_KEY"
keeper sync-down

# Get specific field from record
PASSWORD=$(keeper get "$RECORD_UID" --format=json | jq -r '.password')
USERNAME=$(keeper get "$RECORD_UID" --format=json | jq -r '.login')

# Output to files for other containers
echo "$PASSWORD" > /shared/password
echo "$USERNAME" > /shared/username
```

## Docker Compose Sidecar

```yaml
version: '3.8'
services:
  keeper-secrets:
    image: keepersecurity/commander:latest
    environment:
      - KEEPER_API_KEY=${KEEPER_API_KEY}
    volumes:
      - secrets:/shared
      - /srv/keeper/cache:/data/cache
    command: |
      sh -c '
        keeper login --api-key=$$KEEPER_API_KEY &&
        keeper get $$DB_RECORD_UID --format=json | jq -r .password > /shared/db_pass &&
        tail -f /dev/null
      '
    healthcheck:
      test: ['CMD', 'keeper', 'whoami']
      interval: 30s

  app:
    image: myapp:latest
    volumes:
      - secrets:/secrets:ro
    environment:
      - DB_PASSWORD_FILE=/secrets/db_pass
    depends_on:
      keeper-secrets:
        condition: service_healthy

volumes:
  secrets:
```

## Record Operations

```bash
# Search and retrieve
keeper search "production-db" --format=json
keeper get <record-uid> --format=json | jq -r '.password'
keeper get <record-uid> --field=login

# Create/update records
keeper add --title="API Key" --password="$(keeper generate --length=32)"
keeper edit <record-uid> --password="new-password"
```

## Batch Operations

```bash
# Use JSON format for programmatic access
keeper list --format=json | jq '.[] | select(.title | contains("prod"))'
```

## CI/CD Secret Injection

```bash
# GitLab CI / GitHub Actions pattern
keeper login --api-key="$KEEPER_API_KEY"
SECRET_VALUE=$(keeper get "$SECRET_RECORD_UID" --field=password)
echo "::add-mask::$SECRET_VALUE"
export SECRET_VAR="$SECRET_VALUE"
```

## Init Container Pattern

```yaml
initContainers:
  - name: keeper-init
    image: keepersecurity/commander:latest
    env:
      - name: KEEPER_API_KEY
        valueFrom:
          secretKeyRef:
            name: keeper-secret
            key: api-key
    command: |
      sh -c '
        keeper login --api-key="$KEEPER_API_KEY" &&
        keeper get "$DB_RECORD_UID" --format=json | jq -r .password > /shared/db-password
      '
    volumeMounts:
      - name: shared-secrets
        mountPath: /shared
```
