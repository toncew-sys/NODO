# NODO Player — Web Edition

Reproductor musical web de archivos locales. Interfaz adaptable, biblioteca persistente en el navegador (IndexedDB), búsqueda, favoritos, cola, reproducción aleatoria/repetición, controles multimedia y atajos de teclado.

## Publicar con GitHub Pages

1. En GitHub abre [Settings → Pages](https://github.com/toncew-sys/NODO/settings/pages).
2. En **Build and deployment → Source**, selecciona **GitHub Actions** y guarda. Este primer permiso debe activarlo el propietario del repositorio; la conexión de GitHub usada para preparar el código no tiene permiso de administración para crear el sitio Pages.
3. Abre [Actions → Deploy NODO Player to GitHub Pages](https://github.com/toncew-sys/NODO/actions/workflows/deploy-nodo-player.yml) y pulsa **Run workflow** (rama `main`). También se desplegará automáticamente cuando cambie `docs/player/`.
4. Cuando el despliegue termine correctamente, la web estará en: https://toncew-sys.github.io/NODO/player/.

## Uso

Abre la página y pulsa **Importar música** o arrastra archivos de audio. Los archivos se guardan en IndexedDB del navegador en ese dispositivo; no se suben a GitHub ni a ningún servidor. Borrar los datos del sitio o usar otro navegador/dispositivo elimina o separa esa biblioteca local.

Formatos reproducibles dependen del navegador y del sistema (MP3, WAV, OGG, FLAC, M4A/AAC, entre otros). No hay backend, cuentas ni streaming remoto.

## Privacidad

La app procesa el audio localmente. No incorpora analítica, anuncios, trackers, cuentas ni llamadas de red de la aplicación.
