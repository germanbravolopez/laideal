# scripts/check.ps1 - build La Ideal and run every test suite, as CI's build job does; stops at
# the first failure with a non-zero exit code. The /verify skill runs it before work is called done.
#
#   scripts\check.ps1                   build + every suite
#   scripts\check.ps1 -Filter <regex>   build + only the matching suites (ctest -R)
#   scripts\check.ps1 -Docs             also build the documentation site (mkdocs build)
#
# The build and test commands are not repeated here: they are `.\make.ps1 test`, the target
# ci.yml runs. It puts the toolchain on PATH itself (C:\Qt\Tools\Ninja, C:\Qt\Tools\CMake_64\bin,
# C:\Qt\Tools\mingw1120_64\bin, C:\Qt\6.4.3\mingw_64\bin), configures build\ with
# `cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release` when it has no build.ninja, runs
# `cmake --build build`, then `ctest --test-dir build --output-on-failure --no-tests=error
# --timeout 120 -j 4`.
#
# The aeat_xsd test needs Python with lxml (python -m pip install lxml); without it the test is
# skipped, not failed, and the AEAT XML goes unchecked. -Docs needs `pip install ".[docs]"`.

[CmdletBinding()]
param(
    [string]$Filter,
    [switch]$Docs
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot

$hasLxml = $false
if (Get-Command python -ErrorAction SilentlyContinue) {
    $ErrorActionPreference = 'Continue'
    & python -c "import lxml" 2>$null
    $hasLxml = $LASTEXITCODE -eq 0
    $ErrorActionPreference = 'Stop'
}
if (-not $hasLxml) {
    Write-Host "check: Python lxml not found, aeat_xsd will be skipped (python -m pip install lxml)" -ForegroundColor Yellow
}

$makeParams = @{ Target = 'test' }
if ($Filter) { $makeParams.Filter = $Filter }
& (Join-Path $Root 'make.ps1') @makeParams
if ($LASTEXITCODE -ne 0) {
    Write-Host "check: build or tests failed (exit code $LASTEXITCODE)" -ForegroundColor Red
    exit $LASTEXITCODE
}

if ($Docs) {
    if (-not (Get-Command mkdocs -ErrorAction SilentlyContinue)) {
        Write-Host 'check: mkdocs not found (pip install ".[docs]")' -ForegroundColor Red
        exit 1
    }
    Push-Location $Root
    try {
        # Only the exit code decides: mkdocs prints its warnings on stderr.
        $ErrorActionPreference = 'Continue'
        & mkdocs build
        $code = $LASTEXITCODE
        $ErrorActionPreference = 'Stop'
    } finally {
        Pop-Location
    }
    if ($code -ne 0) {
        Write-Host "check: mkdocs build failed (exit code $code)" -ForegroundColor Red
        exit $code
    }
}

Write-Host "check: OK" -ForegroundColor Green
exit 0
