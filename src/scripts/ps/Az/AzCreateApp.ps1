az ad app create `
    --display-name "sp-hel-api-github-dev-scus" `
    --sign-in-audience AzureADMyOrg `
    --query appId `
    --output tsv