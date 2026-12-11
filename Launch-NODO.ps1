<#
  NODO - Launch-NODO.ps1
  Comprueba los requisitos, pide permisos de administrador y abre NODO.ps1 en modo STA (necesario para WPF).
  Si NODO se cierra con un error, lo muestra en pantalla y lo guarda en Logs\startup_error.log.
#>
$root = $PSScriptRoot
Add-Type -AssemblyName PresentationFramework

function Show-NodoError {
    param([string]$Text)
    [void][System.Windows.MessageBox]::Show($Text, 'NODO', 'OK', 'Error')
}

if ($PSVersionTable.PSVersion -lt [version]'5.1') { Show-NodoError 'NODO necesita PowerShell 5.1 o superior.'; exit 1 }
if ([Environment]::OSVersion.Version.Major -lt 10) { Show-NodoError 'NODO necesita Windows 10 o Windows 11.'; exit 1 }

$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$isAdmin = ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    try {
        Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', ('"{0}"' -f $PSCommandPath))
    } catch {
        Show-NodoError "NODO necesita permisos de administrador para optimizar, diagnosticar y restaurar el sistema.`n`nAcepta el aviso de Windows (UAC) al abrirlo."
    }
    exit
}

$main = Join-Path $root 'NODO.ps1'
if (-not (Test-Path -LiteralPath $main)) { Show-NodoError "No se encuentra NODO.ps1 en:`n$root`n`nNo muevas los archivos de la carpeta NODO."; exit 1 }

$logDir = Join-Path $root 'Logs'
try { New-Item -ItemType Directory -Path $logDir -Force -ErrorAction Stop | Out-Null } catch {}
try {
    # Ejecutar en este mismo proceso evita el arranque de un segundo PowerShell.
    & $main
} catch {
    $errFile = Join-Path $logDir 'startup_error.log'
    $detail = ($_ | Out-String)
    try { Set-Content -LiteralPath $errFile -Value $detail -Encoding UTF8 } catch {}
    Show-NodoError ("NODO se cerro con un error:`n`n{0}`n`nDetalle: {1}" -f $_.Exception.Message, $errFile)
}
