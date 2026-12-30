$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
    $env:TEXINPUTS = "$repoRoot;$env:TEXINPUTS"
    $env:LUAINPUTS = "$repoRoot;$env:LUAINPUTS"

    $samples = @(
        "sample-english-18c",
        "sample-english-17c",
        "sample-multilingual"
    )

    foreach ($name in $samples) {
        $tex = Join-Path $PSScriptRoot "$name.tex"
        Write-Host "=== Compiling $name.tex ==="
        lualatex --interaction=nonstopmode --halt-on-error --output-directory="$PSScriptRoot" "$tex"
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Failed to compile $name.tex (exit code $LASTEXITCODE)."
            exit $LASTEXITCODE
        }
        foreach ($ext in @("aux", "log", "out")) {
            $aux = Join-Path $PSScriptRoot "$name.$ext"
            if (Test-Path $aux) {
                Remove-Item -Path $aux -Force
            }
        }
    }
    Write-Host "=== All sample PDFs built cleanly. ==="
} finally {
    Pop-Location
}
