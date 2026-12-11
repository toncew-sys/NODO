# NODO - Core.ps1
# Utilidades compartidas: rutas, registro de eventos, ajustes, sonidos y tareas en segundo plano.

$script:NODO = @{ Nombre = 'NODO System Optimizer'; Version = '1.1 PRO'; Edicion = 'Red & Black Edition' }
$global:NODOPaths = $null
$global:NODOSettings = $null
$script:LogSink = $null
$script:ToastSink = $null

# ----------------------------------------------------------------------
#  Codigo nativo (CPU, RAM, mouse) y clase de datos para las listas de la interfaz
# ----------------------------------------------------------------------
$global:NODONativeCode = @"
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;

public static class NodoNative {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Auto)]
    public class MEMSTAT {
        public uint dwLength = (uint)Marshal.SizeOf(typeof(MEMSTAT));
        public uint dwMemoryLoad; public ulong ullTotalPhys; public ulong ullAvailPhys;
        public ulong ullTotalPageFile; public ulong ullAvailPageFile; public ulong ullTotalVirtual;
        public ulong ullAvailVirtual; public ulong ullAvailExtendedVirtual;
    }
    [DllImport("kernel32.dll", CharSet = CharSet.Auto, SetLastError = true)]
    static extern bool GlobalMemoryStatusEx([In, Out] MEMSTAT lpBuffer);
    [DllImport("kernel32.dll")]
    static extern bool GetSystemTimes(out long idle, out long kernel, out long user);
    [DllImport("user32.dll", SetLastError = true)]
    static extern bool SystemParametersInfo(uint uiAction, uint uiParam, int[] pvParam, uint fWinIni);
    static long pi, pk, pu;
    public static double TotalGB() { MEMSTAT m = new MEMSTAT(); GlobalMemoryStatusEx(m); return m.ullTotalPhys / 1073741824.0; }
    public static double AvailGB() { MEMSTAT m = new MEMSTAT(); GlobalMemoryStatusEx(m); return m.ullAvailPhys / 1073741824.0; }
    public static int MemLoad() { MEMSTAT m = new MEMSTAT(); GlobalMemoryStatusEx(m); return (int)m.dwMemoryLoad; }
    public static int Cpu() {
        long i, k, u; GetSystemTimes(out i, out k, out u);
        long di = i - pi, dk = k - pk, du = u - pu; pi = i; pk = k; pu = u;
        long tot = dk + du; if (tot <= 0) return 0;
        return (int)(100 * (tot - di) / tot);
    }
    public static bool SetMouse(int t1, int t2, int accel) { int[] v = new int[] { t1, t2, accel }; return SystemParametersInfo(0x0004, 0, v, 3); }
}

public class NodoRow : INotifyPropertyChanged {
    public event PropertyChangedEventHandler PropertyChanged;
    void N(string p) { PropertyChangedEventHandler h = PropertyChanged; if (h != null) h(this, new PropertyChangedEventArgs(p)); }
    string c1, c2, c3, c4, st, col; bool chk; object tag;
    public string Col1 { get { return c1; } set { c1 = value; N("Col1"); } }
    public string Col2 { get { return c2; } set { c2 = value; N("Col2"); } }
    public string Col3 { get { return c3; } set { c3 = value; N("Col3"); } }
    public string Col4 { get { return c4; } set { c4 = value; N("Col4"); } }
    public string Status { get { return st; } set { st = value; N("Status"); } }
    public string Color { get { return col; } set { col = value; N("Color"); } }
    public bool Checked { get { return chk; } set { chk = value; N("Checked"); } }
    public object Tag { get { return tag; } set { tag = value; N("Tag"); } }
}
"@

function Initialize-NodoNative {
    if (-not ('NodoNative' -as [type])) { Add-Type -TypeDefinition $global:NODONativeCode -ErrorAction Stop }
}

# ----------------------------------------------------------------------
#  Rutas
# ----------------------------------------------------------------------
function Test-NodoWritable {
    param([string]$Dir)
    try {
        if (-not (Test-Path -LiteralPath $Dir)) { New-Item -ItemType Directory -Path $Dir -Force -ErrorAction Stop | Out-Null }
        $t = Join-Path $Dir ('.w' + [guid]::NewGuid().ToString('N'))
        Set-Content -LiteralPath $t -Value 1 -ErrorAction Stop
        Remove-Item -LiteralPath $t -Force -ErrorAction SilentlyContinue
        return $true
    } catch { return $false }
}

function Initialize-NodoPaths {
    param([Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Root)
    $Root = [IO.Path]::GetFullPath($Root)
    if (-not (Test-Path -LiteralPath $Root -PathType Container)) { throw ("No existe la carpeta raiz de NODO: {0}" -f $Root) }
    # Si se ejecuta mediante abrir.ps1, guardar datos del usuario fuera de la extraccion temporal.
    $dataHome = [Environment]::GetEnvironmentVariable('NODO_DATA_HOME')
    if (-not [string]::IsNullOrWhiteSpace($dataHome)) {
        $write = [IO.Path]::GetFullPath($dataHome)
    } else {
        $write = $Root
        if (-not (Test-NodoWritable (Join-Path -Path $Root -ChildPath 'Config'))) {
            $dataRoot = [Environment]::GetEnvironmentVariable('ProgramData')
            if ([string]::IsNullOrWhiteSpace($dataRoot)) { $dataRoot = [Environment]::GetFolderPath([System.Environment+SpecialFolder]::CommonApplicationData) }
            if ([string]::IsNullOrWhiteSpace($dataRoot)) { throw 'No se pudo determinar ProgramData para guardar la configuracion de NODO.' }
            $write = Join-Path -Path $dataRoot -ChildPath 'NODO'
        }
    }
    $global:NODOPaths = @{
        Root    = $Root
        Modules = Join-Path -Path $Root -ChildPath 'Modules'
        Assets  = Join-Path -Path $Root -ChildPath 'Assets'
        Images  = Join-Path -Path $Root -ChildPath 'Assets\Images'
        Sounds  = Join-Path -Path $Root -ChildPath 'Assets\Sounds'
        Icons   = Join-Path -Path $Root -ChildPath 'Assets\Icons'
        Config  = Join-Path -Path $write -ChildPath 'Config'
        Backups = Join-Path -Path $write -ChildPath 'Backups'
        Logs    = Join-Path -Path $write -ChildPath 'Logs'
        Reports = Join-Path -Path $write -ChildPath 'Reports'
        Defaults = Join-Path -Path $Root -ChildPath 'Config'
    }
    $global:NODOPaths = $global:NODOPaths
    foreach ($k in 'Config','Backups','Logs','Reports') {
        if (-not (Test-Path -LiteralPath $global:NODOPaths[$k])) { New-Item -ItemType Directory -Path $global:NODOPaths[$k] -Force -ErrorAction SilentlyContinue | Out-Null }
    }
    # si la carpeta de trabajo es otra, copiar los archivos de configuracion por defecto
    if ($global:NODOPaths.Config -ne $global:NODOPaths.Defaults) {
        foreach ($f in 'profiles.json','games.json','settings.json') {
            $dst = Join-Path $global:NODOPaths.Config $f
            $src = Join-Path $global:NODOPaths.Defaults $f
            if (-not (Test-Path -LiteralPath $dst) -and (Test-Path -LiteralPath $src)) { Copy-Item -LiteralPath $src -Destination $dst -ErrorAction SilentlyContinue }
        }
    }
}

# ----------------------------------------------------------------------
#  Registro de eventos
# ----------------------------------------------------------------------
function Write-NodoLog {
    param([string]$Message, [ValidateSet('INFO','WARN','ERROR','OK')][string]$Level = 'INFO')
    $line = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Message
    try {
        if ($global:NODOPaths) { Add-Content -LiteralPath (Join-Path $global:NODOPaths.Logs ('nodo_{0}.log' -f (Get-Date -Format 'yyyyMMdd'))) -Value $line -Encoding UTF8 -ErrorAction SilentlyContinue }
    } catch {}
    if ($script:LogSink) { try { & $script:LogSink $line $Level } catch {} }
}

# ----------------------------------------------------------------------
#  Ajustes
# ----------------------------------------------------------------------
function ConvertTo-NodoHashtable {
    param($Obj)
    $h = @{}
    if ($null -eq $Obj) { return $h }
    foreach ($p in $Obj.PSObject.Properties) { $h[$p.Name] = $p.Value }
    return $h
}

function Get-NodoDefaultSettings {
    @{ Theme = 'Oscuro'; Sounds = $true; Animations = $true; DecorImage = $true; AutoGameDetect = $false; BoostCloseApps = $false;
       BoostReopenApps = $true; BoostPauseServices = $false; LastProfile = 'Gaming'; StartWithWindows = $false }
}

function Import-NodoSettings {
    $s = Get-NodoDefaultSettings
    $p = Join-Path $global:NODOPaths.Config 'settings.json'
    if (Test-Path -LiteralPath $p) {
        try {
            $j = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($k in @($s.Keys)) { if ($j.PSObject.Properties.Name -contains $k) { $s[$k] = $j.$k } }
        } catch { Write-NodoLog "No se pudo leer settings.json: $($_.Exception.Message)" 'WARN' }
    }
    $global:NODOSettings = $s
    return $s
}

function Save-NodoSettings {
    try { $global:NODOSettings | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $global:NODOPaths.Config 'settings.json') -Encoding UTF8 }
    catch { Write-NodoLog "No se pudo guardar settings.json: $($_.Exception.Message)" 'WARN' }
}

function Import-NodoJson {
    param([string]$Name)
    $p = Join-Path $global:NODOPaths.Config $Name
    if (-not (Test-Path -LiteralPath $p)) { $p = Join-Path $global:NODOPaths.Defaults $Name }
    if (-not (Test-Path -LiteralPath $p)) { return $null }
    try { return (Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { Write-NodoLog "No se pudo leer ${Name}: $($_.Exception.Message)" 'WARN'; return $null }
}

# ----------------------------------------------------------------------
#  Utilidades
# ----------------------------------------------------------------------
function Test-NodoAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    return ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Format-NodoBytes {
    param([double]$Bytes)
    if ($Bytes -ge 1GB) { return ('{0:N2} GB' -f ($Bytes / 1GB)) }
    if ($Bytes -ge 1MB) { return ('{0:N1} MB' -f ($Bytes / 1MB)) }
    if ($Bytes -ge 1KB) { return ('{0:N0} KB' -f ($Bytes / 1KB)) }
    return ('{0:N0} B' -f $Bytes)
}

function Format-NodoRate {
    param($BytesPerSec)
    if ($null -eq $BytesPerSec) { return 'N/D' }
    $b = [double]$BytesPerSec * 8
    if ($b -ge 1e9) { return ('{0:N2} Gb/s' -f ($b / 1e9)) }
    if ($b -ge 1e6) { return ('{0:N1} Mb/s' -f ($b / 1e6)) }
    if ($b -ge 1e3) { return ('{0:N0} Kb/s' -f ($b / 1e3)) }
    return ('{0:N0} b/s' -f $b)
}

function Play-NodoSound {
    param([ValidateSet('click','ok','warn')][string]$Name = 'click')
    if (-not $global:NODOSettings -or -not $global:NODOSettings.Sounds) { return }
    try {
        $f = Join-Path $global:NODOPaths.Sounds ($Name + '.wav')
        if (Test-Path -LiteralPath $f) { (New-Object System.Media.SoundPlayer $f).Play() }
        elseif ($Name -eq 'warn') { [System.Media.SystemSounds]::Exclamation.Play() } else { [System.Media.SystemSounds]::Asterisk.Play() }
    } catch {}
}

function Show-NodoToast {
    param([string]$Text, [ValidateSet('info','ok','warn','error')][string]$Kind = 'info')
    if ($script:ToastSink) { try { & $script:ToastSink $Text $Kind } catch {} }
}

# ----------------------------------------------------------------------
#  Tareas en segundo plano (la interfaz nunca se congela)
# ----------------------------------------------------------------------
$script:Tasks = New-Object System.Collections.ArrayList

function New-NodoSync {
    [hashtable]::Synchronized(@{
        Queue  = (New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]')
        Cancel = $false
        Done   = $false
        Error  = $null
    })
}

function Send-NodoMessage {
    param($Sync, [string]$Type, $Data = $null, [string]$Text = '', [int]$Value = 0)
    $Sync.Queue.Enqueue(@{ T = $Type; D = $Data; M = $Text; V = $Value })
}

$script:TaskWrapper = @'
param($sync, [string]$Root, $TaskArgs, $UserScript)
try {
    # Pasar solo la ruta raiz evita que el hashtable de rutas se pierda o llegue
    # incompleto al runspace en algunas instalaciones de Windows PowerShell 5.1.
    if ([string]::IsNullOrWhiteSpace($Root)) { throw 'La ruta raiz de NODO no fue recibida por la tarea.' }
    $coreFile = Join-Path -Path $Root -ChildPath 'Modules\Core.ps1'
    if (-not (Test-Path -LiteralPath $coreFile -PathType Leaf)) { throw ("No se encuentra el nucleo de NODO: {0}" -f $coreFile) }
    . $coreFile
    Initialize-NodoPaths -Root $Root
    $global:NODOSettings = $TaskArgs.__Settings
    Initialize-NodoNative
    # Cada tarea recibe el mismo catalogo de funciones que la interfaz principal.
    foreach ($module in @('Restore', 'Monitor', 'Gaming', 'Diagnostics', 'Cleaning', 'Network')) {
        $moduleFile = Join-Path -Path $global:NODOPaths.Modules -ChildPath ($module + '.ps1')
        if (-not (Test-Path -LiteralPath $moduleFile -PathType Leaf)) { throw ("Falta el modulo requerido: {0}" -f $moduleFile) }
        . $moduleFile
    }
    & ([scriptblock]::Create($UserScript)) $sync $TaskArgs
} catch {
    $detail = ($_ | Out-String).Trim()
    $sync.Error = $_.Exception.Message
    try { Write-NodoLog ('Error en tarea: ' + $detail) 'ERROR' } catch {}
    try { Send-NodoMessage -Sync $sync -Type 'error' -Text $_.Exception.Message } catch {}
} finally {
    $sync.Done = $true
}
'@

function Start-NodoTask {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][scriptblock]$Script,
        [hashtable]$TaskArgs = @{},
        [scriptblock]$OnMessage = $null,
        [scriptblock]$OnDone = $null
    )
    $sync = New-NodoSync
    $TaskArgs['__Settings'] = $global:NODOSettings
    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = 'MTA'
    $rs.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    if (-not $global:NODOPaths -or [string]::IsNullOrWhiteSpace([string]$global:NODOPaths.Root)) { throw 'NODO no tiene una ruta raiz valida para iniciar tareas.' }
    [void]$ps.AddScript($script:TaskWrapper).AddArgument($sync).AddArgument([string]$global:NODOPaths.Root).AddArgument($TaskArgs).AddArgument($Script.ToString())
    $handle = $ps.BeginInvoke()
    $t = [pscustomobject]@{ Name = $Name; PS = $ps; RS = $rs; Handle = $handle; Sync = $sync; OnMessage = $OnMessage; OnDone = $OnDone }
    [void]$script:Tasks.Add($t)
    Write-NodoLog "Tarea iniciada: $Name"
    return $sync
}

function Update-NodoTasks {
    foreach ($t in @($script:Tasks)) {
        $msg = $null
        while ($t.Sync.Queue.TryDequeue([ref]$msg)) {
            if ($t.OnMessage) { try { & $t.OnMessage $msg } catch { Write-NodoLog "Error en OnMessage: $($_.Exception.Message)" 'WARN' } }
            $msg = $null
        }
        if ($t.Handle.IsCompleted -and $t.Sync.Done) {
            $msg = $null
            while ($t.Sync.Queue.TryDequeue([ref]$msg)) {
                if ($t.OnMessage) { try { & $t.OnMessage $msg } catch {} }
                $msg = $null
            }
            try { [void]$t.PS.EndInvoke($t.Handle) } catch {}
            try { $t.PS.Dispose(); $t.RS.Close(); $t.RS.Dispose() } catch {}
            [void]$script:Tasks.Remove($t)
            Write-NodoLog ("Tarea finalizada: {0}{1}" -f $t.Name, $(if ($t.Sync.Error) { ' (con error: ' + $t.Sync.Error + ')' } else { '' }))
            if ($t.OnDone) { try { & $t.OnDone $t.Sync } catch { Write-NodoLog "Error en OnDone: $($_.Exception.Message)" 'WARN' } }
        }
    }
}

# Ejecuta un programa externo dentro de una tarea, enviando cada linea a la interfaz y respetando la cancelacion.
function Invoke-NodoProcess {
    param([string]$File, [string]$Arguments, $Sync, $Encoding = $null)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $File
    $psi.Arguments = $Arguments
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    if ($Encoding) { $psi.StandardOutputEncoding = $Encoding }
    $p = [System.Diagnostics.Process]::Start($psi)
    $reader = $p.StandardOutput
    $cancelled = $false
    while ($true) {
        $task = $reader.ReadLineAsync()
        while (-not $task.Wait(300)) {
            if ($Sync.Cancel) { try { $p.Kill() } catch {}; $cancelled = $true; break }
        }
        if ($cancelled) { break }
        $line = $task.Result
        if ($null -eq $line) { break }
        $line = ($line -replace "`0", '').TrimEnd()
        if ($line.Trim().Length -gt 0) { Send-NodoMessage -Sync $Sync -Type 'out' -Text $line }
    }
    if (-not $cancelled) { $p.WaitForExit() }
    $code = $null
    if ($p.HasExited) { $code = $p.ExitCode }
    return [pscustomobject]@{ ExitCode = $code; Cancelled = $cancelled }
}
