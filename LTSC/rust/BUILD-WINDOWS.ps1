[CmdletBinding()]
param(
    [ValidateSet("debug", "release")]
    [string]$Configuration = "release"
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
Push-Location $ProjectRoot
try {
    if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) {
        throw "Rust/Cargo no está instalado. Instala Rust estable desde https://rustup.rs/"
    }

    Write-Host "== NODO OS LTSC: comprobando workspace ==" -ForegroundColor Cyan
    cargo fmt --all -- --check
    if ($LASTEXITCODE -ne 0) { throw "rustfmt encontró formato pendiente." }

    cargo check --workspace
    if ($LASTEXITCODE -ne 0) { throw "cargo check falló." }

    if ($Configuration -eq "release") {
        cargo build --workspace --release
        if ($LASTEXITCODE -ne 0) { throw "La compilación release falló." }
        $Binary = Join-Path $ProjectRoot "target\release\nodo-shell.exe"
    } else {
        cargo build --workspace
        if ($LASTEXITCODE -ne 0) { throw "La compilación debug falló." }
        $Binary = Join-Path $ProjectRoot "target\debug\nodo-shell.exe"
    }

    if (-not (Test-Path $Binary)) { throw "No se encontró el ejecutable esperado: $Binary" }
    Write-Host "Compilación correcta: $Binary" -ForegroundColor Green
    Write-Host "No se ha modificado la shell ni la instalación de Windows."
} finally {
    Pop-Location
}
