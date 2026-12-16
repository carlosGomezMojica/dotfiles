# Triaje: revisión de diseño de Codex, ronda 2

Veredicto de Codex: CAMBIOS REQUERIDOS (2 bloqueantes, 8 importantes, 2 menores). Comprobados en el código y en un MPD aislado.

| # | Severidad | Decisión | Corrección |
|---|---|---|---|
| 1 | Bloqueante | PROPOSE FIX | `mpc play V + índice + 1`: los índices de la vista empiezan en 0 y los de mpc en 1. Con el índice ya recalculado sin las ausentes |
| 2 | Importante | PROPOSE FIX | Un solo consumidor: manda la última vista que se activó. La lista abierta se descarta al ocultar la vista; al mostrarse, la pila empieza de nuevo (se quita la frase contradictoria «vuelve a pedir la suya») |
| 3 | Menor | PROPOSE FIX (parte) | Se cierran las interfaces en el diseño (ver 10). Los umbrales de la rueda se quedan: son comportamiento |
| 4 | Bloqueante | PROPOSE FIX | Antes de borrar lo viejo (o de deshacer), comparar los `%id%` de la cola con los leídos al empezar; si no coinciden, no se borra nada y se avisa. El plazo va en cada orden `mpc` y no en el conjunto, para que la recuperación pueda ejecutarse |
| 5 | Importante | CONTEST | Ver abajo |
| 6 | Importante | PROPOSE FIX | Comparar la secuencia: antes + archivos = todo; antes + principio de archivos = parte; igual que antes = nada; otra cosa = «No se sabe si se guardó» |
| 7 | Menor | PROPOSE FIX | Documentar que dos listas con igual nombre y contenido se consideran la misma |
| 8 | Importante | PROPOSE FIX | Conservar `canSeek: true` (`MpdView.qml:439`; en `TimeBar` es `false` por defecto) |
| 9 | Importante | PROPOSE FIX | Estado de la biblioteca: cargando, lista o error. Solo se publica si `mpc listall` termina bien (hoy no se mira, `Mpd.qml:70-73`). Sin biblioteca válida no se marca nada como ausente ni se reproduce una lista |
| 10 | Importante | PROPOSE FIX | Definir propiedades y señales de `CoverFlow` e `IpodList`. El cuerpo del iPod es el único dueño de la rueda del ratón y el touchpad |
| 11 | Importante | PROPOSE FIX | Cada operación devuelve un id; la vista solo cambia de pantalla si el resultado es el de la operación que inició y la entrada sigue arriba. Si no, solo queda el aviso |
| 12 | Importante | PROPOSE FIX | Las escrituras de prueba van en una instancia aparte de Quickshell con su IPC y `MPD_HOST`/`MPD_PORT` de prueba, comprobados antes de escribir. La prueba de «Árbol» con `SUPER + M` la hace el usuario en su MPD |

## Discutido

**5. Confirmar que la canción se decodifica antes de borrar la cola anterior.** Con un archivo corrupto, MPD aceptó `play`, se lo saltó y siguió con la siguiente canción del álbum (probado). Es el comportamiento actual y el esperado de un reproductor. La garantía del diseño es otra: no perder la cola si MPD rechaza la carga o la orden. Confirmar la decodificación obligaría a esperar y sondear en cada reproducción. Se documenta como límite.

## Pruebas en MPD aislado

- Primera y última canción, con cola vacía y ocupada: suena la elegida y solo queda la cola nueva.
- Otro cliente mueve e inserta canciones entre la reproducción y el borrado: los `%id%` no coinciden, no se borra nada y la canción elegida sigue sonando.
