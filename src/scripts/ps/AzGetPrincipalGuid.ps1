# Web API hosted on App Service
az webapp show --resource-group "bidforservice_resource_grp" --name "bidforservice" --query "identity.principalId" -o tsv

# Worker hosted on Azure Functions
az functionapp show --resource-group "bidforservice_functionsgrp" --name "bidforservice204" --query "identity.principalId" -o tsv