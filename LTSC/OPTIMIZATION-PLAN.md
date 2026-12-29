# Optimización segura y medible — NODO OS LTSC

La meta es reducir consumo y latencia sin romper seguridad, actualizaciones, compatibilidad ni estabilidad.

## Método

1. Medir Windows LTSC limpio en una VM de referencia.
2. Medir la misma VM con la capa NODO instalada.
3. Comparar en condiciones idénticas y guardar resultados.
4. Aplicar únicamente cambios reversibles, documentados y con beneficio repetible.
5. Repetir pruebas tras cada cambio.

## Métricas

- RAM usada tras 5 y 15 minutos en reposo.
- Número de procesos y servicios, identificando cuáles son de Microsoft y NODO.
- Tiempo desde inicio de sesión hasta escritorio utilizable.
- Uso de CPU en reposo.
- Espacio ocupado por el sistema y aplicaciones NODO.
- Tiempo de apertura de Explorer, Configuración y aplicaciones comunes.
- Estabilidad: eventos críticos, cierres inesperados y errores de actualización.

## Reglas de seguridad

- No desactivar Defender, Firewall, Windows Update, UAC ni mitigaciones de seguridad.
- No eliminar servicios por listas genéricas de Internet.
- No deshabilitar tareas programadas sin conocer su función y dependencias.
- No usar scripts de debloat agresivos.
- No aplicar overclock, limpiadores de registro ni optimizadores de memoria falsos.
- Mantener punto de restauración/imagen de VM y registro de cada modificación.
- Los cambios de servicios o inicio deberán ser reversibles y opt-in.

## Estado

Todavía no hay cifras de rendimiento verificadas. No se afirmará que NODO consume menos RAM o inicia más rápido hasta comparar mediciones reales.
