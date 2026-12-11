# NODO System Optimizer — Portable / Minimal Red Edition

Centro de control para Windows: monitoreo, limpieza, gaming, diagnóstico, red y restauración.

## Abrir NODO sin instalación tradicional

Abre **Windows PowerShell** y ejecuta:

```powershell
irm https://raw.githubusercontent.com/toncew-sys/NODO/main/abrir.ps1 | iex
```

El lanzador descarga los archivos a una carpeta temporal, abre NODO y elimina esa copia temporal al cerrar la aplicación. No crea accesos directos ni registra NODO como programa instalado. Windows puede mostrar UAC porque algunas herramientas de mantenimiento requieren permisos de administrador.

**Datos del usuario:** para conservar ajustes, registros, informes y respaldos entre sesiones, NODO los guarda en `%LOCALAPPDATA%\NODO-Data`. Esa carpeta contiene datos de usuario, no los archivos de instalación. Las operaciones que el usuario elija dentro de NODO pueden realizar cambios en Windows; revisa cada confirmación antes de continuar.

El comando anterior requiere Windows PowerShell 5.1, Windows 10/11 y conexión a Internet.

## Uso desde una copia descargada

También puedes descargar el ZIP del repositorio, extraerlo y ejecutar `Iniciar NODO.cmd`. Para conservar datos entre sesiones, ejecuta desde la copia extraída o utiliza el lanzador portable.

## Desinstalar una instalación antigua

Si anteriormente utilizaste el instalador tradicional, ejecuta `uninstall.ps1` desde esa instalación para retirar los archivos y accesos directos antiguos. El desinstalador conserva los datos locales respaldados.

## Módulos
- Panel y monitor de CPU, RAM, GPU, disco y red.
- Gaming PRO y perfiles de uso.
- Limpieza de temporales y cachés seleccionables.
- Diagnóstico y herramientas de mantenimiento de Windows.
- Herramientas de red.
- Historial y restauración de cambios compatibles.

## Seguridad y notas
NODO solicita permisos de administrador para las operaciones que los necesitan. Revisa cada acción antes de confirmarla y conserva respaldos cuando corresponda. No se garantiza un aumento de FPS: el resultado depende del equipo y debe medirse. Algunas métricas de hardware pueden aparecer como N/D si Windows no expone sensores compatibles.

Repositorio: https://github.com/toncew-sys/NODO
