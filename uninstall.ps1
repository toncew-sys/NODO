# NODO - Desinstalador
$ErrorActionPreference = 'Stop'
$installDir = Join-Path $env:LOCALAPPDATA 'Programs\NODO'
$desktop = [Environment]::GetFolderPath('Desktop')
$startMenu = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
foreach ($p in @((Join-Path $desktop 'NODO.lnk'), (Join-Path $startMenu 'NODO.lnk'))) {
    if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
}
if (Test-Path -LiteralPath $installDir) {
    # Conserva datos locales antes de retirar los archivos del programa.
    $dataBackup = Join-Path $env:LOCALAPPDATA 'NODO-UserData'
    foreach ($folder in @('Config','Backups','Logs','Reports')) {
        $from = Join-Path $installDir $folder
        if (Test-Path -LiteralPath $from) {
            New-Item -ItemType Directory -Path $dataBackup -Force | Out-Null
            Copy-Item -LiteralPath $from -Destination (Join-Path $dataBackup $folder) -Recurse -Force
        }
    }
    $cmdFile = Join-Path $env:TEMP ('NODO-uninstall-' + [guid]::NewGuid().ToString('N') + '.cmd')
    @('@echo off','ping 127.0.0.1 -n 3 > nul',('rmdir /s /q "{0}"' -f $installDir),'del "%~f0"') | Set-Content -LiteralPath $cmdFile -Encoding ASCII
    Start-Process -FilePath 'cmd.exe' -ArgumentList @('/c', ('"{0}"' -f $cmdFile)) -WindowStyle Hidden
}
Write-Host 'NODO se desinstaló. Se conservaron los datos locales en %LOCALAPPDATA%\NODO-UserData.' -ForegroundColor Green
