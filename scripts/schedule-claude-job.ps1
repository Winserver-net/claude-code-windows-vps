<#
.SYNOPSIS
  Schedules a Claude Code job (non-interactive "claude -p") with Windows Task Scheduler.

.EXAMPLE
  .\schedule-claude-job.ps1
  Nightly code review at 2:00 that writes a summary to review.md.

.EXAMPLE
  .\schedule-claude-job.ps1 -TaskName 'Claude weekly deps' -Weekly -At 6am `
     -Prompt 'Check for outdated dependencies and list them in deps.md' `
     -AllowedTools 'Read,Edit,Bash(dotnet list package:*)'

.NOTES
  The task runs as you while you are signed in. Keep -AllowedTools as short as the job needs.
  Test the same command by hand first. Guide: https://www.winserver.net/blog/claude-code-vps/
#>
param(
    [string]$TaskName     = 'Claude nightly review',
    [string]$ProjectPath  = 'C:\Projects\my-project',
    [string]$Prompt       = 'Review the changes made today and write a short summary to review.md',
    [string]$AllowedTools = 'Read,Edit,Bash(git diff:*),Bash(git log:*)',
    [datetime]$At         = '2:00',
    [switch]$Weekly,      # run every Sunday instead of every day
    [switch]$RunNow       # run once immediately after creating it
)
$ErrorActionPreference = 'Stop'
$claude = "$env:USERPROFILE\.local\bin\claude.exe"
if (-not (Test-Path $claude)) { throw 'Claude Code not found. Run setup-claude-code.ps1 first.' }
if (-not (Test-Path $ProjectPath)) { throw "Project folder not found: $ProjectPath" }
if ($Prompt -match '"') { throw 'Please avoid double quotes (") in -Prompt.' }

$arguments = "-p `"$Prompt`" --allowedTools `"$AllowedTools`" --permission-mode acceptEdits"
$action  = New-ScheduledTaskAction -Execute $claude -Argument $arguments -WorkingDirectory $ProjectPath
$trigger = if ($Weekly) { New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At $At }
           else         { New-ScheduledTaskTrigger -Daily -At $At }
Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Force | Out-Null

Write-Host "Scheduled '$TaskName' $(if ($Weekly) {'every Sunday'} else {'every day'}) at $($At.ToString('HH:mm'))." -ForegroundColor Green
Write-Host "Runs in: $ProjectPath"
Write-Host "Command: claude $arguments"
if ($RunNow) { Start-ScheduledTask -TaskName $TaskName; Write-Host 'Started a test run now.' }
Write-Host ''
Write-Host "Run now:  Start-ScheduledTask -TaskName '$TaskName'"
Write-Host "Remove:   Unregister-ScheduledTask -TaskName '$TaskName' -Confirm:`$false"
