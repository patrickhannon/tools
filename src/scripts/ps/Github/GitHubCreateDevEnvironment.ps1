$repo = "Hannon-Enterprises-LLC/us-hannonenterprisesllc-api"
$environment = "dev"

gh repo view $repo

gh api --method PUT "repos/$repo/environments/$environment"