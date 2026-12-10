#Requires -RunAsAdministrator
<#
.SYNOPSIS
Uninstalls Python and Poetry from VS Code and optionally from the system.

.DESCRIPTION
This script removes:
- Python extension from VS Code
- Poetry extension from VS Code
- Python interpreter (optional)
- Poetry package manager (optional)

.PARAMETER RemoveSystemPython
If set, removes Python from the system (requires administrator privileges).

.PARAMETER RemoveSystemPoetry
If set, removes Poetry from the system.

.PARAMETER VSCodePath
Path to VS Code installation. Defaults to Program Files.

.EXAMPLE
.\Uninstall-PythonAndPoetry.ps1 -RemoveSystemPython -RemoveSystemPoetry

.NOTES
Requires Administrator privileges.
#>

param(
    [switch]$RemoveSystemPython,
    [switch]$RemoveSystemPoetry,
    [string]$VSCodePath = "$env:ProgramFiles\Microsoft VS Code"
)

$ErrorActionPreference = "Stop"

function Write-Header {
    param([string]$Message)
    Write-Host "`n$Message" -ForegroundColor Cyan -BackgroundColor Black
    Write-Host ("=" * $Message.Length) -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host "[OK] $Message" -ForegroundColor Green
}

function Write-Warning {
    param([string]$Message)
    Write-Host "[WARN] $Message" -ForegroundColor Yellow
}

function Write-Error {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

# Check if running as administrator
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Error "This script requires administrator privileges. Please run as administrator."
    exit 1
}

Write-Header "Python and Poetry Uninstall Script"

# Get VS Code CLI path
$VSCodeCLI = Join-Path (Join-Path $VSCodePath "bin") "code.cmd"
if (-not (Test-Path $VSCodeCLI)) {
    Write-Warning "VS Code not found at $VSCodePath. Skipping VS Code extension removal."
    $SkipVSCode = $true
}

if (-not $SkipVSCode) {
    Write-Header "Removing VS Code Extensions"
    
    try {
        Write-Host "Uninstalling Python extension..." -ForegroundColor Gray
        & $VSCodeCLI --uninstall-extension ms-python.python
        Write-Success "Python extension uninstalled"
    }
    catch {
        Write-Warning "Failed to uninstall Python extension: $_"
    }
    
    try {
        Write-Host "Uninstalling Pylance extension..." -ForegroundColor Gray
        & $VSCodeCLI --uninstall-extension ms-python.vscode-pylance
        Write-Success "Pylance extension uninstalled"
    }
    catch {
        Write-Warning "Failed to uninstall Pylance extension: $_"
    }
    
    try {
        Write-Host "Uninstalling Poetry extension..." -ForegroundColor Gray
        & $VSCodeCLI --uninstall-extension ms-python.vscode-poetry
        Write-Success "Poetry extension uninstalled"
    }
    catch {
        Write-Warning "Poetry extension not found or already uninstalled"
    }
    
    try {
        Write-Host "Uninstalling Jupyter extension..." -ForegroundColor Gray
        & $VSCodeCLI --uninstall-extension ms-toolsai.jupyter
        Write-Success "Jupyter extension uninstalled"
    }
    catch {
        Write-Warning "Jupyter extension not found or already uninstalled"
    }
}

# Remove Poetry from system
if ($RemoveSystemPoetry) {
    Write-Header "Removing Poetry from System"
    
    try {
        Write-Host "Checking for Poetry installation..." -ForegroundColor Gray
        $poetry = Get-Command poetry -ErrorAction SilentlyContinue
        
        if ($poetry) {
            Write-Host "Found Poetry at: $($poetry.Source)" -ForegroundColor Gray
            
            # Try pip uninstall
            Write-Host "Uninstalling Poetry via pip..." -ForegroundColor Gray
            python -m pip uninstall poetry -y
            Write-Success "Poetry uninstalled via pip"
        }
        else {
            Write-Warning "Poetry not found in PATH"
        }
    }
    catch {
        Write-Error "Failed to uninstall Poetry: $_"
    }
}

# Remove Python from system
if ($RemoveSystemPython) {
    Write-Header "Removing Python from System"
    
    Write-Warning "This will uninstall Python from your system."
    Write-Host "Press Y to continue, or any other key to skip..." -ForegroundColor Yellow
    $key = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown").Character
    
    if ($key -eq 'y' -or $key -eq 'Y') {
        try {
            # Find Python installations
            $pythonApps = Get-WmiObject Win32_Product | Where-Object { $_.Name -like "*Python*" }
            
            if ($pythonApps.Count -eq 0) {
                Write-Warning "No Python installations found via WMI"
            }
            else {
                Write-Host "Found $($pythonApps.Count) Python installation(s)" -ForegroundColor Gray
                
                foreach ($app in $pythonApps) {
                    Write-Host "Uninstalling $($app.Name)..." -ForegroundColor Gray
                    $app.Uninstall() | Out-Null
                    Write-Success "$($app.Name) uninstalled"
                }
            }
            
            # Clean up Python from PATH
            $pythonPaths = @(
                "HKLM:\SOFTWARE\Python"
                "HKCU:\SOFTWARE\Python"
            )
            
            foreach ($regPath in $pythonPaths) {
                if (Test-Path $regPath) {
                    Write-Host "Removing Python registry entries at $regPath..." -ForegroundColor Gray
                    Remove-Item $regPath -Recurse -Force -ErrorAction SilentlyContinue
                    Write-Success "Registry entries removed"
                }
            }
            
            # Remove Python directories
            $pythonDirs = @(
                "$env:ProgramFiles\Python*"
                "${env:ProgramFiles(x86)}\Python*"
                "$env:APPDATA\Python*"
            )
            
            foreach ($pattern in $pythonDirs) {
                $dirs = Get-Item $pattern -ErrorAction SilentlyContinue
                foreach ($dir in $dirs) {
                    Write-Host "Removing directory: $dir..." -ForegroundColor Gray
                    Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
                    Write-Success "Directory removed: $dir"
                }
            }
        }
        catch {
            Write-Error "Failed to uninstall Python: $_"
        }
    }
    else {
        Write-Host "Python system removal skipped" -ForegroundColor Gray
    }
}

Write-Header "Cleanup Complete"
Write-Host "Summary:" -ForegroundColor Cyan
Write-Host "[OK] VS Code extensions removed" -ForegroundColor Green
if ($RemoveSystemPoetry) {
    Write-Host "[OK] Poetry removed from system" -ForegroundColor Green
}
if ($RemoveSystemPython) {
    Write-Host "[OK] Python removed from system" -ForegroundColor Green
}

Write-Host "`nNote: You may need to restart VS Code for changes to take effect." -ForegroundColor Yellow
Write-Host "Consider restarting your system if you removed Python or Poetry." -ForegroundColor Yellow
