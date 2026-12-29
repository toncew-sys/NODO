[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [switch]$IncludeNativeBuildTools,
    [switch]$IncludeExtraDevTools,
    [switch]$InstallVSCodeExtensions,
    [switch]$OpenDriverUpdates
)

$ErrorActionPreference = 'Stop'
$corePackages = @(
    @{ Id = 'Git.Git'; Name = 'Git' },
    @{ Id = 'Microsoft.VisualStudioCode'; Name = 'Visual Studio Code' },
    @{ Id = 'Rustlang.Rustup'; Name = 'Rustup (Rust/Cargo)' },
    @{ Id = 'Python.Python.3.13'; Name = 'Python 3.13' },
    @{ Id = 'OpenJS.NodeJS.LTS'; Name = 'Node.js LTS' },
    @{ Id = 'Microsoft.PowerShell'; Name = 'PowerShell 7' },
    @{ Id = 'Microsoft.WindowsTerminal'; Name = 'Windows Terminal' },
    @{ Id = '7zip.7zip'; Name = '7-Zip' },
    @{ Id = 'VideoLAN.VLC'; Name = 'VLC media player' },
    @{ Id = 'Mozilla.Firefox'; Name = 'Firefox' }
)
$extraPackages = @(
    @{ Id = 'GitHub.cli'; Name = 'GitHub CLI' },
    @{ Id = 'Kitware.CMake'; Name = 'CMake' },
    @{ Id = 'Ninja-build.Ninja'; Name = 'Ninja' },
    @{ Id = 'Microsoft.DotNet.SDK.10'; Name = '.NET 10 SDK' }
)
$nativePackages = @(
    @{ Id = 'Microsoft.VisualStudio.2022.BuildTools'; Name = 'Visual Studio 2022 Build Tools' }
)

Write-Host 'NODO OS LTSC — POST-INSTALL' -ForegroundColor Cyan
Write-Host 'Instalación de herramientas mediante WinGet. No se modificarán las protecciones de Windows.'

if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
    throw 'WinGet no está disponible. Instala o actualiza App Installer desde Microsoft Store y vuelve a ejecutar este script.'
}
Write-Host ('WinGet: ' + (winget --version))
$packages = @($corePackages)
if ($IncludeExtraDevTools) { $packages += $extraPackages }
if ($IncludeNativeBuildTools) { $packages += $nativePackages }
$failed = [System.Collections.Generic.List[string]]::new()

foreach ($package in $packages) {
    Write-Host ("`n==> {0} [{1}]" -f $package.Name, $package.Id) -ForegroundColor Yellow
    if (-not $PSCmdlet.ShouldProcess($package.Name, 'Instalar con WinGet')) { continue }
    & winget install --id $package.Id --exact --source winget --accept-source-agreements --accept-package-agreements --silent --disable-interactivity
    if ($LASTEXITCODE -ne 0) {
        $failed.Add("$($package.Name) (código $LASTEXITCODE)")
        Write-Warning "No se pudo confirmar la instalación de $($package.Name). Comprueba el ID y la disponibilidad en WinGet."
    }
}

if ($InstallVSCodeExtensions) {
    $code = Get-Command code.cmd -ErrorAction SilentlyContinue
    if (-not $code) { $code = Get-Command code -ErrorAction SilentlyContinue }
    if ($code) {
        $extensions = @('rust-lang.rust-analyzer','ms-vscode.cpptools','ms-python.python','ms-python.vscode-pylance','ms-vscode.powershell','tamasfe.even-better-toml')
        foreach ($extension in $extensions) {
            Write-Host "Instalando extensión VS Code: $extension"
            & $code.Source --install-extension $extension --force
            if ($LASTEXITCODE -ne 0) { $failed.Add("Extensión VS Code $extension") }
        }
    } else { Write-Warning 'No se encontró el comando code; abre VS Code una vez y vuelve a ejecutar con -InstallVSCodeExtensions.' }
}

if ($OpenDriverUpdates) {
    Write-Host 'Abriendo Windows Update > opciones avanzadas. Revisa las actualizaciones opcionales de controladores y selecciona solo las que correspondan a tu equipo.'
    Start-Process 'ms-settings:windowsupdate-optionalupdates'
}

Write-Host "`nVerificación rápida:"
$checks = @(
    @{ Name = 'Git'; Command = 'git' },
    @{ Name = 'Rust'; Command = 'rustc' },
    @{ Name = 'Cargo'; Command = 'cargo' },
    @{ Name = 'Python'; Command = 'python' },
    @{ Name = 'Node.js'; Command = 'node' },
    @{ Name = 'PowerShell 7'; Command = 'pwsh' },
    @{ Name = 'VS Code'; Command = 'code' }
)
foreach ($check in $checks) {
    $found = Get-Command $check.Command -ErrorAction SilentlyContinue
    if ($found) { Write-Host ("[OK] {0}: {1}" -f $check.Name, $found.Source) -ForegroundColor Green }
    else { Write-Warning ("[FALTA] {0}: {1}" -f $check.Name, $check.Command) }
}

if ($failed.Count -gt 0) {
    Write-Warning 'Instalaciones que requieren revisión:'
    $failed | ForEach-Object { Write-Warning " - $_" }
} else { Write-Host 'Finalizó sin errores reportados por WinGet.' -ForegroundColor Green }

Write-Host "`nIMPORTANTE: para compilar Rust con MSVC, abre Visual Studio Installer y modifica Build Tools para incluir Desktop development with C++, MSVC v143 y Windows 10/11 SDK."
Write-Host 'Los controladores se deben obtener de Windows Update o del fabricante del equipo (Dell, HP, Lenovo, ASUS, Acer, Intel, AMD, NVIDIA, etc.). No se instala Driver Booster ni actualizadores genéricos de terceros.'