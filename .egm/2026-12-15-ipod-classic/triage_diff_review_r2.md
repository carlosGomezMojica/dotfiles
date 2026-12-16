# Triaje: revisión del diff de Codex, ronda 2

Veredicto de Codex: CAMBIOS REQUERIDOS (5 importantes). Los cinco puntos de la ronda 1 no reaparecen.

| # | Severidad | Decisión | Corrección |
|---|---|---|---|
| 1 | Importante | PROPOSE FIX | Cierto: en `addTo` la selección sobrevive por posición (`onRowsChanged`) y `addToSelected()` resuelve por posición; si otro cliente crea o borra una lista, cambia el destino. Se conserva por nombre |
| 2 | Importante | PROPOSE FIX | Cierto: tras un `12`, `confirm`, `actions` y `name` conservan el `expected` viejo, y el aviso pide reintentar. Se puede salir volviendo a la lista, así que no es indefinido, pero desde la misma pantalla no hay salida |
| 3 | Importante | PROPOSE FIX (parte) | `playIndex()` no comprueba que la lista publicada sea la de la pantalla (`hold()` sí). Se añade esa comprobación. Restringir abrir y cerrar al `viewer` se descarta: los popups llevan `grabFocus`, y con la comprobación por nombre una vista ajena ya no puede reproducir ni editar otra lista |
| 4 | Importante | PROPOSE FIX | Cierto: con `error`, las filas de `actions` quedan atenuadas y Enter no dice nada. Se avisa y se relee |
| 5 | Importante | CONTEST (en parte) | Las baterías sí están guardadas en esta carpeta (`pruebas_listas.sh`, `pruebas_eventos.sh`, `pruebas/`); no van en `diff.patch` porque no son código de la shell. `NowPlaying` y los dos temas están comprobados y solo faltaba anotarlos en el checklist. MPRIS en el panel real y la segunda vía de la tilde son pruebas del usuario |

## Correcciones para el implementador

Archivos: `MpdView.qml`, `Mpd.qml` (solo la señal) y `pruebas_eventos.sh`. Docs solo si dejan de ser ciertas.

1. **`addTo` por nombre.** La entrada guarda `selName` ("" = «Nueva lista…»), actualizado cada vez que el usuario mueve la selección, igual que `playlists`. Al recargarse las filas, la selección sigue al nombre (posición + 1 por la fila «Nueva lista…»). Si el destino desapareció, la selección vuelve a «Nueva lista…» y se avisa con `Mpd.setNotice("La lista ya no existe", true)`. Nunca debe quedar seleccionada otra lista sin que el usuario la elija.
2. **Conflicto `12`.** `finished(int id, bool ok, int code)`. En `operationDone`, si `code === 12` y la entrada que lanzó la operación sigue arriba:
   - `confirm` y `actions`: volver a la pantalla de la lista de la que salieron (`playlists` o `playlist`), para elegir de nuevo sobre el contenido actual.
   - `name` en modo `rename`: quedarse, conservar el texto y sustituir `expected` por el contenido de la siguiente lectura `ready` de esa lista; mientras no llegue, Enter avisa en lugar de lanzar la operación. La entrada `actions` de debajo tampoco puede conservar el `expected` viejo.
3. **`playIndex()` en `playlist`**: no hacer nada si `Mpd.playlist.name !== cur.name` o `state !== "ready"`.
4. **`runAction()` sin lista lista**: con `error`, aviso «No se pudo leer la lista» y nueva lectura (`Mpd.openPlaylist(e.listName)`); con `loading`, aviso «La lista aún se está leyendo». Al llegar la lectura, las filas dejan de estar atenuadas.

Casos nuevos en `pruebas_eventos.sh`, que deben fallar con el código actual:
- `addTo` con una lista elegida; se crea por fuera otra que va antes en el orden: se añade a la elegida. Lo mismo borrando la elegida: no se añade a ninguna.
- `confirm`, `removeTrack` y `rename` con la lista cambiada por fuera: conflicto, y el segundo intento desde donde queda la vista funciona; en `rename` el texto se conserva.
- `playlist` en pantalla y `Mpd.openPlaylist()` de otra lista por fuera de la vista: Enter no cambia la cola.
- Lectura fallida de una lista (`FAIL_SUB` del shim) con `actions` abierta: aviso, y tras quitar el fallo el reintento funciona.
