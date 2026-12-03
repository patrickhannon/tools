
$organization = "Hannon-Enterprises-LLC"
$repository = "$organization/us-hannonenterprisesllc-api"
$projectNumber = 1

$workItems = @(
    @{ Title = "Configure GitHub branch protection"; Priority = "High" }
    @{ Title = "Establish .NET 10 solution architecture"; Priority = "High" }
    @{ Title = "Implement CI/CD GitHub Actions"; Priority = "High" }
    @{ Title = "Implement Walmart API authentication"; Priority = "High" }
    @{ Title = "Implement Walmart inventory integration"; Priority = "High" }
    @{ Title = "Configure Azure infrastructure using Terraform"; Priority = "High" }
    @{ Title = "Implement unit and integration tests"; Priority = "High" }
    @{ Title = "Configure Azure Key Vault"; Priority = "High" }
    @{ Title = "Implement Walmart order management"; Priority = "Medium" }
    @{ Title = "Implement eBay Marketplace integration"; Priority = "Medium" }
    @{ Title = "Implement Amazon Selling Partner integration"; Priority = "Medium" }
    @{ Title = "Create centralized inventory database"; Priority = "Medium" }
    @{ Title = "Create React administration dashboard"; Priority = "Medium" }
    @{ Title = "Implement centralized logging"; Priority = "Medium" }
)

# Validate repository access
gh repo view $repository
if ($LASTEXITCODE -ne 0) {
    throw "Repository is not accessible."
}

# Validate project access
gh project view $projectNumber --owner $organization
if ($LASTEXITCODE -ne 0) {
    throw "Project is not accessible."
}

# Create priority labels
gh label create "priority: high" `
    --color "D93F0B" --repo $repository --force

gh label create "priority: medium" `
    --color "FBCA04" --repo $repository --force

# Retrieve existing issues to avoid duplicates
$existingIssues = gh issue list `
    --repo $repository `
    --state all `
    --limit 1000 `
    --json title,url | ConvertFrom-Json

foreach ($item in $workItems) {

    $title = $item.Title
    $priority = $item.Priority
    $label = "priority: $($priority.ToLower())"

    Write-Host "Processing: $title" -ForegroundColor Cyan

    $existing = $existingIssues |
        Where-Object { $_.title -eq $title } |
        Select-Object -First 1

    if ($existing) {
        $issueUrl = $existing.url
        Write-Host "Issue already exists." -ForegroundColor Yellow
    }
    else {
        $body = @"
## Objective

$title

## Priority

$priority

## Acceptance Criteria

- [ ] Implementation completed
- [ ] Unit tests added where applicable
- [ ] Integration tests added where applicable
- [ ] Documentation updated
- [ ] Build and validation checks pass
- [ ] Pull request completed
"@

        $issueUrl = gh issue create `
            --repo $repository `
            --title $title `
            --body $body `
            --label $label

        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Failed to create: $title"
            continue
        }
    }

    gh project item-add $projectNumber `
        --owner $organization `
        --url $issueUrl

    if ($LASTEXITCODE -eq 0) {
        Write-Host "Imported successfully." -ForegroundColor Green
    }
    else {
        Write-Warning "Check project membership for: $title"
    }
}

Write-Host "Import completed." -ForegroundColor Green
