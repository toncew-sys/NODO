# NODO System Optimizer — Minimal Red Edition

Centro de control para Windows: monitoreo, limpieza, gaming, diagnóstico, red y restauración.

## Requisitos
- Windows 10 (versión 2004 o posterior) o Windows 11.
- Windows PowerShell 5.1 o superior.
- Conexión a Internet para el instalador.

## Instalación rápida
Abre **Windows PowerShell** y ejecuta este comando. Descarga el instalador desde este repositorio y lo ejecuta:

```powershell
$installer = Join-Path $env:TEMP 'NODO-install.ps1'; Invoke-WebRequest 'https://raw.githubusercontent.com/toncew-sys/NODO/main/install.ps1' -OutFile $installer -UseBasicParsing; powershell.exe -NoProfile -ExecutionPolicy Bypass -File $installer
```

El instalador coloca NODO en `%LOCALAPPDATA%\Programs\NODO` y crea accesos directos en el Escritorio y el menú Inicio. Después puedes abrirlo desde el acceso directo **NODO**.

## Instalación manual
Descarga el ZIP del repositorio, extrae su contenido y ejecuta `Iniciar NODO.cmd`.

## Desinstalación
Ejecuta `uninstall.ps1` desde PowerShell. La desinstalación elimina el programa y sus accesos directos, y conserva una copia de `Config`, `Backups`, `Logs` e `Reports` en `%LOCALAPPDATA%\NODO-UserData`.

## Módulos
- Panel y monitor de CPU, RAM, GPU, disco y red.
- Gaming PRO y perfiles de uso.
- Limpieza de temporales y cachés seleccionables.
- Diagnóstico y herramientas de mantenimiento de Windows.
- Herramientas de red.
- Historial y restauración de cambios compatibles.

## Seguridad y notas
NODO solicita permisos de administrador para las operaciones que los necesitan. Revisa cada acción antes de confirmarla y conserva respaldos cuando corresponda. No se garantiza un aumento de FPS: el resultado depende del equipo y debe medirse. Algunas métricas de hardware pueden aparecer como N/D si Windows no expone sensores compatibles.

El instalador descarga el contenido de la rama `main` de este repositorio. Para distribuir una nueva versión, actualiza los archivos de la rama `main`.

## Proyecto
Repositorio: https://github.com/toncew-sys/NODO
