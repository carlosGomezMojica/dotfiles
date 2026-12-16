# EGM Lite Checklist: vista iPod Classic en el reproductor MPD

Especificación: [design_draft.md](design_draft.md) (aprobado). Requisitos: [requisitos.md](requisitos.md). Cada tarea remite a su sección (§); ante una duda manda el diseño. Rutas QML relativas a `quickshell/.config/quickshell/`.

`$SCRATCH` = `/tmp/claude-1000/-home-withclay-dotfiles/e9bb8730-97d6-51f6-bcdc-51d01a8ecec1/scratchpad`.

Revisión del plan: [codex_plan_review.md](codex_plan_review.md), triaje [triage_plan_review.md](triage_plan_review.md) (aplicado). `exec` del usuario: 2026-12-15.

Estados: `[ ]` pendiente, `[x]` hecho y comprobado, `[⚠️ UNVERIFIED]` contrato externo sin comprobar.

## Línea base

- Rama `main`, HEAD `56b5ba723233b7cfee54f5728657292330f806e5`.
- Cambios ajenos sin commit, que no se tocan: `CLAUDE.md`, `README.md`, `aur.txt`, `CalendarCard.qml`, `CalendarPanel.qml`, `ClockBar.qml`, `DayNotes.qml`, `Diary.qml`, `scripts/diario.py`, `system/`, `theme/.config/theme/wallpaper`, `zsh/`, `scripts/.local/bin/{codex,ww}` y sus carpetas `.egm/`.
- `quickshell/CLAUDE.md` y `COMANDOS.md` ya tienen cambios ajenos, guardados en [base_docs.patch](base_docs.patch): esta tarea solo añade encima.
- Los archivos están enlazados en vivo y Quickshell recarga al guardar. Lo nuevo se crea antes de enlazarlo, y cada entrega deja el reproductor funcionando.

## Reglas de prueba

- **Nunca** ejecutar órdenes de `mpc` que escriban contra el MPD del usuario (puerto 6600). Todo contra un MPD propio en `$SCRATCH/mpd-prueba` (puerto 6699, `audio_output` de tipo `null`, música sintética de `ffmpeg`), con `MPD_HOST=127.0.0.1 MPD_PORT=6699` exportados. El script de pruebas aborta si `mpc -f %file% listall` no devuelve la música sintética.
- Al terminar, parar solo ese MPD y esa instancia de Quickshell, por su PID.

## Entrega 1: datos

- [x] Crear `scripts/mpd-listas.sh` (ejecutable, `#!/usr/bin/env bash`, comentarios en español), §6 Reproducir y Escritura. Cada `mpc` va con `timeout 5`; los nombres como argumentos tras `--`; los archivos por la entrada estándar, uno por línea.

  | Orden | Entrada estándar |
  |---|---|
  | `reproducir <índice desde 0>` | archivos |
  | `crear <nombre>` / `anadir <nombre>` | archivos que se añaden |
  | `renombrar <nombre> <nuevo>` / `borrar <nombre>` | contenido esperado |
  | `quitar <nombre> <pos>…` (desde 1; el script las ordena de mayor a menor) | contenido esperado |

  Códigos de salida: `0` bien; `2` argumentos o nombre no válidos; `3` MPD no responde; `10` ya existe; `11` no existe; `12` la lista cambió; `13` añadido en parte (imprime `X Y`); `14` no se añadió nada; `15` resultado desconocido; `16` suena lo nuevo pero la cola vieja no se borró; `17` no se pudo reproducir y la cola quedó como estaba; `18` no se pudo reproducir ni deshacer.
  - `reproducir` sin archivos o con índice fuera de rango: `2`, sin tocar la cola. Sigue los cinco pasos del §6, comparando la cola entera.
  - `16`: la cola vieja no se borró; `18`: otro cliente tocó la cola o no se pudo deshacer.
  - `crear` y `renombrar` comprueban antes el destino con `mpc lsplaylists` y comparación exacta de línea.
- [x] `Mpd.qml`, lectura (§6 Lectura):
  - `libraryState`; `library` publica solo cuando han llegado `exited` (código 0) y el fin del texto, que son señales separadas (patrón `Runner`, `Diary.qml`). Un fallo conserva `albums`.
  - Índice `byFile` (archivo → clave de álbum y datos) construido en `parseLibrary`.
  - `playlists`, `playlistsState`, `playlist` (`{ name, state, tracks }`), `openPlaylist(name)`, `closePlaylist()`; lectura con nombre y generación. `readPlaylist(name)` sirve también para abrir `actions` sobre una lista.
  - `stored_playlist` en `idleloop` (`Mpd.qml:178`) con `Timer` de 150 ms; carga al conectar y reconectar en `status.onExited`. `idle.onExited` marca la desconexión para que la reconexión relea todo aunque `available` siga en verdadero.
  - `viewer`, `attachViewer(item)` y `detachViewer(item)`: quien se desengancha sin ser `viewer` no cambia nada. `watching` y `closePlaylist()` dependen de ello.
  - Al publicar la biblioteca se recalcula `missing` de la lista abierta.
- [x] `Mpd.qml`, acciones: un `Process` hacia `Quickshell.shellDir + "/scripts/mpd-listas.sh"` con `stdinEnabled`, `write()` y cierre de la entrada al terminar de escribir. Funciones `playAlbum(album, index)` (firma actual), `playPlaylist(index)`, `createPlaylist(name, files)`, `addToPlaylist(name, files)`, `renamePlaylist(name, newName, expected)`, `removePlaylist(name, expected)`, `removeTracks(name, positions, expected)`. Devuelven un id, o `-1` si hay otra operación en curso o el nombre no es válido, con aviso. Señal `finished(id, ok)`; `busy`; `notice` (`{ text, error }`) y `clearNotice()`, con un texto en español por código de salida. Plazo de seguridad de 30 s (§6 Escritura), fin único, y resultado leído tras `exited` y el fin de `stdout`.
- [x] `MpdView.qml` no cambia en esta entrega: `playAlbum` conserva su firma y `watching` sigue siendo escribible por su `Binding` hasta la entrega 3.
- [x] Comprobar: `shellcheck`; batería del script en el MPD aislado con todos los casos del §8 y además: primera y última canción con cola vacía, ocupada y con ausentes antes de la elegida; otro cliente añade o mueve canciones antes de `add`, después de `add` y después de `play`, con cola vacía y ocupada; fallo a medias con y sin otro cliente; `quitar` con posiciones `1 2` en cualquier orden; MPD parado antes y durante la orden. En una instancia aislada de Quickshell: script inexistente y otra operación después (`busy` se libera), reinicio de MPD en menos de 5 s con una lista abierta, y `attachViewer(B)` seguido de `detachViewer(A)`.

## Entrega 2: componentes nuevos (sin enlazar)

- [x] `IpodWheel.qml`, §5 Rueda: señales `step(int delta)`, `menu()`, `previous()`, `next()`, `playPause()`, `center()`, `centerHeld()`. Símbolos Nerd Font con `CenteredText`.
- [x] `CoverFlow.qml`, §3 Interfaces: mover el `PathView` de `MpdView.qml:145-283` (sin su `WheelHandler`) con `coverSize: 100` y `reflection: 30`, más álbum y artista. Alto total 178.
- [x] `IpodList.qml`, §3 Interfaces: filas de 24 px, selección en `Theme.accent`, `positionViewAtIndex` al mover.
- [x] Comprobar: instancia aislada en `$SCRATCH/qs-prueba` con enlaces a los QML necesarios y a `scripts/`, `HOME=$SCRATCH/home` (con `.config/theme` enlazado y `Música` sintética, para no escribir en `~/.cache/mpd-covers`) y el MPD aislado. Carga sin errores ni avisos. Captura con `grabToImage` para el director.

## Entrega 3: el iPod, sin edición de listas

- [x] `MpdView.qml`: reescribir según §3, §4 y §5 con las pantallas `menu`, `albums`, `tracks`, `playlists`, `playlist` y `playing`. Conserva `active` y `handleKey(event)`.
  - Enlaces que se mantienen: `Mpd.watching` mientras `active`, con `attachViewer`/`detachViewer` en lugar del `Binding`; `TimeBar` con `position`, `length`, `canSeek: true` y `onSeek`.
  - `WheelHandler` único en el cuerpo, con la acumulación de `MpdView.qml:181-196`.
  - Al activarse, pila nueva y `forceActiveFocus()`; al ocultarse, pila descartada y `Mpd.detachViewer()`.
  - En `playing`, `step` llama a `Levels.nudgeVolume(0.02 * delta)`.
  - Cambio a `playing` solo con `finished(id, true)` de la operación propia.
  - Aviso `Mpd.notice` sobre la pantalla, 3 s desde que se ve.
- [x] `MediaCard.qml:26`: `implicitWidth` de 320 a 360, y el comentario de cabecera.
- [x] Comprobar en la instancia aislada, con un `IpcHandler` de prueba que llame a `handleKey` y tome capturas: recorrido completo por teclado, estados vacíos, biblioteca con error, progreso del tiempo y que `Mpd.watching` pase a falso al ocultar. No girar la rueda en `playing` desde las pruebas: cambia el volumen real.

## Entrega 4: edición de listas

- [x] `MpdView.qml`: pantallas `actions`, `addTo`, `name` y `confirm`, §4 y §5.
  - Objetivos y contenido esperado copiados en la entrada. «Quitar álbum (N)» solo con N > 1, usando `Mpd.byFile`.
  - Accesos: `centerHeld`, clic derecho (`held`) y tecla `A`.
  - `name`: `TextInput` con `forceActiveFocus()`, `maximumLength: 60`; `handleKey` de reserva con `event.text`, Retroceso, `Enter` y `Esc`. El foco vuelve a `MpdView` al salir. Ante un error conserva el texto.
  - `confirm`: Cancelar seleccionado por defecto.
- [x] Comprobar en la instancia aislada: crear, añadir canción y álbum, renombrar, quitar canción, quitar álbum y borrar, verificando cada resultado con `mpc` en el MPD aislado; nombre repetido; lista cambiada por fuera con `confirm` abierto; cerrar la vista durante una escritura y ver el aviso al volver.

## Entrega 5: documentación

- [x] `quickshell/CLAUDE.md`: entradas del reproductor MPD, del singleton `Mpd.qml` y de las piezas compartidas, con los componentes nuevos, `mpd-listas.sh` y por qué no se usa `mpc load` ni `clear`.
- [x] `COMANDOS.md`: sustituir las tres filas «Reproductor MPD» de «Teclas dentro de los paneles» por las del §5 (menú y listas, cover flow, reproduciendo, acciones y nombre).

## Validación final (Opus, `validar-cambios`)

- [x] Registro del Quickshell en vivo sin errores ni avisos nuevos; `qs ipc call indicators music` abre y cierra el panel (repetir tras cada ronda de correcciones).
- [x] El iPod en dos temas, gruvbox-light y kanagawa (instancia aislada, con `QS_THEME_DIR`; en `offscreen` no se pintan las carátulas, que sí se vieron en el panel real).
- [ ] Pestaña MPRIS con el ancho nuevo (la mira el usuario).
- [x] `NowPlaying` cargado suelto, sin bloquear la sesión.
- [x] Sin colores hex en los archivos tocados; `git status` sin archivos fuera de este checklist.
- [x] Las pruebas no tocaron el MPD del usuario (después el usuario creó y reprodujo su lista «árbol»).
- [x] Nombre con tilde escrito por el usuario en el panel real: «árbol» guardada una sola vez. Falta saber por qué vía abrió el panel y probar la otra.

## Correcciones de la ronda 2 del diff

- [x] Las cuatro de `triage_diff_review_r2.md`, con sus casos en `pruebas_eventos.sh` (30 fallos con el código del commit `2a5ce65`; después 175 y 165 pasan, 0 fallan).

El `diff.patch` de las rondas 3 y 4 contiene solo lo posterior al commit `2a5ce65` (lo anterior ya se revisó en las rondas 1 y 2). Las baterías están en esta carpeta, no en el diff. Las pruebas manuales que faltan son del usuario y no bloquean la revisión.

## Correcciones de la ronda 3 del diff

- [x] La de `triage_diff_review_r3.md`, con sus dos casos (185 y 165 pasan, 0 fallan).

## Pruebas del usuario

Giro de la rueda y pulsación larga con el ratón; dos dedos en el touchpad; clic derecho; saltar en la barra de tiempo; `[⚠️ UNVERIFIED]` crear la lista «Árbol» abriendo con `SUPER + M` y, tras borrarla, abriendo con un clic: se guarda una sola vez y con tilde. Si la tilde no se escribe, la entrega 4 no se da por terminada y se decide con el usuario.
