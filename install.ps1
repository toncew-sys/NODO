# NODO - Instalador oficial para Windows PowerShell 5.1+
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$repo = 'toncew-sys/NODO'
$branch = 'main'
$installDir = Join-Path $env:LOCALAPPDATA 'Programs\NODO'
$tempRoot = Join-Path $env:TEMP ('NODO-Install-' + [guid]::NewGuid().ToString('N'))
$zipPath = Join-Path $tempRoot 'NODO.zip'
$extractDir = Join-Path $tempRoot 'extract'
function Say($s) { Write-Host $s -ForegroundColor Cyan }
try {
    if ($env:OS -ne 'Windows_NT') { throw 'Este instalador solo funciona en Windows.' }
    if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere Windows PowerShell 5.1 o superior.' }
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null
    Say 'Descargando NODO desde GitHub...'
    $url = "https://github.com/$repo/archive/refs/heads/$branch.zip"
    Invoke-WebRequest -Uri $url -OutFile $zipPath -UseBasicParsing
    Say 'Comprobando y extrayendo archivos...'
    Expand-Archive -LiteralPath $zipPath -DestinationPath $extractDir -Force
    $launcher = Get-ChildItem -LiteralPath $extractDir -Filter 'Launch-NODO.ps1' -File -Recurse | Select-Object -First 1
    if (-not $launcher) { throw 'El repositorio no contiene Launch-NODO.ps1. Comprueba que los archivos estén en la rama main.' }
    $source = $launcher.Directory.FullName
    foreach ($required in @('NODO.ps1','NODO.xaml','Modules','Config','Assets')) {
        if (-not (Test-Path -LiteralPath (Join-Path $source $required))) { throw "Falta un componente requerido: $required" }
    }
    Say "Instalando en $installDir ..."
    New-Item -ItemType Directory -Path $installDir -Force | Out-Null
    Copy-Item -Path (Join-Path $source '*') -Destination $installDir -Recurse -Force
    $cmd = Join-Path $installDir 'Iniciar NODO.cmd'
    if (-not (Test-Path -LiteralPath $cmd)) { throw 'No se encontró Iniciar NODO.cmd después de copiar los archivos.' }
    $desktop = [Environment]::GetFolderPath('Desktop')
    $startMenu = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
    $shell = New-Object -ComObject WScript.Shell
    foreach ($shortcutPath in @((Join-Path $desktop 'NODO.lnk'), (Join-Path $startMenu 'NODO.lnk'))) {
        $shortcut = $shell.CreateShortcut($shortcutPath)
        $shortcut.TargetPath = $cmd
        $shortcut.WorkingDirectory = $installDir
        $shortcut.Description = 'Abrir NODO System Optimizer'
        $shortcut.Save()
    }
    Say 'NODO se instaló correctamente.'
    Write-Host 'Se crearon accesos directos en el Escritorio y el menú Inicio.' -ForegroundColor Green
    $answer = Read-Host '¿Quieres abrir NODO ahora? (S/N)'
    if ($answer -match '^(S|SI|Y|YES)$') { Start-Process -FilePath $cmd -WorkingDirectory $installDir }
} catch {
    Write-Host ("Error al instalar NODO: " + $_.Exception.Message) -ForegroundColor Red
    exit 1
} finally {
    if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue }
}
