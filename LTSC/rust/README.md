# NODO OS LTSC — Rust workspace

Este workspace inicia la capa de escritorio propia de NODO OS LTSC.

## Incluido en esta primera etapa

- `nodo-shell`: prototipo de escritorio en Rust.
- Barra de tareas NODO.
- Menú Inicio con búsqueda local de accesos.
- Accesos de lanzamiento para Explorador, Configuración, Terminal, Bloc de notas y Calculadora.

**Estado:** prototipo inicial. Todavía no sustituye Explorer.exe ni la shell de Windows, no se instala como shell predeterminada y no debe usarse como reemplazo diario.

## Compilar en Windows

Instala Rust estable y el toolchain MSVC de Visual Studio Build Tools. Desde esta carpeta:

```powershell
cargo check -p nodo-shell
cargo build -p nodo-shell --release
```

El ejecutable se genera en `target\release\nodo-shell.exe`.

## Política de aplicaciones Rust

Las aplicaciones NODO que sustituyan herramientas incluidas en Windows se implementarán como aplicaciones nativas en Rust, por ejemplo:

1. NODO Shell / Taskbar / Start.
2. NODO Explorer (administrador de archivos).
3. NODO Settings y Control Center.
4. NODO Notepad, Calculator y utilidades del sistema.
5. Notificaciones, capturas y herramientas adicionales.

No se eliminará una aplicación o componente original hasta que su reemplazo NODO esté implementado, probado y exista una ruta de recuperación. Algunas aplicaciones de terceros o componentes propietarios de Microsoft no pueden simplemente convertirse a Rust; se decidirá caso por caso.

## Optimización

La optimización será conservadora y medible: inicio, RAM en reposo, procesos, almacenamiento y tiempos de apertura. Se conservarán Defender, Firewall, Windows Update, controladores, accesibilidad y servicios necesarios. No se aplicarán listas agresivas de desactivación ni cambios irreversibles.

## Compatibilidad

Windows 11 Enterprise LTSC 2024 x64 es la base. El prototipo actual se ejecuta como una ventana normal para probar UI y acciones sin reemplazar la shell. La integración de shell, inicio de sesión y fallback se abordará después de pruebas en VM.
