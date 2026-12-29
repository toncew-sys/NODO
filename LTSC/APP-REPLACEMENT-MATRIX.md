# Matriz de aplicaciones — NODO OS LTSC

Objetivo: sustituir progresivamente las aplicaciones de experiencia de usuario que NODO pueda mantener de forma segura por aplicaciones nativas en Rust.

## Componentes NODO

| Componente | Sustitución prevista | Estado del código |
|---|---|---|
| NODO Shell / escritorio | Experiencia de escritorio propia | Prototipo egui |
| NODO Taskbar | Barra inferior y accesos | Prototipo integrado en Shell |
| NODO Start | Menú Inicio y búsqueda de apps | Prototipo integrado en Shell |
| NODO Explorer | Explorador de archivos | Navegación básica de carpetas |
| NODO Settings | Configuración propia | Preferencias de interfaz locales |
| NODO Control Center | Ajustes rápidos | Controles visuales; integración pendiente |
| NODO Notepad | Editor de texto | Edición local en memoria; guardar pendiente |
| NODO Calculator | Calculadora | Operaciones básicas |
| NODO Task Manager | Administrador de tareas | Consulta de lista de procesos; sin finalizar tareas |
| NODO Notifications | Centro de notificaciones | Vista inicial |

## Aplicaciones y funciones que requieren evaluación

- Fotos, visor PDF, capturas, grabadora y reproductor multimedia.
- Herramienta de compresión y gestor de descargas.
- Búsqueda, portapapeles, selector de emojis y accesibilidad.
- Instalador/centro de software de NODO.

Cada aplicación se añadirá como proyecto Rust separado o módulo independiente según su complejidad, con pruebas y criterios de aceptación propios.

## No reemplazar ni retirar

No se intentará reescribir ni eliminar el kernel NT, Winlogon, servicios de sesión, pila de red, pila de audio, controladores, Windows Update, Microsoft Defender, Firewall, componentes de activación, APIs de compatibilidad o componentes de accesibilidad de Windows.

Tampoco se redistribuirán componentes propietarios de Microsoft como si fueran código NODO. Las aplicaciones de Microsoft que no tengan sustituto viable seguirán disponibles como opción de compatibilidad.

## Regla para retirar una aplicación original

Solo podrá ocultarse o deshabilitarse una aplicación original después de que:
1. El reemplazo NODO esté implementado en Rust.
2. Se hayan probado apertura, archivos, accesibilidad, escalado DPI e idioma.
3. Exista una ruta de reversión documentada.
4. La retirada no afecte dependencias ni actualizaciones de Windows.

Hasta entonces, los originales permanecen disponibles.
