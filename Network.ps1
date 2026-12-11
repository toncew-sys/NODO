# NODO - Network.ps1
# Diagnostico y mantenimiento de red. No aplica ajustes TCP ni promete bajar el ping.

function Get-NodoAdapterRows {
    $rows = @()
    try {
        foreach ($a in @(Get-NetAdapter -ErrorAction Stop | Sort-Object Status, Name)) {
            $ip = ''; $gw = ''; $dns = ''
            try {
                $c = Get-NetIPConfiguration -InterfaceIndex $a.ifIndex -ErrorAction Stop
                $ip = (@($c.IPv4Address | ForEach-Object { $_.IPAddress }) -join ', ')
                $gw = (@($c.IPv4DefaultGateway | ForEach-Object { $_.NextHop }) -join ', ')
                $dns = (@($c.DnsServer | Where-Object { $_.AddressFamily -eq 2 } | ForEach-Object { $_.ServerAddresses }) -join ', ')
            } catch {}
            $rows += [pscustomobject]@{ Name = $a.Name; Status = [string]$a.Status; Speed = [string]$a.LinkSpeed; Mac = [string]$a.MacAddress; Ip = $ip; Gateway = $gw; Dns = $dns; Desc = [string]$a.InterfaceDescription }
        }
    } catch {}
    return $rows
}

# Tarea: pruebas de ping con perdida de paquetes y jitter
function Invoke-NodoPingTest {
    param($Sync, [string[]]$Targets, [int]$Count = 15)
    $png = New-Object System.Net.NetworkInformation.Ping
    $n = [math]::Max(1, $Targets.Count); $ti = 0
    foreach ($t in $Targets) {
        if ($Sync.Cancel) { break }
        $times = @(); $lost = 0
        for ($i = 0; $i -lt $Count; $i++) {
            if ($Sync.Cancel) { break }
            try { $r = $png.Send($t, 2000); if ($r.Status -eq 'Success') { $times += [double]$r.RoundtripTime } else { $lost++ } } catch { $lost++ }
            Send-NodoMessage -Sync $Sync -Type 'progress' -Value ([int](100 * ($ti * $Count + $i + 1) / ($n * $Count))) -Text ("Ping a {0} ({1}/{2})" -f $t, ($i + 1), $Count)
            Start-Sleep -Milliseconds 250
        }
        $row = @{ Target = $t; Sent = $Count; Lost = $lost; Min = $null; Avg = $null; Max = $null; Jitter = $null }
        if ($times.Count -gt 0) {
            $m = $times | Measure-Object -Minimum -Maximum -Average
            $row.Min = $m.Minimum; $row.Max = $m.Maximum; $row.Avg = [math]::Round($m.Average, 1)
            if ($times.Count -gt 1) { $d = 0.0; for ($k = 1; $k -lt $times.Count; $k++) { $d += [math]::Abs($times[$k] - $times[$k - 1]) }; $row.Jitter = [math]::Round($d / ($times.Count - 1), 1) } else { $row.Jitter = 0 }
        }
        Send-NodoMessage -Sync $Sync -Type 'ping' -Data $row
        $ti++
    }
    Send-NodoMessage -Sync $Sync -Type 'progress' -Value 100 -Text 'Prueba terminada'
}

function Get-NodoDnsInfoText {
    $l = @()
    try {
        foreach ($d in @(Get-DnsClientServerAddress -AddressFamily IPv4 -ErrorAction Stop | Where-Object { $_.ServerAddresses.Count -gt 0 })) {
            $l += ('{0}: {1}' -f $d.InterfaceAlias, ($d.ServerAddresses -join ', '))
        }
    } catch { $l += 'No se pudo leer la configuracion DNS.' }
    foreach ($h in 'www.microsoft.com', 'www.google.com', 'store.steampowered.com') {
        try {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            [void][System.Net.Dns]::GetHostAddresses($h)
            $sw.Stop()
            $l += ('Resolver {0}: {1} ms' -f $h, $sw.ElapsedMilliseconds)
        } catch { $l += ('Resolver {0}: fallo' -f $h) }
    }
    $l += 'Nota: cambiar de DNS no garantiza menos ping en juegos; solo afecta al tiempo de resolver nombres.'
    return $l
}

function Get-NodoWifiText {
    $o = @()
    try { $o = @(& netsh.exe wlan show interfaces 2>&1) } catch {}
    $txt = ($o -join "`n").Trim()
    if (-not $txt -or $txt -match 'not running|no esta en ejecucion|no hay ninguna interfaz|There is no wireless|no wireless') { return 'No se detecto una interfaz Wi-Fi activa en este equipo.' }
    return $txt
}

function Invoke-NodoRenewIp {
    $o = @()
    $o += (& ipconfig.exe /release 2>&1)
    Start-Sleep -Seconds 1
    $o += (& ipconfig.exe /renew 2>&1)
    return ($o | Where-Object { $_ -and $_.ToString().Trim().Length -gt 0 })
}

function Invoke-NodoNetworkReset {
    $o = @()
    $o += (& netsh.exe winsock reset 2>&1)
    $o += (& netsh.exe int ip reset 2>&1)
    $o += (& ipconfig.exe /flushdns 2>&1)
    return ($o | Where-Object { $_ -and $_.ToString().Trim().Length -gt 0 })
}
