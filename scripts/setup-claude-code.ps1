<#
.SYNOPSIS
  Sets up a Windows VPS for Claude Code: Git for Windows, VS Code, Claude Code,
  the Claude Code extension for VS Code, and a project folder.
  Anything already installed is skipped, so it is safe to run twice.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\setup-claude-code.ps1

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\setup-claude-code.ps1 -ProjectPath "D:\Projects\my-app" -AddStartupLauncher

.NOTES
  Run in Windows PowerShell as Administrator, signed in as the user who will use Claude Code.
  Guide: https://www.winserver.net/blog/claude-code-vps/
#>
param(
    [string]$ProjectPath = 'C:\Projects\my-project',
    [switch]$AddStartupLauncher   # also start Remote Control every time you sign in
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Step($text) { Write-Host ''; Write-Host "==> $text" -ForegroundColor Cyan }
function Done($text) { Write-Host "    $text" -ForegroundColor Green }
function Skip($text) { Write-Host "    $text" -ForegroundColor DarkGray }
function Update-PathVar {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User') + ";$env:USERPROFILE\.local\bin"
}
function Find-Code {
    $cmd = Get-Command code -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    foreach ($p in "$env:ProgramFiles\Microsoft VS Code\bin\code.cmd",
                   "$env:LOCALAPPDATA\Programs\Microsoft VS Code\bin\code.cmd") {
        if (Test-Path $p) { return $p }
    }
    return $null
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { throw 'Please run PowerShell as Administrator (right-click Windows PowerShell > Run as administrator).' }
$hasWinget = [bool](Get-Command winget -ErrorAction SilentlyContinue)
Update-PathVar

# 1. Git for Windows
Step 'Git for Windows'
if (Get-Command git -ErrorAction SilentlyContinue) {
    Skip "Already installed ($(git --version))"
} elseif ($hasWinget) {
    winget install --id Git.Git -e --source winget --accept-package-agreements --accept-source-agreements --silent
    Update-PathVar; Done 'Installed with winget'
} else {
    $rel = Invoke-RestMethod 'https://api.github.com/repos/git-for-windows/git/releases/latest' -Headers @{ 'User-Agent' = 'claude-code-setup' }
    $url = ($rel.assets | Where-Object name -match '^Git-.*-64-bit\.exe$' | Select-Object -First 1).browser_download_url
    if (-not $url) { throw 'Could not find the Git for Windows installer on GitHub.' }
    Invoke-WebRequest $url -OutFile "$env:TEMP\git.exe" -UseBasicParsing
    Start-Process "$env:TEMP\git.exe" -ArgumentList '/VERYSILENT /NORESTART' -Wait
    Remove-Item "$env:TEMP\git.exe"
    Update-PathVar; Done 'Installed'
}

# 2. VS Code
Step 'Visual Studio Code'
if (Find-Code) {
    Skip 'Already installed'
} elseif ($hasWinget) {
    winget install --id Microsoft.VisualStudioCode -e --source winget --accept-package-agreements --accept-source-agreements --silent
    Update-PathVar; Done 'Installed with winget'
} else {
    Invoke-WebRequest 'https://code.visualstudio.com/sha/download?build=stable&os=win32-x64' -OutFile "$env:TEMP\vscode.exe" -UseBasicParsing
    Start-Process "$env:TEMP\vscode.exe" -ArgumentList '/VERYSILENT /NORESTART /MERGETASKS=!runcode,addtopath' -Wait
    Remove-Item "$env:TEMP\vscode.exe"
    Update-PathVar; Done 'Installed'
}

# 3. Claude Code (Anthropic's official installer, keeps itself up to date)
Step 'Claude Code'
if (Test-Path "$env:USERPROFILE\.local\bin\claude.exe") {
    Skip 'Already installed'
} else {
    Invoke-RestMethod 'https://claude.ai/install.ps1' | Invoke-Expression
    Update-PathVar
    if (Test-Path "$env:USERPROFILE\.local\bin\claude.exe") { Done 'Installed' }
    else { Write-Warning 'Claude Code did not install. Run: irm https://claude.ai/install.ps1 | iex' }
}

# 4. Claude Code extension for VS Code
Step 'Claude Code extension for VS Code'
$code = Find-Code
if (-not $code) {
    Write-Warning 'VS Code was not found. Install the extension later from the Extensions panel (search "Claude Code").'
} elseif ((& $code --list-extensions) -contains 'anthropic.claude-code') {
    Skip 'Already installed'
} else {
    & $code --install-extension anthropic.claude-code --force | Out-Null
    Done 'Installed'
}

# 5. Project folder
Step "Project folder: $ProjectPath"
if (Test-Path $ProjectPath) { Skip 'Already exists' }
else { New-Item -ItemType Directory -Force -Path $ProjectPath | Out-Null; Done 'Created' }

# 6. Optional: start Remote Control at sign-in
if ($AddStartupLauncher) {
    Step 'Remote Control launcher (starts when you sign in)'
    $startup = [Environment]::GetFolderPath('Startup')
@"
@echo off
title Claude Code - Remote Control
cd /d "$ProjectPath"
"%USERPROFILE%\.local\bin\claude.exe" remote-control --name "%COMPUTERNAME%"
pause
"@ | Set-Content "$startup\claude-remote-control.cmd" -Encoding Ascii
    Done "Created $startup\claude-remote-control.cmd"
}

# What to do next
Write-Host ''
Write-Host 'All done. What to do next:' -ForegroundColor Yellow
Write-Host '  1. Close this window and open a NEW PowerShell window.'
Write-Host "  2. Sign in:              cd `"$ProjectPath`"; claude"
Write-Host '  3. Start Remote Control: claude remote-control --name "My VPS"'
Write-Host '  4. When you leave, close the Remote Desktop window. Do not sign out.'
if ($AddStartupLauncher) {
    Write-Host '  5. Run "claude remote-control" by hand once before relying on the launcher.'
}
