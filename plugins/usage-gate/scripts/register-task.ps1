# Registers the Windows scheduled task that runs the usage-limit resume checker.
#
# The task runs resume-after-limit.mjs every 30 minutes at :02 and :32, shortly after the hour and
# half-hour marks on which 5-hour usage windows reset. The checker spends no usage unless a session
# is actually paused, so the interval only decides how soon after a reset a session is nudged.
#
# The task runs the checker from ~/.claude/usage-resume, so link or copy resume-after-limit.mjs
# there first; the checker keeps its state, log and heartbeat in that same folder.
#
# Run as the normal (non-elevated) user whose Claude Code sessions should be resumed:
#   powershell -NoProfile -ExecutionPolicy Bypass -File register-task.ps1
# Remove with:
#   Unregister-ScheduledTask -TaskName 'Claude usage-limit resume' -Confirm:$false

param(
    # fnm's per-shell node path changes every session, so prefer its stable default alias.
    [string]$Node = $(
        $fnmDefault = Join-Path $env:APPDATA 'fnm\aliases\default\node.exe'
        if (Test-Path $fnmDefault) { $fnmDefault } else { (Get-Command node -ErrorAction Stop).Source }
    ),
    [string]$Script = (Join-Path $env:USERPROFILE '.claude\usage-resume\resume-after-limit.mjs'),
    [string]$TaskName = 'Claude usage-limit resume'
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $Script)) { throw "Checker script not found at $Script" }

# conhost --headless keeps a console window from flashing up on every run.
$action = New-ScheduledTaskAction -Execute 'conhost.exe' -Argument "--headless `"$Node`" `"$Script`""
$trigger = New-ScheduledTaskTrigger -Once -At '00:02' -RepetitionInterval (New-TimeSpan -Minutes 30)
# Priority 4 is normal. Scheduled tasks default to 7 (below-normal CPU, very low disk priority),
# at which `claude agents --json` takes over a minute on a busy machine and the checker times out.
$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable `
    -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 20) -Priority 4

Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Settings $settings `
    -Description 'Nudges Claude Code sessions paused on a 5-hour usage limit once the limit has reset.' `
    -Force | Out-Null

Get-ScheduledTask -TaskName $TaskName | Get-ScheduledTaskInfo |
    Select-Object TaskName, NextRunTime, LastRunTime, LastTaskResult | Format-List
