#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$IsoPath,

    [string]$ExpectedSha256 = '27d3571f2ab028e60c80b104084d96ebd2a0e910da5a1bea4a126f352f44d180',

    [string]$ReportPath = (Join-Path -Path $PWD -ChildPath 'NODO-LTSC-source-report.txt')
)

$ErrorActionPreference = 'Stop'

function Write-ReportLine {
    param([string]$Text)
    $Text | Tee-Object -FilePath $ReportPath -Append
}

if (Test-Path -LiteralPath $ReportPath) {
    Remove-Item -LiteralPath $ReportPath -Force
}

Write-ReportLine 'NODO OS LTSC 2024 - inventario de medio fuente'
Write-ReportLine ('Fecha: ' + (Get-Date -Format o))
Write-ReportLine ('ISO: ' + (Resolve-Path -LiteralPath $IsoPath).Path)
Write-ReportLine ('Tamaño (bytes): ' + (Get-Item -LiteralPath $IsoPath).Length)

$hash = (Get-FileHash -LiteralPath $IsoPath -Algorithm SHA256).Hash.ToLowerInvariant()
Write-ReportLine ('SHA-256 calculado: ' + $hash)
Write-ReportLine ('SHA-256 anunciado por el host: ' + $ExpectedSha256.ToLowerInvariant())
if ($hash -eq $ExpectedSha256.ToLowerInvariant()) {
    Write-ReportLine 'Coincidencia con el hash anunciado por el host: SI'
    Write-ReportLine 'ADVERTENCIA: esto NO demuestra autenticidad; el hash debe cotejarse con Microsoft/canal de licenciamiento oficial.'
} else {
    Write-ReportLine 'Coincidencia con el hash anunciado por el host: NO'
    throw 'El hash local no coincide con el hash anunciado. No continúes con la personalización.'
}

$diskImage = $null
try {
    $diskImage = Mount-DiskImage -ImagePath (Resolve-Path -LiteralPath $IsoPath).Path -Access ReadOnly -PassThru
    $volume = $diskImage | Get-Volume | Where-Object DriveLetter | Select-Object -First 1
    if (-not $volume) { throw 'No se pudo localizar la unidad montada de la ISO.' }
    $root = $volume.DriveLetter + ':\'
    Write-ReportLine ('Unidad montada en solo lectura: ' + $root)

    $wim = Join-Path $root 'sources\install.wim'
    $esd = Join-Path $root 'sources\install.esd'
    if (Test-Path -LiteralPath $wim) {
        $imageFile = $wim
    } elseif (Test-Path -LiteralPath $esd) {
        $imageFile = $esd
    } else {
        throw 'No se encontró sources\install.wim ni sources\install.esd.'
    }

    Write-ReportLine ('Imagen de instalación: ' + $imageFile)
    $dism = Join-Path $env:WINDIR 'System32\dism.exe'
    $output = & $dism /English /Get-WimInfo /WimFile:$imageFile 2>&1
    $exitCode = $LASTEXITCODE
    $output | ForEach-Object { Write-ReportLine ([string]$_) }
    if ($exitCode -ne 0) { throw ('DISM /Get-WimInfo terminó con código ' + $exitCode) }
    Write-ReportLine 'Resultado: inventario completado. La ISO no fue modificada.'
} finally {
    if ($diskImage) {
        Dismount-DiskImage -ImagePath (Resolve-Path -LiteralPath $IsoPath).Path -ErrorAction SilentlyContinue
    }
}

Write-ReportLine ('Informe guardado en: ' + $ReportPath)
