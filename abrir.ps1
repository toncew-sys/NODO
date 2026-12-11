$ErrorActionPreference = 'Stop'
# NODO - Lanzador portable desde GitHub (Windows PowerShell 5.1+)
# Descarga a TEMP, ejecuta NODO y elimina la copia temporal al cerrar.
$repo = 'toncew-sys/NODO'
$branch = 'main'
$tempRoot = Join-Path $env:TEMP ('NODO-Portable-' + [guid]::NewGuid().ToString('N'))
$zipPath = Join-Path $tempRoot 'NODO.zip'
$extractDir = Join-Path $tempRoot 'extract'

try {
    if ($env:OS -ne 'Windows_NT') { throw 'NODO solo funciona en Windows 10/11.' }
    if ($PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere Windows PowerShell 5.1 o superior.' }
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null
    Write-Host 'Descargando NODO desde GitHub...' -ForegroundColor Cyan
    $url = "https://github.com/$repo/archive/refs/heads/$branch.zip"
    Invoke-WebRequest -Uri $url -OutFile $zipPath -UseBasicParsing

    Write-Host 'Extrayendo archivos temporalmente...' -ForegroundColor Cyan
    Expand-Archive -LiteralPath $zipPath -DestinationPath $extractDir -Force

    $launcher = Get-ChildItem -LiteralPath $extractDir -Filter 'Launch-NODO.ps1' -File -Recurse | Select-Object -First 1
    if (-not $launcher) { throw 'No se encontró Launch-NODO.ps1 en la rama main.' }
    $source = $launcher.Directory.FullName
    foreach ($required in @('NODO.ps1','NODO.xaml','Modules','Config','Assets')) {
        if (-not (Test-Path -LiteralPath (Join-Path $source $required))) { throw "Falta un componente requerido: $required" }
    }

    # Los datos del usuario se conservan fuera de la carpeta temporal.
    $dataHome = Join-Path $env:LOCALAPPDATA 'NODO-Data'
    if (-not (Test-Path -LiteralPath $dataHome)) {
        New-Item -ItemType Directory -Path $dataHome -Force | Out-Null
    }
    $env:NODO_DATA_HOME = $dataHome

    Write-Host 'Abriendo NODO...' -ForegroundColor Green
    $arguments = '-NoProfile -ExecutionPolicy Bypass -STA -File "{0}"' -f $launcher.FullName
    $process = Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $arguments -PassThru -Wait
    if ($process.ExitCode -ne 0) { Write-Warning ("NODO terminó con código {0}." -f $process.ExitCode) }
}
catch {
    Write-Host ("No se pudo abrir NODO: " + $_.Exception.Message) -ForegroundColor Red
    Write-Host 'Revisa tu conexión y que el repositorio tenga los archivos completos.' -ForegroundColor Yellow
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host 'La copia temporal de NODO se limpió. Tus datos se conservan en %LOCALAPPDATA%\NODO-Data.' -ForegroundColor DarkGray
}
