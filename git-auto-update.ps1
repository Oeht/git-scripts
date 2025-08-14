<# 
.SYNOPSIS
  Recursively updates all Git repositories under a base folder.

.EXAMPLES
  .\git-auto-update.ps1 -BaseDir "D:\Code"
  .\git-auto-update.ps1 -BaseDir "D:\Code" -Aggressive -Rebase
  .\git-auto-update.ps1 -BaseDir "D:\Code" -IncludeSubmodules -LogFile "$env:USERPROFILE\git_update.log"

.PARAMETER BaseDir
  Root folder where to search for .git directories.

.PARAMETER Aggressive
  Stashes uncommitted changes (including untracked), pulls updates, and attempts a 'stash pop'.

.PARAMETER Rebase
  Uses 'git pull --rebase' instead of '--ff-only'.

.PARAMETER IncludeSubmodules
  Synchronizes/updates submodules recursively.

.PARAMETER LogFile
  Optional path for a log file (append mode).

.NOTES
  Requires Git in PATH.
#>

param(
  [Parameter(Mandatory = $true)]
  [string]$BaseDir,
  [switch]$Aggressive,
  [switch]$Rebase,
  [switch]$IncludeSubmodules,
  [string]$LogFile
)

$ErrorActionPreference = 'Stop'

function Write-Log {
  param([string]$Message)
  $timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
  $line = "[${timestamp}] $Message"
  Write-Host $line
  if ($LogFile) { Add-Content -Path $LogFile -Value $line }
}

function Get-DefaultBranch {
  try {
    $sym = git symbolic-ref refs/remotes/origin/HEAD 2>$null
    if ($LASTEXITCODE -eq 0 -and $sym) {
      return ($sym -split '/')[3]
    }
    $remote = git remote show origin 2>$null
    $match = ($remote | Select-String -Pattern 'HEAD branch:\s+(\S+)').Matches
    if ($match.Count -gt 0) { return $match[0].Groups[1].Value }
  } catch { }
  return $null
}

function Update-Repo {
  param([string]$RepoPath)

  Push-Location $RepoPath
  try {
    Write-Log "---- Updating: $RepoPath ----"

    $inside = git rev-parse --is-inside-work-tree 2>$null
    if ($LASTEXITCODE -ne 0 -or $inside.Trim() -ne 'true') {
      Write-Log "Skipping (no work tree)"
      return
    }

    $status = git status --porcelain
    $isDirty = [string]::IsNullOrWhiteSpace($status) -eq $false

    if ($isDirty -and -not $Aggressive) {
      Write-Log "⚠ Skipping (uncommitted changes)"
      return
    }

    $branch = (git rev-parse --abbrev-ref HEAD).Trim()
    if ($branch -eq 'HEAD') {
      if (-not $Aggressive) {
        Write-Log "⚠ Skipping (detached HEAD)"
        return
      }
      $def = Get-DefaultBranch
      if ($def) {
        git checkout $def | Out-Null
        if ($LASTEXITCODE -ne 0) {
          Write-Log "❌ Cannot checkout default branch ($def)"
          return
        }
        $branch = $def
        Write-Log "✓ Checked out default branch: $branch"
      } else {
        Write-Log "❌ Cannot determine default branch"
        return
      }
    }

    $didStash = $false
    if ($Aggressive -and $isDirty) {
      git stash push -u -m "auto-update $(Get-Date -Format s)" | Out-Null
      if ($LASTEXITCODE -eq 0) {
        $didStash = $true
        Write-Log "• Changes stashed"
      } else {
        Write-Log "❌ Stash failed"; return
      }
    }

    git fetch --all --prune | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Log "❌ git fetch failed"; return }

    if ($Rebase) {
      git pull --rebase
    } else {
      git pull --ff-only
    }
    if ($LASTEXITCODE -ne 0) { Write-Log "❌ git pull failed"; return }

    if ($IncludeSubmodules -and (Test-Path ".gitmodules")) {
      git submodule sync --recursive | Out-Null
      git submodule update --init --recursive | Out-Null
      if ($LASTEXITCODE -ne 0) { Write-Log "❌ submodule update failed" } 
      else { Write-Log "✓ Submodules updated" }
    }

    if ($didStash) {
      git stash pop | Out-Null
      if ($LASTEXITCODE -ne 0) {
        Write-Log "⚠ stash pop had conflicts; please resolve manually"
      } else {
        Write-Log "✓ stash popped"
      }
    }

    Write-Log "✅ Updated successfully ($branch)"
  } catch {
    Write-Log "❌ Error: $($_.Exception.Message)"
  } finally {
    Pop-Location
  }
}

Write-Log "=== Git Auto-Update Started ==="
if ($LogFile -and -not (Test-Path $LogFile)) { New-Item -ItemType File -Path $LogFile -Force | Out-Null }

$gitDirs = Get-ChildItem -Path $BaseDir -Recurse -Directory -Filter ".git" -Force -ErrorAction SilentlyContinue
foreach ($g in $gitDirs) {
  Update-Repo -RepoPath $g.Parent.FullName
}

Write-Log "=== Done ==="
