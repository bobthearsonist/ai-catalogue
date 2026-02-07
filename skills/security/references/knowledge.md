# Security Knowledge Base

## Core Principles

### 1. Least Privilege

- Grant only the minimum permissions necessary
- Avoid running commands as root unless absolutely required
- Use specific user accounts for specific tasks

### 2. Defense in Depth

- Multiple layers of security
- Don't rely on a single security control
- Assume any layer could fail

### 3. Fail Secure

- Default to denying access when uncertain
- Errors should not expose sensitive information
- Log security events appropriately

## Sensitive Information Types

### Credentials

- Passwords
- API keys
- Tokens (JWT, OAuth, etc.)
- SSH keys
- Database connection strings

### Personal Data

- Names, addresses, phone numbers
- Email addresses
- Financial information
- Health information

### System Information

- Internal IP addresses
- Network topology
- System configurations
- Vulnerability details

## Secret Management Hierarchy

| Environment | Recommended Approach                      |
| ----------- | ----------------------------------------- |
| Local Dev   | `.env` files (gitignored)                 |
| Staging     | Environment variables + encrypted configs |
| Production  | Secret manager (Vault, AWS Secrets, etc.) |

## Files to Never Commit

```gitignore
# Secrets
.env
.env.*
*.pem
*.key
secrets/
credentials/

# Config with secrets
config.local.*
*.local.json
*.local.yaml
```

## Command Security Checklist

Before executing commands, verify:

1. **No hardcoded secrets** in command arguments
2. **Appropriate user context** (not unnecessarily root)
3. **Understood side effects** (file changes, network calls)
4. **Safe error handling** (no secret exposure in errors)
5. **Audit trail** (command will be logged appropriately)

## Common Security Anti-Patterns

### ❌ Avoid

```bash
# Hardcoded secrets in commands
curl -H "Authorization: Bearer abc123secret"

# Secrets in environment that get logged
PASSWORD=secret123 ./script.sh

# World-readable secret files
chmod 777 ~/.ssh/id_rsa
```

### ✅ Prefer

```bash
# Read from environment
curl -H "Authorization: Bearer $API_TOKEN"

# Use secret files with proper permissions
chmod 600 ~/.ssh/id_rsa

# Use secret managers
vault read secret/api-key
```

## Security-Sensitive Operations

### High Risk

- Modifying firewall rules
- Changing SSH configurations
- Managing certificates
- Database credential changes
- Network service restarts

### Medium Risk

- Installing packages
- Modifying service configurations
- Creating user accounts
- Changing file permissions

### Lower Risk

- Reading logs (unless they contain secrets)
- Checking service status
- Listing files and configurations
