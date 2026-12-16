# Triaje: revisión del plan de Codex, ronda 1

Veredicto de Codex: CAMBIOS REQUERIDOS (1 bloqueante, 3 importantes, 1 menor). Los cinco se aceptan.

| # | Severidad | Decisión | Corrección |
|---|---|---|---|
| 1 | Bloqueante | PROPOSE FIX | Comprobar la cola entera y no solo las V primeras. Tras `add` debe ser exactamente la cola vieja (mismos ids) + los archivos pedidos (o un principio de ellos, si falló). Antes de borrar o deshacer debe seguir idéntica, ids incluidos. Ante cualquier diferencia no se reproduce ni se borra nada, y se avisa |
| 2 | Importante | PROPOSE FIX | Plazo global de seguridad en `Mpd.qml` (30 s, mayor que la suma habitual de los `timeout 5`) que cubre un script que no arranca: termina una sola vez, avisa «No se sabe si se guardó» y libera `busy`. Los resultados se leen cuando han llegado `exited` y el fin de `stdout` (patrón `Runner`, `Diary.qml:42-45`). Prueba: script inexistente y otra operación después |
| 3 | Importante | PROPOSE FIX | Al terminar `idle` se marca la desconexión; al recuperar la escucha se releen biblioteca, nombres y lista abierta, aunque `available` no haya llegado a cambiar. Confirmado en `Mpd.qml:165-192`: con un reinicio de menos de 5 s hoy no se recarga la biblioteca. Prueba: reinicio rápido |
| 4 | Importante | PROPOSE FIX | `Mpd.viewer`: la última vista activada. `closePlaylist()` y `watching` solo los cambia quien figura ahí. Sustituye al `Binding` de `MpdView.qml:87-91`, que con dos monitores ya tenía este problema. Prueba: activar B y desactivar A después |
| 5 | Menor | PROPOSE FIX | Marcar la escritura con tildes como `[⚠️ UNVERIFIED]` y condición de cierre de la entrega 4 |

## Pruebas del hallazgo 1 en MPD aislado

Con la comprobación completa, ocho casos: cola vacía y ocupada; otro cliente añade antes de `add`, después de `add` y después de `play`; fallo a medias con y sin otro cliente. En ninguno se perdió una canción ajena ni de la cola anterior. Si otro cliente interviene, la cola queda con canciones de más y se avisa.
