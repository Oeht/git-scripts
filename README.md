# Git Maintenance Scripts (PowerShell)

This repo contains two PowerShell scripts to help maintain multiple Git repositories on Windows.

- **git-auto-update.ps1** — Recursively finds all Git repositories under a base directory and updates them.
- **git-list-stashes.ps1** — Recursively lists all Git stashes for repositories under a base directory.

> Requires **Git** in your PATH and **Windows PowerShell 5+** or **PowerShell 7+**.

---

## 1) Script: `git-auto-update.ps1`

### What it does
- Scans for `.git` folders starting at a base directory
- Skips repos with uncommitted changes (safe mode)
- Optional **aggressive** mode: stash → pull → stash pop
- Handles **detached HEAD** by switching to the default branch (in aggressive mode)
- Optionally updates **submodules** (recursive)
- Supports `--rebase` pulls
- Logs to console and optionally to a file

### Parameters
| Parameter | Type | Description |
|---|---|---|
| `-BaseDir` | `string` | **Required.** Root folder to search for `.git` directories. |
| `-Aggressive` | `switch` | Stash uncommitted & untracked changes, pull, then stash pop. |
| `-Rebase` | `switch` | Use `git pull --rebase` instead of `--ff-only`. |
| `-IncludeSubmodules` | `switch` | Run `git submodule sync` and `git submodule update --init --recursive`. |
| `-LogFile` | `string` | Optional path to a log file (append mode). |

### Usage
```powershell
# Safe mode (skips dirty repos)
.\git-auto-update.ps1 -BaseDir "D:\Code"

# Aggressive mode (stash → pull → stash pop) + rebase + logging
.\git-auto-update.ps1 -BaseDir "D:\Code" -Aggressive -Rebase -LogFile "$env:USERPROFILE\git_update.log"

# Include submodules
.\git-auto-update.ps1 -BaseDir "D:\Code" -IncludeSubmodules
```

### Schedule daily (Task Scheduler)
```powershell
$taskName = "Git Auto Update"
$script   = "C:\Tools\git-auto-update.ps1"
$action   = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$script`" -BaseDir `"$env:USERPROFILE\Code`" -Aggressive -Rebase -LogFile `"$env:USERPROFILE\git_update.log`""
$trigger  = New-ScheduledTaskTrigger -Daily -At 03:00
Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Description "Update all git repos"
```

---

## 2) Script: `git-list-stashes.ps1`

### What it does
Lists `git stash list` for every repository found under a base directory and prints only repositories that have at least one stash.

### Parameters
| Parameter | Type | Description |
|---|---|---|
| `-BaseDir` | `string` | **Required.** Root folder to search for `.git` directories. |

### Usage
```powershell
.\git-list-stashes.ps1 -BaseDir "D:\Code"
```

Example output:
```
---- Repository: D:\Code\project1 ----
stash@{0}: WIP on main: abc123 message
stash@{1}: On main: something else
```

---

## Unblocking & Execution Policy (Windows)

PowerShell can block running unsigned scripts depending on your **Execution Policy**. Use one of the following options:

### Option A) Run once with bypass (no permanent change)
```powershell
powershell.exe -ExecutionPolicy Bypass -File "C:\Tools\git-auto-update.ps1" -BaseDir "D:\Code"
```

### Option B) Allow local unsigned scripts for your user
```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```
- `RemoteSigned` allows locally created scripts to run without a signature. Scripts downloaded from the internet must be signed **or** explicitly unblocked (see next option).  
- Revert later if desired:
```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy Restricted
```

### Option C) Unblock downloaded files
If Windows tagged the files with a “Mark of the Web,” unblock them:
```powershell
Unblock-File -Path "C:\Tools\git-auto-update.ps1"
Unblock-File -Path "C:\Tools\git-list-stashes.ps1"
```
Now you can run them normally:
```powershell
.\git-auto-update.ps1 -BaseDir "D:\Code"
.\git-list-stashes.ps1 -BaseDir "D:\Code"
```

> Tip: If you extracted the scripts from a ZIP, you can unblock the ZIP **before** extracting to unblock all contained files:
```powershell
Unblock-File -Path "C:\Downloads\scripts.zip"
```

---

## Quick Checks / Troubleshooting

- Verify Git is available:
  ```powershell
  git --version
  ```
- Run in a new PowerShell window after changing Execution Policy.
- If a repo constantly fails to update, run inside it to see details:
  ```powershell
  cd D:\Code	hat-repo
  git fetch --all --prune
  git status
  git pull --ff-only   # or: git pull --rebase
  ```
- For permission issues in Task Scheduler, check “Run with highest privileges” and that the paths do not require elevation.

---

## License
MIT
