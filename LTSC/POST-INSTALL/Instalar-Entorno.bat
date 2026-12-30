@echo off
setlocal
title NODO OS LTSC - POST-INSTALL
cd /d "%~dp0"
echo ==========================================
echo       NODO OS LTSC - POST-INSTALL
echo ==========================================
echo.
echo 1. Instalar entorno estandar
echo 2. Instalar entorno completo + Build Tools
echo 3. Completo + target Rust x86 (i686)
echo 4. Abrir controladores opcionales de Windows Update
echo 5. Salir
echo.
choice /c 12345 /n /m "Selecciona una opcion [1-5]: "
if errorlevel 5 goto :eof
if errorlevel 4 goto drivers
if errorlevel 3 goto x86
if errorlevel 2 goto full
if errorlevel 1 goto standard
:standard
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-DevTools.ps1" -InstallVSCodeExtensions
goto finish
:full
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-DevTools.ps1" -IncludeExtraDevTools -IncludeNativeBuildTools -InstallVSCodeExtensions
goto finish
:x86
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-DevTools.ps1" -IncludeExtraDevTools -IncludeNativeBuildTools -InstallVSCodeExtensions -InstallRustX86Target
goto finish
:drivers
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-DevTools.ps1" -OpenDriverUpdates
goto finish
:finish
echo.
echo Revisa el registro en %%LOCALAPPDATA%%\NODO-Data\Logs.
pause
