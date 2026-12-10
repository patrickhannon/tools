#Requires -Version 5.1
[CmdletBinding()]
param(
    [string]$ProjectZip = (Join-Path $PSScriptRoot 'java-azure-redis-catalog.zip'),
    [string]$DevelopmentRoot = (Join-Path $HOME 'Development'),
    [switch]$SkipDocker,
    [switch]$StartServices,
    [switch]$Build,
    [switch]$OpenVSCode
)
$ErrorActionPreference = 'Stop'
function Refresh-Environment {
    $machine = [Environment]::GetEnvironmentVariable('Path','Machine')
    $user = [Environment]::GetEnvironmentVariable('Path','User')
    $env:Path = "$machine;$user;$env:Path"
}
function Invoke-Checked {
    param([string]$Command, [string[]]$Arguments)
    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Command failed (exit $LASTEXITCODE)." }
}
function Install-Package {
    param([string]$Id)
    Write-Host "Checking $Id" -ForegroundColor Cyan
    & winget list --id $Id --exact --source winget --accept-source-agreements --disable-interactivity | Out-Host
    if ($LASTEXITCODE -eq 0) { return }
    Invoke-Checked winget @('install','--id',$Id,'--exact','--source','winget','--accept-package-agreements','--accept-source-agreements','--disable-interactivity')
    Refresh-Environment
}
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { throw 'WinGet not found. Install or update App Installer from the Microsoft Store.' }
Install-Package 'Microsoft.OpenJDK.21'
Install-Package 'Apache.Maven'
Install-Package 'Microsoft.VisualStudioCode'
Install-Package 'Git.Git'
if (-not $SkipDocker) { Install-Package 'Docker.DockerDesktop' }
Refresh-Environment
# Prefer the installed Microsoft JDK 21 for this process without changing other projects.
$jdkBase = Join-Path $env:ProgramFiles 'Microsoft'
$jdk = Get-ChildItem $jdkBase -Directory -Filter 'jdk-21*' -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName 'bin\javac.exe') } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($jdk) { $env:JAVA_HOME = $jdk.FullName; $env:Path = "$($jdk.FullName)\bin;$env:Path" }
if (-not (Get-Command code -ErrorAction SilentlyContinue)) {
    foreach ($dir in @("$env:LOCALAPPDATA\Programs\Microsoft VS Code\bin", "$env:ProgramFiles\Microsoft VS Code\bin")) {
        if (Test-Path (Join-Path $dir 'code.cmd')) { $env:Path = "$dir;$env:Path"; break }
    }
}
$extensions = @('vscjava.vscode-java-pack','vmware.vscode-boot-dev-pack','ms-azuretools.vscode-docker','humao.rest-client','redhat.vscode-yaml','mongodb.mongodb-vscode','HashiCorp.terraform','GitHub.copilot','GitHub.copilot-chat')
if (-not (Get-Command code -ErrorAction SilentlyContinue)) { throw 'VS Code CLI not found. Restart PowerShell and rerun.' }
$installed = @( & code --list-extensions )
foreach ($extension in $extensions) {
    if ($installed -notcontains $extension) {
        try { Invoke-Checked code @('--install-extension',$extension) } catch { Write-Warning $_ }
    }
}
Write-Host 'Verifying development tools' -ForegroundColor Cyan
Invoke-Checked java @('-version')
Invoke-Checked javac @('-version')
Invoke-Checked mvn @('-v')
Invoke-Checked git @('--version')
if (-not $SkipDocker) { Invoke-Checked docker @('--version'); Invoke-Checked docker @('compose','version') }
$project = Join-Path $DevelopmentRoot 'java-azure-redis-catalog'
if (Test-Path $ProjectZip -PathType Leaf) {
    if (-not (Test-Path $project)) {
        New-Item -ItemType Directory -Path $DevelopmentRoot -Force | Out-Null
        Expand-Archive -LiteralPath $ProjectZip -DestinationPath $DevelopmentRoot
    } else { Write-Host "Existing project preserved: $project" }
} elseif (-not (Test-Path (Join-Path $project 'pom.xml'))) {
    Write-Warning "Project ZIP not found: $ProjectZip. Tools installed; download the project and rerun to extract it."
}
if (Test-Path (Join-Path $project 'pom.xml')) {
    Push-Location $project
    try {
        if ($StartServices) {
            & docker info 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) { throw 'Docker engine is not ready. Start Docker Desktop, complete first-run setup, and rerun.' }
            Invoke-Checked docker @('compose','up','-d')
            Invoke-Checked docker @('compose','ps')
        }
        if ($Build) { Invoke-Checked mvn @('clean','package','-DskipTests') }
        if ($OpenVSCode) { Invoke-Checked code @('.') }
    } finally { Pop-Location }
    Write-Host "Project: $project" -ForegroundColor Green
    Write-Host 'Next: start Docker Desktop, run docker compose up -d in the project, then press F5 in VS Code.'
} elseif ($StartServices -or $Build -or $OpenVSCode) { throw 'Project not found; provide -ProjectZip with the project archive.' }
Write-Host 'Setup complete. A Windows restart may be required for Docker/WSL or updated PATH settings.' -ForegroundColor Green
