# Triaje: revisión del diff de Codex, ronda 3

Veredicto de Codex: CAMBIOS REQUERIDOS (2 importantes), sobre lo posterior al commit `2a5ce65`.

| # | Severidad | Decisión | Motivo |
|---|---|---|---|
| 1 | Importante | PROPOSE FIX | Cierto: `parseLibrary()` republica `playlist` en `ready` con las pistas viejas y `fillExpected()` lo toma por la lectura nueva. El script sigue rechazando la operación: no se pierde nada, pero el reintento falla |
| 2 | Importante | PROPOSE FIX | Cierto: `readPlaylist()` con el mismo nombre no cambia el estado, así que `A` inmediata copia el contenido viejo. Misma consecuencia |

## Corrección (una para los dos)

- `Mpd.qml`: función `refreshPlaylist(name)`: publica `{ name, state: "loading", tracks: [] }` y llama a `readPlaylist(name)`. Con `loading`, `parseLibrary()` no republica nada, y una lectura ya en marcha se repite por `trackPending`.
- `MpdView.qml`, `conflict()`: usarla en `remove` y en `rename` en lugar de `Mpd.openPlaylist()`.
- Con eso `awaitFresh` sobra: quitarlo. `expected === null` más lista `ready` con ese nombre basta para rellenar.
- La selección de `playlist` debe sobrevivir a la carga (`onRowsChanged` ya no actúa sin lista lista).

Casos nuevos en `pruebas_eventos.sh`, que deben fallar con el código actual:
- `rename` con conflicto, lectura de pistas retrasada (`RETRASO_SUB`) y `Mpd.reloadLibrary()` en medio: `expected` sigue en `null` hasta la lectura nueva, y el segundo intento renombra.
- `removeTrack` con conflicto y lectura retrasada: `A` inmediata no abre `actions`; al llegar la lectura la selección se conserva y el segundo intento quita la canción.
