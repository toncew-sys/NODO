# NODO OS LTSC — POST-INSTALL

Kit opcional para preparar el equipo después de instalar NODO OS LTSC. No se ejecuta durante la instalación de Windows y no forma parte de la imagen base.

## Incluido por defecto

- Git y Visual Studio Code.
- Rustup, Rust estable y Cargo (el toolchain se configura en el primer uso si hace falta).
- Python 3.13 y Node.js LTS.
- PowerShell 7, Windows Terminal y 7-Zip.
- VLC y Firefox para uso diario.

## Opciones adicionales

Ejecuta PowerShell en esta carpeta:

    .\Install-DevTools.ps1

Agregar herramientas para desarrollo nativo y .NET:

    .\Install-DevTools.ps1 -IncludeExtraDevTools -IncludeNativeBuildTools

Instalar extensiones útiles de VS Code:

    .\Install-DevTools.ps1 -InstallVSCodeExtensions

Abrir la pantalla de controladores opcionales de Windows Update:

    .\Install-DevTools.ps1 -OpenDriverUpdates

Puedes combinar los parámetros. El script usa WinGet y muestra los paquetes que no se pudieron instalar; revisa los resultados antes de dar el entorno por preparado.

## Dependencias de compilación

Los instaladores de cada paquete gestionan sus propios prerrequisitos habituales. Para compilar proyectos Rust con el target MSVC se necesita además Visual Studio Build Tools con el workload **Desktop development with C++**, MSVC v143 y un Windows SDK compatible. El paquete de Build Tools instala el instalador; abre Visual Studio Installer y confirma esos componentes.

Para proyectos que usen otros lenguajes o toolchains, instala solo los SDK requeridos por ese proyecto. No conviene llenar una instalación LTSC con todos los SDK, emuladores y runtimes existentes.

## Controladores (drivers)

No se incluye Driver Booster ni otro actualizador genérico. Estas herramientas pueden ofrecer controladores incorrectos, antiguos o de procedencia difícil de verificar. Orden recomendado:

1. Windows Update y sus actualizaciones opcionales de controladores.
2. Página oficial del fabricante del equipo o de la placa base para chipset, red, audio y firmware.
3. Sitios oficiales Intel, AMD o NVIDIA para sus componentes, cuando corresponda.

Instala únicamente controladores compatibles con el modelo exacto y crea un punto de restauración antes de cambios importantes. No fuerces actualizaciones de BIOS/firmware desde un instalador genérico.

## Seguridad y alcance

- No desactiva Defender, Firewall, UAC, Windows Update ni servicios esenciales.
- No cambia políticas de seguridad ni la política de ejecución de PowerShell.
- No incluye activadores, cracks ni software de procedencia dudosa.
- No actualiza todos los programas automáticamente sin consentimiento.
- No modifica la ISO original ni sustituye componentes de Windows.
- Es seguro volver a ejecutar en el sentido de que WinGet detecta paquetes existentes; aun así, revisa cualquier aviso de instalación.

## Estado

Es un bootstrap inicial pendiente de pruebas en la edición LTSC seleccionada. La disponibilidad de paquetes depende del catálogo de WinGet y de la versión de Windows. No se afirma que las instalaciones o controladores estén verificados hasta probarlos en hardware y en VM.