#Requires -Version 5.1
<#
  NODO System Optimizer 1.0 PRO - Minimal Red Edition
  Archivo principal: carga los modulos, construye la interfaz WPF (NODO.xaml) y conecta los eventos.
  Para iniciar normalmente usa Launch-NODO.ps1 o "Iniciar NODO.cmd".
#>

# WPF necesita STA: si no lo estamos, nos relanzamos
if ([System.Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    Start-Process powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', ('"{0}"' -f $PSCommandPath)) -WindowStyle Hidden
    return
}

$script:Root = $PSScriptRoot
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml, System.Windows.Forms, System.Drawing

foreach ($m in 'Core', 'Restore', 'Monitor', 'Gaming', 'Diagnostics', 'Cleaning', 'Network') {
    . (Join-Path $script:Root ("Modules\{0}.ps1" -f $m))
}
Initialize-NodoPaths -Root $script:Root
Initialize-NodoNative
[void](Import-NodoSettings)
Write-NodoLog ("NODO {0} iniciado (admin: {1}, PowerShell {2}, Windows build {3})" -f $script:NODO.Version, (Test-NodoAdmin), $PSVersionTable.PSVersion, [Environment]::OSVersion.Version.Build)

# ----------------------------------------------------------------------
#  Interfaz
# ----------------------------------------------------------------------
$xamlPath = Join-Path $script:Root 'NODO.xaml'
$xamlRaw = Get-Content -LiteralPath $xamlPath -Raw -Encoding UTF8
$reader = New-Object System.Xml.XmlNodeReader ([xml]$xamlRaw)
$script:Win = [System.Windows.Markup.XamlReader]::Load($reader)
$script:Ui = @{}
foreach ($n in [regex]::Matches($xamlRaw, 'x:Name="([^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique) {
    $el = $script:Win.FindName($n)
    if ($el) { $script:Ui[$n] = $el }
}
$ui = $script:Ui

function New-NodoBitmap {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    $b = New-Object System.Windows.Media.Imaging.BitmapImage
    $b.BeginInit()
    $b.UriSource = New-Object System.Uri($Path)
    $b.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
    $b.EndInit()
    $b.Freeze()
    return $b
}

$script:ViewNames = 'ViewDashboard', 'ViewMonitor', 'ViewGaming', 'ViewRestore', 'ViewDiag', 'ViewClean', 'ViewNet', 'ViewSettings'
$script:AnimOn = $true
$script:LastFindings = @()
$script:LastScope = ''
$script:StaticInfo = $null
$script:History = @{ Cpu = (New-Object System.Collections.Generic.List[double]); Ram = (New-Object System.Collections.Generic.List[double]); Gpu = (New-Object System.Collections.Generic.List[double]); Disk = (New-Object System.Collections.Generic.List[double]); NetD = (New-Object System.Collections.Generic.List[double]); NetU = (New-Object System.Collections.Generic.List[double]) }

# Interfaz sin imagenes decorativas: identidad tipografica minimalista.
try { $ui.DecorCard.Visibility = 'Collapsed' } catch {}
try { $ui.LogoSmall.Visibility = 'Collapsed' } catch {}
try { $ui.IntroLogo.Visibility = 'Collapsed' } catch {}
$ui.TxtVersion.Text = 'v' + $script:NODO.Version
$ui.TxtAdmin.Text = $(if (Test-NodoAdmin) { 'Administrador' } else { 'Sin permisos de administrador' })

# ----------------------------------------------------------------------
#  Temas
# ----------------------------------------------------------------------
$script:Themes = @{
    'Oscuro' = @{ Bg = '#F5F5F5'; Panel = '#FFFFFF'; Panel2 = '#EEEEEE'; Accent = '#861D1D'; AccentText = '#FFFFFF'; Text = '#171717'; Text2 = '#666666'; Border = '#D8D0D0' }
    'Claro'  = @{ Bg = '#F5F5F5'; Panel = '#FFFFFF'; Panel2 = '#EEEEEE'; Accent = '#861D1D'; AccentText = '#FFFFFF'; Text = '#171717'; Text2 = '#666666'; Border = '#D8D0D0' }
    'Plata'  = @{ Bg = '#1E2024'; Panel = '#2B2E34'; Panel2 = '#353941'; Accent = '#C4CAD4'; AccentText = '#14161A'; Text = '#E9ECF1'; Text2 = '#A3A9B5'; Border = '#454A54' }
}
function Set-NodoTheme {
    param([string]$Name)
    # NODO usa exclusivamente la paleta negro/rojo.
    $Name = 'Oscuro'
    $t = $script:Themes[$Name]
    $conv = New-Object System.Windows.Media.BrushConverter
    $map = @{ BgBrush = 'Bg'; PanelBrush = 'Panel'; Panel2Brush = 'Panel2'; AccentBrush = 'Accent'; AccentTextBrush = 'AccentText'; TextBrush = 'Text'; Text2Brush = 'Text2'; BorderBrush = 'Border' }
    foreach ($k in $map.Keys) { $script:Win.Resources[$k] = $conv.ConvertFromString($t[$map[$k]]) }
    $global:NODOSettings.Theme = 'Oscuro'
}

# ----------------------------------------------------------------------
#  Notificaciones visuales
# ----------------------------------------------------------------------
$script:ToastSink = {
    param($Text, $Kind)
    $win = $script:Win
    $hostPanel = $script:Ui['ToastHost']
    $brushKey = switch ($Kind) { 'ok' { 'GoodBrush' } 'warn' { 'WarnBrush' } 'error' { 'BadBrush' } default { 'AccentBrush' } }
    $b = New-Object System.Windows.Controls.Border
    $b.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $b.BorderThickness = New-Object System.Windows.Thickness(1)
    $b.Padding = New-Object System.Windows.Thickness(14, 10, 14, 10)
    $b.Margin = New-Object System.Windows.Thickness(0, 8, 0, 0)
    $b.SetResourceReference([System.Windows.Controls.Border]::BackgroundProperty, 'PanelBrush')
    $b.SetResourceReference([System.Windows.Controls.Border]::BorderBrushProperty, $brushKey)
    $tb = New-Object System.Windows.Controls.TextBlock
    $tb.Text = $Text
    $tb.TextWrapping = 'Wrap'
    $tb.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'TextBrush')
    $b.Child = $tb
    [void]$hostPanel.Children.Add($b)
    if ($script:AnimOn) { $b.BeginAnimation([System.Windows.UIElement]::OpacityProperty, (New-FadeAnim 0 1 200)) }
    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromSeconds(5)
    $timer.Add_Tick({ $timer.Stop(); $hostPanel.Children.Remove($b) }.GetNewClosure())
    $timer.Start()
}
$script:LogSink = { param($Line, $Level) }

function Set-Busy {
    param([bool]$On)
    if ($On) { $script:Win.Cursor = [System.Windows.Input.Cursors]::Wait } else { $script:Win.Cursor = $null }
}

function New-FadeAnim {
    param([double]$From, [double]$To, [int]$Ms)
    $a = New-Object System.Windows.Media.Animation.DoubleAnimation
    $a.From = $From; $a.To = $To
    $a.Duration = New-Object System.Windows.Duration ([TimeSpan]::FromMilliseconds($Ms))
    return $a
}

function Notify {
    param([string]$Text, [string]$Kind = 'info', [string]$Sound = '')
    Show-NodoToast -Text $Text -Kind $Kind
    if ($Sound) { Play-NodoSound $Sound }
}

function Confirm-Nodo {
    param([string]$Text, [string]$Title = 'NODO')
    $r = [System.Windows.MessageBox]::Show($script:Win, $Text, $Title, 'YesNo', 'Question')
    return ($r -eq 'Yes')
}

function Invoke-Safe {
    param([scriptblock]$Block, [string]$Context = '')
    try { & $Block }
    catch {
        Write-NodoLog ("Error {0}: {1}" -f $Context, $_.Exception.Message) 'ERROR'
        Notify ("Ocurrio un error: " + $_.Exception.Message) 'error' 'warn'
    }
}

# ----------------------------------------------------------------------
#  Vistas
# ----------------------------------------------------------------------
$script:Anim = $true
function Show-View {
    param([string]$Name)
    foreach ($v in $script:ViewNames) { $ui[$v].Visibility = $(if ($v -eq $Name) { 'Visible' } else { 'Collapsed' }) }
    $el = $ui[$Name]
    if ($script:AnimOn) { $el.BeginAnimation([System.Windows.UIElement]::OpacityProperty, (New-FadeAnim 0 1 220)) }
    switch ($Name) {
        'ViewRestore' { Update-HistoryView }
        'ViewGaming'  { Update-GamingView }
        'ViewNet'     { Update-Adapters }
        'ViewDiag'    { Update-DiagHistoryView }
        'ViewClean'   { if ($script:CleanRows.Count -eq 0) { Initialize-CleanRows } }
    }
    Play-NodoSound 'click'
}
$navMap = @{ NavDashboard = 'ViewDashboard'; NavMonitor = 'ViewMonitor'; NavGaming = 'ViewGaming'; NavRestore = 'ViewRestore'; NavDiag = 'ViewDiag'; NavClean = 'ViewClean'; NavNet = 'ViewNet'; NavSettings = 'ViewSettings' }
foreach ($k in $navMap.Keys) {
    $ui[$k].Add_Checked({ param($sender, $e) $navName = [string]$sender.Name; $targetView = $script:navMap[$navName]; if ($targetView) { Invoke-Safe { Show-View $targetView } 'navegacion' } })
}
$script:navMap = $navMap
$goMap = @{ BtnGoGaming = 'NavGaming'; BtnGoClean = 'NavClean'; BtnGoNet = 'NavNet'; BtnGoMonitor = 'NavMonitor'; BtnGoRestore = 'NavRestore'; BtnGoDiag = 'NavDiag' }
foreach ($k in $goMap.Keys) { $ui[$k].Add_Click({ param($sender, $e) $navTarget = $script:goMap[[string]$sender.Name]; if ($navTarget -and $script:Ui[$navTarget]) { $script:Ui[$navTarget].IsChecked = $true } }) }
$script:goMap = $goMap

# Ventana
$ui.BtnMin.Add_Click({ $script:Win.WindowState = 'Minimized' })
$ui.BtnMax.Add_Click({ if ($script:Win.WindowState -eq 'Maximized') { $script:Win.WindowState = 'Normal' } else { $script:Win.WindowState = 'Maximized' } })
$ui.BtnClose.Add_Click({ $script:Win.Close() })
$script:Win.Add_StateChanged({
    if ($script:Win.WindowState -eq 'Maximized') { $script:Win.BorderThickness = New-Object System.Windows.Thickness(7) } else { $script:Win.BorderThickness = New-Object System.Windows.Thickness(0) }
})

# ----------------------------------------------------------------------
#  Dashboard y monitor (datos reales)
# ----------------------------------------------------------------------
function Add-Hist {
    param([string]$Key, $Value, [double]$Default = 0)
    $v = $Default; if ($null -ne $Value) { $v = [double]$Value }
    $l = $script:History[$Key]
    $l.Add($v)
    while ($l.Count -gt 60) { $l.RemoveAt(0) }
}

function Update-Spark {
    param([string]$Key, [double]$Max)
    $canvas = $ui["M${Key}Canvas"]; $line = $ui["M${Key}Line"]
    if (-not $canvas -or -not $line) { return }
    $w = $canvas.ActualWidth; $h = $canvas.ActualHeight
    if ($w -le 0 -or $h -le 0) { return }
    $l = $script:History[$Key]
    if ($Max -le 0) { $Max = 1 }
    $pts = New-Object System.Windows.Media.PointCollection
    $n = $l.Count
    for ($i = 0; $i -lt $n; $i++) {
        $x = $i * ($w / 59.0)
        $y = $h - ([math]::Min($l[$i], $Max) / $Max) * ($h - 4) - 2
        $pts.Add((New-Object System.Windows.Point($x, $y)))
    }
    $line.Points = $pts
}

function Get-HealthStatus {
    $m = $script:Mon
    $level = 0; $why = @()
    if ($m.RamLoad -ne $null -and $m.RamLoad -ge 90) { $level = [math]::Max($level, 2); $why += 'memoria casi llena' } elseif ($m.RamLoad -ne $null -and $m.RamLoad -ge 80) { $level = [math]::Max($level, 1); $why += 'memoria alta' }
    if ($m.DiskTotal) {
        $pct = 100 * $m.DiskFree / $m.DiskTotal
        if ($pct -lt 10) { $level = [math]::Max($level, 3); $why += 'disco casi lleno' } elseif ($pct -lt 15) { $level = [math]::Max($level, 2); $why += 'poco espacio en disco' }
    }
    if ($script:PendingReboot) { $level = [math]::Max($level, 1); $why += 'reinicio pendiente' }
    if ($m.CpuTemp -ne $null -and $m.CpuTemp -ge 90) { $level = [math]::Max($level, 3); $why += 'temperatura alta' }
    $titles = @('Excelente', 'Bueno', 'Atencion', 'Critico')
    return [pscustomobject]@{ Level = $level; Title = $titles[$level]; Why = $why }
}

function Update-Live {
    $m = $script:Mon
    if (-not $m -or $m.Tick -lt 0) { return }
    # CPU
    $cpu = $m.Cpu
    $ui.DCpuVal.Text = $(if ($null -ne $cpu) { "$cpu%" } else { 'N/D' })
    if ($null -ne $cpu) { $ui.DCpuBar.Value = $cpu }
    # RAM
    if ($m.RamTotal) {
        $used = $m.RamTotal - $m.RamAvail
        $ui.DRamVal.Text = ('{0}%' -f $m.RamLoad)
        $ui.DRamSub.Text = ('{0:N1} GB usados de {1:N1} GB' -f $used, $m.RamTotal)
        $ui.DRamBar.Value = $m.RamLoad
    }
    # GPU
    if ($null -ne $m.Gpu) { $ui.DGpuVal.Text = "$($m.Gpu)%"; $ui.DGpuBar.Value = $m.Gpu; $ui.DGpuSub.Text = [string]$m.GpuSource }
    else { $ui.DGpuVal.Text = 'N/D'; $ui.DGpuBar.Value = 0; $ui.DGpuSub.Text = 'Sin contador compatible en este equipo' }
    # Disco
    if ($m.DiskTotal) {
        $usedPct = [int](100 * ($m.DiskTotal - $m.DiskFree) / $m.DiskTotal)
        $ui.DDiskVal.Text = (Format-NodoBytes $m.DiskFree) + ' libres'
        $act = 'N/D'; if ($null -ne $m.DiskAct) { $act = "$($m.DiskAct)%" }
        $ui.DDiskSub.Text = "$($env:SystemDrive) {0}% usado - actividad: {1}" -f $usedPct, $act
        $ui.DDiskBar.Value = $usedPct
    }
    # Red
    $ui.DNetVal.Text = $(if ($null -ne $m.NetDown) { '↓ ' + (Format-NodoRate $m.NetDown) } else { 'N/D' })
    $ui.DNetSub.Text = $(if ($null -ne $m.NetUp) { '↑ ' + (Format-NodoRate $m.NetUp) } else { 'Sin datos de red' })
    # Temperatura
    if ($null -ne $m.GpuTemp) { $ui.DTempVal.Text = "$($m.GpuTemp) °C"; $ui.DTempSub.Text = 'GPU (nvidia-smi)' + $(if ($null -ne $m.CpuTemp) { " - CPU/zona ACPI: $($m.CpuTemp) °C" } else { '' }) }
    elseif ($null -ne $m.CpuTemp) { $ui.DTempVal.Text = "$($m.CpuTemp) °C"; $ui.DTempSub.Text = 'Zona termica ACPI (puede no ser la del CPU)' }
    else { $ui.DTempVal.Text = 'N/D'; $ui.DTempSub.Text = 'Este equipo no expone sensores compatibles' }

    # historial y graficas
    Add-Hist 'Cpu' $cpu; Add-Hist 'Ram' $m.RamLoad; Add-Hist 'Gpu' $m.Gpu; Add-Hist 'Disk' $m.DiskAct; Add-Hist 'NetD' $m.NetDown; Add-Hist 'NetU' $m.NetUp
    if ($ui.ViewMonitor.Visibility -eq 'Visible') {
        $ui.MCpuVal.Text = $ui.DCpuVal.Text; $ui.MCpuSub.Text = $(if ($script:StaticInfo) { $script:StaticInfo.CpuName } else { '' })
        $ui.MRamVal.Text = $ui.DRamVal.Text; $ui.MRamSub.Text = $ui.DRamSub.Text
        $ui.MGpuVal.Text = $ui.DGpuVal.Text; $ui.MGpuSub.Text = $ui.DGpuSub.Text
        $ui.MDiskVal.Text = $(if ($null -ne $m.DiskAct) { "$($m.DiskAct)%" } else { 'N/D' }); $ui.MDiskSub.Text = $ui.DDiskVal.Text
        $ui.MNetDVal.Text = (Format-NodoRate $m.NetDown); $ui.MNetDSub.Text = 'Descarga'
        $ui.MNetUVal.Text = (Format-NodoRate $m.NetUp); $ui.MNetUSub.Text = 'Subida'
        Update-Spark 'Cpu' 100; Update-Spark 'Ram' 100; Update-Spark 'Gpu' 100; Update-Spark 'Disk' 100
        $maxD = ($script:History['NetD'] | Measure-Object -Maximum).Maximum; if ($maxD -lt 131072) { $maxD = 131072 }
        $maxU = ($script:History['NetU'] | Measure-Object -Maximum).Maximum; if ($maxU -lt 131072) { $maxU = 131072 }
        Update-Spark 'NetD' $maxD; Update-Spark 'NetU' $maxU
    }
}

function Update-Health {
    $h = Get-HealthStatus
    $ui.TxtHealthTitle.Text = $h.Title
    if ($h.Why.Count -gt 0) { $ui.TxtHealthSub.Text = 'Se detecto: ' + ($h.Why -join ', ') + '. Revisa el diagnostico para ver detalles.' }
    else { $ui.TxtHealthSub.Text = 'No se detectaron problemas en las mediciones actuales.' }
    $ui.TxtStatus.Text = 'Sistema: ' + $h.Title
    $key = @('GoodBrush', 'GoodBrush', 'WarnBrush', 'BadBrush')[$h.Level]
    $ui.DotStatus.SetResourceReference([System.Windows.Shapes.Shape]::FillProperty, $key)
}

function Test-PendingReboot {
    try {
        if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') { return $true }
        if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { return $true }
    } catch {}
    return $false
}
$script:PendingReboot = Test-PendingReboot

# Informacion estatica (en segundo plano)
function Update-StaticInfoView {
    $i = $script:StaticInfo
    if (-not $i) { return }
    $hw = @()
    $hw += ('Equipo: {0}' -f $i.Model)
    $hw += ('Procesador: {0} ({1} nucleos / {2} hilos)' -f $i.CpuName, $i.CpuCores, $i.CpuThreads)
    $ramMods = ''; if ($i.Ram.Count -gt 0) { $ramMods = ' - ' + (($i.Ram | ForEach-Object { '{0} GB @ {1} MHz' -f $_.SizeGB, $_.Speed }) -join ', ') }
    $hw += ('Memoria RAM: {0} GB{1}' -f $i.RamTotalGB, $ramMods)
    foreach ($g in $i.Gpus) { $hw += ('Grafica: {0} (controlador {1})' -f $g.Name, $g.Driver) }
    foreach ($d in $i.Disks) { $hw += ('Disco: {0} - {1} {2} GB - estado {3}' -f $d.Name, $d.Type, $d.SizeGB, $d.Health) }
    $ui.TxtHw.Text = ($hw -join "`n")
    $os = @()
    $os += ('{0} - version {1} (build {2}) - {3}' -f $i.OsName, $i.OsVersion, $i.OsBuild, $i.OsArch)
    $os += ('Nombre del equipo: {0}' -f $i.Computer)
    if ($i.OsInstall) { $os += ('Instalado el: {0:dd/MM/yyyy}' -f $i.OsInstall) }
    if ($i.OsBoot) { $os += ('Ultimo inicio: {0:dd/MM/yyyy HH:mm}' -f $i.OsBoot) }
    $os += ('Administrador: {0}' -f $(if (Test-NodoAdmin) { 'si' } else { 'no' }))
    $ui.TxtOs.Text = ($os -join "`n")
}

$ui.DecorCard.Visibility = $(if ($global:NODOSettings.DecorImage) { 'Visible' } else { 'Collapsed' })

# ----------------------------------------------------------------------
#  Restauracion
# ----------------------------------------------------------------------
$script:HistRows = New-Object 'System.Collections.ObjectModel.ObservableCollection[NodoRow]'
$ui.LstHistory.ItemsSource = $script:HistRows

function Get-StatusColor { param([string]$S) switch -Wildcard ($S) { 'OK' { '#3DD68C' } 'Aplicado' { '#3DD68C' } 'Revertido' { '#9295A1' } 'Aviso' { '#F5B94A' } '*errores' { '#F5B94A' } 'Error' { '#F2566B' } default { '#9295A1' } } }

function Update-HistoryView {
    $script:HistRows.Clear()
    $list = @($script:Journal)
    [array]::Reverse($list)
    foreach ($c in $list) {
        $r = New-Object NodoRow
        $r.Col1 = [string]$c.time; $r.Col2 = [string]$c.module; $r.Col3 = [string]$c.title; $r.Status = [string]$c.status; $r.Color = (Get-StatusColor ([string]$c.status)); $r.Tag = [string]$c.id
        $script:HistRows.Add($r)
    }
    $ui.TxtNoHistory.Visibility = $(if ($script:HistRows.Count -eq 0) { 'Visible' } else { 'Collapsed' })
}

function Show-RestoreResult {
    param($Res, [string]$Title)
    $lines = @($Title, ('Correctos: {0}   Con fallo: {1}' -f $Res.Ok, $Res.Fail), '') + @($Res.Lines)
    $ui.TxtRestoreResult.Text = ($lines -join "`r`n")
    if ($Res.Fail -eq 0 -and $Res.Ok -gt 0) { Notify "Restauracion verificada: $($Res.Ok) elementos correctos." 'ok' 'ok' }
    elseif ($Res.Fail -gt 0) { Notify "Restauracion con $($Res.Fail) elemento(s) con fallo. Revisa el detalle." 'warn' 'warn' }
    else { Notify 'No habia nada que restaurar.' 'info' }
    Update-HistoryView
}

$ui.BtnRpCreate.Add_Click({ Invoke-Safe {
    if (-not (Confirm-Nodo 'Se creara un punto de restauracion de Windows. Puede tardar unos segundos. Continuar?')) { return }
    Set-Busy $true
    $ok = New-NodoRestorePoint
    Set-Busy $false
    if ($ok) { Notify 'Punto de restauracion creado.' 'ok' 'ok' } else { Notify 'No se pudo crear el punto (Windows permite uno cada 24 h o la proteccion del sistema esta apagada).' 'warn' 'warn' }
} 'punto de restauracion' })
$ui.BtnUndoLast.Add_Click({ Invoke-Safe {
    $last = $script:Journal | Where-Object { $_.status -eq 'Aplicado' } | Select-Object -Last 1
    if (-not $last) { Notify 'No hay cambios que deshacer.' 'info'; return }
    if (-not (Confirm-Nodo ("Se deshara: {0}`n({1})`n`nContinuar?" -f $last.title, $last.time))) { return }
    Show-RestoreResult (Undo-NodoLast) ('Deshacer: ' + $last.title)
} 'deshacer' })
$ui.BtnRestoreSel.Add_Click({ Invoke-Safe {
    $sel = $ui.LstHistory.SelectedItem
    if (-not $sel) { Notify 'Selecciona una operacion del historial.' 'info'; return }
    if (-not (Confirm-Nodo ("Se restaurara la configuracion anterior a:`n{0}`n`nContinuar?" -f $sel.Col3))) { return }
    Show-RestoreResult (Undo-NodoChange -Id $sel.Tag) ('Restaurar: ' + $sel.Col3)
} 'restaurar seleccion' })
$ui.BtnRestoreAll.Add_Click({ Invoke-Safe {
    if (-not (Confirm-Nodo "Se revertiran TODOS los cambios aplicados por NODO y se restaurara la configuracion original guardada.`n`nContinuar?")) { return }
    Set-Busy $true
    $r = Undo-NodoAll
    Set-Busy $false
    Show-RestoreResult $r 'Restaurar todo'
} 'restaurar todo' })
$ui.BtnOpenBackups.Add_Click({ Start-Process explorer.exe $global:NODOPaths.Backups })
$ui.BtnSysRestore.Add_Click({ try { Start-Process rstrui.exe } catch {} })

# ----------------------------------------------------------------------
#  Gaming
# ----------------------------------------------------------------------
$script:Profiles = Get-NodoProfiles
$script:CurProfile = 'Gaming'
$script:GameRows = New-Object 'System.Collections.ObjectModel.ObservableCollection[NodoRow]'
$ui.LstGames.ItemsSource = $script:GameRows
$script:XboxRows = New-Object 'System.Collections.ObjectModel.ObservableCollection[NodoRow]'
$ui.LstXbox.ItemsSource = $script:XboxRows
$script:HagsInfo = $null
$script:NoGameTicks = 0
$script:LastGamesKey = ''

$profDesc = @{
    Gaming  = 'Pensado para jugar: plan de energia de alto rendimiento y ajustes de entrada. Ideal con el equipo conectado a la corriente.'
    Oficina = 'Uso diario equilibrado. Es el plan recomendado para trabajar y navegar.'
    Ahorro  = 'Reduce el consumo de energia para alargar la bateria.'
}
function Get-PowerChip { if ($ui.PwrUltimate.IsChecked) { 'Ultimate' } elseif ($ui.PwrHigh.IsChecked) { 'High' } elseif ($ui.PwrSaver.IsChecked) { 'Saver' } else { 'Balanced' } }
function Load-ProfileToUi {
    param([string]$Name)
    $script:CurProfile = $Name
    $c = $script:Profiles[$Name]
    $ui.TxtProfDesc.Text = $profDesc[$Name]
    switch ([string]$c.Power) { 'Ultimate' { $ui.PwrUltimate.IsChecked = $true } 'High' { $ui.PwrHigh.IsChecked = $true } 'Saver' { $ui.PwrSaver.IsChecked = $true } default { $ui.PwrBalanced.IsChecked = $true } }
    $ui.SwGameMode.IsChecked = [bool]$c.GameMode; $ui.SwMouse.IsChecked = [bool]$c.MouseAccelOff
    $ui.SwKeyHot.IsChecked = [bool]$c.KeyboardHotkeys; $ui.SwKeyFast.IsChecked = [bool]$c.KeyboardFast
    $ui.SwDvr.IsChecked = [bool]$c.DisableGameDVR; $ui.SwXboxBtn.IsChecked = [bool]$c.XboxButtonOff
}
function Read-ProfileFromUi {
    @{ Power = (Get-PowerChip); GameMode = [bool]$ui.SwGameMode.IsChecked; MouseAccelOff = [bool]$ui.SwMouse.IsChecked; KeyboardHotkeys = [bool]$ui.SwKeyHot.IsChecked
       KeyboardFast = [bool]$ui.SwKeyFast.IsChecked; DisableGameDVR = [bool]$ui.SwDvr.IsChecked; XboxButtonOff = [bool]$ui.SwXboxBtn.IsChecked }
}
foreach ($pair in @(@('ProfGaming', 'Gaming'), @('ProfOficina', 'Oficina'), @('ProfAhorro', 'Ahorro'))) {
    $ui[$pair[0]].Tag = $pair[1]
    $ui[$pair[0]].Add_Checked({ param($sender, $e) $pn = [string]$sender.Tag; Invoke-Safe { Load-ProfileToUi $pn } 'perfil' })
}
$ui.BtnProfSave.Add_Click({ Invoke-Safe {
    $script:Profiles[$script:CurProfile] = Read-ProfileFromUi
    if (Save-NodoProfiles $script:Profiles) { Notify ("Perfil '{0}' guardado." -f $script:CurProfile) 'ok' 'ok' } else { Notify 'No se pudo guardar el perfil.' 'error' 'warn' }
} 'guardar perfil' })
$ui.BtnProfApply.Add_Click({ Invoke-Safe {
    $cfg = Read-ProfileFromUi
    $sum = (Get-NodoProfileSummary -Name $script:CurProfile -Cfg $cfg) -join "`n - "
    if (-not (Confirm-Nodo ("Se aplicara el perfil {0}:`n - {1}`n`nLos cambios quedan en el historial y se pueden deshacer. Continuar?" -f $script:CurProfile, $sum))) { return }
    Set-Busy $true
    $r = Invoke-NodoProfile -Name $script:CurProfile -Cfg $cfg
    Set-Busy $false
    $global:NODOSettings.LastProfile = $script:CurProfile; Save-NodoSettings
    Notify ("Perfil {0} aplicado. Algunos ajustes de teclado pueden requerir cerrar sesion." -f $script:CurProfile) 'ok' 'ok'
    Update-HistoryView
} 'aplicar perfil' })

function Update-GameList {
    $m = $script:Mon
    $games = @($m.Games)
    $key = ($games | ForEach-Object { "$($_.Pid)" }) -join ','
    if ($key -ne $script:LastGamesKey) {
        $script:LastGamesKey = $key
        $script:GameRows.Clear()
        foreach ($g in $games) { $r = New-Object NodoRow; $r.Col1 = ('{0}  (PID {1})' -f $g.Name, $g.Pid); $r.Status = 'En ejecucion'; $r.Color = '#3DD68C'; $r.Tag = $g; $script:GameRows.Add($r) }
        $ui.TxtNoGames.Visibility = $(if ($games.Count -eq 0) { 'Visible' } else { 'Collapsed' })
    }
    if ($script:BoostState.Active) { $ui.TxtBoostState.Text = 'ACTIVO: ' + $script:BoostState.Game; $ui.TxtBoostState.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'GoodBrush') }
    else { $ui.TxtBoostState.Text = 'Inactivo'; $ui.TxtBoostState.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'TextBrush') }
}

function Update-Xbox {
    $script:XboxRows.Clear()
    $list = @(Get-NodoXboxControllers)
    foreach ($c in $list) { $r = New-Object NodoRow; $r.Col1 = $c.Name; $r.Status = $c.Status; $r.Color = $(if ($c.Status -eq 'OK') { '#3DD68C' } else { '#F5B94A' }); $script:XboxRows.Add($r) }
    if ($list.Count -eq 0) { $ui.TxtXbox.Text = 'No se detecto ningun control conectado. Conectalo por USB o Bluetooth y pulsa Buscar de nuevo.' }
    elseif (@($list | Where-Object { $_.Status -ne 'OK' }).Count -gt 0) { $ui.TxtXbox.Text = 'Hay un dispositivo con estado distinto de OK: prueba otro cable o puerto y busca actualizaciones de controlador en Windows Update.' }
    else { $ui.TxtXbox.Text = 'Los controles detectados funcionan correctamente.' }
}

function Update-Hags {
    $script:HagsInfo = Test-NodoHags
    $h = $script:HagsInfo
    $est = $(if ($h.Active) { 'Estado actual: ACTIVADO. ' } else { 'Estado actual: desactivado. ' })
    $ui.TxtHags.Text = $est + $h.Reason
    $ui.BtnHags.IsEnabled = ($h.Compatible -and -not $h.Active)
    $ui.BtnHagsOff.IsEnabled = $h.Active
}

function Update-GamingView {
    Load-ProfileToUi $script:CurProfile
    $ui.SwAutoDetect.IsChecked = [bool]$global:NODOSettings.AutoGameDetect
    $ui.SwCloseApps.IsChecked = [bool]$global:NODOSettings.BoostCloseApps
    $ui.SwReopen.IsChecked = [bool]$global:NODOSettings.BoostReopenApps
    $ui.SwPauseSvc.IsChecked = [bool]$global:NODOSettings.BoostPauseServices
    Update-GameList
    Update-Hags
    Update-Xbox
}

foreach ($pair in @(@('SwAutoDetect', 'AutoGameDetect'), @('SwCloseApps', 'BoostCloseApps'), @('SwReopen', 'BoostReopenApps'), @('SwPauseSvc', 'BoostPauseServices'))) {
    $ui[$pair[0]].Tag = $pair[1]
    $handler = { param($sender, $e) $sk = [string]$sender.Tag; $sv = [bool]$sender.IsChecked; Invoke-Safe { $global:NODOSettings[$sk] = $sv; Save-NodoSettings } 'ajuste' }
    $ui[$pair[0]].Add_Checked($handler); $ui[$pair[0]].Add_Unchecked($handler)
}

$ui.BtnBoostOn.Add_Click({ Invoke-Safe {
    if ($script:BoostState.Active) { Notify 'El Booster ya esta activo.' 'info'; return }
    $sel = $ui.LstGames.SelectedItem
    $game = $null
    if ($sel) { $game = $sel.Tag } elseif (@($script:Mon.Games).Count -gt 0) { $game = @($script:Mon.Games)[0] }
    if (-not $game) { Notify 'No hay un juego en ejecucion. Abre el juego y vuelve a intentarlo.' 'info'; return }
    if (Start-NodoGameBoost -Game $game) { Notify ("Game Booster activo para {0}. Se restaurara al cerrar el juego." -f $game.Name) 'ok' 'ok' }
    Update-GameList; Update-HistoryView
} 'booster' })
$ui.BtnBoostOff.Add_Click({ Invoke-Safe {
    if (-not $script:BoostState.Active) { Notify 'El Booster no esta activo.' 'info'; return }
    $r = Stop-NodoGameBoost
    Notify 'Game Booster desactivado: se restauraron los cambios temporales.' 'ok' 'ok'
    Update-GameList; Update-HistoryView
} 'booster' })
$ui.BtnAddGame.Add_Click({ Invoke-Safe {
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Filter = 'Juegos (*.exe)|*.exe'; $dlg.Title = 'Elige el ejecutable del juego'
    if ($dlg.ShowDialog()) {
        if (Add-NodoGameExe -ExeName (Split-Path $dlg.FileName -Leaf)) { Notify ("'{0}' agregado a la lista de juegos." -f (Split-Path $dlg.FileName -Leaf)) 'ok' 'ok' }
    }
} 'agregar juego' })
$ui.BtnHags.Add_Click({ Invoke-Safe {
    if (-not $script:HagsInfo.Compatible) { return }
    if (-not (Confirm-Nodo "Se activara la programacion de GPU por hardware (HAGS). Requiere reiniciar el equipo y se puede deshacer. Continuar?")) { return }
    if (Set-NodoHags -On $true) { Notify 'HAGS activado. Reinicia el equipo para que surta efecto.' 'ok' 'ok' } else { Notify 'No se pudo cambiar HAGS.' 'error' 'warn' }
    Update-Hags; Update-HistoryView
} 'hags' })
$ui.BtnHagsOff.Add_Click({ Invoke-Safe {
    if (Set-NodoHags -On $false) { Notify 'HAGS desactivado. Reinicia el equipo para que surta efecto.' 'ok' 'ok' }
    Update-Hags; Update-HistoryView
} 'hags' })
$ui.BtnXboxRefresh.Add_Click({ Invoke-Safe { Update-Xbox } 'xbox' })

# ----------------------------------------------------------------------
#  Diagnostico
# ----------------------------------------------------------------------
$script:FindRows = New-Object 'System.Collections.ObjectModel.ObservableCollection[NodoRow]'
$ui.LstFindings.ItemsSource = $script:FindRows
$script:DiagHistRows = New-Object 'System.Collections.ObjectModel.ObservableCollection[NodoRow]'
$ui.LstDiagHist.ItemsSource = $script:DiagHistRows
$script:DiagSync = $null

function Set-DiagBusy {
    param([bool]$Busy)
    foreach ($n in 'BtnDiagAll', 'BtnDiagCpu', 'BtnDiagRam', 'BtnDiagDisk', 'BtnDiagNet', 'BtnDiagWin', 'BtnSfc', 'BtnDism', 'BtnChk') { $ui[$n].IsEnabled = (-not $Busy) }
    $ui.BtnDiagCancel.IsEnabled = $Busy
}

function Update-DiagHistoryView {
    $script:DiagHistRows.Clear()
    $list = @(Get-NodoDiagHistory); [array]::Reverse($list)
    foreach ($h in $list) {
        $r = New-Object NodoRow
        $r.Col1 = [string]$h.time; $r.Col2 = [string]$h.scope; $r.Col3 = ('{0} correctos, {1} avisos, {2} errores' -f $h.ok, $h.warn, $h.error)
        $r.Status = $(if ($h.error -gt 0) { 'Con errores' } elseif ($h.warn -gt 0) { 'Con avisos' } else { 'Correcto' })
        $r.Color = $(if ($h.error -gt 0) { '#F2566B' } elseif ($h.warn -gt 0) { '#F5B94A' } else { '#3DD68C' }); $r.Tag = [string]$h.report
        $script:DiagHistRows.Add($r)
    }
    $ui.TxtNoDiagHist.Visibility = $(if ($script:DiagHistRows.Count -eq 0) { 'Visible' } else { 'Collapsed' })
}
$ui.LstDiagHist.Add_MouseDoubleClick({ Invoke-Safe { $s = $ui.LstDiagHist.SelectedItem; if ($s -and $s.Tag -and (Test-Path -LiteralPath $s.Tag)) { Start-Process $s.Tag } } 'abrir reporte' })

function Start-Diag {
    param([string[]]$Areas, [string]$Scope)
    if ($script:DiagSync) { Notify 'Ya hay una prueba en curso.' 'info'; return }
    $script:FindRows.Clear(); $ui.TxtNoFindings.Visibility = 'Collapsed'
    Set-DiagBusy $true
    $ui.TxtDiagStatus.Text = 'Analizando...'
    $script:LastScope = $Scope
    $script:DiagSync = Start-NodoTask -Name "Diagnostico $Scope" -TaskArgs @{ Areas = $Areas } -Script {
        param($sync, $TaskArgs)
        $res = Invoke-NodoDiag -Areas $TaskArgs.Areas -Sync $sync
        Send-NodoMessage -Sync $sync -Type 'result' -Data @($res)
    } -OnMessage {
        param($msg)
        if ($msg.T -eq 'progress') { $ui.PbDiag.Value = $msg.V; $ui.TxtDiagStatus.Text = $msg.M }
        elseif ($msg.T -eq 'result') {
            $script:LastFindings = @($msg.D)
            foreach ($f in $script:LastFindings) {
                $r = New-Object NodoRow; $r.Col1 = $f.Area; $r.Col2 = $f.Text; $r.Status = $f.Status; $r.Color = (Get-StatusColor $f.Status)
                $script:FindRows.Add($r)
            }
        }
    } -OnDone {
        param($sync)
        $script:DiagSync = $null
        Set-DiagBusy $false
        $e = @($script:LastFindings | Where-Object { $_.Status -eq 'Error' }).Count
        $w = @($script:LastFindings | Where-Object { $_.Status -eq 'Aviso' }).Count
        if ($sync.Cancel) { $ui.TxtDiagStatus.Text = 'Cancelado.'; return }
        if ($sync.Error) { $ui.TxtDiagStatus.Text = 'La prueba termino con un error: ' + $sync.Error; Notify 'El diagnostico termino con un error.' 'error' 'warn'; return }
        $ui.TxtDiagStatus.Text = ('Terminado: {0} errores, {1} avisos.' -f $e, $w)
        try { $rep = New-NodoReport -Findings $script:LastFindings -Scope $script:LastScope; Add-NodoDiagHistory -Scope $script:LastScope -Findings $script:LastFindings -ReportPath $rep; $script:LastReport = $rep } catch {}
        Update-DiagHistoryView
        if ($e -gt 0) { Notify "Diagnostico terminado: $e error(es) y $w aviso(s)." 'error' 'warn' }
        elseif ($w -gt 0) { Notify "Diagnostico terminado: $w aviso(s)." 'warn' 'warn' }
        else { Notify 'Diagnostico terminado: todo correcto.' 'ok' 'ok' }
    }
}

$ui.BtnDiagAll.Add_Click({ Invoke-Safe { Start-Diag -Areas @('CPU', 'RAM', 'Almacenamiento', 'Red', 'Windows') -Scope 'Completo' } 'diagnostico' })
$ui.BtnDiagCpu.Add_Click({ Invoke-Safe { Start-Diag -Areas @('CPU') -Scope 'CPU' } 'diagnostico' })
$ui.BtnDiagRam.Add_Click({ Invoke-Safe { Start-Diag -Areas @('RAM') -Scope 'RAM' } 'diagnostico' })
$ui.BtnDiagDisk.Add_Click({ Invoke-Safe { Start-Diag -Areas @('Almacenamiento') -Scope 'Almacenamiento' } 'diagnostico' })
$ui.BtnDiagNet.Add_Click({ Invoke-Safe { Start-Diag -Areas @('Red') -Scope 'Red' } 'diagnostico' })
$ui.BtnDiagWin.Add_Click({ Invoke-Safe { Start-Diag -Areas @('Windows') -Scope 'Windows' } 'diagnostico' })
$ui.BtnDiagCancel.Add_Click({ if ($script:DiagSync) { $script:DiagSync.Cancel = $true; $ui.TxtDiagStatus.Text = 'Cancelando...' } })
$ui.BtnDiagReport.Add_Click({ Invoke-Safe {
    if ($script:LastFindings.Count -eq 0) { Notify 'Primero ejecuta un diagnostico.' 'info'; return }
    $rep = New-NodoReport -Findings $script:LastFindings -Scope $script:LastScope
    Start-Process $rep
} 'reporte' })

function Start-ExternalCheck {
    param([string]$Title, [string]$Exe, [string]$ExeArgs, [string]$Kind)
    if ($script:DiagSync) { Notify 'Ya hay una prueba en curso.' 'info'; return }
    if (-not (Confirm-Nodo ("{0} puede tardar varios minutos y se puede cancelar. Continuar?" -f $Title))) { return }
    $ui.TxtDiagOut.Clear(); $script:FindRows.Clear(); $ui.TxtNoFindings.Visibility = 'Collapsed'
    Set-DiagBusy $true
    $ui.TxtDiagStatus.Text = "$Title en curso..."; $ui.PbDiag.Value = 0
    $script:ExtKind = $Kind; $script:ExtTitle = $Title; $script:ExtExit = $null
    $script:DiagSync = Start-NodoTask -Name $Title -TaskArgs @{ Exe = $Exe; Args = $ExeArgs; Kind = $Kind } -Script {
        param($sync, $TaskArgs)
        $enc = $null; if ($TaskArgs.Kind -eq 'SFC') { $enc = [System.Text.Encoding]::Unicode }
        $r = Invoke-NodoProcess -File $TaskArgs.Exe -Arguments $TaskArgs.Args -Sync $sync -Encoding $enc
        Send-NodoMessage -Sync $sync -Type 'exit' -Data @{ Code = $r.ExitCode; Cancelled = $r.Cancelled }
    } -OnMessage {
        param($msg)
        if ($msg.T -eq 'out') {
            $ui.TxtDiagOut.AppendText($msg.M + "`r`n"); $ui.TxtDiagOut.ScrollToEnd()
            if ($msg.M -match '(\d{1,3}(?:[.,]\d)?)\s*%') { try { $ui.PbDiag.Value = [math]::Min(100, [double]($Matches[1] -replace ',', '.')) } catch {} }
        }
        elseif ($msg.T -eq 'exit') { $script:ExtExit = $msg.D }
    } -OnDone {
        param($sync)
        $script:DiagSync = $null; Set-DiagBusy $false
        $x = $script:ExtExit
        if ($x -and $x.Cancelled) { $ui.TxtDiagStatus.Text = "$($script:ExtTitle) cancelado."; return }
        $code = $null; if ($x) { $code = $x.Code }
        $ok = $false; $msg = ''
        switch ($script:ExtKind) {
            'SFC'   { $ok = ($code -eq 0); $msg = $(if ($ok) { 'SFC termino sin reportar problemas pendientes.' } else { "SFC termino con codigo ${code}: revisa la salida (puede haber archivos que no se pudieron reparar)." }) }
            'DISM'  { $ok = ($code -eq 0); $msg = $(if ($ok) { 'DISM completo la reparacion correctamente.' } else { "DISM fallo o termino con codigo $code." }) }
            'CHKDSK' { $ok = ($code -eq 0); $msg = $(switch ($code) { 0 { 'CHKDSK no encontro errores.' } 1 { 'CHKDSK encontro errores y los corrigio.' } 2 { 'CHKDSK indica que la unidad necesita limpieza: ejecuta chkdsk /f en un reinicio.' } 3 { 'CHKDSK no pudo completar la comprobacion.' } default { "CHKDSK termino con codigo $code." } }) }
        }
        $ui.PbDiag.Value = 100
        $ui.TxtDiagStatus.Text = $msg
        $f = New-Object NodoRow; $f.Col1 = $script:ExtKind; $f.Col2 = $msg; $f.Status = $(if ($ok) { 'OK' } else { 'Aviso' }); $f.Color = $(if ($ok) { '#3DD68C' } else { '#F5B94A' })
        $script:FindRows.Add($f)
        Write-NodoLog ("{0}: {1}" -f $script:ExtTitle, $msg) $(if ($ok) { 'OK' } else { 'WARN' })
        Notify $msg $(if ($ok) { 'ok' } else { 'warn' }) $(if ($ok) { 'ok' } else { 'warn' })
    }
}
$ui.BtnSfc.Add_Click({ Invoke-Safe { Start-ExternalCheck -Title 'SFC' -Exe 'sfc.exe' -ExeArgs '/scannow' -Kind 'SFC' } 'sfc' })
$ui.BtnDism.Add_Click({ Invoke-Safe { Start-ExternalCheck -Title 'DISM' -Exe 'dism.exe' -ExeArgs '/Online /Cleanup-Image /RestoreHealth' -Kind 'DISM' } 'dism' })
$ui.BtnChk.Add_Click({ Invoke-Safe { Start-ExternalCheck -Title 'CHKDSK' -Exe 'chkdsk.exe' -ExeArgs ($env:SystemDrive + ' /scan') -Kind 'CHKDSK' } 'chkdsk' })

# ----------------------------------------------------------------------
#  Limpieza
# ----------------------------------------------------------------------
$script:CleanRows = New-Object 'System.Collections.ObjectModel.ObservableCollection[NodoRow]'
$ui.LstClean.ItemsSource = $script:CleanRows
$script:CleanSync = $null
$script:CleanCats = @()

function Initialize-CleanRows {
    $script:CleanRows.Clear()
    $script:CleanCats = @(Get-NodoCleanCategories)
    foreach ($c in $script:CleanCats) {
        $r = New-Object NodoRow; $r.Col1 = $c.Name; $r.Col2 = $c.Desc; $r.Col3 = '-'; $r.Checked = [bool]$c.Default; $r.Tag = $c.Id
        $script:CleanRows.Add($r)
    }
}
function Set-CleanBusy { param([bool]$Busy) $ui.BtnCleanScan.IsEnabled = (-not $Busy); $ui.BtnCleanRun.IsEnabled = (-not $Busy); $ui.BtnCleanCancel.IsEnabled = $Busy }

function Start-CleanScan {
    if ($script:CleanSync) { return }
    if ($script:CleanRows.Count -eq 0) { Initialize-CleanRows }
    Set-CleanBusy $true; $ui.TxtCleanStatus.Text = 'Analizando...'; $ui.PbClean.Value = 0
    $script:CleanSync = Start-NodoTask -Name 'Analisis de limpieza' -Script {
        param($sync, $TaskArgs)
        Invoke-NodoCleanScan -Sync $sync
    } -OnMessage {
        param($msg)
        if ($msg.T -eq 'progress') { $ui.PbClean.Value = $msg.V; $ui.TxtCleanStatus.Text = $msg.M }
        elseif ($msg.T -eq 'size') { $row = $script:CleanRows | Where-Object { $_.Tag -eq $msg.D.Id } | Select-Object -First 1; if ($row) { $row.Col3 = (Format-NodoBytes $msg.D.Size); $row.Status = [string]$msg.D.Size } }
    } -OnDone {
        param($sync)
        $script:CleanSync = $null; Set-CleanBusy $false
        $tot = 0.0; foreach ($r in $script:CleanRows) { if ($r.Checked -and $r.Status) { $tot += [double]$r.Status } }
        $ui.TxtCleanStatus.Text = ('Analisis terminado. Espacio recuperable con la seleccion actual: {0}.' -f (Format-NodoBytes $tot))
    }
}

function Start-CleanRun {
    param([string[]]$Ids)
    if ($script:CleanSync) { return }
    Set-CleanBusy $true; $ui.TxtCleanStatus.Text = 'Limpiando...'; $ui.PbClean.Value = 0
    $script:CleanTotal = 0
    $script:CleanSync = Start-NodoTask -Name 'Limpieza' -TaskArgs @{ Ids = $Ids } -Script {
        param($sync, $TaskArgs)
        Invoke-NodoClean -Sync $sync -Ids $TaskArgs.Ids
    } -OnMessage {
        param($msg)
        if ($msg.T -eq 'progress') { $ui.PbClean.Value = $msg.V; $ui.TxtCleanStatus.Text = $msg.M }
        elseif ($msg.T -eq 'freed') { $row = $script:CleanRows | Where-Object { $_.Tag -eq $msg.D.Id } | Select-Object -First 1; if ($row) { $row.Col3 = ('liberado ' + (Format-NodoBytes $msg.D.Freed)); $row.Checked = $false } }
        elseif ($msg.T -eq 'total') { $script:CleanTotal = $msg.D }
    } -OnDone {
        param($sync)
        $wasCancel = $sync.Cancel
        $taskError = $sync.Error
        $script:CleanSync = $null; Set-CleanBusy $false
        if ($taskError) {
            $txt = 'La limpieza no pudo completarse: ' + $taskError
            $ui.TxtCleanStatus.Text = $txt
            Write-NodoLog $txt 'ERROR'
            Notify $txt 'error' 'warn'
            return
        }
        $txt = ('Espacio recuperado: {0}.' -f (Format-NodoBytes $script:CleanTotal))
        if ($wasCancel) { $txt = 'Limpieza cancelada. ' + $txt }
        $ui.TxtCleanStatus.Text = $txt
        $chg = New-NodoChange -Module 'Limpieza' -Title ('Limpieza: ' + (Format-NodoBytes $script:CleanTotal) + ' liberados') -Note 'No reversible (archivos temporales)'
        [void](Complete-NodoChange -Chg $chg -Status 'Informativo')
        Notify $txt 'ok' 'ok'
    }
}

$ui.BtnCleanScan.Add_Click({ Invoke-Safe { Start-CleanScan } 'analizar' })
$ui.BtnCleanCancel.Add_Click({ if ($script:CleanSync) { $script:CleanSync.Cancel = $true } })
$ui.BtnCleanRun.Add_Click({ Invoke-Safe {
    if ($script:CleanRows.Count -eq 0) { Initialize-CleanRows }
    $ids = @($script:CleanRows | Where-Object { $_.Checked } | ForEach-Object { [string]$_.Tag })
    if ($ids.Count -eq 0) { Notify 'Marca al menos una categoria.' 'info'; return }
    if ($ids -contains 'recycle') { if (-not (Confirm-Nodo 'Se vaciara la Papelera de reciclaje. Los archivos que contiene NO se podran recuperar. Continuar?')) { $ids = @($ids | Where-Object { $_ -ne 'recycle' }); if ($ids.Count -eq 0) { return } } }
    if (-not (Confirm-Nodo ("Se limpiaran {0} categoria(s) seleccionada(s). Continuar?" -f $ids.Count))) { return }
    Start-CleanRun -Ids $ids
} 'limpieza' })

# Optimizacion rapida (solo limpieza segura)
$ui.BtnQuickOpt.Add_Click({ Invoke-Safe {
    if ($script:CleanSync) { Notify 'Ya hay una limpieza en curso.' 'info'; return }
    if (-not (Confirm-Nodo "La optimizacion rapida hace una limpieza SEGURA de temporales y caches (sin tocar documentos ni el registro).`n`nContinuar?")) { return }
    Initialize-CleanRows
    $ids = @($script:CleanRows | Where-Object { $_.Checked } | ForEach-Object { [string]$_.Tag })
    $ui.NavClean.IsChecked = $true
    Start-CleanRun -Ids $ids
} 'optimizacion rapida' })

# ----------------------------------------------------------------------
#  Red
# ----------------------------------------------------------------------
$script:AdapterRows = New-Object 'System.Collections.ObjectModel.ObservableCollection[NodoRow]'
$ui.LstAdapters.ItemsSource = $script:AdapterRows
$script:NetRows = New-Object 'System.Collections.ObjectModel.ObservableCollection[NodoRow]'
$ui.LstNetRes.ItemsSource = $script:NetRows
$script:NetSync = $null

function Update-AdapterRowsFromList {
    param($List)
    $script:AdapterRows.Clear()
    foreach ($a in @($List)) {
        $r = New-Object NodoRow
        $r.Col1 = [string]$a.Name; $r.Col2 = [string]$a.Speed; $r.Col3 = [string]$a.Ip; $r.Col4 = [string]$a.Gateway; $r.Status = [string]$a.Status
        $r.Color = $(if ($a.Status -eq 'Up') { '#3DD68C' } else { '#9295A1' })
        $script:AdapterRows.Add($r)
    }
    $up = @($List | Where-Object { $_.Status -eq 'Up' })
    if ($up.Count -gt 0) { $ui.TxtAdapterInfo.Text = 'Columnas: adaptador, velocidad, IP, puerta de enlace y estado. DNS: ' + ((@($up | ForEach-Object { $_.Dns } | Where-Object { $_ }) | Select-Object -Unique) -join ' | ') }
    else { $ui.TxtAdapterInfo.Text = 'No hay adaptadores activos o no se pudieron consultar.' }
}

$script:NetActionSync = $null
$script:NetActionKind = $null
function Set-NetworkControls {
    param([bool]$Enabled)
    foreach ($name in 'BtnAdapters','BtnPing','BtnConn','BtnDns','BtnWifi','BtnRenew','BtnNetReset') {
        if ($ui[$name]) { $ui[$name].IsEnabled = $Enabled }
    }
    $ui.BtnNetCancel.IsEnabled = ($Enabled -eq $false -and $null -ne $script:NetSync)
}

# TODAS las consultas y comandos de red se ejecutan fuera del hilo WPF.
function Start-NetworkJob {
    param([Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][scriptblock]$Work, [Parameter(Mandatory)][ValidateSet('Adapters','Text','Renew','Reset')][string]$Kind)
    if ($script:NetActionSync -or $script:NetSync) { Notify 'Ya hay una tarea de red en curso.' 'info'; return }
    $script:NetActionKind = $Kind
    Set-NetworkControls $false
    $ui.TxtNetStatus.Text = "$Name..."
    if ($Kind -ne 'Adapters') { $ui.TxtNetOut.Text = "$Name..." }
    $script:NetActionSync = Start-NodoTask -Name $Name -TaskArgs @{ Work = $Work.ToString() } -Script {
        param($sync, $TaskArgs)
        $work = [scriptblock]::Create([string]$TaskArgs.Work)
        $result = @(& $work)
        Send-NodoMessage -Sync $sync -Type 'netresult' -Data $result
    } -OnMessage {
        param($msg)
        if ($msg.T -eq 'netresult') {
            if ($script:NetActionKind -eq 'Adapters') {
                Update-AdapterRowsFromList -List @($msg.D)
            } else {
                $ui.TxtNetOut.Text = (@($msg.D) | ForEach-Object { [string]$_ }) -join "`r`n"
            }
        }
    } -OnDone {
        param($sync)
        $kind = $script:NetActionKind
        $script:NetActionSync = $null; $script:NetActionKind = $null
        Set-NetworkControls $true
        if ($sync.Error) {
            $ui.TxtNetStatus.Text = 'Error: ' + $sync.Error
            if ($kind -ne 'Adapters') { $ui.TxtNetOut.Text += "`r`n`r`nError: $($sync.Error)" }
            Notify ("La tarea de red fallo: " + $sync.Error) 'error' 'warn'
            Write-NodoLog ("Tarea de red fallida: " + $sync.Error) 'ERROR'
            return
        }
        $ui.TxtNetStatus.Text = 'Operacion terminada.'
        switch ($kind) {
            'Adapters' { Notify 'Adaptadores actualizados.' 'ok' 'ok' }
            'Renew' { Write-NodoLog 'Direccion IP renovada.' 'OK'; Notify 'Solicitud de renovacion IP terminada. Revisa el resultado.' 'ok' 'ok' }
            'Reset' {
                $chg = New-NodoChange -Module 'Red' -Title 'Restauracion de configuracion de red' -Note 'Winsock / IP / DNS. Requiere reiniciar.'
                [void](Complete-NodoChange -Chg $chg -Status 'Informativo')
                Notify 'Restauracion de red terminada. Reinicia Windows si el comando lo solicita.' 'ok' 'ok'
            }
            default { Notify 'Consulta de red terminada.' 'ok' 'ok' }
        }
    }
}

function Update-Adapters {
    # La vista de Red se actualiza de forma asincrona; nunca consultar adaptadores en el hilo WPF.
    Start-NetworkJob -Name 'Consultando adaptadores' -Kind 'Adapters' -Work { Get-NodoAdapterRows }
}

$ui.BtnAdapters.Add_Click({ Invoke-Safe { Update-Adapters } 'adaptadores' })

$ui.BtnPing.Add_Click({ Invoke-Safe {
    if ($script:NetSync -or $script:NetActionSync) { Notify 'Ya hay una tarea de red en curso.' 'info'; return }
    $targets = @()
    if ($ui.TxtPingTargets.Text.Trim()) { $targets = @($ui.TxtPingTargets.Text -split '[,; ]+' | Where-Object { $_ }) }
    else {
        # No consultar adaptadores en el hilo WPF: algunas pilas/controladores tardan.
        $targets += '1.1.1.1'; $targets += '8.8.8.8'
    }
    $script:NetRows.Clear()
    Set-NetworkControls $false
    $ui.PbNet.Value = 0; $ui.TxtNetStatus.Text = 'Iniciando...'
    $script:NetSync = Start-NodoTask -Name 'Prueba de ping' -TaskArgs @{ Targets = $targets } -Script {
        param($sync, $TaskArgs)
        Invoke-NodoPingTest -Sync $sync -Targets $TaskArgs.Targets -Count 15
    } -OnMessage {
        param($msg)
        if ($msg.T -eq 'progress') { $ui.PbNet.Value = $msg.V; $ui.TxtNetStatus.Text = $msg.M }
        elseif ($msg.T -eq 'ping') {
            $d = $msg.D
            $lossPct = [math]::Round(100 * $d.Lost / $d.Sent, 0)
            $r = New-Object NodoRow
            $r.Col1 = [string]$d.Target
            if ($null -ne $d.Avg) { $r.Col2 = ('{0} ms' -f $d.Avg); $r.Col3 = ('min {0} / max {1} ms' -f $d.Min, $d.Max); $r.Col4 = ('jitter {0} ms' -f $d.Jitter) } else { $r.Col2 = 'sin respuesta'; $r.Col3 = ''; $r.Col4 = '' }
            $r.Status = ('{0}% perdidos' -f $lossPct)
            $r.Color = $(if ($null -eq $d.Avg -or $lossPct -ge 5) { '#F2566B' } elseif ($lossPct -gt 0 -or $d.Avg -gt 100) { '#F5B94A' } else { '#3DD68C' })
            $script:NetRows.Add($r)
        }
    } -OnDone {
        param($sync)
        $script:NetSync = $null; Set-NetworkControls $true
        if ($sync.Error) { $ui.TxtNetStatus.Text = 'Error: ' + $sync.Error; Notify ('La prueba de ping fallo: ' + $sync.Error) 'error' 'warn'; return }
        $ui.TxtNetStatus.Text = $(if ($sync.Cancel) { 'Cancelado.' } else { 'Prueba terminada.' })
        if (-not $sync.Cancel) { Notify 'Prueba de ping terminada.' 'ok' 'ok' }
    }
} 'ping' })
$ui.BtnNetCancel.Add_Click({ if ($script:NetSync) { $script:NetSync.Cancel = $true } })
$ui.BtnConn.Add_Click({ Invoke-Safe { Start-Diag -Areas @('Red') -Scope 'Red'; $ui.NavDiag.IsChecked = $true } 'conectividad' })
$ui.BtnDns.Add_Click({ Invoke-Safe { Start-NetworkJob -Name 'Consultando DNS y resolucion de nombres' -Kind 'Text' -Work { Get-NodoDnsInfoText } } 'dns' })
$ui.BtnWifi.Add_Click({ Invoke-Safe { Start-NetworkJob -Name 'Consultando Wi-Fi' -Kind 'Text' -Work { Get-NodoWifiText } } 'wifi' })
$ui.BtnRenew.Add_Click({ Invoke-Safe {
    if (-not (Confirm-Nodo 'Se liberara y renovara la direccion IP. La conexion se cortara unos segundos. Continuar?')) { return }
    Start-NetworkJob -Name 'Liberando y renovando IP' -Kind 'Renew' -Work { Invoke-NodoRenewIp }
} 'renovar ip' })
$ui.BtnNetReset.Add_Click({ Invoke-Safe {
    if (-not (Confirm-Nodo "Se restauraran Winsock y la configuracion IP a sus valores originales y se vaciara la cache DNS. Esto es una restauracion, no una optimizacion. Hay que reiniciar el equipo despues.`n`nContinuar?")) { return }
    Start-NetworkJob -Name 'Restaurando la configuracion de red' -Kind 'Reset' -Work { Invoke-NodoNetworkReset }
} 'reset red' })

# ----------------------------------------------------------------------
#  Ajustes
# ----------------------------------------------------------------------
$script:LoadingUi = $true
function Load-SettingsToUi {
    $ui.SwSounds.IsChecked = [bool]$global:NODOSettings.Sounds
    $ui.SwAnim.IsChecked = [bool]$global:NODOSettings.Animations
    $ui.SwDecor.IsChecked = $false
    $ui.SwDecor.Visibility = 'Collapsed'
    $global:NODOSettings.DecorImage = $false
    $ui.SwAutostart.IsChecked = [bool]$global:NODOSettings.StartWithWindows
    $ui.ThemeDark.IsChecked = $true
    $ui.ThemeLight.IsChecked = $false; $ui.ThemeSilver.IsChecked = $false
    $global:NODOSettings.Theme = 'Oscuro'
    $ui.TxtAbout.Text = ("{0}`nVersion {1} - {2}`nMotor PowerShell + interfaz WPF`n`nFilosofia: rendimiento sin romper Windows, seguridad antes que velocidad, cambios reversibles.`n`nNODO - Optimiza. Diagnostica. Restaura.`nCarpeta de datos: {3}" -f $script:NODO.Nombre, $script:NODO.Version, $script:NODO.Edicion, (Split-Path $global:NODOPaths.Config -Parent))
}
foreach ($pair in @(@('ThemeDark', 'Oscuro'), @('ThemeLight', 'Claro'), @('ThemeSilver', 'Plata'))) {
    $ui[$pair[0]].Tag = $pair[1]
    $ui[$pair[0]].Visibility = 'Collapsed'
    $ui[$pair[0]].Add_Checked({ if ($script:LoadingUi) { return }; Invoke-Safe { Set-NodoTheme 'Oscuro'; Save-NodoSettings } 'tema' })
}
$ui.SwSounds.Add_Click({ $global:NODOSettings.Sounds = [bool]$ui.SwSounds.IsChecked; Save-NodoSettings; Play-NodoSound 'ok' })
$ui.SwAnim.Add_Click({ $global:NODOSettings.Animations = [bool]$ui.SwAnim.IsChecked; $script:AnimOn = $global:NODOSettings.Animations; Save-NodoSettings })
$ui.SwDecor.Visibility = 'Collapsed'
$ui.DecorCard.Visibility = 'Collapsed'
$ui.SwDecor.Add_Click({ $global:NODOSettings.DecorImage = $false; Save-NodoSettings })
$ui.SwAutostart.Add_Click({ Invoke-Safe {
    $want = [bool]$ui.SwAutostart.IsChecked
    $launch = Join-Path $script:Root 'Launch-NODO.ps1'
    if ($want) {
        if (-not (Confirm-Nodo "NODO se iniciara al entrar a Windows con permisos de administrador (tarea programada). Puedes quitarlo desde aqui. Continuar?")) { $ui.SwAutostart.IsChecked = $false; return }
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "{0}"' -f $launch)
        $trigger = New-ScheduledTaskTrigger -AtLogOn -User ([System.Security.Principal.WindowsIdentity]::GetCurrent().Name)
        $principal = New-ScheduledTaskPrincipal -UserId ([System.Security.Principal.WindowsIdentity]::GetCurrent().Name) -RunLevel Highest -LogonType Interactive
        Register-ScheduledTask -TaskName 'NODO Autostart' -Action $action -Trigger $trigger -Principal $principal -Force | Out-Null
        Write-NodoLog 'Inicio automatico activado.' 'OK'
    } else {
        Unregister-ScheduledTask -TaskName 'NODO Autostart' -Confirm:$false -ErrorAction SilentlyContinue
        Write-NodoLog 'Inicio automatico desactivado.' 'OK'
    }
    $global:NODOSettings.StartWithWindows = $want; Save-NodoSettings
} 'inicio con windows' })
$ui.BtnOpenLogs.Add_Click({ Start-Process explorer.exe $global:NODOPaths.Logs })
$ui.BtnOpenReports.Add_Click({ Start-Process explorer.exe $global:NODOPaths.Reports })
$ui.BtnOpenConfig.Add_Click({ Start-Process explorer.exe $global:NODOPaths.Config })

# ----------------------------------------------------------------------
#  Temporizadores y arranque
# ----------------------------------------------------------------------
$script:TaskTimer = New-Object System.Windows.Threading.DispatcherTimer
$script:TaskTimer.Interval = [TimeSpan]::FromMilliseconds(150)
$script:TaskTimer.Add_Tick({ try { Update-NodoTasks } catch {} })

$script:LiveTimer = New-Object System.Windows.Threading.DispatcherTimer
$script:LiveTimer.Interval = [TimeSpan]::FromSeconds(1)
$script:HealthTick = 0
$script:LiveTimer.Add_Tick({
    try {
        Update-Live
        $script:HealthTick++
        if ($script:HealthTick % 10 -eq 1) { if ($script:HealthTick % 60 -eq 1) { $script:PendingReboot = Test-PendingReboot }; Update-Health }
        if ($ui.ViewGaming.Visibility -eq 'Visible') { Update-GameList }
        # Deteccion automatica de juegos
        if ($global:NODOSettings.AutoGameDetect) {
            $games = @($script:Mon.Games)
            if ($games.Count -gt 0 -and -not $script:BoostState.Active) {
                if (Start-NodoGameBoost -Game $games[0]) { Notify ("Juego detectado: {0}. Game Booster activado." -f $games[0].Name) 'ok' 'ok' }
                $script:NoGameTicks = 0
            } elseif ($games.Count -eq 0 -and $script:BoostState.Active) {
                $script:NoGameTicks++
                if ($script:NoGameTicks -ge 8) { [void](Stop-NodoGameBoost); Notify 'El juego se cerro: cambios temporales restaurados.' 'ok' 'ok'; $script:NoGameTicks = 0 }
            } else { $script:NoGameTicks = 0 }
        }
    } catch { Write-NodoLog ("Error en actualizacion: " + $_.Exception.Message) 'WARN' }
})

$script:Win.Add_Loaded({
    try {
        Set-NodoTheme $global:NODOSettings.Theme
        $script:AnimOn = [bool]$global:NODOSettings.Animations
        Load-SettingsToUi
        switch ([string]$global:NODOSettings.LastProfile) { 'Oficina' { $ui.ProfOficina.IsChecked = $true } 'Ahorro' { $ui.ProfAhorro.IsChecked = $true } default { $ui.ProfGaming.IsChecked = $true } }
        $script:LoadingUi = $false
        Import-NodoJournal
        # Las operaciones de registro pueden tardar; nunca bloquear el hilo de WPF al abrir.
        [void](Start-NodoTask -Name 'Preparacion inicial' -Script {
            param($sync, $TaskArgs)
            Save-NodoBaseline
            $restored = Restore-NodoBoostSession
            Send-NodoMessage -Sync $sync -Type 'startup' -Data @{ Restored = [bool]$restored }
        } -OnMessage {
            param($msg)
            if ($msg.T -eq 'startup' -and $msg.D.Restored) { Notify 'Se restauraron cambios temporales de una sesion anterior.' 'info' }
        })
        Start-NodoMonitor
        $script:TaskTimer.Start(); $script:LiveTimer.Start()
        [void](Start-NodoTask -Name 'Informacion del equipo' -Script {
            param($sync, $TaskArgs)
            Send-NodoMessage -Sync $sync -Type 'info' -Data (Get-NodoStaticInfo)
        } -OnMessage { param($msg) if ($msg.T -eq 'info') { $script:StaticInfo = $msg.D; Update-StaticInfoView; $ui.DCpuSub.Text = [string]$script:StaticInfo.CpuName } })
        # Intro: se desvanece
        $fadeMs = 1; $fadeDelay = 0
        if ($script:AnimOn) { $fadeMs = 180; $fadeDelay = 0 }
        $fade = New-FadeAnim 1 0 $fadeMs
        $fade.BeginTime = [TimeSpan]::FromMilliseconds($fadeDelay)
        $fade.Add_Completed({ $script:Ui['IntroOverlay'].Visibility = 'Collapsed' })
        $ui.IntroOverlay.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fade)
        if (-not (Test-NodoAdmin)) { Notify 'NODO se abrio sin permisos de administrador: algunas funciones no estaran disponibles.' 'warn' 'warn' }
    } catch { Write-NodoLog ("Error al iniciar: " + $_.Exception.Message) 'ERROR'; [System.Windows.MessageBox]::Show("NODO no pudo iniciar correctamente:`n" + $_.Exception.Message, 'NODO') | Out-Null }
})

$script:Win.Add_Closing({
    try {
        if ($script:BoostState.Active) { [void](Stop-NodoGameBoost) }
        $script:LiveTimer.Stop(); $script:TaskTimer.Stop()
        foreach ($t in @($script:Tasks)) { $t.Sync.Cancel = $true }
        Stop-NodoMonitor
        Save-NodoSettings
        Write-NodoLog 'NODO cerrado.'
    } catch {}
})

[void]$script:Win.ShowDialog()
