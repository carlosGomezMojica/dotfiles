# Triaje: revisión de diseño de Codex, ronda 1

Veredicto de Codex: CAMBIOS REQUERIDOS (2 bloqueantes, 7 importantes, 5 menores). Los 14 se comprobaron en el código o en un MPD aislado.

| # | Severidad | Decisión | Corrección en el diseño |
|---|---|---|---|
| 1 | Bloqueante | PROPOSE FIX | Dentro de una lista, las acciones sobre una canción son «Quitar canción» y «Quitar álbum (N)». El álbum se toma de la biblioteca; N incluye repetidas e intercaladas. Las ausentes no tienen álbum conocido: se quitan de una en una |
| 2 | Importante | PROPOSE FIX | Cada lectura lleva nombre y generación; una respuesta que no corresponde a la última petición se descarta, como `Diary.readFinished` |
| 3 | Menor | PROPOSE FIX | El gesto abre `addTo` directamente desde álbumes, canciones y reproducción. `actions` queda para listas y sus canciones |
| 4 | Menor | PROPOSE FIX | `Levels.nudgeVolume(0.02 * delta)` (existe, `Levels.qml:39`) |
| 5 | Bloqueante | PROPOSE FIX | Sustituir la cola sin vaciarla antes (ver pruebas). Si todas las canciones faltan, no se toca la cola. `playing` se abre solo si la orden termina bien |
| 6 | Importante | PROPOSE FIX | El aviso vive en `Mpd` y se conserva hasta que una vista activa lo muestre; los 3 s cuentan desde entonces |
| 7 | Importante | PROPOSE FIX | Tras un fallo al añadir se compara el número de canciones antes y después: nada, parte o todo; si no se puede leer, «No se sabe si se guardó». Sin reintentos automáticos |
| 8 | Importante | PROPOSE FIX | Borrar, quitar y renombrar envían la lista de archivos que el usuario vio; si la actual no es idéntica, no se toca nada y se relee |
| 9 | Menor | PROPOSE FIX | Al superar 8° en cualquier momento el gesto deja de ser clic, aunque vuelva al inicio. La referencia angular se reinicia al volver del centro al anillo |
| 10 | Importante | PROPOSE FIX | Cargar las listas al conectar y reconectar; recalcular `missing` al publicar la biblioteca; estados cargando, error y vacía por separado |
| 11 | Importante | PROPOSE FIX | Escribir en el diseño los enlaces que se conservan: `Mpd.watching` y `TimeBar` con `elapsed`, `duration` y `seek` |
| 12 | Importante | PROPOSE FIX | Carátula de 100 px y reflejo de 30: 134 de flujo + 6 + 38 de texto = 178, lo disponible. La cuenta de Codex es exacta: con 112 px solo quedan 14 |
| 13 | Menor | PROPOSE FIX | Corregir la lista de consumidores: `MediaCard` usa `active` y `handleKey`; `NowPlaying` usa `active`, `current`, `currentCover`, `playing`, `prev`, `toggle` y `next` |
| 14 | Menor | PROPOSE FIX (en el checklist) | Contratos de `CoverFlow` e `IpodList` y validación por entrega van en el checklist. Prueba de foco por el camino real: «Árbol» se guarda una sola vez y con tilde |

## Pruebas en MPD aislado

- `--` funciona en `addplaylist`, `playlist`, `renplaylist`, `delplaylist` y `rm`. Riesgo del §10 cerrado.
- `delplaylist` borra las posiciones en el orden recibido y se desplazan: `1 2` quitó la 1 y la 3. **Hay que pasarlas de mayor a menor.** No acepta rangos.
- Cola (hallazgo 5): añadir al final, `play <viejas + N>` y borrar las viejas dejó la cola nueva sonando en la canción pedida. Con un archivo inexistente, `add` falló y lo anterior siguió sonando; al borrar lo añadido, la cola quedó como estaba.
- Con ello se corrige también `playAlbum`, que hoy vacía la cola antes de saber si puede añadir (`Mpd.qml:53-57`).

## Contradichos

Ninguno.
