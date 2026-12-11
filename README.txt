NODO System Optimizer 1.1 PRO - Minimal Red Edition
Optimiza. Diagnostica. Restaura.
=====================================================

COMO INICIAR
1. Extrae TODO el contenido del ZIP en una carpeta (por ejemplo C:\NODO o el Escritorio).
   No uses la carpeta dentro del ZIP: extraela primero.
2. Haz doble clic en "Iniciar NODO.cmd" y acepta el aviso de permisos de administrador (UAC).
3. Si Windows muestra "protegio su PC" (SmartScreen): Mas informacion > Ejecutar de todas formas.
   Si algun archivo aparece bloqueado: clic derecho > Propiedades > Desbloquear.
4. Si NODO no abre, el error se muestra en una ventana y se guarda en Logs\startup_error.log.

REQUISITOS
- Windows 10 (2004 o superior) o Windows 11.
- Windows PowerShell 5.1 (incluido en Windows).
- Permisos de administrador.

ESTRUCTURA
NODO.ps1 ............ archivo principal (conecta interfaz y modulos)
NODO.xaml ........... interfaz WPF
Launch-NODO.ps1 ..... lanzador (comprobaciones, UAC, captura de errores)
Iniciar NODO.cmd .... doble clic para abrir
Modules\ ............ Core, Restore, Monitor, Gaming, Diagnostics, Cleaning, Network
Config\ ............. settings.json, profiles.json, games.json, historial (journal.json)
Backups\ ............ respaldos .reg del registro creados antes de cada cambio
Logs\ ............... registros de operaciones y errores
Reports\ ............ reportes HTML de diagnostico
Assets\ ............. imagenes y sonidos

QUE HACE CADA MODULO
Panel ............... estado general, CPU/RAM/GPU/disco/red/temperatura en tiempo real y optimizacion rapida (solo limpieza segura).
Monitor ............. graficas de los ultimos 60 segundos, hardware instalado e informacion del sistema operativo.
Gaming PRO .......... perfiles Gaming / Oficina / Ahorro editables, Game Booster con restauracion automatica,
                      HAGS (solo si el equipo es compatible), controles Xbox, mouse y teclado.
Restauracion ........ historial de cada cambio con fecha y hora, puntos de restauracion de Windows, Deshacer,
                      Restaurar configuracion, Restaurar todo y verificacion de lo restaurado.
Diagnostico ......... CPU, RAM, almacenamiento, red y Windows; SFC, DISM y CHKDSK; reportes HTML e historial.
Limpieza ............ temporales y caches seleccionables, tamano por categoria, progreso, cancelar y espacio recuperado.
Red ................. ping con perdida de paquetes y jitter, adaptadores, DNS, Wi-Fi, renovar IP y restaurar la red.
Ajustes ............. tema (Oscuro rojo, Claro, Plata), sonidos, animaciones, inicio con Windows.

CUANDO HAY QUE REINICIAR
- Se aplican al momento: limpieza, Game Booster, plan de energia, mouse, renovar IP.
- Requieren cerrar sesion: teclado (repeticion rapida) y algunos ajustes visuales.
- Requieren reiniciar: HAGS y la restauracion de red (Winsock / IP).
Cada pantalla lo indica cuando corresponde.

SEGURIDAD (reglas de NODO)
- No desactiva Windows Defender ni Windows Update ni servicios esenciales.
- Respalda el registro (.reg) antes de modificarlo y guarda la configuracion original.
- Cada cambio queda registrado y se puede deshacer; las restauraciones se verifican.
- Los cambios del Game Booster son temporales y se restauran al cerrar el juego.
- No se promete aumento de FPS: usa el Monitor para comprobar el efecto real en tu equipo.
- No se aplican ajustes TCP ni cambios de DNS "para bajar el ping".

NOTAS
- Los iconos estan dibujados en estilo Lucide (trazos redondeados 24x24); puedes reemplazarlos por los oficiales
  editando los recursos Ico* de NODO.xaml.
- Si ejecutas NODO desde una carpeta sin permiso de escritura, los datos se guardan en %ProgramData%\NODO.
- Temperaturas: solo se muestran si Windows expone un sensor (zona termica ACPI) o si hay una GPU NVIDIA con nvidia-smi.
  Si no existe, se muestra N/D.


CORRECCIONES DE ESTABILIDAD (10/12/2026)
- Se unifico el catalogo de rutas en NODOPaths (scope global por proceso/runspace).
  Esto corrige el error recurrente de PowerShell: parametro Path nulo en tareas.
- La configuracion compartida se expone como NODOSettings para las tareas.
- El monitor recibe el catalogo de rutas y el codigo nativo desde el contexto correcto.
- El guardado de la configuracion original y la recuperacion de una sesion Game Boost
  se ejecutan en segundo plano para no retrasar la apertura de la ventana.
- El launcher ejecuta la interfaz en el mismo proceso PowerShell elevado, evitando
  crear y esperar un segundo proceso.
- Se actualizo la interfaz con lienzo claro, barra lateral negra, acento vino y panel
  lateral de notas, siguiendo la referencia visual proporcionada.

NOTA DE VALIDACION:
El ZIP y el XML de WPF se validaron estructuralmente. La ejecucion final de WPF,
PowerShell 5.1 y operaciones del sistema debe probarse en Windows real.

REVISION DEL PAQUETE (10/12/2026)
- Se corrigieron los controladores de navegacion para recibir explicitamente el emisor del evento WPF.
- Se agrego la funcion de actualizacion de adaptadores que faltaba al abrir la vista Red; la consulta se ejecuta en segundo plano.
- Se retiro del paquete el historial, la configuracion original y los respaldos .reg del equipo donde se genero.
  NODO creara su propio respaldo e historial al ejecutarse por primera vez en cada equipo.
- Validacion realizada: integridad ZIP, estructura XML de XAML y referencias de controles.
- No se pudo ejecutar una prueba funcional de WPF/PowerShell 5.1 en Windows desde este entorno.
