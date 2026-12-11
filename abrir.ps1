# NODO - Lanzador portable desde GitHub
# Descarga en TEMP, ejecuta y limpia los archivos temporales al cerrar.

$ErrorActionPreference = 'Stop'

$repo = 'toncew-sys/NODO'
$branch = 'main'

$tempRoot = Join-Path $env:TEMP (
    'NODO-Portable-' + [guid]::NewGuid().ToString('N')
)

$zipPath = Join-Path $tempRoot 'NODO.zip'
$extractDir = Join-Path $tempRoot 'extract'

try {
    if ($env:OS -ne 'Windows_NT') {
        throw 'NODO solo funciona en Windows 10/11.'
    }

    if ($PSVersionTable.PSVersion -lt [version]'5.1') {
        throw 'Se requiere Windows PowerShell 5.1 o superior.'
    }

    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

    Write-Host '====================================' -ForegroundColor Red
    Write-Host '          NODO PORTABLE' -ForegroundColor White
    Write-Host '====================================' -ForegroundColor Red

    Write-Host 'Descargando NODO desde GitHub...' -ForegroundColor Cyan

    $url = "https://github.com/$repo/archive/refs/heads/$branch.zip"

    Invoke-WebRequest -Uri $url -OutFile $zipPath -UseBasicParsing

    Write-Host 'Extrayendo archivos...' -ForegroundColor Cyan

    Expand-Archive -LiteralPath $zipPath -DestinationPath $extractDir -Force

    $launcher = Get-ChildItem -LiteralPath $extractDir `
        -Filter 'Launch-NODO.ps1' -File -Recurse |
        Select-Object -First 1

    if (-not $launcher) {
        throw 'No se encontró Launch-NODO.ps1 en el repositorio.'
    }

    $source = $launcher.Directory.FullName

    $requiredFiles = @(
        'NODO.ps1',
        'NODO.xaml',
        'Modules',
        'Config'
    )

    foreach ($item in $requiredFiles) {
        $path = Join-Path $source $item

        if (-not (Test-Path -LiteralPath $path)) {
            throw "Falta un componente requerido: $item"
        }
    }

    # Los datos del usuario se guardan fuera de TEMP.
    $dataHome = Join-Path $env:LOCALAPPDATA 'NODO-Data'

    New-Item -ItemType Directory -Path $dataHome -Force |
        Out-Null

    $env:NODO_DATA_HOME = $dataHome

    Write-Host 'Iniciando NODO...' -ForegroundColor Green

    # Ejecutar sin solicitar administrador automáticamente.
    $arguments = '-NoProfile -ExecutionPolicy Bypass -STA -File "{0}"' -f $launcher.FullName

    $process = Start-Process `
        -FilePath 'powershell.exe' `
        -ArgumentList $arguments `
        -PassThru `
        -Wait

    if ($process.ExitCode -ne 0) {
        Write-Warning "NODO terminó con código $($process.ExitCode)."
    }
}
catch {
    Write-Host ''
    Write-Host 'ERROR AL INICIAR NODO:' -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Yellow
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot `
            -Recurse -Force -ErrorAction SilentlyContinue
    }

    Write-Host ''
    Write-Host 'Archivos temporales eliminados.' -ForegroundColor Green
    Write-Host 'Los datos del usuario se conservan en NODO-Data.' -ForegroundColor DarkGray
}
