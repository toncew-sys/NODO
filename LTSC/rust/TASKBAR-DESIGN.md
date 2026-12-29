# NODO Taskbar — diseño visual y alcance inicial

## Identidad visual

La barra de tareas de NODO OS LTSC utilizará una identidad oscura, monocromática y minimalista.

- Logotipo NODO: símbolo geométrico «N» en negro/grafito y gris carbón, sin colores brillantes ni degradados llamativos.
- Iconografía: monocromática, geométrica, trazos limpios y consistentes; evitar emojis como iconos de interfaz.
- Composición: barra inferior con los accesos principales centrados.
- Superficies: carbón casi negro, contraste suficiente, bordes discretos y estados de interacción sobrios.
- Tipografía: sistema, legible y con jerarquía clara.
- Reloj y bandeja: alineados en el extremo derecho; iconos simples y estados accesibles.
- Inicio: el botón de NODO usa el símbolo aprobado, sin texto redundante cuando el espacio sea limitado.

## Comportamiento de la primera versión

1. Mostrar una barra inferior dentro de una ventana normal de aplicación (prototipo; no reemplaza Explorer).
2. Abrir/cerrar el menú Inicio.
3. Lanzar accesos a aplicaciones existentes en el prototipo.
4. Mostrar fecha y hora local.
5. Mantener controles accesibles por teclado y etiquetas para lectores de pantalla.
6. Adaptarse a DPI y tamaños de pantalla habituales.
7. No ocultar ni reemplazar la barra de Windows en esta fase.

## Límites de seguridad y estabilidad

- No cambiar el shell de Windows ni modificar el registro para iniciar como shell.
- No inyectar código, interceptar APIs privadas ni desactivar funciones de seguridad.
- No elevar privilegios para dibujar la interfaz.
- Mantener Explorer y la barra originales disponibles como recuperación.
- Medir consumo en reposo antes de optimizar; no afirmar mejoras sin mediciones.

## Criterios de aceptación

- Compila en Windows x64 con el target MSVC.
- La barra y el menú Inicio se pueden abrir/cerrar repetidamente sin bloquear la aplicación.
- El diseño no depende de emojis para los iconos.
- Contraste, foco, navegación por teclado y escalado DPI son comprobables.
- Se documentan los límites del prototipo y no se presenta como reemplazo completo de la shell.

## Estado

Especificación de diseño y alcance. No implica que las funciones descritas ya estén implementadas ni verificadas.
