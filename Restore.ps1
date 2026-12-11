# NODO - Restore.ps1
# Centro de restauracion: historial de cambios, respaldos del registro, deshacer y verificacion.

$script:Journal = New-Object System.Collections.ArrayList
$script:BackedUpKeys = @{}

# Valores del registro que NODO puede modificar (se guardan como configuracion original)
$script:ManagedRegistry = @(
    @{ Path = 'HKCU:\Software\Microsoft\GameBar'; Name = 'AllowAutoGameMode' },
    @{ Path = 'HKCU:\Software\Microsoft\GameBar'; Name = 'AutoGameModeEnabled' },
    @{ Path = 'HKCU:\Software\Microsoft\GameBar'; Name = 'UseNexusForGameBarEnabled' },
    @{ Path = 'HKCU:\System\GameConfigStore'; Name = 'GameDVR_Enabled' },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; Name = 'AppCaptureEnabled' },
    @{ Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseSpeed' },
    @{ Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseThreshold1' },
    @{ Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseThreshold2' },
    @{ Path = 'HKCU:\Control Panel\Accessibility\StickyKeys'; Name = 'Flags' },
    @{ Path = 'HKCU:\Control Panel\Accessibility\Keyboard Response'; Name = 'Flags' },
    @{ Path = 'HKCU:\Control Panel\Accessibility\ToggleKeys'; Name = 'Flags' },
    @{ Path = 'HKCU:\Control Panel\Keyboard'; Name = 'KeyboardDelay' },
    @{ Path = 'HKCU:\Control Panel\Keyboard'; Name = 'KeyboardSpeed' },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'; Name = 'HwSchMode' }
)

function Get-JournalPath { Join-Path $global:NODOPaths.Config 'journal.json' }

function Import-NodoJournal {
    $script:Journal = New-Object System.Collections.ArrayList
    $p = Get-JournalPath
    if (Test-Path -LiteralPath $p) {
        try {
            $raw = Get-Content -LiteralPath $p -Raw -Encoding UTF8
            if ($raw -and $raw.Trim()) { foreach ($e in @($raw | ConvertFrom-Json)) { [void]$script:Journal.Add($e) } }
        } catch { Write-NodoLog "No se pudo leer el historial: $($_.Exception.Message)" 'WARN' }
    }
}

function Save-NodoJournal {
    try { ConvertTo-Json -InputObject @($script:Journal) -Depth 8 | Set-Content -LiteralPath (Get-JournalPath) -Encoding UTF8 -ErrorAction Stop }
    catch { Write-NodoLog "No se pudo guardar el historial: $($_.Exception.Message)" 'ERROR' }
}

function New-NodoChange {
    param([string]$Module, [string]$Title, [string]$Note = '')
    [pscustomobject]@{
        id = ([guid]::NewGuid().ToString('N').Substring(0, 8))
        time = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        module = $Module
        title = $Title
        note = $Note
        status = 'Pendiente'
        verified = $null
        items = (New-Object System.Collections.ArrayList)
    }
}

function Complete-NodoChange {
    param($Chg, [string]$Status = 'Aplicado')
    if ($Chg.items.Count -eq 0 -and $Status -eq 'Aplicado') { $Status = 'Sin cambios' }
    $Chg.status = $Status
    [void]$script:Journal.Add($Chg)
    Save-NodoJournal
    Write-NodoLog ("Cambio registrado [{0}] {1}: {2} ({3} elementos)" -f $Chg.id, $Chg.module, $Chg.title, $Chg.items.Count) 'OK'
    return $Chg
}

# ----------------------------------------------------------------------
#  Registro de Windows
# ----------------------------------------------------------------------
function Backup-NodoRegKey {
    param([string]$Path)
    $key = $Path.TrimEnd('\').ToLowerInvariant()
    if ($script:BackedUpKeys.ContainsKey($key)) { return }
    $script:BackedUpKeys[$key] = $true
    if (-not (Test-Path -LiteralPath $Path)) { return }
    $reg = ($Path -replace '^HKLM:\\?', 'HKEY_LOCAL_MACHINE\' -replace '^HKCU:\\?', 'HKEY_CURRENT_USER\')
    $base = ($Path -replace '[^A-Za-z0-9]+', '_').Trim('_')
    if ($base.Length -gt 90) { $base = $base.Substring(0, 90) }
    $file = Join-Path $global:NODOPaths.Backups ('{0}_{1}.reg' -f (Get-Date -Format 'yyyyMMdd_HHmmss'), $base)
    try {
        & reg.exe export $reg $file /y 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) { Write-NodoLog "Respaldo del registro creado: $(Split-Path $file -Leaf)" } else { Write-NodoLog "No se pudo respaldar $reg" 'WARN' }
    } catch { Write-NodoLog "No se pudo respaldar $reg" 'WARN' }
}

function Get-NodoRegValue {
    param([string]$Path, [string]$Name)
    $r = [ordered]@{ existed = $false; value = $null; kind = 'DWord' }
    try {
        $cur = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop
        $r.value = $cur.$Name
        $r.existed = $true
        $r.kind = (Get-Item -LiteralPath $Path).GetValueKind($Name).ToString()
        if ($r.value -is [byte[]]) { $r.value = @($r.value) }
    } catch {}
    return [pscustomobject]$r
}

function Set-NodoReg {
    param($Chg, [string]$Path, [string]$Name, $Value, [string]$Kind = 'DWord')
    try {
        $keyExisted = Test-Path -LiteralPath $Path
        Backup-NodoRegKey -Path $Path
        if (-not $keyExisted) { New-Item -Path $Path -Force -ErrorAction Stop | Out-Null }
        $old = Get-NodoRegValue -Path $Path -Name $Name
        $oldKind = $Kind; if ($old.existed) { $oldKind = $old.kind }
        New-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -PropertyType $Kind -Force -ErrorAction Stop | Out-Null
        $now = (Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop).$Name
        $ok = ("$now" -eq "$Value")
        [void]$Chg.items.Add([pscustomobject]@{ type = 'reg'; path = $Path; name = $Name; existed = $old.existed; kind = $oldKind; value = $old.value; newValue = $Value; keyCreated = (-not $keyExisted) })
        if (-not $ok) { Write-NodoLog "Verificacion: $Path\$Name no coincide con lo esperado" 'WARN' }
        return $ok
    } catch {
        Write-NodoLog "Error escribiendo $Path\$Name : $($_.Exception.Message)" 'ERROR'
        return $false
    }
}

function Restore-NodoRegItem {
    param($It)
    try {
        if ($It.existed) {
            $val = $It.value
            if ($It.kind -eq 'Binary') { $val = [byte[]]@($val) }
            elseif ($It.kind -eq 'DWord') { $n = [int64]$val; if ($n -gt 2147483647) { $n = $n - 4294967296 }; $val = [int]$n }
            elseif ($It.kind -eq 'String' -or $It.kind -eq 'ExpandString') { $val = [string]$val }
            if (-not (Test-Path -LiteralPath $It.path)) { New-Item -Path $It.path -Force -ErrorAction Stop | Out-Null }
            New-ItemProperty -LiteralPath $It.path -Name $It.name -Value $val -PropertyType $It.kind -Force -ErrorAction Stop | Out-Null
            $now = Get-NodoRegValue -Path $It.path -Name $It.name
            if ($It.kind -eq 'Binary') { return ((@($now.value) -join ',') -eq (@($It.value) -join ',')) }
            return ("$($now.value)" -eq "$($It.value)")
        } else {
            if (Test-Path -LiteralPath $It.path) {
                Remove-ItemProperty -LiteralPath $It.path -Name $It.name -ErrorAction SilentlyContinue
                $now = Get-NodoRegValue -Path $It.path -Name $It.name
                if ($It.PSObject.Properties.Name -contains 'keyCreated' -and $It.keyCreated) {
                    $k = Get-Item -LiteralPath $It.path -ErrorAction SilentlyContinue
                    if ($k -and $k.ValueCount -eq 0 -and $k.SubKeyCount -eq 0) { Remove-Item -LiteralPath $It.path -Force -ErrorAction SilentlyContinue }
                }
                return (-not $now.existed)
            }
            return $true
        }
    } catch {
        Write-NodoLog "No se pudo restaurar $($It.path)\$($It.name): $($_.Exception.Message)" 'ERROR'
        return $false
    }
}

# ----------------------------------------------------------------------
#  Planes de energia (compartido con Gaming)
# ----------------------------------------------------------------------
function Get-NodoActiveScheme {
    $o = (& powercfg.exe /getactivescheme 2>$null) -join ' '
    if ($o -match '([0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12})') { return $Matches[1].ToLower() }
    return $null
}

function Get-NodoSchemes {
    $res = @()
    foreach ($l in @(& powercfg.exe /list 2>$null)) {
        if ($l -match '([0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12})\s+\((.*?)\)') {
            $res += [pscustomobject]@{ Guid = $Matches[1].ToLower(); Name = $Matches[3]; Active = ($l -match '\*\s*$') }
        }
    }
    return $res
}

# ----------------------------------------------------------------------
#  Deshacer
# ----------------------------------------------------------------------
function Undo-NodoChange {
    param([string]$Id)
    $chg = $script:Journal | Where-Object { $_.id -eq $Id } | Select-Object -First 1
    $res = [pscustomobject]@{ Ok = 0; Fail = 0; Lines = (New-Object System.Collections.ArrayList); Found = [bool]$chg }
    if (-not $chg) { return $res }
    if ($chg.status -eq 'Revertido') { [void]$res.Lines.Add('Ese cambio ya estaba revertido.'); return $res }
    $items = @($chg.items)
    [array]::Reverse($items)
    foreach ($it in $items) {
        $ok = $false
        switch ($it.type) {
            'reg' {
                $ok = Restore-NodoRegItem -It $it
                [void]$res.Lines.Add(("{0} {1}\{2}" -f $(if ($ok) { '[OK]' } else { '[FALLO]' }), $it.path, $it.name))
            }
            'power' {
                try {
                    if ($it.previous) { & powercfg.exe /setactive $it.previous | Out-Null }
                    $ok = ((Get-NodoActiveScheme) -eq ([string]$it.previous).ToLower())
                    if ($it.created -and $ok) { & powercfg.exe /delete $it.created 2>$null | Out-Null }
                } catch { $ok = $false }
                [void]$res.Lines.Add(("{0} Plan de energia original" -f $(if ($ok) { '[OK]' } else { '[FALLO]' })))
            }
            'svc' {
                try {
                    if ($it.wasRunning) { Start-Service -Name $it.name -ErrorAction Stop }
                    $s = Get-Service -Name $it.name -ErrorAction SilentlyContinue
                    $ok = (-not $it.wasRunning) -or ($s -and $s.Status -eq 'Running')
                } catch { $ok = $false }
                [void]$res.Lines.Add(("{0} Servicio {1}" -f $(if ($ok) { '[OK]' } else { '[FALLO]' }), $it.name))
            }
            default { $ok = $true }
        }
        if ($ok) { $res.Ok++ } else { $res.Fail++ }
    }
    if ($chg.items | Where-Object { $_.type -eq 'reg' -and $_.path -like '*Control Panel\Mouse*' }) {
        try {
            $m = Get-ItemProperty -Path 'HKCU:\Control Panel\Mouse' -ErrorAction Stop
            [void][NodoNative]::SetMouse([int]$m.MouseThreshold1, [int]$m.MouseThreshold2, [int]$m.MouseSpeed)
        } catch {}
    }
    if ($res.Fail -eq 0) { $chg.status = 'Revertido'; $chg.verified = $true } else { $chg.status = 'Revertido con errores'; $chg.verified = $false }
    $chg | Add-Member -NotePropertyName revertedAt -NotePropertyValue (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') -Force
    Save-NodoJournal
    Write-NodoLog ("Deshacer [{0}] {1}: {2} correctos, {3} con fallo" -f $chg.id, $chg.title, $res.Ok, $res.Fail) $(if ($res.Fail -eq 0) { 'OK' } else { 'WARN' })
    return $res
}

function Undo-NodoLast {
    $last = $script:Journal | Where-Object { $_.status -eq 'Aplicado' } | Select-Object -Last 1
    if (-not $last) { return [pscustomobject]@{ Ok = 0; Fail = 0; Lines = (New-Object System.Collections.ArrayList); Found = $false } }
    return (Undo-NodoChange -Id $last.id)
}

function Undo-NodoAll {
    $total = [pscustomobject]@{ Ok = 0; Fail = 0; Lines = (New-Object System.Collections.ArrayList); Found = $true }
    $pend = @($script:Journal | Where-Object { $_.status -eq 'Aplicado' })
    [array]::Reverse($pend)
    foreach ($c in $pend) {
        [void]$total.Lines.Add("== $($c.time)  $($c.title)")
        $r = Undo-NodoChange -Id $c.id
        $total.Ok += $r.Ok; $total.Fail += $r.Fail
        foreach ($l in $r.Lines) { [void]$total.Lines.Add('   ' + $l) }
    }
    $b = Restore-NodoBaseline
    $total.Ok += $b.Ok; $total.Fail += $b.Fail
    foreach ($l in $b.Lines) { [void]$total.Lines.Add($l) }
    return $total
}

# ----------------------------------------------------------------------
#  Configuracion original (linea base)
# ----------------------------------------------------------------------
function Get-BaselinePath { Join-Path $global:NODOPaths.Config 'original_settings.json' }

function Save-NodoBaseline {
    if (Test-Path -LiteralPath (Get-BaselinePath)) { return }
    $list = @()
    foreach ($m in $script:ManagedRegistry) {
        $v = Get-NodoRegValue -Path $m.Path -Name $m.Name
        $list += [pscustomobject]@{ path = $m.Path; name = $m.Name; existed = $v.existed; kind = $v.kind; value = $v.value; keyCreated = $false }
    }
    $base = [pscustomobject]@{ saved = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'); power = (Get-NodoActiveScheme); registry = $list }
    try { $base | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Get-BaselinePath) -Encoding UTF8; Write-NodoLog 'Configuracion original guardada.' 'OK' }
    catch { Write-NodoLog 'No se pudo guardar la configuracion original.' 'WARN' }
}

function Restore-NodoBaseline {
    $res = [pscustomobject]@{ Ok = 0; Fail = 0; Lines = (New-Object System.Collections.ArrayList); Found = $false }
    $p = Get-BaselinePath
    if (-not (Test-Path -LiteralPath $p)) { [void]$res.Lines.Add('No hay configuracion original guardada.'); return $res }
    try { $base = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json } catch { [void]$res.Lines.Add('La configuracion original no se pudo leer.'); return $res }
    $res.Found = $true
    foreach ($it in @($base.registry)) {
        $ok = Restore-NodoRegItem -It $it
        if ($ok) { $res.Ok++ } else { $res.Fail++ }
        [void]$res.Lines.Add(("{0} {1}\{2}" -f $(if ($ok) { '[OK]' } else { '[FALLO]' }), $it.path, $it.name))
    }
    if ($base.power) {
        try {
            & powercfg.exe /setactive $base.power | Out-Null
            $ok = ((Get-NodoActiveScheme) -eq ([string]$base.power).ToLower())
        } catch { $ok = $false }
        if ($ok) { $res.Ok++ } else { $res.Fail++ }
        [void]$res.Lines.Add(("{0} Plan de energia original" -f $(if ($ok) { '[OK]' } else { '[FALLO]' })))
    }
    try {
        $m = Get-ItemProperty -Path 'HKCU:\Control Panel\Mouse' -ErrorAction Stop
        [void][NodoNative]::SetMouse([int]$m.MouseThreshold1, [int]$m.MouseThreshold2, [int]$m.MouseSpeed)
    } catch {}
    Write-NodoLog ("Restauracion de configuracion original: {0} correctos, {1} con fallo" -f $res.Ok, $res.Fail) $(if ($res.Fail -eq 0) { 'OK' } else { 'WARN' })
    return $res
}

# ----------------------------------------------------------------------
#  Puntos de restauracion de Windows
# ----------------------------------------------------------------------
function Get-NodoRestorePoints {
    try {
        $list = @(Get-ComputerRestorePoint -ErrorAction Stop)
        return @($list | ForEach-Object {
            [pscustomobject]@{ Seq = $_.SequenceNumber; Description = $_.Description; Time = [System.Management.ManagementDateTimeConverter]::ToDateTime($_.CreationTime) }
        })
    } catch { return @() }
}

function New-NodoRestorePoint {
    param([string]$Description = 'NODO - antes de cambios')
    $before = $null
    $pts = @(Get-NodoRestorePoints)
    if ($pts.Count -gt 0) { $before = ($pts | Measure-Object Seq -Maximum).Maximum }
    try {
        Enable-ComputerRestore -Drive ($env:SystemDrive + '\') -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description $Description -RestorePointType MODIFY_SETTINGS -WarningAction SilentlyContinue -ErrorAction Stop
    } catch {
        Write-NodoLog "Punto de restauracion: $($_.Exception.Message)" 'WARN'
    }
    $after = $null
    $pts2 = @(Get-NodoRestorePoints)
    if ($pts2.Count -gt 0) { $after = ($pts2 | Measure-Object Seq -Maximum).Maximum }
    $created = ($null -ne $after -and ($null -eq $before -or $after -gt $before))
    if ($created) { Write-NodoLog "Punto de restauracion creado: $Description" 'OK' }
    else { Write-NodoLog 'No se creo el punto de restauracion (Windows permite uno cada 24 h o la proteccion del sistema esta apagada).' 'WARN' }
    return $created
}
