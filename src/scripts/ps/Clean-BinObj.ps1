<#
.SYNOPSIS
    Recursively deletes all 'bin' and 'obj' folders under the given root path(s).
.DESCRIPTION
    Useful for clearing stale build/SDK resolution caches (e.g., after
    changing global.json or installing a new .NET SDK).
#>

param(
    [string[]]$RootPath = @(
        "C:\learning\pluralsite\Building AI-augmented ASP.NET Core 10 Web APIs\ai-augmented-dotnet-web-apis"
    )
)

$excludeDirs = @('.git', 'node_modules')

function Test-IsExcluded {
    param([string]$FullPath)

    foreach ($exclude in $excludeDirs) {
        if ($FullPath -match [regex]::Escape("\$exclude\") -or $FullPath.EndsWith("\$exclude")) {
            return $true
        }
    }
    return $false
}

$allFoldersToDelete = New-Object System.Collections.Generic.List[System.IO.DirectoryInfo]

foreach ($root in $RootPath) {
    if (-not (Test-Path -LiteralPath $root)) {
        Write-Warning "Path not found, skipping: $root"
        continue
    }

    Write-Host "Scanning for 'bin' and 'obj' folders under:`n  $root" -ForegroundColor Cyan

    $candidates = Get-ChildItem -LiteralPath $root -Recurse -Directory -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -eq 'bin' -or $_.Name -eq 'obj' }

    foreach ($candidate in $candidates) {
        if (-not (Test-IsExcluded -FullPath $candidate.FullName)) {
            $allFoldersToDelete.Add($candidate)
        }
    }
}

if ($allFoldersToDelete.Count -eq 0) {
    Write-Host "No 'bin' or 'obj' folders found." -ForegroundColor Yellow
    exit 0
}

Write-Host "`nFound $($allFoldersToDelete.Count) folder(s) to delete:" -ForegroundColor Cyan
foreach ($folder in $allFoldersToDelete) {
    Write-Host "  $($folder.FullName)"
}

$confirmation = Read-Host "`nProceed with deletion? (Y/N)"
if ($confirmation -notin @('Y', 'y')) {
    Write-Host "Aborted." -ForegroundColor Yellow
    exit 0
}

foreach ($folder in $allFoldersToDelete) {
    if (Test-Path -LiteralPath $folder.FullName) {
        try {
            Remove-Item -LiteralPath $folder.FullName -Recurse -Force -ErrorAction Stop
            Write-Host "Deleted: $($folder.FullName)" -ForegroundColor Green
        }
        catch {
            Write-Warning "Failed to delete $($folder.FullName): $_"
        }
    }
}

Write-Host "`nDone." -ForegroundColor Cyan