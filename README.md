# Claude Code 24/7 on a Windows VPS

Scripts to set up [Claude Code](https://code.claude.com/docs/en/overview) on a Windows server, keep it reachable from your phone with **Remote Control**, and schedule Claude jobs with Task Scheduler.

Full step-by-step guide: **[How to Run Claude Code 24/7 on a Windows VPS (with VS Code and Remote Control)](https://www.winserver.net/blog/claude-code-vps/)**

## What's in this repository

| Script | What it does |
|---|---|
| `scripts/setup-claude-code.ps1` | Installs Git for Windows, VS Code, Claude Code and the Claude Code extension for VS Code, and creates a project folder. Skips anything already installed, so it's safe to run twice |
| `scripts/schedule-claude-job.ps1` | Schedules a non-interactive Claude Code job (`claude -p`) with Task Scheduler, e.g. a nightly code review |

## Requirements

- **Windows Server 2019, 2022 or 2025** (or Windows 10 1809+). 4 GB RAM minimum, 8 GB recommended with VS Code and a browser
- **A Claude account on a paid plan** (Pro, Max, Team or Enterprise) or a Claude Console account. Remote Control needs Pro, Max, Team or Enterprise
- **Remote Desktop** to connect to the server
- No firewall ports to open: Remote Control only makes outgoing HTTPS connections

Works with or without `winget`: on Windows Server 2019/2022, the script downloads the installers directly.

## Quick start

1. Connect to your VPS with Remote Desktop and download this repository (**Code → Download ZIP**), then extract it.
2. Open **Windows PowerShell as Administrator** in the `scripts` folder and run:

```powershell
Unblock-File .\setup-claude-code.ps1
powershell -ExecutionPolicy Bypass -File .\setup-claude-code.ps1
```

Options:

```powershell
# Use a different project folder
powershell -ExecutionPolicy Bypass -File .\setup-claude-code.ps1 -ProjectPath "D:\Projects\my-app"

# Also start Remote Control every time you sign in to Windows
powershell -ExecutionPolicy Bypass -File .\setup-claude-code.ps1 -AddStartupLauncher
```

3. Open a **new** PowerShell window and sign in:

```powershell
cd C:\Projects\my-project
claude
```

4. Start Remote Control and scan the QR code (press the spacebar) with the Claude app:

```powershell
claude remote-control --name "My VPS"
```

When you leave, **close the Remote Desktop window. Don't sign out**: signing out closes Claude Code.

## Schedule a Claude job

Test the command by hand first, then schedule it:

```powershell
# Nightly code review at 2:00 (default)
.\schedule-claude-job.ps1 -RunNow

# Your own job
.\schedule-claude-job.ps1 -TaskName 'Claude weekly deps' -Weekly -At 6am `
   -Prompt 'Check for outdated dependencies and list them in deps.md' `
   -AllowedTools 'Read,Edit,Bash(dotnet list package:*)'
```

`--allowedTools` lists what Claude may do without asking. Keep it as short as the job needs.

## After a reboot

To have Claude come back by itself after Windows Update restarts the server:

1. **Sign in automatically** with Microsoft's free [Autologon](https://learn.microsoft.com/sysinternals/downloads/autologon) tool.
2. **Start Remote Control at sign-in**: run the setup script with `-AddStartupLauncher`. Run `claude remote-control` by hand once first, so the one-time questions are answered.

## Security basics

- Use a strong Remote Desktop password and restrict RDP to your IP address if you can. See [how to stop RDP brute-force attacks on a Windows VPS](https://www.winserver.net/blog/stop-rdp-brute-force-attacks-windows-vps/).
- Keep passwords, API keys and customer data out of project folders.
- Start with the default permission mode, where Claude asks before running commands or editing files.
- Commit with Git before handing Claude a big task, so any change can be undone.
- Claude Code's sandbox isn't available on native Windows. Use WSL 2 or a Linux server if you need it.

## Troubleshooting

| Problem | Fix |
|---|---|
| `claude` is not recognised | Open a new PowerShell window. Still missing? `$env:Path += ";$env:USERPROFILE\.local\bin"` |
| "Running scripts is disabled on this system" | Use the `powershell -ExecutionPolicy Bypass -File ...` line exactly as shown |
| `winget` is not recognised | Normal on Windows Server 2019/2022. The setup script handles it |
| Remote Control isn't available | It needs a Pro, Max, Team or Enterprise plan, signed in with claude.ai. On Team/Enterprise, an admin must enable it |
| Claude stopped after I left | You signed out of Remote Desktop. Close the window instead |
| Anything else | Run `claude doctor` |

## License

[MIT](LICENSE). Provided as-is, without warranty. Claude Code, Git and VS Code are installed from their official sources and have their own licenses.

---

Maintained by [Winserver](https://www.winserver.net/), Windows VPS hosting in Osaka, Japan. More scripts: [github.com/Winserver-net](https://github.com/Winserver-net)
