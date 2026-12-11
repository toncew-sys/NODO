@echo off
title NODO
if not exist "%~dp0Launch-NODO.ps1" goto falta
start "" powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0Launch-NODO.ps1"
exit /b
:falta
echo No se encuentra Launch-NODO.ps1 en esta carpeta.
echo Extrae TODO el contenido del archivo ZIP antes de abrir NODO.
pause
