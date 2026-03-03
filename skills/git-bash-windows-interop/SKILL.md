# Skill: git-bash-windows-interop

---
name: git-bash-windows-interop
description: |
  Execute Windows commands (PowerShell, cmd, gsudo) from Git Bash with correct escaping.
  Use when: (1) Default shell is Git Bash/MINGW64 and you need to run PowerShell commands,
  (2) Running elevated commands via gsudo from bash, (3) IIS or Windows service operations,
  (4) Any cross-shell command execution on Windows. Triggers on escaping errors, quote issues,
  or failed PowerShell/cmd commands from Git Bash.
---

# Git Bash to Windows Shell Interop

When Git Bash is the default shell, running PowerShell/cmd/gsudo requires careful escaping. This skill provides patterns that work.

## Quick Reference

| Task | Pattern |
|------|---------|
| PowerShell simple | `powershell -Command 'Your-Command'` |
| PowerShell with quotes | `powershell -Command 'Get-Service "W3SVC"'` |
| Elevated simple | `gsudo powershell -Command 'Restart-Service W3SVC'` |
| Run .ps1 file | `powershell -File "$(cygpath -w ~/script.ps1)"` |
| Complex/variables | Use EncodedCommand (see below) |

## Core Rules

1. **Single quotes outer, double quotes inner** - Bash won't interpret single-quoted content
2. **Avoid `$` in double quotes** - Bash expands `$var` before PowerShell sees it
3. **Use forward slashes** - PowerShell accepts `C:/Users/...` 
4. **Convert paths when needed** - `cygpath -w` converts to Windows format
5. **Never nest more than 2 shells** - Escaping becomes unmaintainable

## Patterns That Work

### PowerShell - Simple Commands

```bash
# Single quotes prevent bash interpretation
powershell -Command 'Get-Service W3SVC'
powershell -Command 'Get-Process | Where-Object {$_.CPU -gt 10}'
powershell -Command 'Write-Host "Hello World"'
```

### PowerShell - With Variables

```bash
# WRONG - bash expands $_ and $service before PowerShell sees them
powershell -Command "Get-Service $service | Where-Object {$_.Status -eq 'Running'}"

# RIGHT - single quotes preserve PowerShell variables
powershell -Command 'Get-Service W3SVC | Where-Object {$_.Status -eq "Running"}'

# RIGHT - pass bash variable safely via argument
service="W3SVC"
powershell -Command "Get-Service '$service'"
```

### PowerShell - File Execution

```bash
# Simple path (no spaces)
powershell -File /c/scripts/my-script.ps1

# Path with spaces - use cygpath
powershell -File "$(cygpath -w "$HOME/My Scripts/run.ps1")"

# With parameters
powershell -File /c/scripts/deploy.ps1 -Environment prod -Verbose
```

### PowerShell - EncodedCommand (Complex Cases)

For complex scripts with special characters, use Base64 encoding:

```bash
# Build and run encoded command
cmd='Get-Service | Where-Object {$_.Status -eq "Running"} | Select-Object -First 5'
encoded=$(echo -n "$cmd" | iconv -t UTF-16LE | base64 -w0)
powershell -EncodedCommand "$encoded"
```

Or use the helper script:

```bash
bash "$HOME/.claude/skills/git-bash-windows-interop/scripts/win-encoded" \
  'Get-Service | Where-Object {$_.Status -eq "Running"}'
```

### Elevated Commands (gsudo)

```bash
# Simple elevated command
gsudo powershell -Command 'Restart-Service W3SVC'

# Stop/start IIS
gsudo powershell -Command 'Stop-Service W3SVC -Force'
gsudo powershell -Command 'Start-Service W3SVC'

# Recycle app pool
gsudo powershell -Command 'Import-Module IISAdministration; (Get-IISAppPool "DefaultAppPool").Recycle()'
```

### IIS Operations

```bash
# Recycle app pool (elevated)
gsudo powershell -Command '(Get-IISAppPool "DefaultAppPool").Recycle()'

# Stop app pool for deployment
gsudo powershell -Command 'Stop-WebAppPool -Name "MyAppPool"'

# Start app pool
gsudo powershell -Command 'Start-WebAppPool -Name "MyAppPool"'

# List sites
powershell -Command 'Import-Module IISAdministration; Get-IISSite'

# Restart IIS (alternative to iisreset)
gsudo powershell -Command 'Stop-Service W3SVC -Force; Stop-Service WAS -Force; Start-Service WAS; Start-Service WAS'
```

### Windows Services

```bash
# Get service status
powershell -Command 'Get-Service W3SVC'

# Restart service (elevated)
gsudo powershell -Command 'Restart-Service "Windows Update"'

# Stop service
gsudo powershell -Command 'Stop-Service W3SVC -Force'
```

### cmd.exe

```bash
# Simple command
cmd //c "dir C:\\Windows"

# Note: use //c not /c (Git Bash converts /c to C:/)
cmd //c "echo Hello"

# With environment variable
cmd //c "echo %USERNAME%"
```

## Anti-Patterns (Don't Do These)

```bash
# WRONG: Double quotes let bash expand $_ 
powershell -Command "Get-Process | Where-Object {$_.CPU -gt 10}"

# WRONG: Nested quotes without escaping
powershell -Command "Write-Host 'Hello' | Out-File 'C:\log.txt'"

# WRONG: /c gets converted to C:/ by Git Bash
cmd /c "echo hello"

# WRONG: Backticks - bash interprets them as command substitution
powershell -Command "Write-Host `"Hello`""

# WRONG: Complex script blocks through multiple shells
gsudo powershell -Command 'Start-Job { Get-Content $using:file }'
```

## Path Handling

```bash
# Git Bash path → Windows path
cygpath -w /c/Users/ExampleUser    # → C:\Users\ExampleUser
cygpath -w "$HOME"               # → C:\Users\ExampleUser
cygpath -w ~/scripts/run.ps1     # → C:\Users\ExampleUser\scripts\run.ps1

# Windows path → Git Bash path  
cygpath /c/Windows               # → /c/Windows (already correct)
cygpath "C:\\Windows"            # → /c/Windows

# In PowerShell commands, forward slashes work
powershell -Command 'Get-ChildItem C:/Users/ExampleUser/Documents'
```

## Helper Scripts

For complex cases, use the helper scripts in this skill's `scripts/` directory:

### win-encoded

Runs a PowerShell command via EncodedCommand (avoids all escaping issues):

```bash
bash "$HOME/.claude/skills/git-bash-windows-interop/scripts/win-encoded" \
  'Get-Service | Where-Object {$_.Status -eq "Running"} | Format-Table'
```

### win-ps-file

Creates a temporary .ps1 file, executes it, and cleans up. For multi-line scripts:

```bash
bash "$HOME/.claude/skills/git-bash-windows-interop/scripts/win-ps-file" '
$services = Get-Service | Where-Object {$_.Status -eq "Running"}
$services | Format-Table Name, DisplayName, Status
Write-Host "Total: $($services.Count)"
'
```

### win-gsudo-encoded

Same as win-encoded but elevated:

```bash
bash "$HOME/.claude/skills/git-bash-windows-interop/scripts/win-gsudo-encoded" \
  'Restart-Service W3SVC; Write-Host "Done"'
```

## Troubleshooting

| Error | Cause | Fix |
|-------|-------|-----|
| `$_` is empty | Bash expanded it | Use single quotes |
| `The term 'C:/...' is not recognized` | Path issue | Use `cygpath -w` |
| `Missing closing '}'` | Quote mismatch | Check quote pairing |
| Command does nothing | Eaten by wrong shell | Add `Write-Host` to debug |
| `bash: !: event not found` | History expansion | Use single quotes or `set +H` |

## Related Skills

- `gsudo-elevation` - Full gsudo patterns and DPAPI issues
- `iis-management` - IIS control without elevation  
- `windows-powershell-patterns` - PowerShell-specific gotchas
