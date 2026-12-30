$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
    $env:TEXINPUTS = "$repoRoot;$env:TEXINPUTS"
    $env:LUAINPUTS = "$repoRoot;$env:LUAINPUTS"
    $outDir = Join-Path $PSScriptRoot "build"
    if (-not (Test-Path $outDir)) {
        New-Item -ItemType Directory -Path $outDir | Out-Null
    }
    lualatex --interaction=nonstopmode --halt-on-error --output-directory="$outDir" "$PSScriptRoot\test-rules.tex"
    if ($LASTEXITCODE -ne 0) {
        Write-Error "autolongs test suite failed with exit code $LASTEXITCODE."
        exit $LASTEXITCODE
    }
} finally {
    Pop-Location
}
