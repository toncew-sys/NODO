# Plan de pruebas — NODO Rust

## Compilación
- `cargo fmt --all -- --check`
- `cargo check --workspace`
- `cargo test --workspace`
- `cargo build --workspace --release`

## Interfaz
- Inicio y cierre repetido de cada ventana.
- Escalado 100 %, 125 %, 150 % y 200 %.
- Resoluciones 1366×768, 1920×1080 y 2560×1440.
- Navegación por teclado y lector de pantalla.
- Tema claro/oscuro, contraste y foco visible.
- Pantallas con nombres de usuario y rutas con acentos/Unicode.

## Aplicaciones
- Explorer: rutas vacías, carpetas protegidas, nombres Unicode y errores de permisos.
- Notepad: texto largo, saltos de línea y guardado/recuperación (cuando se implemente).
- Calculator: suma, resta, multiplicación, división y división entre cero.
- Task Manager: salida vacía, procesos numerosos y permisos limitados.
- Settings/Control Center: persistencia solo cuando se implemente de forma explícita.

## Integración LTSC
- Arranque normal, reinicio, apagado y cambio de usuario.
- Windows Update, Defender, Firewall, red, audio, impresión y suspensión.
- Fallback a Explorer clásico y desinstalación de la shell NODO.
- VM snapshots antes de cada cambio de integración.

No reemplazar la shell de Windows hasta que todas las pruebas críticas pasen.
