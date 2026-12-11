# NODO - Gaming.ps1
# Perfiles, ajustes de juego, Game Booster con restauracion automatica y comprobaciones de compatibilidad.
# Regla: nada se promete en FPS; todo cambio queda en el historial y se puede deshacer.

$script:PowerGuid = @{
    Balanced = '381b4222-f694-41f0-9685-ff5bb260df2e'
    High     = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
    Saver    = 'a1841308-3541-4fab-bc81-f71556f20b4a'
    Ultimate = 'e9a42b02-d5df-448d-aa00-03f14749eb61'
}
$script:BoostState = @{ Active = $false; ChangeId = $null; Game = ''; Closed = @() }

# Aplicaciones de segundo plano que el Booster puede cerrar (solo si el usuario lo activa)
$script:BoostCloseList = @('OneDrive', 'Teams', 'ms-teams', 'Skype', 'GoogleDriveFS', 'Dropbox', 'AdobeUpdateService', 'CCXProcess', 'MicrosoftEdgeUpdate', 'GoogleUpdate', 'YourPhone', 'PhoneExperienceHost')
# Servicios opcionales que el Booster puede detener temporalmente (nunca esenciales)
$script:BoostOptionalServices = @('SysMain', 'WSearch')

function Test-NodoOnBattery {
    try {
        $b = @(Get-CimInstance Win32_Battery -ErrorAction Stop)
        return ($b.Count -gt 0 -and $b[0].BatteryStatus -eq 1)
    } catch { return $false }
}

# ----------------------------------------------------------------------
#  Plan de energia (corregido: perfil -> plan correcto, con verificacion y restauracion)
# ----------------------------------------------------------------------
function Set-NodoPowerMode {
    param($Chg, [ValidateSet('Ultimate', 'High', 'Balanced', 'Saver')][string]$Mode)
    if (($Mode -eq 'Ultimate' -or $Mode -eq 'High') -and (Test-NodoOnBattery)) {
        Write-NodoLog 'Plan de alto rendimiento omitido: el equipo funciona con bateria.' 'WARN'
        return $false
    }
    $target = $script:PowerGuid[$Mode]
    $prev = Get-NodoActiveScheme
    $chosen = $null; $created = $null
    if (@(Get-NodoSchemes | Where-Object { $_.Guid -eq $target }).Count -gt 0) { $chosen = $target }
    else {
        $out = (& powercfg.exe -duplicatescheme $target 2>$null) -join ' '
        if ($out -match '([0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12})') { $chosen = $Matches[1].ToLower(); $created = $chosen }
    }
    if (-not $chosen -and $Mode -eq 'Ultimate') { Write-NodoLog 'Maximo rendimiento no disponible en este equipo; se usa Alto rendimiento.' 'WARN'; return (Set-NodoPowerMode -Chg $Chg -Mode 'High') }
    if (-not $chosen) { Write-NodoLog "El plan '$Mode' no esta disponible en este equipo." 'WARN'; return $false }
    & powercfg.exe /setactive $chosen | Out-Null
    $ok = ((Get-NodoActiveScheme) -eq $chosen)
    [void]$Chg.items.Add([pscustomobject]@{ type = 'power'; previous = $prev; created = $created; mode = $Mode; applied = $chosen })
    if (-not $ok) { Write-NodoLog "No se pudo verificar el plan de energia '$Mode'." 'WARN' }
    return $ok
}

# ----------------------------------------------------------------------
#  Perfiles
# ----------------------------------------------------------------------
function Get-NodoProfiles {
    $j = Import-NodoJson -Name 'profiles.json'
    $r = @{}
    foreach ($n in 'Gaming', 'Oficina', 'Ahorro') {
        $h = @{ Power = 'Balanced'; GameMode = $false; MouseAccelOff = $false; KeyboardHotkeys = $false; KeyboardFast = $false; DisableGameDVR = $false; XboxButtonOff = $false }
        if ($j -and ($j.PSObject.Properties.Name -contains $n)) { foreach ($p in $j.$n.PSObject.Properties) { $h[$p.Name] = $p.Value } }
        $r[$n] = $h
    }
    return $r
}

function Save-NodoProfiles {
    param($Profiles)
    try { $Profiles | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $global:NODOPaths.Config 'profiles.json') -Encoding UTF8 -ErrorAction Stop; return $true }
    catch { Write-NodoLog "No se pudo guardar profiles.json: $($_.Exception.Message)" 'ERROR'; return $false }
}

function Get-NodoProfileSummary {
    param([string]$Name, $Cfg)
    $l = @()
    $pn = @{ Ultimate = 'Maximo rendimiento'; High = 'Alto rendimiento'; Balanced = 'Equilibrado'; Saver = 'Economizador' }
    $l += ('Plan de energia: ' + $pn[[string]$Cfg.Power])
    if ($Cfg.GameMode) { $l += 'Modo Juego de Windows: activado' }
    if ($Cfg.MouseAccelOff) { $l += 'Mouse: sin aceleracion del puntero' }
    if ($Cfg.KeyboardHotkeys) { $l += 'Teclado: sin avisos de Teclas especiales' }
    if ($Cfg.KeyboardFast) { $l += 'Teclado: repeticion rapida' }
    if ($Cfg.DisableGameDVR) { $l += 'Capturas en segundo plano (Game DVR): desactivadas' }
    if ($Cfg.XboxButtonOff) { $l += 'El boton Xbox no abrira la Game Bar' }
    return $l
}

function Invoke-NodoProfile {
    param([string]$Name, $Cfg)
    $chg = New-NodoChange -Module 'Gaming' -Title ("Perfil " + $Name)
    $out = New-Object System.Collections.ArrayList
    $gb = 'HKCU:\Software\Microsoft\GameBar'
    $ok = Set-NodoPowerMode -Chg $chg -Mode ([string]$Cfg.Power)
    [void]$out.Add(("{0} Plan de energia" -f $(if ($ok) { '[OK]' } else { '[omitido]' })))
    if ($Cfg.GameMode) {
        $a = Set-NodoReg -Chg $chg -Path $gb -Name 'AllowAutoGameMode' -Value 1
        $b = Set-NodoReg -Chg $chg -Path $gb -Name 'AutoGameModeEnabled' -Value 1
        [void]$out.Add(("{0} Modo Juego" -f $(if ($a -and $b) { '[OK]' } else { '[FALLO]' })))
    }
    if ($Cfg.MouseAccelOff) {
        $m = 'HKCU:\Control Panel\Mouse'
        $a = Set-NodoReg -Chg $chg -Path $m -Name 'MouseSpeed' -Value '0' -Kind 'String'
        $b = Set-NodoReg -Chg $chg -Path $m -Name 'MouseThreshold1' -Value '0' -Kind 'String'
        $c = Set-NodoReg -Chg $chg -Path $m -Name 'MouseThreshold2' -Value '0' -Kind 'String'
        try { [void][NodoNative]::SetMouse(0, 0, 0) } catch {}
        [void]$out.Add(("{0} Mouse sin aceleracion" -f $(if ($a -and $b -and $c) { '[OK]' } else { '[FALLO]' })))
    }
    if ($Cfg.KeyboardHotkeys) {
        $a = Set-NodoReg -Chg $chg -Path 'HKCU:\Control Panel\Accessibility\StickyKeys' -Name 'Flags' -Value '506' -Kind 'String'
        $b = Set-NodoReg -Chg $chg -Path 'HKCU:\Control Panel\Accessibility\Keyboard Response' -Name 'Flags' -Value '122' -Kind 'String'
        $c = Set-NodoReg -Chg $chg -Path 'HKCU:\Control Panel\Accessibility\ToggleKeys' -Name 'Flags' -Value '58' -Kind 'String'
        [void]$out.Add(("{0} Teclado: sin avisos de teclas especiales" -f $(if ($a -and $b -and $c) { '[OK]' } else { '[FALLO]' })))
    }
    if ($Cfg.KeyboardFast) {
        $a = Set-NodoReg -Chg $chg -Path 'HKCU:\Control Panel\Keyboard' -Name 'KeyboardDelay' -Value '0' -Kind 'String'
        $b = Set-NodoReg -Chg $chg -Path 'HKCU:\Control Panel\Keyboard' -Name 'KeyboardSpeed' -Value '31' -Kind 'String'
        [void]$out.Add(("{0} Teclado: repeticion rapida (puede requerir cerrar sesion)" -f $(if ($a -and $b) { '[OK]' } else { '[FALLO]' })))
    }
    if ($Cfg.DisableGameDVR) {
        $a = Set-NodoReg -Chg $chg -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_Enabled' -Value 0
        $b = Set-NodoReg -Chg $chg -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AppCaptureEnabled' -Value 0
        [void]$out.Add(("{0} Game DVR desactivado" -f $(if ($a -and $b) { '[OK]' } else { '[FALLO]' })))
    }
    if ($Cfg.XboxButtonOff) {
        $a = Set-NodoReg -Chg $chg -Path $gb -Name 'UseNexusForGameBarEnabled' -Value 0
        [void]$out.Add(("{0} Boton Xbox sin Game Bar" -f $(if ($a) { '[OK]' } else { '[FALLO]' })))
    }
    [void](Complete-NodoChange -Chg $chg)
    return [pscustomobject]@{ Id = $chg.id; Lines = $out }
}

# ----------------------------------------------------------------------
#  HAGS: solo se ofrece cuando el equipo es compatible
# ----------------------------------------------------------------------
function Test-NodoHags {
    $r = [pscustomobject]@{ Compatible = $false; Active = $false; Reason = '' }
    $cur = Get-NodoRegValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode'
    if ($cur.existed -and [int]$cur.value -eq 2) { $r.Active = $true }
    $build = [Environment]::OSVersion.Version.Build
    if ($build -lt 19041) { $r.Reason = 'Requiere Windows 10 version 2004 (build 19041) o superior.'; return $r }
    $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { $_.Name -and $_.Name -notmatch 'Microsoft Basic|Remote|Virtual|Hyper-V|Parsec|Meta' })
    if ($gpus.Count -eq 0) { $r.Reason = 'No se detecto una tarjeta de video compatible.'; return $r }
    $reasons = @()
    foreach ($g in $gpus) {
        $n = [string]$g.Name
        if ($n -match 'NVIDIA') {
            if ($n -match 'GTX 10\d\d|GTX 16\d\d|RTX|TITAN V|TITAN RTX') {
                $v = ([string]$g.DriverVersion) -split '\.'
                $ver = 0.0
                if ($v.Count -ge 4) { $d = ($v[2] + $v[3]); if ($d.Length -ge 5) { $d = $d.Substring($d.Length - 5); [void][double]::TryParse(($d.Insert(3, '.')), [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$ver) } }
                if ($ver -ge 451.48) { $r.Compatible = $true; $r.Reason = "$n (controlador $ver): compatible."; return $r }
                else { $reasons += "${n}: actualiza el controlador (se necesita 451.48 o superior; detectado $ver)." }
            } else { $reasons += "${n}: serie anterior a GTX 10, no compatible." }
        } elseif ($n -match 'AMD|Radeon') {
            if ($n -match 'RX\s?(5[5-9]\d\d|[6-9]\d{3})') { $r.Compatible = $true; $r.Reason = "${n}: compatible (mantén los controladores al dia)."; return $r }
            else { $reasons += "${n}: no es una Radeon RX 5500 o superior." }
        } elseif ($n -match 'Intel') {
            if ($n -match 'Arc') { $r.Compatible = $true; $r.Reason = "${n}: compatible."; return $r }
            else { $reasons += "${n}: grafico integrado, no se recomienda." }
        } else { $reasons += "${n}: no se puede comprobar la compatibilidad." }
    }
    $r.Reason = ($reasons -join ' ')
    return $r
}

function Set-NodoHags {
    param([bool]$On)
    $chg = New-NodoChange -Module 'Gaming' -Title $(if ($On) { 'HAGS activado' } else { 'HAGS desactivado' }) -Note 'Requiere reiniciar el equipo'
    $v = 1; if ($On) { $v = 2 }
    $ok = Set-NodoReg -Chg $chg -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -Value $v
    [void](Complete-NodoChange -Chg $chg)
    return $ok
}

# ----------------------------------------------------------------------
#  Controles Xbox
# ----------------------------------------------------------------------
function Get-NodoXboxControllers {
    try {
        return @(Get-PnpDevice -PresentOnly -ErrorAction Stop | Where-Object { $_.FriendlyName -match 'Xbox|XINPUT|Gamepad|Game Controller|Controlador de juego|Mando' } |
            ForEach-Object { [pscustomobject]@{ Name = $_.FriendlyName; Status = [string]$_.Status; Class = [string]$_.Class } })
    } catch { return @() }
}

# ----------------------------------------------------------------------
#  Game Booster (cambios temporales con restauracion automatica)
# ----------------------------------------------------------------------
function Start-NodoGameBoost {
    param($Game)
    if ($script:BoostState.Active) { return $false }
    $chg = New-NodoChange -Module 'Game Booster' -Title ("Boost temporal: " + $Game.Name) -Note 'Se restaura automaticamente al cerrar el juego'
    $notes = @()
    if (Set-NodoPowerMode -Chg $chg -Mode 'Ultimate') { $notes += 'plan de energia' }
    try { $p = Get-Process -Id $Game.Pid -ErrorAction Stop; $p.PriorityClass = 'High'; $notes += 'prioridad alta' } catch {}
    $closed = @()
    if ($global:NODOSettings.BoostCloseApps) {
        foreach ($n in $script:BoostCloseList) {
            foreach ($p in @(Get-Process -Name $n -ErrorAction SilentlyContinue)) {
                $path = $null; try { $path = $p.Path } catch {}
                try { $p | Stop-Process -Force -ErrorAction Stop; $closed += [pscustomobject]@{ name = $n; path = $path } } catch {}
            }
        }
        if ($closed.Count -gt 0) { $notes += ('{0} apps cerradas' -f $closed.Count) }
    }
    if ($global:NODOSettings.BoostPauseServices) {
        foreach ($s in $script:BoostOptionalServices) {
            $svc = Get-Service -Name $s -ErrorAction SilentlyContinue
            if ($svc -and $svc.Status -eq 'Running') {
                try { Stop-Service -Name $s -Force -ErrorAction Stop; [void]$chg.items.Add([pscustomobject]@{ type = 'svc'; name = $s; wasRunning = $true }); $notes += "servicio $s en pausa" } catch {}
            }
        }
    }
    [void](Complete-NodoChange -Chg $chg)
    $script:BoostState.Active = $true
    $script:BoostState.ChangeId = $chg.id
    $script:BoostState.Game = $Game.Name
    $script:BoostState.Closed = $closed
    try { @{ changeId = $chg.id; game = $Game.Name; closed = $closed } | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $global:NODOPaths.Config 'boost_session.json') -Encoding UTF8 } catch {}
    Write-NodoLog ("Game Booster activo para {0}: {1}" -f $Game.Name, ($notes -join ', ')) 'OK'
    return $true
}

function Stop-NodoGameBoost {
    if (-not $script:BoostState.Active) { return $null }
    $res = Undo-NodoChange -Id $script:BoostState.ChangeId
    if ($global:NODOSettings.BoostReopenApps) {
        foreach ($a in @($script:BoostState.Closed)) {
            if ($a.path -and (Test-Path -LiteralPath $a.path)) { try { Start-Process -FilePath $a.path -ErrorAction Stop } catch {} }
        }
    }
    $script:BoostState.Active = $false
    $script:BoostState.ChangeId = $null
    $script:BoostState.Closed = @()
    Remove-Item -LiteralPath (Join-Path $global:NODOPaths.Config 'boost_session.json') -Force -ErrorAction SilentlyContinue
    Write-NodoLog 'Game Booster desactivado: cambios temporales restaurados.' 'OK'
    return $res
}

# Si NODO se cerro con el Booster activo, restaura al iniciar
function Restore-NodoBoostSession {
    $p = Join-Path $global:NODOPaths.Config 'boost_session.json'
    if (-not (Test-Path -LiteralPath $p)) { return $false }
    try {
        $s = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($s.changeId) { [void](Undo-NodoChange -Id $s.changeId) }
        Write-NodoLog 'Se restauraron los cambios de una sesion de Game Booster que quedo abierta.' 'OK'
    } catch {}
    Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
    return $true
}

function Add-NodoGameExe {
    param([string]$ExeName)
    $p = Join-Path $global:NODOPaths.Config 'games.json'
    $j = Import-NodoJson -Name 'games.json'
    if (-not $j) { return $false }
    $list = @($j.Executables)
    if ($list -notcontains $ExeName.ToLower()) { $list += $ExeName.ToLower() }
    $j.Executables = $list
    try { $j | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $p -Encoding UTF8 -ErrorAction Stop; return $true } catch { return $false }
}
