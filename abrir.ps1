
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
        throw 'Se requiere PowerShell 5.1 o superior.'
    }

    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

    Write-Host ''
    Write-Host '====================================' -ForegroundColor Red
    Write-Host '            NODO PORTABLE' -ForegroundColor White
    Write-Host '====================================' -ForegroundColor Red
    Write-Host ''

    Write-Host 'Descargando NODO desde GitHub...' -ForegroundColor Cyan

    $url = "https://github.com/$repo/archive/refs/heads/$branch.zip"

    Invoke-WebRequest -Uri $url -OutFile $zipPath -UseBasicParsing

    Write-Host 'Extrayendo archivos...' -ForegroundColor Cyan

    Expand-Archive -LiteralPath $zipPath -DestinationPath $extractDir -Force

    $launcher = Get-ChildItem -LiteralPath $extractDir `
        -Filter 'Launch-NODO.ps1' -File -Recurse |
        Select-Object -First 1

    if (-not $launcher) {
        throw 'No se encontro Launch-NODO.ps1.'
    }

    $source = $launcher.Directory.FullName

    foreach ($item in @('NODO.ps1', 'NODO.xaml', 'Modules', 'Config')) {
        $path = Join-Path $source $item

        if (-not (Test-Path -LiteralPath $path)) {
            throw "Falta un componente requerido: $item"
        }
    }

    $dataHome = Join-Path $env:LOCALAPPDATA 'NODO-Data'

    New-Item -ItemType Directory -Path $dataHome -Force | Out-Null

    $env:NODO_DATA_HOME = $dataHome

    Write-Host 'Iniciando NODO...' -ForegroundColor Green

    $arguments = '-NoProfile -ExecutionPolicy Bypass -STA -File "{0}"' -f $launcher.FullName

    $process = Start-Process `
        -FilePath 'powershell.exe' `
        -ArgumentList $arguments `
        -PassThru `
        -Wait

    if ($process.ExitCode -ne 0) {
        Write-Warning "NODO termino con codigo $($process.ExitCode)."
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
    Write-Host 'Los datos se conservan en NODO-Data.' -ForegroundColor DarkGray
}
