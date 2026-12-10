gh auth status --hostname github.com 2>$null

if ($LASTEXITCODE -ne 0) {
    gh auth login --hostname github.com --web --scopes project

    if ($LASTEXITCODE -ne 0) {
        throw "GitHub authentication failed."
    }
}