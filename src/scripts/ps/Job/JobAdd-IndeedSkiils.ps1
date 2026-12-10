# Copies skills to the Windows clipboard one at a time.
# No browser automation, credentials or network requests.
$skills = @(
'C#','.NET','ASP.NET Core','ASP.NET MVC','Razor Pages','ASP.NET Web API','Entity Framework','ADO.NET','LINQ','ASP.NET Web Forms','Windows Forms','AJAX','Design Patterns','Unit Testing','Integration Testing','Functional Testing','Agile Scrum','JavaScript','TypeScript','HTML','CSS','jQuery','API Architecture','Microservices','Technical Leadership','Microsoft Azure','Azure Functions','Azure App Service','Azure Logic Apps','Azure Cosmos DB','Azure DevOps','CI/CD','YAML','ARM Templates','Terraform','Infrastructure as Code','Docker','Kubernetes','Azure Kubernetes Service (AKS)','Git','GitHub','Team Foundation Server (TFS)','Cloud-Native Applications','SQL Server','T-SQL','Oracle','SSIS','SSRS','SSDT','Biml','REST APIs','SOAP','JSON','XML','SpecFlow','Selenium','Postman','OpenAPI','SonarQube','Checkmarx','Visual Studio','JetBrains Rider','Visual Studio Code','PowerShell','Bash','Windows','Linux'
)
$state = Join-Path $PSScriptRoot 'IndeedSkills.progress.txt'
$completed = @()
if (Test-Path $state) { $completed = @(Get-Content $state) }
Write-Host 'Open Indeed Add skill in Chrome. Paste each copied skill and save manually.'
for ($i=0; $i -lt $skills.Count; $i++) {
    $skill = $skills[$i]
    if ($completed -contains $skill) { continue }
    Set-Clipboard -Value $skill
    Write-Host "[$($i+1)/$($skills.Count)] Copied: $skill" -ForegroundColor Cyan
    do {
        $choice = Read-Host 'After saving in Indeed press Enter; S = skip, Q = quit, C = copy again'
        if ($choice -eq 'c') { Set-Clipboard -Value $skill }
    } while ($choice -notin @('', 's', 'q'))
    if ($choice -eq 'q') { return }
    if ($choice -eq '') { Add-Content -Path $state -Value $skill -Encoding UTF8; $completed += $skill }
}
Write-Host "Confirmed: $($completed.Count) of $($skills.Count). Run again to revisit skipped skills."
