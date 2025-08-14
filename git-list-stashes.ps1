<#
.SYNOPSIS
  Lists all Git stashes for every repository under a base folder.

.PARAMETER BaseDir
  Root folder where to search for .git directories.

.EXAMPLE
  .\git-list-stashes.ps1 -BaseDir "D:\Code"
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$BaseDir
)

$ErrorActionPreference = 'Stop'

function List-Stashes {
    param([string]$RepoPath)

    Push-Location $RepoPath
    try {
        $inside = git rev-parse --is-inside-work-tree 2>$null
        if ($LASTEXITCODE -ne 0 -or $inside.Trim() -ne 'true') {
            return
        }

        $stashes = git stash list
        if (-not [string]::IsNullOrWhiteSpace($stashes)) {
            Write-Host "---- Repository: $RepoPath ----" -ForegroundColor Cyan
            $stashes
            Write-Host
        }
    } finally {
        Pop-Location
    }
}

$gitDirs = Get-ChildItem -Path $BaseDir -Recurse -Directory -Filter ".git" -Force -ErrorAction SilentlyContinue
foreach ($g in $gitDirs) {
    List-Stashes -RepoPath $g.Parent.FullName
}
