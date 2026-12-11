# NODO - Cleaning.ps1
# Limpieza selectiva y segura. Solo se tocan carpetas de cache y temporales conocidas; nunca documentos, escritorio ni descargas.

function Get-NodoCleanCategories {
    # Resolver las carpetas desde Windows y usar alternativas si una variable
    # de entorno no esta disponible dentro de un runspace.
    $la = [Environment]::GetFolderPath([System.Environment+SpecialFolder]::LocalApplicationData)
    if ([string]::IsNullOrWhiteSpace($la)) { $profile = [Environment]::GetFolderPath([System.Environment+SpecialFolder]::UserProfile); if ($profile) { $la = Join-Path -Path $profile -ChildPath 'AppData\Local' } }
    $win = [Environment]::GetEnvironmentVariable('windir')
    if ([string]::IsNullOrWhiteSpace($win)) { $sys = [Environment]::SystemDirectory; if ($sys) { $win = [IO.Directory]::GetParent($sys).FullName } }
    $programData = [Environment]::GetEnvironmentVariable('ProgramData')
    if ([string]::IsNullOrWhiteSpace($programData)) { $programData = [Environment]::GetFolderPath([System.Environment+SpecialFolder]::CommonApplicationData); if (-not $programData) { $programData = Join-Path -Path ([IO.Path]::GetPathRoot([Environment]::SystemDirectory)) -ChildPath 'ProgramData' } }
    $temp = [Environment]::GetEnvironmentVariable('TEMP')
    if ([string]::IsNullOrWhiteSpace($temp)) { $temp = [IO.Path]::GetTempPath() }; if ([string]::IsNullOrWhiteSpace($la) -or [string]::IsNullOrWhiteSpace($win) -or [string]::IsNullOrWhiteSpace($programData)) { throw 'Windows no devolvio las rutas base necesarias para la limpieza.' }
    $cats = @(
        @{ Id = 'usertemp';  Name = 'Temporales del usuario';            Desc = 'Archivos temporales que dejan los programas.'; Default = $true;  Paths = @($temp) },
        @{ Id = 'wintemp';   Name = 'Temporales de Windows';             Desc = 'Carpeta Temp del sistema.'; Default = $true;  Paths = @((Join-Path -Path $win -ChildPath 'Temp')) },
        @{ Id = 'wucache';   Name = 'Cache de Windows Update';           Desc = 'Descargas de actualizaciones ya instaladas.'; Default = $true;  Paths = @((Join-Path -Path $win -ChildPath 'SoftwareDistribution\Download')) },
        @{ Id = 'dopt';      Name = 'Cache de Optimizacion de entrega';  Desc = 'Piezas de actualizaciones compartidas.'; Default = $true;  Paths = @((Join-Path -Path $win -ChildPath 'ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache')) },
        @{ Id = 'wer';       Name = 'Informes de errores y volcados';   Desc = 'Reportes de fallos y minivolcados antiguos.'; Default = $true;  Paths = @((Join-Path -Path $programData -ChildPath 'Microsoft\Windows\WER\ReportQueue'), (Join-Path -Path $programData -ChildPath 'Microsoft\Windows\WER\ReportArchive'), (Join-Path -Path $la -ChildPath 'CrashDumps'), (Join-Path -Path $win -ChildPath 'Minidump')) },
        @{ Id = 'browsers';  Name = 'Cache de navegadores';              Desc = 'Chrome, Edge, Brave y Firefox. No toca contrasenas ni historial.'; Default = $true;  Paths = @() },
        @{ Id = 'thumbs';    Name = 'Cache de miniaturas';               Desc = 'Se regenera sola. Los archivos en uso se omiten.'; Default = $false; Paths = @() },
        @{ Id = 'shaders';   Name = 'Cache de shaders (DirectX/NVIDIA/AMD)'; Desc = 'Puede causar tirones la primera vez que abras cada juego.'; Default = $false; Paths = @((Join-Path -Path $la -ChildPath 'D3DSCache'), (Join-Path -Path $la -ChildPath 'NVIDIA\DXCache'), (Join-Path -Path $la -ChildPath 'NVIDIA\GLCache'), (Join-Path -Path $la -ChildPath 'AMD\DxCache')) },
        @{ Id = 'recycle';   Name = 'Papelera de reciclaje';             Desc = 'Se vacia solo con tu confirmacion.'; Default = $false; Paths = @() }
    )
    # navegadores
    $b = @()
    foreach ($root in @((Join-Path -Path $la -ChildPath 'Google\Chrome\User Data'), (Join-Path -Path $la -ChildPath 'Microsoft\Edge\User Data'), (Join-Path -Path $la -ChildPath 'BraveSoftware\Brave-Browser\User Data'))) {
        if (Test-Path -LiteralPath $root) {
            foreach ($p in @(Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'Default' -or $_.Name -like 'Profile *' })) {
                foreach ($c in 'Cache', 'Code Cache', 'GPUCache') { $b += (Join-Path -Path $p.FullName -ChildPath $c) }
            }
        }
    }
    $ff = Join-Path -Path $la -ChildPath 'Mozilla\Firefox\Profiles'
    if (Test-Path -LiteralPath $ff) { foreach ($p in @(Get-ChildItem -LiteralPath $ff -Directory -ErrorAction SilentlyContinue)) { $b += (Join-Path -Path $p.FullName -ChildPath 'cache2') } }
    $cb = $cats | Where-Object { $_.Id -eq 'browsers' } | Select-Object -First 1
    $cb.Paths = $b
    # miniaturas
    $tdir = Join-Path -Path $la -ChildPath 'Microsoft\Windows\Explorer'
    $th = @()
    if (Test-Path -LiteralPath $tdir) { $th = @(Get-ChildItem -LiteralPath $tdir -Filter 'thumbcache_*.db' -File -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }) }
    $ct = $cats | Where-Object { $_.Id -eq 'thumbs' } | Select-Object -First 1
    $ct.Paths = $th
    return $cats
}


# Calcula el tamano de la Papelera sin depender de Shell.Application/COM.
function Get-NodoRecycleBinSize {
    [int64]$total = 0
    try {
        $drives = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction Stop)
        foreach ($drive in $drives) {
            $bin = Join-Path -Path ($drive.DeviceID + '\') -ChildPath '$Recycle.Bin'
            if (Test-Path -LiteralPath $bin) {
                foreach ($file in @(Get-ChildItem -LiteralPath $bin -Force -File -Recurse -ErrorAction SilentlyContinue)) {
                    $total += [int64]$file.Length
                }
            }
        }
    } catch { Write-NodoLog ('No se pudo calcular el tamano de la Papelera: ' + $_.Exception.Message) 'WARN' }
    return $total
}

# Vaciar la Papelera con cmdlet nativo y una alternativa Win32 si el cmdlet falla.
function Clear-NodoRecycleBin {
    $cmd = Get-Command Clear-RecycleBin -ErrorAction SilentlyContinue
    if ($cmd) {
        try {
            Clear-RecycleBin -Force -Confirm:$false -ErrorAction Stop | Out-Null
            return
        } catch {
            Write-NodoLog ('Clear-RecycleBin fallo; se intentara la API de Windows: ' + $_.Exception.Message) 'WARN'
        }
    }
    try {
        if (-not ('NodoRecycleBinNative' -as [type])) {
            Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class NodoRecycleBinNative {
    [DllImport("Shell32.dll", EntryPoint="SHEmptyRecycleBinW", CharSet=CharSet.Unicode, ExactSpelling=true)]
    public static extern int SHEmptyRecycleBin(IntPtr hwnd, string rootPath, uint flags);
}
'@ -ErrorAction Stop
        }
        # No confirmacion, no ventana de progreso y sin sonido.
        $hr = [NodoRecycleBinNative]::SHEmptyRecycleBin([IntPtr]::Zero, $null, 0x00000007)
        if ($hr -lt 0) { throw ('SHEmptyRecycleBin devolvio HRESULT 0x{0:X8}' -f $hr) }
    } catch {
        throw ('Windows no pudo vaciar la Papelera. ' + $_.Exception.Message)
    }
}

# Solo se permite limpiar dentro de rutas conocidas
function Test-NodoSafeCleanPath {
    param([string]$Path)
    if (-not $Path) { return $false }
    $p = $Path.TrimEnd('\').ToLowerInvariant()
    if ($p.Length -lt 12) { return $false }
    $tempRoot = [Environment]::GetEnvironmentVariable('TEMP')
    if ([string]::IsNullOrWhiteSpace($tempRoot)) { $tempRoot = [IO.Path]::GetTempPath() }
    $localRoot = [Environment]::GetFolderPath([System.Environment+SpecialFolder]::LocalApplicationData)
    if ([string]::IsNullOrWhiteSpace($localRoot)) { $profile = [Environment]::GetFolderPath([System.Environment+SpecialFolder]::UserProfile); if ($profile) { $localRoot = Join-Path -Path $profile -ChildPath 'AppData\Local' } }
    $winRoot = [Environment]::GetEnvironmentVariable('windir')
    if ([string]::IsNullOrWhiteSpace($winRoot)) { $sys = [Environment]::SystemDirectory; if ($sys) { $winRoot = [IO.Directory]::GetParent($sys).FullName } }
    $pdRoot = [Environment]::GetEnvironmentVariable('ProgramData')
    if ([string]::IsNullOrWhiteSpace($pdRoot)) { $pdRoot = [Environment]::GetFolderPath([System.Environment+SpecialFolder]::CommonApplicationData); if (-not $pdRoot) { $pdRoot = Join-Path -Path ([IO.Path]::GetPathRoot([Environment]::SystemDirectory)) -ChildPath 'ProgramData' } }
    if ([string]::IsNullOrWhiteSpace($winRoot) -or [string]::IsNullOrWhiteSpace($pdRoot) -or [string]::IsNullOrWhiteSpace($localRoot)) { return $false }
    $exact = @($tempRoot, (Join-Path -Path $winRoot -ChildPath 'Temp')) | Where-Object { $_ } | ForEach-Object { ([string]$_).TrimEnd('\').ToLowerInvariant() }
    if ($exact -contains $p) { return $true }
    $under = @(
        $tempRoot, (Join-Path -Path $winRoot -ChildPath 'Temp'), (Join-Path -Path $winRoot -ChildPath 'SoftwareDistribution'), (Join-Path -Path $winRoot -ChildPath 'ServiceProfiles'),
        (Join-Path -Path $winRoot -ChildPath 'Minidump'), (Join-Path -Path $pdRoot -ChildPath 'Microsoft\Windows\WER'), $localRoot
    ) | Where-Object { $_ } | ForEach-Object { ([string]$_).TrimEnd('\').ToLowerInvariant() }
    foreach ($a in $under) { if ($a -and $p.StartsWith($a + '\')) { return $true } }
    return $false
}

function Get-NodoDirSize {
    param([string]$Path, $Sync)
    $total = [int64]0
    if ([string]::IsNullOrWhiteSpace($Path)) { return $total }
    try {
        if (Test-Path -LiteralPath $Path -PathType Leaf) { return ([int64](Get-Item -LiteralPath $Path -Force).Length) }
        $stack = New-Object System.Collections.Stack
        $stack.Push($Path)
        while ($stack.Count -gt 0) {
            if ($Sync -and $Sync.Cancel) { break }
            $dir = [string]$stack.Pop()
            try {
                $di = New-Object System.IO.DirectoryInfo($dir)
                foreach ($f in $di.GetFiles()) { $total += $f.Length }
                foreach ($d in $di.GetDirectories()) { if (-not ($d.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) { $stack.Push($d.FullName) } }
            } catch {}
        }
    } catch {}
    return $total
}

function Remove-NodoDirContent {
    param([string]$Path, $Sync, [ref]$Freed)
    if ([string]::IsNullOrWhiteSpace($Path) -or $null -eq $Freed) { return }
    try {
        if (Test-Path -LiteralPath $Path -PathType Leaf) {
            $len = (Get-Item -LiteralPath $Path -Force).Length
            try { Remove-Item -LiteralPath $Path -Force -ErrorAction Stop; $Freed.Value += $len } catch {}
            return
        }
        $di = New-Object System.IO.DirectoryInfo($Path)
        if (-not $di.Exists) { return }
        foreach ($f in $di.GetFiles()) {
            if ($Sync.Cancel) { return }
            try { $len = $f.Length; $f.Attributes = 'Normal'; $f.Delete(); $Freed.Value += $len } catch {}
        }
        foreach ($d in $di.GetDirectories()) {
            if ($Sync.Cancel) { return }
            if ($d.Attributes -band [System.IO.FileAttributes]::ReparsePoint) { continue }
            Remove-NodoDirContent -Path $d.FullName -Sync $Sync -Freed $Freed
            try { $d.Delete() } catch {}
        }
    } catch {}
}

# Tarea: calcula el tamano de cada categoria
function Invoke-NodoCleanScan {
    param($Sync)
    $cats = Get-NodoCleanCategories
    $n = $cats.Count; $i = 0
    foreach ($c in $cats) {
        if ($Sync.Cancel) { break }
        Send-NodoMessage -Sync $Sync -Type 'progress' -Value ([int](100 * $i / $n)) -Text ("Analizando: " + $c.Name)
        $size = [int64]0
        if ($c.Id -eq 'recycle') {
            $size = Get-NodoRecycleBinSize
        } else {
            foreach ($p in @($c.Paths)) { if (-not [string]::IsNullOrWhiteSpace([string]$p) -and (Test-NodoSafeCleanPath -Path ([string]$p))) { $size += Get-NodoDirSize -Path ([string]$p) -Sync $Sync } }
        }
        Send-NodoMessage -Sync $Sync -Type 'size' -Data @{ Id = $c.Id; Size = $size } -Text $c.Id
        $i++
    }
    Send-NodoMessage -Sync $Sync -Type 'progress' -Value 100 -Text 'Analisis terminado'
}

# Tarea: limpia las categorias elegidas
function Invoke-NodoClean {
    param($Sync, [string[]]$Ids)
    $cats = Get-NodoCleanCategories | Where-Object { $Ids -contains $_.Id }
    $n = [math]::Max(1, @($cats).Count); $i = 0
    $grand = [int64]0
    foreach ($c in $cats) {
        if ($Sync.Cancel) { break }
        Send-NodoMessage -Sync $Sync -Type 'progress' -Value ([int](100 * $i / $n)) -Text ("Limpiando: " + $c.Name)
        $freed = [int64]0
        if ($c.Id -eq 'recycle') {
            $before = Get-NodoRecycleBinSize
            Clear-NodoRecycleBin
            $freed = $before
            Write-NodoLog ('Papelera de reciclaje vaciada. Tamano estimado liberado: ' + (Format-NodoBytes $freed)) 'OK'
        } else {
            foreach ($p in $c.Paths) {
                if ($Sync.Cancel) { break }
                if ([string]::IsNullOrWhiteSpace([string]$p) -or -not (Test-NodoSafeCleanPath -Path ([string]$p))) { Write-NodoLog "Ruta omitida por seguridad: $p" 'WARN'; continue }
                Remove-NodoDirContent -Path ([string]$p) -Sync $Sync -Freed ([ref]$freed)
            }
        }
        $grand += $freed
        Write-NodoLog ("Limpieza '{0}': {1} liberados" -f $c.Name, (Format-NodoBytes $freed)) 'OK'
        Send-NodoMessage -Sync $Sync -Type 'freed' -Data @{ Id = $c.Id; Freed = $freed } -Text $c.Id
        $i++
    }
    Send-NodoMessage -Sync $Sync -Type 'progress' -Value 100 -Text 'Limpieza terminada'
    Send-NodoMessage -Sync $Sync -Type 'total' -Data $grand
}
