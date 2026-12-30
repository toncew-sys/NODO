# NODO OS LTSC — POST-INSTALL

Kit opcional para preparar el equipo después de instalar NODO OS LTSC. No se ejecuta durante la instalación de Windows ni forma parte de la imagen base.

## Instalación rápida

1. Inicia sesión con una cuenta que pueda instalar aplicaciones.
2. Ejecuta `Instalar-Entorno.bat` desde esta carpeta.
3. Elige instalación estándar o entorno completo.
4. Vuelve a abrir la terminal al terminar para actualizar PATH.

WinGet/App Installer es necesario. Si no está disponible, actualiza **App Installer** desde Microsoft Store.

## Instalación estándar

Git, Visual Studio Code, Rustup, Rust estable, Cargo, Python 3.13, Node.js LTS/npm, PowerShell 7, Windows Terminal, 7-Zip, VLC y Firefox.

## Entorno completo

Agrega GitHub CLI, CMake, Ninja, .NET SDK 10 y Visual Studio 2022 Build Tools. Para Rust MSVC, abre Visual Studio Installer y confirma Desktop development with C++, MSVC v143 y Windows 10/11 SDK. Build Tools instala el instalador; no garantiza que el workload C++ quede seleccionado.

## Arquitectura

La edición LTSC documentada es Windows 11 Enterprise LTSC 2024 x64. WinGet selecciona paquetes compatibles con el sistema anfitrión. Para compilar binarios Rust x86 de 32 bits, elige el target i686 en el lanzador. Esto no convierte Windows en 32 bits; para enlazar MSVC x86 hacen falta también sus componentes en Visual Studio Installer.

## Extensiones VS Code

rust-analyzer, C/C++, Python, Pylance, PowerShell y Even Better TOML.

## Controladores y seguridad

No se instala Driver Booster ni actualizadores genéricos. Usa Windows Update o el fabricante del equipo/componente. No se desactivan Defender, Firewall, UAC, SmartScreen ni Windows Update. No se incluyen activadores ni cracks. El kit no modifica la ISO original. Los registros se guardan en `%LOCALAPPDATA%\NODO-Data\Logs`.

## Validación

Preparado para pruebas; no se declara verificado hasta ejecutarlo en una VM LTSC y probar instalaciones, toolchain Rust, Cargo, PATH, extensiones y una compilación real.
