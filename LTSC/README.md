# NODO OS LTSC 2024

Proyecto independiente basado en Windows 11 Enterprise LTSC 2024 x64 en español (México).

## Estado inicial

- Rama de trabajo: `feature/nodo-os-ltsc-2024`.
- ISO candidata aportada por el usuario: `es-mx_windows_11_enterprise_ltsc_2024_x64_dvd_3310c094.iso`.
- SHA-256 anunciado por el host: `27d3571f2ab028e60c80b104084d96ebd2a0e910da5a1bea4a126f352f44d180`.
- **Autenticidad pendiente**: el hash del host coincide con un catálogo comunitario, pero todavía no se ha cotejado con un manifiesto oficial de Microsoft para exactamente esta edición, idioma y medio. No tratarlo como verificado.
- No se incluye ni redistribuye una ISO de Windows. El usuario debe obtener el medio desde un canal autorizado y disponer de la licencia correspondiente.

## Principios de modificación

1. Mantener intacta la ISO de origen y trabajar siempre sobre una copia.
2. Conservar Windows Update, Microsoft Defender, Firewall, SmartScreen, servicios de instalación, red, audio, impresión, Bluetooth, accesibilidad, recuperación y componentes de compatibilidad.
3. No desactivar telemetría/seguridad mediante políticas agresivas ni eliminar componentes del sistema por listas genéricas.
4. Retirar únicamente aplicaciones opcionales identificadas y probadas, con registro de cambios y posibilidad de restauración cuando sea viable.
5. Aplicar marca NODO en los elementos permitidos: etiqueta/nombre del medio, información OEM, fondo predeterminado y metadatos propios. No falsificar la identidad de edición de Windows ni eliminar avisos de licencia/activación.
6. Fondo predeterminado: imagen de Lain Iwakura aprobada para este proyecto; incorporar el archivo de imagen original suministrado/autorizado, sin descargar copias de procedencia dudosa.
7. Optimizar con mediciones antes/después; no prometer mejoras de rendimiento sin pruebas reproducibles.

## Flujo de trabajo

1. Obtener la ISO desde Microsoft o desde el canal de licenciamiento autorizado.
2. Calcular SHA-256 localmente y cotejarlo con el valor oficial exacto.
3. Ejecutar `Inspect-Source.ps1` para inventariar el medio y las ediciones WIM/ESD sin modificarlo.
4. Definir cambios mínimos, versionarlos y probarlos primero en una VM UEFI con instantánea.
5. Construir una ISO derivada en un directorio separado, conservando archivos de recuperación y capacidad de reparación.
6. Verificar instalación, OOBE, activación legítima, Windows Update, Defender, controladores, suspensión, audio, red, Store/App Installer si aplica, juegos y aplicaciones comunes.
7. Publicar únicamente tras pruebas completas y generar SHA-256 de la ISO resultante.

## Requisitos de compilación

- Windows 11/10 de 64 bits para el entorno de trabajo.
- Windows ADK con Deployment Tools (DISM); WinPE add-on solo si se necesita crear medios WinPE.
- PowerShell 5.1 o 7, permisos de administrador y espacio libre suficiente para ISO + WIM expandido + montaje + salida.
- ISO fuente local y archivo de fondo autorizado.

## Nota de licencia

NODO OS LTSC es una personalización no oficial de medios de Windows. No sustituye una licencia de Windows ni altera los requisitos de activación. Distribuir la imagen derivada solo se considerará tras revisar los términos de licencia aplicables; el flujo previsto es generar la ISO para uso del titular del medio/licencia.
