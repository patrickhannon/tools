$userId = "e020c4b0-7568-4b6b-a4a0-2292ef6bd9e9"

$email = "patrickjosephhannon@outlook.com"

$body = @{
    mail = $email
} | ConvertTo-Json -Compress

$body | Set-Content -Path "user-update.json"

az rest `
  --method PATCH `
  --uri "https://graph.microsoft.com/v1.0/users/$userId" `
  --headers "Content-Type=application/json" `
  --body "@user-update.json"

<#
PS C:\Working\github\us-hannonenterprises-llc-infra\terraform\azure-web-api-terraform> az ad signed-in-user show --query "{Name:displayName,Email:mail,UPN:userPrincipalName,ObjectID:id}" -o json
{
  "Email": "patrickjosephhannon@outlook.com",
  "Name": "Shaun Hannon",
  "ObjectID": "e020c4b0-7568-4b6b-a4a0-2292ef6bd9e9",
  "UPN": "patrickjosephhannon_outlook.com#EXT#@AdatumLab123456pjh.onmicrosoft.com"
}
#>

az role assignment create `
  --assignee-object-id "e020c4b0-7568-4b6b-a4a0-2292ef6bd9e9" `
  --assignee-principal-type User `
  --role "Contributor" `
  --scope "/subscriptions/4aad3aaf-1575-4b1f-8c0d-e9e8c9563f09"