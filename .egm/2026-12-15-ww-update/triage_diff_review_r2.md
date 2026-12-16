# Triaje de la revisión del diff, ronda 2

Origen: [codex_diff_review_r2.md](codex_diff_review_r2.md). Sin bloqueantes.

| # | Decisión | Motivo y corrección |
|---|---|---|
| 1 | PROPOSE FIX | Cierto: la espera de la contraseña es larga. Tras el snapshot, comprobar que rama, HEAD y operaciones a medias siguen igual. |
| 2 | PROPOSE FIX | Reproducido: con `status.showUntrackedFiles=no` no se ven los archivos nuevos y se omitiría la copia. Este equipo no tiene esa opción. Usar `--untracked-files=all`. |
| 3 | CONTEST | `update-index --refresh` solo renueva fechas y tamaños en caché; un `git status` normal hace lo mismo (comprobado). No cambia archivos, contenido preparado ni ramas. |
| 4 | PROPOSE FIX | Cierto: acumular las rutas de las tres comprobaciones y parar una vez. |
| 5 | PROPOSE FIX | Cierto: «Nada pendiente» solo con código 0 o 1 sin salida ni stderr. |

Fuera del diff: `pruebas.sh` para si falla `mktemp` o `cd`.
