# NODO - Monitor.ps1
# Monitor de hardware en tiempo real. Los datos se leen en un hilo aparte y la interfaz solo los muestra.
# No se inventan valores: si un sensor no existe, el dato queda como N/D.

$script:Mon = $null
$script:MonRunspace = $null
$script:MonPS = $null

$script:MonitorScript = @'
param($mon, $Paths, $NativeCode)
try { if (-not ('NodoNative' -as [type])) { Add-Type -TypeDefinition $NativeCode } } catch {}

$smi = $null
try { $c = Get-Command 'nvidia-smi.exe' -ErrorAction SilentlyContinue; if ($c) { $smi = $c.Source } } catch {}
if (-not $smi) {
    foreach ($p in @((Join-Path $env:ProgramFiles 'NVIDIA Corporation\NVSMI\nvidia-smi.exe'), (Join-Path $env:windir 'System32\nvidia-smi.exe'))) { if (Test-Path -LiteralPath $p) { $smi = $p; break } }
}
$gamesCfg = $null
foreach ($d in @($Paths.Config, $Paths.Defaults)) {
    $f = Join-Path $d 'games.json'
    if (Test-Path -LiteralPath $f) { try { $gamesCfg = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json; break } catch {} }
}
$gpuFail = 0
[void][NodoNative]::Cpu()
$i = 0
while (-not $mon.Stop) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try { $mon.Cpu = [NodoNative]::Cpu(); $mon.RamTotal = [NodoNative]::TotalGB(); $mon.RamAvail = [NodoNative]::AvailGB(); $mon.RamLoad = [NodoNative]::MemLoad() } catch {}
    try { $d = New-Object System.IO.DriveInfo($env:SystemDrive); $mon.DiskFree = [double]$d.AvailableFreeSpace; $mon.DiskTotal = [double]$d.TotalSize } catch {}
    try {
        $ni = @(Get-CimInstance -ClassName Win32_PerfFormattedData_Tcpip_NetworkInterface -ErrorAction Stop | Where-Object { $_.Name -notmatch 'Loopback|isatap|Teredo|Pseudo' })
        $mon.NetDown = [double](($ni | Measure-Object -Property BytesReceivedPersec -Sum).Sum)
        $mon.NetUp = [double](($ni | Measure-Object -Property BytesSentPersec -Sum).Sum)
    } catch { $mon.NetDown = $null; $mon.NetUp = $null }

    if ($i % 2 -eq 0) {
        $done = $false
        if ($smi) {
            try {
                $o = @(& $smi '--query-gpu=utilization.gpu,temperature.gpu' '--format=csv,noheader,nounits' 2>$null)
                if ($o.Count -gt 0 -and $o[0] -match '^\s*(\d+)\s*,\s*(\d+)') {
                    $mon.Gpu = [int]$Matches[1]; $mon.GpuTemp = [int]$Matches[2]; $mon.GpuSource = 'NVIDIA (nvidia-smi)'; $done = $true
                }
            } catch {}
        }
        if (-not $done -and $gpuFail -lt 3) {
            try {
                $eng = @(Get-CimInstance -ClassName Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -ErrorAction Stop)
                $groups = @{}
                foreach ($e in $eng) { if ($e.Name -match 'engtype_(\w+)') { $t = $Matches[1]; $groups[$t] = [double]$groups[$t] + [double]$e.UtilizationPercentage } }
                $mx = 0.0
                foreach ($v in $groups.Values) { if ($v -gt $mx) { $mx = $v } }
                $mon.Gpu = [int][math]::Min(100, $mx); $mon.GpuSource = 'Windows (GPU Engine)'
            } catch { $gpuFail++; $mon.Gpu = $null; $mon.GpuSource = $null }
        }
    }

    if ($i % 3 -eq 0) {
        try {
            $tz = Get-CimInstance -Namespace 'root/wmi' -ClassName MSAcpi_ThermalZoneTemperature -ErrorAction Stop | Select-Object -First 1
            $c = [math]::Round($tz.CurrentTemperature / 10 - 273.15, 0)
            if ($c -ge 15 -and $c -le 110) { $mon.CpuTemp = [int]$c } else { $mon.CpuTemp = $null }
        } catch { $mon.CpuTemp = $null }
        try {
            $pd = Get-CimInstance -ClassName Win32_PerfFormattedData_PerfDisk_PhysicalDisk -Filter "Name='_Total'" -ErrorAction Stop | Select-Object -First 1
            $mon.DiskAct = [int][math]::Min(100, [double]$pd.PercentDiskTime)
        } catch { $mon.DiskAct = $null }
    }

    if ($i % 5 -eq 0 -and $gamesCfg) {
        $found = @()
        try {
            $exe = @($gamesCfg.Executables | ForEach-Object { $_.ToLower() })
            $hints = @($gamesCfg.PathHints)
            $excl = [string]$gamesCfg.ExcludeRegex
            foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) {
                $path = $null
                try { $path = $p.Path } catch {}
                $name = ($p.ProcessName + '.exe').ToLower()
                $hit = $false
                if ($exe -contains $name) { $hit = $true }
                elseif ($path) {
                    foreach ($h in $hints) { if ($path.IndexOf($h, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) { $hit = $true; break } }
                    if ($hit -and $excl -and ($name -match $excl)) { $hit = $false }
                }
                if ($hit) { $found += [pscustomobject]@{ Pid = $p.Id; Name = $p.ProcessName; Path = $path } }
            }
        } catch {}
        $mon.Games = $found
    }

    $mon.Tick = $i
    $i++
    $left = 1000 - $sw.ElapsedMilliseconds
    if ($left -gt 50) { Start-Sleep -Milliseconds $left }
}
'@

function Start-NodoMonitor {
    $script:Mon = [hashtable]::Synchronized(@{
        Stop = $false; Tick = -1; Cpu = $null; RamTotal = $null; RamAvail = $null; RamLoad = $null
        Gpu = $null; GpuTemp = $null; GpuSource = $null; CpuTemp = $null
        DiskFree = $null; DiskTotal = $null; DiskAct = $null; NetDown = $null; NetUp = $null; Games = @()
    })
    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = 'MTA'
    $rs.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($script:MonitorScript).AddArgument($script:Mon).AddArgument($global:NODOPaths).AddArgument($global:NODONativeCode)
    [void]$ps.BeginInvoke()
    $script:MonRunspace = $rs
    $script:MonPS = $ps
    Write-NodoLog 'Monitor de hardware iniciado.'
}

function Stop-NodoMonitor {
    try { if ($script:Mon) { $script:Mon.Stop = $true } } catch {}
    try { Start-Sleep -Milliseconds 300; if ($script:MonPS) { $script:MonPS.Stop() | Out-Null; $script:MonPS.Dispose() } } catch {}
    try { if ($script:MonRunspace) { $script:MonRunspace.Close(); $script:MonRunspace.Dispose() } } catch {}
}

# Informacion estatica del equipo (se llama dentro de una tarea en segundo plano)
function Get-NodoStaticInfo {
    $info = [ordered]@{}
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        $info.OsName = ($os.Caption).Trim()
        $info.OsVersion = $os.Version
        $info.OsBuild = $os.BuildNumber
        $info.OsArch = $os.OSArchitecture
        $info.OsBoot = $os.LastBootUpTime
        $info.OsInstall = $os.InstallDate
        $info.Computer = $env:COMPUTERNAME
    } catch {}
    try {
        $cpu = @(Get-CimInstance Win32_Processor)[0]
        $info.CpuName = ($cpu.Name).Trim()
        $info.CpuCores = $cpu.NumberOfCores
        $info.CpuThreads = $cpu.NumberOfLogicalProcessors
        $info.CpuMhz = $cpu.MaxClockSpeed
    } catch {}
    try {
        $cs = Get-CimInstance Win32_ComputerSystem
        $info.Model = ('{0} {1}' -f $cs.Manufacturer, $cs.Model).Trim()
        $info.RamTotalGB = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
        $info.PcType = $cs.PCSystemType
    } catch {}
    try {
        $info.Gpus = @(Get-CimInstance Win32_VideoController | Where-Object { $_.Name } | ForEach-Object { [pscustomobject]@{ Name = $_.Name; Driver = $_.DriverVersion; DriverDate = $_.DriverDate } })
    } catch { $info.Gpus = @() }
    try {
        $info.Disks = @(Get-PhysicalDisk -ErrorAction Stop | ForEach-Object { [pscustomobject]@{ Name = $_.FriendlyName; Type = [string]$_.MediaType; Bus = [string]$_.BusType; SizeGB = [math]::Round($_.Size / 1GB, 0); Health = [string]$_.HealthStatus } })
    } catch { $info.Disks = @() }
    try {
        $info.Ram = @(Get-CimInstance Win32_PhysicalMemory | ForEach-Object { [pscustomobject]@{ SizeGB = [math]::Round($_.Capacity / 1GB, 0); Speed = $_.Speed } })
    } catch { $info.Ram = @() }
    try {
        $bat = @(Get-CimInstance Win32_Battery -ErrorAction Stop)
        $info.HasBattery = ($bat.Count -gt 0)
        if ($bat.Count -gt 0) { $info.OnBattery = ($bat[0].BatteryStatus -eq 1) }
    } catch { $info.HasBattery = $false }
    return [pscustomobject]$info
}
