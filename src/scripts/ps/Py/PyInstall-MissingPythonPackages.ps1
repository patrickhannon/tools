param(
    [string]$PythonExecutable = 'python'
)

$ErrorActionPreference = 'Stop'

$checkCode = @'
from importlib import metadata

requirements = {
    "scikit-learn": "1.2.2",
    "tensorflow": "2.15.0",
    "keras": "2.15.0",
    "transformers": "4.35.2",
}

for name, minimum in requirements.items():
    try:
        metadata.version(name)
    except metadata.PackageNotFoundError:
        print(f"{name}>={minimum}")
'@

$missing = @($checkCode | & $PythonExecutable -)
if ($LASTEXITCODE -ne 0) {
    throw 'Could not check the Python environment.'
}

if ($missing.Count -eq 0) {
    Write-Host 'No missing packages found.'
    exit 0
}

& $PythonExecutable -m pip install @missing
if ($LASTEXITCODE -ne 0) {
    throw 'Package installation failed.'
}