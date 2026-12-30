[CmdletBinding(SupportsShouldProcess = $true)]
param([switch]$IncludeNativeBuildTools,[switch]$IncludeExtraDevTools,[switch]$InstallVSCodeExtensions,[switch]$OpenDriverUpdates,[switch]$InstallRustX86Target)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$logRoot=Join-Path $env:LOCALAPPDATA 'NODO-Data\Logs'
New-Item -ItemType Directory -Path $logRoot -Force | Out-Null
$logPath=Join-Path $logRoot ("post-install-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
Start-Transcript -Path $logPath -Force | Out-Null
$corePackages=@(
@{Id='Git.Git';Name='Git'},@{Id='Microsoft.VisualStudioCode';Name='Visual Studio Code'},
@{Id='Rustlang.Rustup';Name='Rustup (Rust/Cargo)'},@{Id='Python.Python.3.13';Name='Python 3.13'},
@{Id='OpenJS.NodeJS.LTS';Name='Node.js LTS'},@{Id='Microsoft.PowerShell';Name='PowerShell 7'},
@{Id='Microsoft.WindowsTerminal';Name='Windows Terminal'},@{Id='7zip.7zip';Name='7-Zip'},
@{Id='VideoLAN.VLC';Name='VLC media player'},@{Id='Mozilla.Firefox';Name='Firefox'})
$extraPackages=@(@{Id='GitHub.cli';Name='GitHub CLI'},@{Id='Kitware.CMake';Name='CMake'},@{Id='Ninja-build.Ninja';Name='Ninja'},@{Id='Microsoft.DotNet.SDK.10';Name='.NET 10 SDK'})
$nativePackages=@(@{Id='Microsoft.VisualStudio.2022.BuildTools';Name='Visual Studio 2022 Build Tools'})
$failed=[System.Collections.Generic.List[string]]::new()
try {
 Write-Host 'NODO OS LTSC — POST-INSTALL' -ForegroundColor Cyan
 Write-Host "Registro: $logPath"
 Write-Host 'Se conservarán Defender, Firewall, UAC y Windows Update.'
 if(-not(Get-Command winget.exe -ErrorAction SilentlyContinue)){throw 'WinGet no está disponible. Actualiza App Installer desde Microsoft Store.'}
 Write-Host ('WinGet: '+(& winget --version))
 $packages=@($corePackages)
 if($IncludeExtraDevTools){$packages+=$extraPackages}
 if($IncludeNativeBuildTools){$packages+=$nativePackages}
 foreach($package in $packages){
  Write-Host ''
  Write-Host ("==> {0} [{1}]" -f $package.Name,$package.Id) -ForegroundColor Yellow
  if(-not $PSCmdlet.ShouldProcess($package.Name,'Instalar con WinGet')){continue}
  & winget install --id $package.Id --exact --source winget --accept-source-agreements --accept-package-agreements --silent --disable-interactivity
  $exitCode=$LASTEXITCODE
  if($exitCode -ne 0){$failed.Add("$($package.Name) (código $exitCode)");Write-Warning "WinGet devolvió código $exitCode para $($package.Name)."}
 }
 $rustup=Get-Command rustup.exe -ErrorAction SilentlyContinue
 if(-not $rustup){$rustup=Get-Command rustup -ErrorAction SilentlyContinue}
 if($rustup -and $PSCmdlet.ShouldProcess('Rust stable','Instalar toolchain y configurar predeterminado')){
  & $rustup.Source toolchain install stable
  if($LASTEXITCODE -ne 0){$failed.Add('Rust stable toolchain')}
  else{& $rustup.Source default stable;if($LASTEXITCODE -ne 0){$failed.Add('Configurar Rust stable como predeterminado')}}
  if($InstallRustX86Target){& $rustup.Source target add i686-pc-windows-msvc;if($LASTEXITCODE -ne 0){$failed.Add('Target Rust i686-pc-windows-msvc')}}
 }elseif(-not $rustup){Write-Warning 'No se encontró rustup; abre una terminal nueva y vuelve a ejecutar.'}
 if($InstallVSCodeExtensions){
  $code=Get-Command code.cmd -ErrorAction SilentlyContinue
  if(-not $code){$code=Get-Command code -ErrorAction SilentlyContinue}
  if($code){foreach($extension in @('rust-lang.rust-analyzer','ms-vscode.cpptools','ms-python.python','ms-python.vscode-pylance','ms-vscode.powershell','tamasfe.even-better-toml')){
   Write-Host "Instalando extensión VS Code: $extension"
   & $code.Source --install-extension $extension --force
   if($LASTEXITCODE -ne 0){$failed.Add("Extensión VS Code $extension")}
  }}else{Write-Warning 'No se encontró code. Vuelve a ejecutar después de abrir VS Code.'}
 }
 if($OpenDriverUpdates){Start-Process 'ms-settings:windowsupdate-optionalupdates'}
 Write-Host ''
 Write-Host 'Verificación rápida:'
 foreach($check in @(
 @{Name='Git';Command='git'},@{Name='Rust';Command='rustc'},@{Name='Cargo';Command='cargo'},
 @{Name='Rustup';Command='rustup'},@{Name='Python';Command='python'},@{Name='Node.js';Command='node'},
 @{Name='npm';Command='npm'},@{Name='PowerShell 7';Command='pwsh'},@{Name='VS Code';Command='code'},@{Name='7-Zip';Command='7z'})){
  $found=Get-Command $check.Command -ErrorAction SilentlyContinue
  if($found){Write-Host ("[OK] {0}: {1}" -f $check.Name,$found.Source) -ForegroundColor Green}
  else{Write-Warning ("[PENDIENTE] {0}: {1}" -f $check.Name,$check.Command)}
 }
 if($failed.Count -gt 0){Write-Warning 'Elementos que requieren revisión:';$failed|ForEach-Object{Write-Warning " - $_"};Write-Warning "Registro: $logPath";exit 1}
 Write-Host 'Proceso terminado. Reabre la terminal para actualizar PATH.' -ForegroundColor Green
 Write-Host 'Para Rust MSVC, confirma Desktop development with C++, MSVC v143 y Windows SDK en Visual Studio Installer.'
 Write-Host "Registro guardado en: $logPath"
} finally {Stop-Transcript | Out-Null}
