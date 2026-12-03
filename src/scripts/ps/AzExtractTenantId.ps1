<#
Tenant ID: 5187a1a8-f9cd-46ed-8c75-11a891247bb0
#>
$subscriptionId = "4aad3aaf-1575-4b1f-8c0d-e9e8c9563f09"

$url = "https://management.azure.com/subscriptions/$subscriptionId`?api-version=2022-12-01"

$response = curl.exe -sS -D - -o NUL $url
if ($LASTEXITCODE -ne 0) {
    throw "Failed to retrieve response headers (curl exit code: $LASTEXITCODE)."
}

if (($response -join "`n") -match 'login\.(windows\.net|microsoftonline\.com)/([a-fA-F0-9-]{36})') {
    $tenantId = $Matches[2]
    Write-Host "Tenant ID: $tenantId"
} else {
    Write-Host "Unable to determine tenant ID."
    $response
}

az logout
az account clear

az login --tenant "5187a1a8-f9cd-46ed-8c75-11a891247bb0" --allow-no-subscriptions

az logout
az account clear
az login --use-device-code --allow-no-subscriptions

<#
#AdminHaLLC;Tavo656820
@AdminHaLLC#EXT#@patrickjosephhannonoutlook.onmicrosoft.com
patrickjosephhannon@outlook.com
AdminHaLLC@patrickjosephhannonoutlook.onmicrosoft.com

No     Subscription name       Subscription ID                       Tenant
-----  ----------------------  ------------------------------------  ------------------------------------
[1]    Azure subscription      135cfae9-54fd-43e2-bb1b-a4ebc884d023  5187a1a8-f9cd-46ed-8c75-11a891247bb0
[2] *  Hannon Enterprises LLC  4aad3aaf-1575-4b1f-8c0d-e9e8c9563f09  5187a1a8-f9cd-46ed-8c75-11a891247bb0
[3]    PoC Subscription        a07e1329-e13a-4c90-babc-03a38e8d3000  5187a1a8-f9cd-46ed-8c75-11a891247bb0


#>
az login --tenant "5187a1a8-f9cd-46ed-8c75-11a891247bb0"
az account show --output table

#Verify the subscription before deleting it
az account show `
  --subscription "135cfae9-54fd-43e2-bb1b-a4ebc884d023" `
  --output table

#Check whether it contains any existing resources:
az resource list `
  --subscription "135cfae9-54fd-43e2-bb1b-a4ebc884d023" `
  --output table

#Cancel the unwanted subscription:
