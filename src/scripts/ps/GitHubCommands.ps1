winget install --id GitHub.cli
gh auth login

#Grant GitHub CLI access to your projects:
gh auth refresh -h github.com -s project
gh project view 1 --owner Hannon-Enterprises-LLC