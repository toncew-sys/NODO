# NODO Player — Web Edition

Reproductor musical web de archivos locales. Interfaz adaptable, biblioteca persistente en el navegador (IndexedDB), búsqueda, favoritos, cola, reproducción aleatoria/repetición, controles multimedia y atajos de teclado.

## Publicar con GitHub Pages

1. Integra la carpeta `docs/player` en la rama principal.
2. En GitHub abre **Settings → Pages**.
3. En **Build and deployment**, selecciona **Deploy from a branch**.
4. Elige la rama `main` y la carpeta `/docs`, y guarda.
5. La web quedará disponible en: https://toncew-sys.github.io/NODO/player/

## Uso

Abre la página y pulsa **Importar música** o arrastra archivos de audio. Los archivos se guardan en IndexedDB del navegador en ese dispositivo; no se suben a GitHub ni a ningún servidor. Borrar los datos del sitio o usar otro navegador/dispositivo elimina o separa esa biblioteca local.

Formatos reproducibles dependen del navegador y del sistema (MP3, WAV, OGG, FLAC, M4A/AAC, entre otros). No hay backend, cuentas ni streaming remoto.

## Privacidad

La app procesa el audio localmente. No incorpora analítica, anuncios, trackers, cuentas ni llamadas de red de la aplicación.
