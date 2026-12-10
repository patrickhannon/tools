#requires -Version 5.1
<#
.SYNOPSIS
Creates or updates GitHub Actions environment variables for an Azure workload.
.EXAMPLE
.\GithubCreateAppSettings.ps1 -Repository Hannon-Enterprises-LLC/us-hannonenterprisesllc-api -Workload api
.EXAMPLE
.\GithubCreateAppSettings.ps1 -Repository Hannon-Enterprises-LLC/us-hannonenterprises-llc-infra -Workload ecommerce -KeyVaultName kv-hel-ecom-dev-scus -StateComponent key-vault
.EXAMPLE
.\GithubCreateAppSettings.ps1 `
    -Repository "Hannon-Enterprises-LLC/us-hannonenterprises-llc-infra" `
    -Workload "ecommerce" `
    -KeyVaultName "kv-hel-ecom-dev-scus" `
    -WhatIf
.EXAMPLE
.\GithubCreateAppSettings.ps1 `
    -Repository "Hannon-Enterprises-LLC/us-hannonenterprises-llc-infra" `
    -Environment "dev" `
    -Workload "ecommerce" `
    -KeyVaultName "kv-hel-ecom-dev-scus" `
    -ClientId "2d907e6b-910e-4daa-8273-e087e38bcc53" `
    -SubscriptionId "4aad3aaf-1575-4b1f-8c0d-e9e8c9563f09" `
    -CostCenter "SOFTWARE-DEVELOPMENT" `
    -StateComponent "key-vault"
.NOTES
Requires gh, az, repository access and permission to manage environments and variables.
Does not create Azure resources, configure OIDC, or modify existing environment protection rules.

#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[^/\s]+/[^/\s]+$')]
    [string]$Repository,

    [ValidateSet('dev','test','uat','stg','prod','sbx')]
    [string]$Environment = 'dev',

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-z0-9]+(?:-[a-z0-9]+)*$')]
    [string]$Workload,

    [string]$OrganizationCode = 'hel',
    [string]$Location = 'southcentralus',
    [string]$RegionCode = 'scus',
    [string]$SubscriptionId,
    [string]$ClientId,
    [string]$ResourceGroup,
    [string]$KeyVaultName,
    [string]$WebAppName,
    [string]$CostCenter = 'SOFTWARE-DEVELOPMENT',
    [string]$StateResourceGroup = 'rg-hel-terraform-shared-scus',
    [string]$StateStorageAccount = 'sthelterraformscus01',
    [string]$StateContainer = 'tfstate',
    [ValidatePattern('^[a-z0-9]+(?:-[a-z0-9]+)*$')]
    [string]$StateComponent = 'key-vault',
    [string]$StateKey,
    [ValidateSet('Development','Staging','Production','Testing')]
    [string]$AspNetCoreEnvironment,
    [switch]$RepositoryVariables
)

$ErrorActionPreference = 'Stop'
# Handle native exit codes explicitly, including on Windows PowerShell 5.1.
$PSNativeCommandUseErrorActionPreference = $false

function Invoke-Cli {
    param([string]$Command, [string[]]$Arguments, [string]$FailureMessage)
    $previousPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $output = & $Command @Arguments
        $exitCode = $LASTEXITCODE
    }
    finally { $ErrorActionPreference = $previousPreference }
    if ($exitCode -ne 0) { throw "$FailureMessage (exit code $exitCode)." }
    return $output
}

foreach ($command in @('gh','az')) {
    if (-not (Get-Command $command -ErrorAction SilentlyContinue)) {
        throw "Required CLI not installed: $command"
    }
}

Invoke-Cli gh @('auth','status','--hostname','github.com') 'Authenticate using gh auth login' | Out-Host
Invoke-Cli gh @('api',"repos/$Repository",'--jq','.full_name') 'Cannot access repository. Check its exact name, token access and organization approval' | Out-Host

$accountArgs = @('account','show','--output','json')
if ($SubscriptionId) { $accountArgs += @('--subscription',$SubscriptionId) }
$azureAccount = Invoke-Cli az $accountArgs 'Cannot read Azure account. Run az login and verify subscription' | ConvertFrom-Json
if (-not $azureAccount.id -or -not $azureAccount.tenantId) { throw 'Azure account information is incomplete.' }
$SubscriptionId = $azureAccount.id

if (-not $ClientId) { $ClientId = Read-Host 'Enter Azure application client ID' }
$parsedId = [guid]::Empty
if (-not [guid]::TryParse($ClientId,[ref]$parsedId) -or $parsedId -eq [guid]::Empty) { throw 'ClientId must be a non-empty application client GUID.' }

if (-not $ResourceGroup) { $ResourceGroup = "rg-$OrganizationCode-$Workload-$Environment-$RegionCode" }
if (-not $KeyVaultName) { $KeyVaultName = "kv-$OrganizationCode-$Workload-$Environment-$RegionCode" }
if (-not $WebAppName) { $WebAppName = "app-$OrganizationCode-$Workload-$Environment-$RegionCode" }
if ($KeyVaultName -notmatch '^[a-z][a-z0-9-]{1,22}[a-z0-9]$' -or $KeyVaultName.Contains('--')) { throw 'Key Vault name must be 3-24 characters, begin with a letter, end with an alphanumeric character and contain no consecutive hyphens. Supply -KeyVaultName.' }
if (-not $StateKey) { $StateKey = "$Environment/$Workload/$RegionCode/$StateComponent/terraform.tfstate" }
if (-not $AspNetCoreEnvironment) {
    $AspNetCoreEnvironment = switch ($Environment) {
        'dev' { 'Development' }; 'sbx' { 'Development' }; 'test' { 'Testing' }; 'uat' { 'Staging' }; 'stg' { 'Staging' }; 'prod' { 'Production' }
    }
}

$variables = [ordered]@{
    AZURE_CLIENT_ID           = $ClientId
    AZURE_TENANT_ID           = $azureAccount.tenantId
    AZURE_SUBSCRIPTION_ID     = $SubscriptionId
    AZURE_LOCATION            = $Location
    AZURE_REGION_CODE         = $RegionCode
    AZURE_RESOURCE_GROUP      = $ResourceGroup
    AZURE_KEY_VAULT_NAME      = $KeyVaultName
    AZURE_KEY_VAULT_URI       = "https://$KeyVaultName.vault.azure.net/"
    AZURE_WEB_APP_NAME        = $WebAppName
    ASPNETCORE_ENVIRONMENT    = $AspNetCoreEnvironment
    ORGANIZATION_CODE         = $OrganizationCode
    ENVIRONMENT               = $Environment
    COST_CENTER               = $CostCenter
    TF_STATE_RESOURCE_GROUP   = $StateResourceGroup
    TF_STATE_STORAGE_ACCOUNT  = $StateStorageAccount
    TF_STATE_CONTAINER        = $StateContainer
    TF_STATE_KEY              = $StateKey
}

$scopeArgs = @('--repo',$Repository)
if ($RepositoryVariables) {
    Write-Warning 'Repository-level variables are shared by all environments. Existing values with the same names will be overwritten. OIDC subject and workflow configuration may need changes.'
    $target = "$Repository (repository variables)"
} else {
    $target = "$Repository/$Environment"
    $existing = @(Invoke-Cli gh @('api',"repos/$Repository/environments",'--paginate','--jq','.environments[].name') 'Cannot list environments. Check token permissions and repository plan')
    if ($existing -notcontains $Environment) {
        if ($PSCmdlet.ShouldProcess($target,'Create GitHub environment')) {
            Invoke-Cli gh @('api','--method','PUT',"repos/$Repository/environments/$Environment") 'Cannot create environment. Check Administration write permission and repository plan' | Out-Null
        }
    }
    $scopeArgs += @('--env',$Environment)
}

Write-Host "Target: $target" -ForegroundColor Cyan
Write-Host "Terraform state key: $StateKey" -ForegroundColor Cyan
foreach ($variable in $variables.GetEnumerator()) {
    if ($PSCmdlet.ShouldProcess($target,"Set $($variable.Key)")) {
        Invoke-Cli gh (@('variable','set',$variable.Key,'--body',[string]$variable.Value) + $scopeArgs) "Failed to configure $($variable.Key)" | Out-Null
        Write-Host "Configured $($variable.Key)" -ForegroundColor Green
    }
}
if (-not $WhatIfPreference) {
    Invoke-Cli gh (@('variable','list') + $scopeArgs) 'Cannot list configured variables' | Out-Host
}
