# NODO OS LTSC — POST-INSTALL

Esta carpeta reúne el entorno de desarrollo que se puede instalar después de instalar NODO OS LTSC. No forma parte del sistema base ni se ejecuta durante la instalación de Windows.

## Objetivo

Preparar una estación de trabajo para desarrollar y compilar NODO OS y aplicaciones de Windows:
- Git para control de versiones.
- Visual Studio Code como editor.
- Rust (rustup, Cargo y rustfmt) para las aplicaciones nativas de NODO.
- Python para automatización y herramientas auxiliares.
- Node.js LTS para herramientas web y utilidades.
- PowerShell 7 para scripts modernos.
- 7-Zip para archivos comprimidos.
- Windows Terminal, si está disponible en el catálogo de la máquina.

## Uso

Abre PowerShell en esta carpeta y ejecuta:

    .\Install-DevTools.ps1

Para incluir Visual Studio Build Tools (necesario para compilar proyectos Rust que usen el toolchain MSVC), ejecuta:

    .\Install-DevTools.ps1 -IncludeNativeBuildTools

El instalador usa WinGet. Si WinGet no está disponible, no descarga ni ejecuta instaladores alternativos: muestra el requisito y termina. Revisa los paquetes y acepta cada instalación en WinGet. Para Build Tools, confirma en el instalador de Visual Studio el workload Desktop development with C++ y un Windows SDK compatible.

## Principios

- No desactiva Defender, Firewall, UAC, Windows Update ni servicios de Windows.
- No cambia políticas de seguridad ni la política de ejecución de PowerShell.
- No instala herramientas de activación, cracks ni software de procedencia dudosa.
- No instala Docker, máquinas virtuales, SDKs móviles ni toolchains adicionales de forma predeterminada.
- No modifica la ISO de Windows ni sustituye componentes del sistema.
- Se puede ejecutar de nuevo; WinGet resolverá los paquetes que ya estén instalados.

## Estado

Es un bootstrap inicial. La lista de paquetes y el script deben probarse en la ISO LTSC elegida antes de incluirlos en una imagen final. No se afirma que todas las aplicaciones estén instaladas o verificadas todavía.