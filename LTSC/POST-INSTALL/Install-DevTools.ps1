[CmdletBinding(SupportsShouldProcess = $true)]
param([switch]$IncludeNativeBuildTools)

$ErrorActionPreference = 'Stop'
$packages = @(
    @{ Id = 'Git.Git'; Name = 'Git' },
    @{ Id = 'Microsoft.VisualStudioCode'; Name = 'Visual Studio Code' },
    @{ Id = 'Rustlang.Rustup'; Name = 'Rustup (Rust/Cargo)' },
    @{ Id = 'Python.Python.3.13'; Name = 'Python 3.13' },
    @{ Id = 'OpenJS.NodeJS.LTS'; Name = 'Node.js LTS' },
    @{ Id = 'Microsoft.PowerShell'; Name = 'PowerShell 7' },
    @{ Id = 'Microsoft.WindowsTerminal'; Name = 'Windows Terminal' },
    @{ Id = '7zip.7zip'; Name = '7-Zip' }
)
if ($IncludeNativeBuildTools) {
    $packages += @{ Id = 'Microsoft.VisualStudio.2022.BuildTools'; Name = 'Visual Studio 2022 Build Tools (C++)' }
}

Write-Host 'NODO OS LTSC — entorno de desarrollo POST-INSTALL' -ForegroundColor Cyan
Write-Host 'Se instalarán herramientas de desarrollo mediante WinGet.'
Write-Host 'No se cambiarán ajustes de seguridad de Windows.'

if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
    Write-Error 'WinGet no está disponible. Instala/actualiza App Installer desde Microsoft Store y vuelve a ejecutar este script.'
    exit 1
}
$wingetVersion = winget --version
Write-Host "WinGet detectado: $wingetVersion"
$failed = [System.Collections.Generic.List[string]]::new()

foreach ($package in $packages) {
    Write-Host "==> $($package.Name) [$($package.Id)]" -ForegroundColor Yellow
    if (-not $PSCmdlet.ShouldProcess($package.Name, 'Instalar con WinGet')) { continue }
    $args = @('install', '--id', $package.Id, '--exact', '--source', 'winget', '--accept-source-agreements', '--accept-package-agreements', '--silent', '--disable-interactivity')
    & winget @args
    if ($LASTEXITCODE -ne 0) {
        $failed.Add("$($package.Name) (código $LASTEXITCODE)")
        Write-Warning "No se pudo confirmar la instalación de $($package.Name)."
    }
}

Write-Host ''
if ($failed.Count -eq 0) {
    Write-Host 'Proceso terminado. Reinicia la sesión si alguna herramienta lo solicita.' -ForegroundColor Green
} else {
    Write-Warning 'Algunos paquetes no se instalaron correctamente:'
    $failed | ForEach-Object { Write-Warning " - $_" }
}
Write-Host ''
Write-Host 'Verificación manual recomendada:'
Write-Host '  git --version'
Write-Host '  rustc --version'
Write-Host '  cargo --version'
Write-Host '  python --version'
Write-Host '  node --version'
Write-Host '  pwsh --version'
Write-Host ''
Write-Host 'Si instalaste Build Tools, abre Visual Studio Installer y confirma el workload Desktop development with C++ y un Windows SDK.'