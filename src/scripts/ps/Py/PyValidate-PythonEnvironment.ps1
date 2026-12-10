param(
    [string]$PythonExecutable = 'python'
)

$ErrorActionPreference = 'Stop'
if (-not (Get-Command $PythonExecutable -ErrorAction SilentlyContinue)) {
    Write-Host 'FAIL: Python executable not found.' -ForegroundColor Red
    exit 1
}

$validationCode = @'
import sys
from importlib import metadata

try:
    from packaging.version import Version, InvalidVersion
except ImportError:
    try:
        from pip._vendor.packaging.version import Version, InvalidVersion
    except ImportError:
        print('ERROR: Install packaging using python -m pip install packaging', file=sys.stderr)
        sys.exit(2)

requirements = {
    'Python': '3.10.12',
    'pandas': '1.5.3',
    'scikit-learn': '1.2.2',
    'numpy': '1.23.5',
    'tensorflow': '2.15.0',
    'keras': '2.15.0',
    'transformers': '4.35.2',
}
import json
results = []
for name, minimum in requirements.items():
    try:
        installed = '.'.join(map(str, sys.version_info[:3])) if name == 'Python' else metadata.version(name)
        version = Version(installed)
        status = 'PASS' if version >= Version(minimum) and not version.is_prerelease else 'OUTDATED'
    except metadata.PackageNotFoundError:
        installed, status = '-', 'MISSING'
    except InvalidVersion:
        status = 'INVALID'
    results.append(dict(Name=name, Required=minimum, Installed=installed, Status=status))
print(json.dumps(dict(executable=sys.executable, results=results)))
'@

try {
    $output = $validationCode | & $PythonExecutable -
    if ($LASTEXITCODE -ne 0) { throw 'Python validation failed.' }
    $report = $output | ConvertFrom-Json
} catch {
    Write-Host "FAIL: $_" -ForegroundColor Red
    exit 1
}

Write-Host "Python executable: $($report.executable)" -ForegroundColor Cyan
Write-Host ('{0,-16} {1,-12} {2,-20} {3}' -f 'Package', 'Minimum', 'Installed', 'Status')
Write-Host ('-' * 65)
foreach ($item in $report.results) {
    $color = switch ($item.Status) {
        'PASS' { 'Green' }
        'OUTDATED' { 'Yellow' }
        default { 'Red' }
    }
    Write-Host ('{0,-16} {1,-12} {2,-20} {3}' -f $item.Name, $item.Required, $item.Installed, $item.Status) -ForegroundColor $color
}
$failed = @($report.results | Where-Object { $_.Status -ne 'PASS' })
if ($failed.Count -gt 0) {
    Write-Host "FAIL: $($failed.Count) requirement(s) not satisfied." -ForegroundColor Red
    exit 1
}
Write-Host 'PASS: All minimum version requirements satisfied.' -ForegroundColor Green
exit 0
