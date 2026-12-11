# NODO - Diagnostics.ps1
# Centro de diagnostico. Las pruebas son de solo lectura; los resultados indican claramente que esta bien, que requiere atencion y que fallo.
# Estados: OK, Aviso, Error, Info

function New-NodoFinding {
    param([string]$Area, [string]$Status, [string]$Text)
    [pscustomobject]@{ Area = $Area; Status = $Status; Text = $Text }
}

function Test-NodoCpu {
    param($Sync)
    $f = @()
    try {
        $cpu = @(Get-CimInstance Win32_Processor)[0]
        $threads = [int]$cpu.NumberOfLogicalProcessors
        $f += New-NodoFinding 'CPU' 'Info' ('{0} - {1} nucleos / {2} hilos - maximo {3} MHz' -f ($cpu.Name).Trim(), $cpu.NumberOfCores, $threads, $cpu.MaxClockSpeed)

        $names = @{}; $t0 = @{}
        foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) { try { $t0[$p.Id] = $p.TotalProcessorTime.TotalMilliseconds; $names[$p.Id] = $p.ProcessName } catch {} }
        $samples = @()
        for ($i = 0; $i -lt 3; $i++) {
            Start-Sleep -Milliseconds 1000
            try { $samples += [double](Get-CimInstance -ClassName Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'" -ErrorAction Stop).PercentProcessorTime } catch { $samples += 0 }
            if ($Sync.Cancel) { return $f }
        }
        $avg = [math]::Round(($samples | Measure-Object -Average).Average)
        $tops = @()
        foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) {
            try {
                if ($t0.ContainsKey($p.Id)) {
                    $d = $p.TotalProcessorTime.TotalMilliseconds - $t0[$p.Id]
                    $tops += [pscustomobject]@{ Name = $p.ProcessName; Pct = [math]::Round(100 * $d / (3000 * $threads), 1) }
                }
            } catch {}
        }
        $top3 = @($tops | Sort-Object Pct -Descending | Select-Object -First 3 | Where-Object { $_.Pct -gt 0.5 })
        $st = 'OK'; if ($avg -ge 90) { $st = 'Aviso' }
        $f += New-NodoFinding 'CPU' $st ("Uso medio durante 3 s: $avg%")
        if ($top3.Count -gt 0) { $f += New-NodoFinding 'CPU' 'Info' ('Procesos que mas usan CPU: ' + (($top3 | ForEach-Object { '{0} ({1}%)' -f $_.Name, $_.Pct }) -join ', ')) }
        $cur = [double]$cpu.CurrentClockSpeed; $max = [double]$cpu.MaxClockSpeed
        if ($avg -ge 70 -and $max -gt 0 -and $cur -lt (0.6 * $max)) { $f += New-NodoFinding 'CPU' 'Aviso' ("Con carga alta el procesador funciona a $([int]$cur) MHz de $([int]$max) MHz: posible limitacion por temperatura, energia o ahorro.") }
        else { $f += New-NodoFinding 'CPU' 'OK' 'No se detecto limitacion de frecuencia.' }
    } catch { $f += New-NodoFinding 'CPU' 'Info' "No se pudo completar el diagnostico de CPU: $($_.Exception.Message)" }
    return $f
}

function Test-NodoRam {
    param($Sync)
    $f = @()
    try {
        $total = [NodoNative]::TotalGB(); $avail = [NodoNative]::AvailGB(); $load = [NodoNative]::MemLoad()
        $f += New-NodoFinding 'RAM' 'Info' ('{0:N1} GB instalados, {1:N1} GB disponibles ({2}% en uso)' -f $total, $avail, $load)
        if ($total -lt 7.5) { $f += New-NodoFinding 'RAM' 'Aviso' 'Menos de 8 GB: ampliar la memoria es la mejora mas notable para uso diario y juegos modernos.' }
        else { $f += New-NodoFinding 'RAM' 'OK' 'Cantidad de memoria adecuada.' }
        if ($load -ge 85) { $f += New-NodoFinding 'RAM' 'Aviso' "La memoria esta al $load%: cierra programas que no uses o revisa los de inicio." }
        $os = Get-CimInstance Win32_OperatingSystem
        $commit = [math]::Round(100 * ($os.TotalVirtualMemorySize - $os.FreeVirtualMemory) / $os.TotalVirtualMemorySize)
        if ($commit -ge 90) { $f += New-NodoFinding 'RAM' 'Aviso' "La memoria virtual comprometida esta al $commit%: riesgo de lentitud o cierres de programas." }
        $top = @(Get-Process -ErrorAction SilentlyContinue | Sort-Object WorkingSet64 -Descending | Select-Object -First 5)
        $f += New-NodoFinding 'RAM' 'Info' ('Mayores consumidores: ' + (($top | ForEach-Object { '{0} ({1})' -f $_.ProcessName, (Format-NodoBytes $_.WorkingSet64) }) -join ', '))
        $f += New-NodoFinding 'RAM' 'Info' 'NODO no vacia la memoria a la fuerza: Windows ya gestiona la RAM libre. Si hay presion, cierra los programas de la lista anterior.'
    } catch { $f += New-NodoFinding 'RAM' 'Info' "No se pudo completar el diagnostico de RAM: $($_.Exception.Message)" }
    return $f
}

function Test-NodoStorage {
    param($Sync)
    $f = @()
    try {
        foreach ($d in @(Get-PhysicalDisk -ErrorAction Stop)) {
            $type = [string]$d.MediaType; if (-not $type -or $type -eq 'Unspecified') { $type = [string]$d.BusType }
            $f += New-NodoFinding 'Almacenamiento' 'Info' ('{0} - {1} - {2} GB' -f $d.FriendlyName, $type, [math]::Round($d.Size / 1GB, 0))
            if ([string]$d.HealthStatus -ne 'Healthy') { $f += New-NodoFinding 'Almacenamiento' 'Error' ("El disco '{0}' reporta estado {1}. Respalda tus datos cuanto antes." -f $d.FriendlyName, $d.HealthStatus) }
            else { $f += New-NodoFinding 'Almacenamiento' 'OK' ("Estado de salud del disco '{0}': correcto." -f $d.FriendlyName) }
            if ([string]$d.MediaType -eq 'HDD') { $f += New-NodoFinding 'Almacenamiento' 'Aviso' "'$($d.FriendlyName)' es un disco mecanico: cambiar a SSD es la mejora de velocidad mas grande." }
        }
    } catch { $f += New-NodoFinding 'Almacenamiento' 'Info' 'No se pudo leer la salud de los discos.' }
    try {
        foreach ($s in @(Get-CimInstance -Namespace 'root/wmi' -ClassName MSStorageDriver_FailurePredictStatus -ErrorAction Stop)) {
            if ($s.PredictFailure) { $f += New-NodoFinding 'Almacenamiento' 'Error' 'SMART predice una falla proxima en un disco. Respalda tus datos.' }
        }
    } catch {}
    try {
        foreach ($v in @(Get-Volume -ErrorAction Stop | Where-Object { $_.DriveType -eq 'Fixed' -and $_.DriveLetter -and $_.Size -gt 0 })) {
            $pct = [math]::Round(100 * $v.SizeRemaining / $v.Size)
            $txt = ('Unidad {0}: {1} libres de {2} ({3}%)' -f $v.DriveLetter, (Format-NodoBytes $v.SizeRemaining), (Format-NodoBytes $v.Size), $pct)
            $st = 'OK'; if ($pct -lt 10) { $st = 'Error' } elseif ($pct -lt 15) { $st = 'Aviso' }
            $f += New-NodoFinding 'Almacenamiento' $st $txt
        }
    } catch {}
    $dumps = @(Get-ChildItem -LiteralPath (Join-Path $env:windir 'Minidump') -ErrorAction SilentlyContinue)
    if ($dumps.Count -gt 0) { $f += New-NodoFinding 'Almacenamiento' 'Info' "Hay $($dumps.Count) volcado(s) de pantallazo azul: indican fallos anteriores del sistema." }
    return $f
}

function Test-NodoNetworkDiag {
    param($Sync)
    $f = @()
    $png = New-Object System.Net.NetworkInformation.Ping
    try {
        $ad = @(Get-NetAdapter -ErrorAction Stop | Where-Object { $_.Status -eq 'Up' })
        if ($ad.Count -eq 0) { $f += New-NodoFinding 'Red' 'Error' 'No hay adaptadores de red activos.'; return $f }
        $f += New-NodoFinding 'Red' 'Info' ('Adaptadores activos: ' + (($ad | ForEach-Object { '{0} ({1})' -f $_.Name, $_.LinkSpeed }) -join ', '))
    } catch {}
    $gw = $null
    try { $gw = (Get-NetIPConfiguration -ErrorAction Stop | Where-Object { $_.IPv4DefaultGateway } | Select-Object -First 1).IPv4DefaultGateway.NextHop } catch {}
    if ($gw) {
        $ok = 0; $times = @()
        for ($i = 0; $i -lt 4; $i++) { try { $r = $png.Send($gw, 1500); if ($r.Status -eq 'Success') { $ok++; $times += $r.RoundtripTime } } catch {} }
        if ($ok -eq 0) { $f += New-NodoFinding 'Red' 'Error' "El router ($gw) no responde." }
        else { $f += New-NodoFinding 'Red' 'OK' ("Router ($gw) responde: {0} ms de promedio, {1}/4 respuestas." -f [math]::Round(($times | Measure-Object -Average).Average, 0), $ok) }
    } else { $f += New-NodoFinding 'Red' 'Aviso' 'No se encontro puerta de enlace predeterminada.' }
    $ok = 0
    for ($i = 0; $i -lt 4; $i++) { try { $r = $png.Send('1.1.1.1', 2000); if ($r.Status -eq 'Success') { $ok++ } } catch {} }
    if ($ok -eq 0) { $f += New-NodoFinding 'Red' 'Error' 'No hay respuesta de internet (1.1.1.1).' }
    elseif ($ok -lt 4) { $f += New-NodoFinding 'Red' 'Aviso' "Se perdieron paquetes hacia internet ($ok/4 respuestas)." }
    else { $f += New-NodoFinding 'Red' 'OK' 'Conexion a internet estable en la prueba rapida.' }
    try {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $ips = [System.Net.Dns]::GetHostAddresses('www.microsoft.com')
        $sw.Stop()
        if ($ips.Count -gt 0) { $f += New-NodoFinding 'Red' 'OK' ('Resolucion DNS correcta ({0} ms).' -f $sw.ElapsedMilliseconds) }
    } catch { $f += New-NodoFinding 'Red' 'Error' 'El DNS no puede resolver nombres de internet.' }
    try {
        $req = [System.Net.HttpWebRequest]::Create('http://www.msftconnecttest.com/connecttest.txt')
        $req.Timeout = 5000; $req.AllowAutoRedirect = $false
        $resp = $req.GetResponse(); $sr = New-Object System.IO.StreamReader($resp.GetResponseStream()); $body = $sr.ReadToEnd(); $sr.Close(); $resp.Close()
        if ($body -match 'Microsoft Connect Test') { $f += New-NodoFinding 'Red' 'OK' 'Windows confirma acceso completo a internet.' }
        else { $f += New-NodoFinding 'Red' 'Aviso' 'La red responde pero parece tener un portal de acceso o filtro.' }
    } catch { $f += New-NodoFinding 'Red' 'Aviso' 'No se pudo comprobar la conectividad con Windows.' }
    return $f
}

function Test-NodoWindows {
    param($Sync)
    $f = @()
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        $f += New-NodoFinding 'Windows' 'Info' ('{0} (build {1}) {2}' -f ($os.Caption).Trim(), $os.BuildNumber, $os.OSArchitecture)
        $days = [math]::Round(((Get-Date) - $os.LastBootUpTime).TotalDays, 1)
        if ($days -gt 14) { $f += New-NodoFinding 'Windows' 'Aviso' "Lleva $days dias sin reiniciar." } else { $f += New-NodoFinding 'Windows' 'OK' "Tiempo encendido: $days dias." }
    } catch {}
    $reasons = @()
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') { $reasons += 'componentes de Windows' }
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { $reasons += 'Windows Update' }
    try { if ((Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -ErrorAction Stop).PendingFileRenameOperations) { $reasons += 'operaciones de archivos pendientes' } } catch {}
    if ($reasons.Count -gt 0) { $f += New-NodoFinding 'Windows' 'Aviso' ('Hay un reinicio pendiente (' + ($reasons -join ', ') + ').') } else { $f += New-NodoFinding 'Windows' 'OK' 'No hay reinicios pendientes.' }
    try {
        $mp = Get-MpComputerStatus -ErrorAction Stop
        if (-not $mp.RealTimeProtectionEnabled) { $f += New-NodoFinding 'Windows' 'Aviso' 'La proteccion en tiempo real de Windows Defender esta desactivada.' }
        else { $f += New-NodoFinding 'Windows' 'OK' 'Windows Defender activo.' }
        if ($mp.AntivirusSignatureAge -gt 7) { $f += New-NodoFinding 'Windows' 'Aviso' ("Las firmas del antivirus tienen {0} dias." -f $mp.AntivirusSignatureAge) }
    } catch { $f += New-NodoFinding 'Windows' 'Info' 'No se pudo consultar Windows Defender (puede haber otro antivirus instalado).' }
    try {
        $wu = Get-Service -Name wuauserv -ErrorAction Stop
        if ($wu.StartType -eq 'Disabled') { $f += New-NodoFinding 'Windows' 'Aviso' 'Windows Update esta deshabilitado: no recibira parches de seguridad.' }
        else { $f += New-NodoFinding 'Windows' 'OK' 'Windows Update disponible.' }
    } catch {}
    $start = (Get-Date).AddDays(-14)
    $checks = @(
        @{ Label = 'apagados inesperados (Kernel-Power 41)'; Filter = @{ LogName = 'System'; Id = 41; StartTime = $start } },
        @{ Label = 'errores de disco'; Filter = @{ LogName = 'System'; ProviderName = 'disk'; Level = 1, 2; StartTime = $start } },
        @{ Label = 'reinicios del controlador de video (4101)'; Filter = @{ LogName = 'System'; Id = 4101; StartTime = $start } },
        @{ Label = 'pantallazos azules registrados (1001)'; Filter = @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WER-SystemErrorReporting'; Id = 1001; StartTime = $start } }
    )
    foreach ($c in $checks) {
        try {
            $n = @(Get-WinEvent -FilterHashtable $c.Filter -ErrorAction Stop).Count
            if ($n -gt 0) { $st = 'Aviso'; if ($n -ge 5) { $st = 'Error' }; $f += New-NodoFinding 'Windows' $st ("{0} evento(s) de {1} en 14 dias." -f $n, $c.Label) }
        } catch {}
    }
    try {
        $crit = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Level = 1; StartTime = $start } -ErrorAction Stop).Count
        if ($crit -gt 0) { $f += New-NodoFinding 'Windows' 'Aviso' "$crit evento(s) criticos en el registro del sistema (14 dias)." }
    } catch {}
    if (@($f | Where-Object { $_.Status -in 'Aviso', 'Error' }).Count -eq 0) { $f += New-NodoFinding 'Windows' 'OK' 'No se detectaron errores comunes.' }
    return $f
}

function Invoke-NodoDiag {
    param([string[]]$Areas, $Sync)
    $all = @(); $n = [math]::Max(1, $Areas.Count); $i = 0
    foreach ($a in $Areas) {
        if ($Sync.Cancel) { break }
        Send-NodoMessage -Sync $Sync -Type 'progress' -Value ([int](100 * $i / $n)) -Text "Analizando $a..."
        switch ($a) {
            'CPU'            { $all += Test-NodoCpu -Sync $Sync }
            'RAM'            { $all += Test-NodoRam -Sync $Sync }
            'Almacenamiento' { $all += Test-NodoStorage -Sync $Sync }
            'Red'            { $all += Test-NodoNetworkDiag -Sync $Sync }
            'Windows'        { $all += Test-NodoWindows -Sync $Sync }
        }
        $i++
    }
    Send-NodoMessage -Sync $Sync -Type 'progress' -Value 100 -Text 'Diagnostico terminado'
    return $all
}

# ----------------------------------------------------------------------
#  Reportes HTML e historial
# ----------------------------------------------------------------------
function New-NodoReport {
    param($Findings, [string]$Scope = 'Completo')
    $h = { param($s) [System.Net.WebUtility]::HtmlEncode([string]$s) }
    $rows = ''
    foreach ($x in $Findings) {
        $c = switch ($x.Status) { 'OK' { 'ok' } 'Aviso' { 'warn' } 'Error' { 'bad' } default { 'info' } }
        $rows += ("<tr><td>{0}</td><td class='{1}'>{2}</td><td>{3}</td></tr>`n" -f (& $h $x.Area), $c, (& $h $x.Status), (& $h $x.Text))
    }
    $nOk = @($Findings | Where-Object { $_.Status -eq 'OK' }).Count
    $nW = @($Findings | Where-Object { $_.Status -eq 'Aviso' }).Count
    $nE = @($Findings | Where-Object { $_.Status -eq 'Error' }).Count
    $fecha = Get-Date -Format 'dd/MM/yyyy HH:mm'
    $pc = & $h $env:COMPUTERNAME
    $ver = $script:NODO.Version
    $html = @"
<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8"><title>NODO - Diagnostico $pc</title>
<style>
body{background:#101116;color:#e8e8ec;font-family:'Segoe UI Variable Text','Segoe UI',Arial,sans-serif;margin:0;padding:32px}
.wrap{max-width:920px;margin:auto} h1{color:#d93650;margin:0;letter-spacing:2px;font-size:34px} .sub{color:#9295a1;margin:4px 0 24px}
.cards{display:flex;gap:12px;margin-bottom:22px} .card{flex:1;background:#191b23;border:1px solid #30313a;border-radius:12px;padding:14px 18px}
.card b{display:block;font-size:28px} table{width:100%;border-collapse:collapse;background:#191b23;border:1px solid #30313a;border-radius:12px;overflow:hidden}
th,td{padding:10px 14px;text-align:left;border-bottom:1px solid #30313a;vertical-align:top} th{color:#9295a1;font-weight:600}
.ok{color:#3dd68c;font-weight:600} .warn{color:#f5b94a;font-weight:600} .bad{color:#f2566b;font-weight:600} .info{color:#9295a1}
.foot{color:#9295a1;margin-top:28px;font-size:12px}
</style></head><body><div class="wrap">
<h1>NODO</h1><div class="sub">Reporte de diagnostico - $Scope - $pc - $fecha</div>
<div class="cards"><div class="card"><b class="ok">$nOk</b>Correcto</div><div class="card"><b class="warn">$nW</b>Aviso</div><div class="card"><b class="bad">$nE</b>Error</div></div>
<table><tr><th>Area</th><th>Estado</th><th>Detalle</th></tr>
$rows</table>
<div class="foot">Generado por NODO System Optimizer $ver. Este reporte es informativo y no modifica el sistema.</div>
</div></body></html>
"@
    $file = Join-Path $global:NODOPaths.Reports ('Diagnostico_{0}.html' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    Set-Content -LiteralPath $file -Value $html -Encoding UTF8
    return $file
}

function Get-NodoDiagHistory {
    $p = Join-Path $global:NODOPaths.Config 'diag_history.json'
    if (-not (Test-Path -LiteralPath $p)) { return @() }
    try { $raw = Get-Content -LiteralPath $p -Raw -Encoding UTF8; if ($raw.Trim()) { return @($raw | ConvertFrom-Json) } } catch {}
    return @()
}

function Add-NodoDiagHistory {
    param([string]$Scope, $Findings, [string]$ReportPath)
    $list = @(Get-NodoDiagHistory)
    $list += [pscustomobject]@{
        time = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'); scope = $Scope
        ok = @($Findings | Where-Object { $_.Status -eq 'OK' }).Count
        warn = @($Findings | Where-Object { $_.Status -eq 'Aviso' }).Count
        error = @($Findings | Where-Object { $_.Status -eq 'Error' }).Count
        report = $ReportPath
    }
    if ($list.Count -gt 50) { $list = $list[($list.Count - 50)..($list.Count - 1)] }
    try { ConvertTo-Json -InputObject @($list) -Depth 4 | Set-Content -LiteralPath (Join-Path $global:NODOPaths.Config 'diag_history.json') -Encoding UTF8 } catch {}
}
