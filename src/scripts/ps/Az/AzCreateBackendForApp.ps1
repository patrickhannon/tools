$resourceGroup = "rg-hel-terraform-shared-scus"
$storageAccount = "sthelterraformscus01"
$containerName = "tfstate"
$location = "southcentralus"

az account set --subscription "4aad3aaf-1575-4b1f-8c0d-e9e8c9563f09"

#Create the resource group
az group create `
    --name $resourceGroup `
    --location $location

#Create an economical storage account
az storage account create `
    --name $storageAccount `
    --resource-group $resourceGroup `
    --location $location `
    --sku Standard_LRS `
    --kind StorageV2 `
    --min-tls-version TLS1_2 `
    --allow-blob-public-access false
    
$userId = az ad signed-in-user show --query id -o tsv

$storageId = az storage account show `
    --name $storageAccount `
    --resource-group $resourceGroup `
    --query id -o tsv

#Assign storage permissions
az role assignment create `
    --assignee-object-id $userId `
    --assignee-principal-type User `
    --role "Storage Blob Data Contributor" `
    --scope $storageId    


#Create the Terraform state container    
az storage container create `
    --name $containerName `
    --account-name $storageAccount `
    --auth-mode login

 @Verify your storage container exists   
az storage container list `
    --account-name "sthelterraformscus01" `
    --auth-mode login `
    --output table