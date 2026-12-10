# Sign in if needed
gh auth login

# Create a new folder for the combined repository
New-Item -ItemType Directory -Path "C:\Working\github\IBM.CodingPractice.Combined"
Copy-Item "C:\Working\github\IBM.CodingPractice" "C:\Working\github\IBM.CodingPractice.Combined\IBM.CodingPractice" -Recurse
Copy-Item "C:\Working\github\IBM.CodingPractice.Node" "C:\Working\github\IBM.CodingPractice.Combined\IBM.CodingPractice.Node" -Recurse
Set-Location "C:\Working\github\IBM.CodingPractice.Combined"

# Exclude generated files and common local secrets
@'
bin/
obj/
TestResults/
node_modules/
.env
.env.*
!.env.example
.vs/
'@ | Set-Content .gitignore

git init -b main
git add .
git status

git commit -m "Initial commit"
gh repo create IBM.CodingPractice --private --source=. --remote=origin --push