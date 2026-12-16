# Requisitos: vista iPod Classic en el reproductor MPD (Cover Flow y listas)

Ruta EGM: **Completa** (componentes nuevos de Quickshell, escribe listas en MPD, decisiones de diseño abiertas).
Línea base: `56b5ba723233b7cfee54f5728657292330f806e5`, con cambios ajenos sin commit (calendario y `ww update`; ver "Cambios ajenos").

## Qué se quiere

Que la pestaña MPD del panel multimedia sea un iPod Classic: cuerpo, pantalla y rueda clicable. El menú principal tiene, por ahora, solo dos opciones: **Cover Flow** y **Listas de reproducción**.

## Decidido por el usuario

- **Aspecto**: iPod completo. Pantalla arriba y rueda abajo con MENU, anterior, siguiente, play/pausa y botón central. Colores del tema activo.
- **Ubicación**: en la pestaña MPD actual (sustituye su vista). Se abre como hoy, con `SUPER + M`. MPRIS, volumen y brillo se conservan.
- **Listas**: ver, reproducir, crear, renombrar y borrar listas; añadir y quitar canciones y álbumes desde el reproductor. Sin reordenar.
- **Al abrir**: si hay algo sonando o en pausa, la pantalla de reproducción; si no, el menú.

## Manejo (propuesto por Opus, confirmado por el usuario el 2026-12-15)

1. **Rueda**: clic en las cinco zonas, y arrastrar en círculo sobre el anillo para moverse por menús y carátulas. La rueda del ratón y dos dedos hacen lo mismo encima de cualquier parte del iPod.
2. **Añadir a una lista**: mantener pulsado el botón central (o clic derecho, o la tecla `A`) sobre un álbum o una canción abre "Añadir a…", con las listas existentes y "Nueva lista…".
3. **Editar una lista**: el mismo gesto sobre una lista ofrece Renombrar y Borrar; sobre una canción de la lista, Quitar. Borrar una lista pide confirmación.
4. **Teclado** (Dvorak, como hoy): flechas o `Ctrl+H/S/N/T` mueven, `Enter` es el botón central, `Esc` es MENU (atrás), `Espacio` pausa en cualquier pantalla salvo al escribir un nombre.
5. **Reproducir una lista** reemplaza la cola de MPD, como ya hace reproducir un álbum.

## Estado actual (verificado)

- `quickshell/.config/quickshell/MpdView.qml`: vistas `albums` (cover flow `PathView`, carátulas de 112 px), `tracks` y `playing`; teclas en `handleKey()`; `reset()` ya elige entre reproducción y álbumes al mostrarse.
- `Mpd.qml`: biblioteca, carátulas, estado y `playAlbum()` con `mpc`. Nada de listas. `idleloop` escucha `player playlist database`; falta `stored_playlist`.
- `MediaCard.qml`: pestañas MPRIS / MPD, ancho 320; `MpdView` solo se usa aquí. `handleKey` solo reenvía a la pestaña MPD.
- `IndicatorBar.qml`: abre `MediaPanel` y le reenvía las teclas que llegan a la cápsula.
- `Mpd` también lo usa `NowPlaying.qml` (bloqueo): no cambiar el significado de sus propiedades actuales.
- `PlayerControls`, `TimeBar`, `ReflectedCover` y `CoverArt` se comparten con MPRIS, bloqueo o notificaciones: no cambiar su aspecto por defecto.
- Entrada de texto dentro de un popup: precedente en `NetworkCard.qml` y `DayNotes.qml`.
- MPD real: 247 álbumes, 2907 canciones, 0 listas (`~/.local/share/mpd/playlists` vacío). Pantalla 1920x1080, escala 1.

## mpc 0.35 (probado en un MPD aislado, no en el del usuario)

- `addplaylist <lista> <uri>...` crea la lista si no existe y admite varios archivos y nombres con espacios y ñ.
- `mpc -f <formato> playlist <lista>` respeta el formato (mismos campos que la biblioteca).
- `delplaylist <lista> <posición>` cuenta desde 1. `renplaylist`, `load` y `rm` funcionan; borrar la lista no para lo que suena.
- `mpc idleloop stored_playlist` avisa al añadir, quitar, renombrar y borrar; puede repetir el aviso.

## Riesgos para el diseño

- **Quitar por posición**: si la lista cambió por fuera desde que se leyó, se quitaría otra canción. Hay que comprobar antes el archivo en esa posición.
- **Nombres de lista**: vacíos, duplicados, con `/` o que empiecen por `-` (mpc podría leerlos como opción). Sin probar.
- **Teclas**: si llegan a la cápsula y no al popup, escribir un nombre no funcionaría. Hay que comprobarlo en vivo.
- **Escrituras**: hoy las acciones usan `execDetached`, que no informa de fallos. Crear, renombrar y borrar deben mostrar el error.
- **Alto del panel**: pantalla, rueda, pestañas, volumen y brillo deben caber en 1080 px.
- **Canciones que ya no existen** en la biblioteca pero siguen en una lista.

## Archivos previstos

- `quickshell/.config/quickshell/`: `Mpd.qml`, `MpdView.qml`, `MediaCard.qml` y componentes nuevos (rueda, menú/lista).
- Documentación: `quickshell/CLAUDE.md` y `COMANDOS.md`.

## Cambios ajenos que no se deben mezclar

`quickshell/CLAUDE.md` y `COMANDOS.md` ya tienen cambios sin commit del calendario y de `ww`. Conviene hacer commit de esos trabajos antes de implementar este, o separar los cambios al hacer commit.

## Fuera de alcance

- Más opciones de menú (artistas, canciones, búsqueda, ajustes, aleatorio).
- Reordenar canciones dentro de una lista.
- Vista iPod para MPRIS o la pantalla de bloqueo.

## Pendientes

- [ ] Actualizar el Cover Flow al agregar carpetas con música (pedido por el usuario el 2026-12-16). Punto de partida, sin investigar todavía: `mpd.conf` ya tiene `auto_update "yes"` y `Mpd.qml` relee la biblioteca con el evento `database` de `mpc idleloop`; hay que reproducir el fallo y ver cuál de los dos pasos no ocurre (o si lo que no se refresca son las carátulas, `coverScan`).
