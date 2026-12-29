# NODO Shell — arquitectura Rust para NODO OS LTSC

## Objetivo

Construir una experiencia de escritorio propia sobre Windows 11 Enterprise LTSC 2024. Windows sigue siendo el sistema operativo base; NODO aporta la interfaz y las aplicaciones de escritorio. No se pretende reimplementar el kernel ni redistribuir componentes de Windows.

## Principio de compatibilidad

- No reemplazar ni deshabilitar Explorer como shell predeterminado hasta que NODO Shell supere pruebas de inicio de sesión, recuperación, accesibilidad, multiusuario y estabilidad.
- Mantener disponible el escritorio original como fallback y permitir volver a él desde modo seguro/recuperación.
- No desactivar Defender, Firewall, Windows Update, SmartScreen ni servicios esenciales.
- Integrarse mediante APIs documentadas de Windows; evitar hooks, inyección, parches de memoria y cambios no soportados.
- Mantener instalador/desinstalador reversible y crear punto de restauración cuando el sistema lo permita.

## Componentes previstos

| Componente | Tecnología | Responsabilidad |
|---|---|---|
| NODO Shell | Rust + Win32/Windows App SDK según compatibilidad | Coordinador de sesión, escritorio y ventanas |
| NODO Taskbar | Rust + APIs Win32 | Barra inferior, ventanas abiertas, bandeja y reloj |
| NODO Start | Rust + Windows Search / índice propio | Menú Inicio, aplicaciones, búsqueda y apagado |
| NODO Explorer | Rust + APIs Win32 / IFileOperation | Gestor de archivos, navegación, operaciones y vistas |
| NODO Settings | Rust + APIs de Windows | Personalización, idioma, dispositivos y cuentas |
| NODO Control Center | Rust + APIs de Windows | Red, energía, rendimiento y diagnósticos |
| NODO Notifications | Rust + Windows notifications | Notificaciones y acciones rápidas |
| NODO Theme | Recursos propios | Tema, iconos, tipografía, sonidos y fondo |

## Experiencia visual

- Barra inferior inspirada en la familiaridad de Windows 11, con identidad NODO.
- Menú Inicio moderno, búsqueda y lista de aplicaciones.
- Explorador con navegación por unidades, carpetas, panel lateral, búsqueda, detalles y operaciones seguras.
- Centro de control para ajustes rápidos.
- Fondo predeterminado de Lain Iwakura aprobado para esta edición; sin rotación automática ni presentaciones.
- Idioma inicial español (México), sujeto a los recursos disponibles; respetar idiomas instalados en Windows.

## Plan de implementación

### Fase 0 — base y prototipo
- Crear workspace Rust y convención de módulos.
- Prototipo de ventana host, registro de logs y configuración.
- Validar compilación x64 y ejecución en Windows 11 LTSC 2024 VM.

### Fase 1 — NODO Taskbar y Start
- Barra inferior y menú Inicio como aplicaciones independientes.
- Lanzamiento de aplicaciones, seguimiento de ventanas y accesibilidad por teclado.
- Configuración para iniciar NODO junto a la sesión, inicialmente como aplicación normal.

### Fase 2 — NODO Explorer
- Navegación de archivos y unidades.
- Operaciones de copiar, mover, renombrar, eliminar y papelera con confirmaciones.
- Asociación de carpetas y opción de abrir el Explorador clásico.

### Fase 3 — Settings y Control Center
- Apariencia, fondo, idioma, red y energía.
- Diagnóstico y métricas sin prometer mejoras no medidas.

### Fase 4 — integración opcional
- Modo shell alternativo configurable solo después de pruebas.
- Fallback probado a Explorer y desinstalación limpia.
- Pruebas de actualización acumulativa de Windows y reparación del sistema.

## Criterios para declarar una fase terminada

- Compila en Windows x64 con toolchain reproducible.
- Pruebas automatizadas y pruebas manuales documentadas.
- No bloquea inicio de sesión, apagado, suspensión ni recuperación.
- Uso de memoria/CPU medido en reposo y durante tareas.
- Pruebas con DPI, múltiples monitores, teclado, ratón y accesibilidad.
- Se puede cerrar, reiniciar y desinstalar sin dejar Windows inutilizable.

## Estado

Diseño inicial. Los componentes descritos son objetivos, no funcionalidades ya implementadas. La ISO fuente todavía debe verificarse localmente y cotejarse con una fuente oficial de Microsoft antes de personalizarla.
