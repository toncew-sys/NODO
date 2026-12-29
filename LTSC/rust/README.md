# NODO OS LTSC — Rust workspace

Este workspace inicia la capa de escritorio y las aplicaciones propias de NODO OS LTSC sobre Windows 11 Enterprise LTSC 2024 x64.

## Aplicaciones y módulos incluidos

- **NODO Shell**: escritorio y navegación entre aplicaciones.
- **NODO Taskbar**: barra inferior con accesos rápidos y botones de estado.
- **NODO Start**: menú Inicio con filtro de aplicaciones.
- **NODO Explorer**: navegación básica del sistema de archivos.
- **NODO Settings**: preferencias de interfaz.
- **NODO Control Center**: panel de ajustes rápidos visuales.
- **NODO Notepad**: editor de texto en memoria.
- **NODO Calculator**: operaciones aritméticas básicas.
- **NODO Task Manager**: consulta de procesos del sistema, sin finalización de tareas.
- **NODO Notifications**: panel inicial de notificaciones.

El código de cada aplicación está separado en módulos Rust para poder crecer y probarse por separado. La interfaz usa egui/eframe en esta primera etapa para acelerar el prototipo nativo de escritorio.

## Estado real

**Prototipo inicial en desarrollo.** Varias ventanas y controles ya tienen código; esto no equivale todavía a un reemplazo completo de las aplicaciones de Windows. No se ha verificado aún una compilación en Windows ni una prueba en VM. El prototipo no sustituye Explorer.exe, no se registra como shell de inicio y no modifica el sistema operativo.

Funciones pendientes antes de considerarlo utilizable:
- Guardar/abrir archivos en Notepad mediante diálogos nativos.
- Operaciones completas, historial y teclado en Calculator.
- Operaciones de copiar/mover/renombrar y navegación mejorada en Explorer.
- Persistencia segura de preferencias.
- Datos reales de sensores/servicios y controles de Windows para Control Center.
- Métricas de procesos, memoria y CPU en Task Manager.
- Centro de notificaciones integrado con Windows.
- Accesibilidad, localización completa y pruebas DPI.

## Compilar en Windows

Instala Rust estable y Visual Studio Build Tools con el componente **Desktop development with C++**. Después abre PowerShell en esta carpeta:

```powershell
.\BUILD-WINDOWS.ps1 -Configuration release
```

O ejecuta manualmente:

```powershell
cargo fmt --all -- --check
cargo check --workspace
cargo test --workspace
cargo build --workspace --release
```

El ejecutable se genera en `target\release\nodo-shell.exe`.

GitHub Actions ejecuta formato, comprobación, pruebas, Clippy y compilación release en un runner Windows y publica el ejecutable como artefacto cuando la ejecución termina correctamente.

## Política de aplicaciones Rust

Las aplicaciones propias que sustituyan herramientas de experiencia de usuario se desarrollarán en Rust. No se prometerá reescribir cada componente interno de Windows: kernel, controladores, APIs, servicios críticos y componentes propietarios de Microsoft permanecen como base.

No se eliminará una aplicación original hasta que su reemplazo esté implementado, probado y exista una ruta de recuperación.

## Optimización

La optimización será conservadora y medible: inicio, RAM en reposo, procesos, almacenamiento y tiempos de apertura. Se conservarán Defender, Firewall, Windows Update, UAC, controladores, accesibilidad y servicios esenciales. No se aplicarán listas agresivas de desactivación ni cambios irreversibles.

Consulta `../OPTIMIZATION-PLAN.md`, `../APP-REPLACEMENT-MATRIX.md` y `TEST-PLAN.md`.
