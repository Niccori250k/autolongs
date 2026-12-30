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

    $tests = @(
        "test-rules.tex",
        "test-babel.tex",
        "test-polyglossia.tex"
    )

    foreach ($t in $tests) {
        Write-Host "=== Running $t ==="
        lualatex --interaction=nonstopmode --halt-on-error --output-directory="$outDir" "$PSScriptRoot\$t"
        if ($LASTEXITCODE -ne 0) {
            Write-Error "autolongs test $t failed with exit code $LASTEXITCODE."
            exit $LASTEXITCODE
        }
    }
    Write-Host "=== All autolongs test suites passed. ==="
} finally {
    Pop-Location
}
