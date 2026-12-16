# Triaje de la revisión del plan, ronda 1

Origen: [codex_plan_review.md](codex_plan_review.md). Los 5 hallazgos: **PROPOSE FIX**.
Aprobados por el usuario y aplicados al checklist.

| # | Verificación | Corrección propuesta |
|---|---|---|
| 1 (bloqueante) | Cierto: el checklist sigue si falta la config `home`. En este equipo existe y es legible. | Sin snapshot de `/home` correcto no hay merge ni actualización, sea cual sea la causa. En un equipo sin btrfs/snapper, `ww update` no funcionará. Pruebas: `sudo`/snapper que falla y config ausente. |
| 2 | Cierto y afecta hoy: 6 archivos tienen cambios sin commit y también cambian en los 7 commits sin subir. El cruce habría bloqueado la primera ejecución. | Buscar choques solo si hay avance pendiente. Sustituir el cruce de nombres por `git read-tree -n -m -u local remoto`, más un cruce con los ignorados por ruta igual o contenida. |
| 3 | Cierto: el tar solo guarda la versión del árbol de trabajo. El merge no toca esa versión preparada, pero la copia quedaría incompleta. | Añadir `indice.patch` con `git diff --cached --binary --full-index`. Recuperación con `git apply --cached` comprobada. |
| 4 | Cierto: `current`, `wallpaper` y `font` están versionados. Codex no citó `font`. | Guardar los tres antes del merge y, si el avance los cambia, reponerlos justo después: manda este equipo. Parar antes del merge si el remoto elimina la paleta activa o el wallpaper activo versionado. |
| 5 | Cierto: en el reintento los SHA coinciden y no se pasaría `-t`. | Quitar `-t`. Crear `~/.local/state/ww/tema-pendiente` antes del merge si llegan cambios en `theme/`; `actualizar.sh` lo borra solo cuando `theme` termina bien. Es solo una marca: se aplica la selección vigente, por si el usuario cambió de tema entre medias. |

## Comprobado en repositorios desechables

- `git merge --ff-only --no-autostash --no-overwrite-ignore` conservó todo en los 7 casos de choque
  probados: modificado, solo en el índice, sin seguimiento e ignorado, incluidos archivo contra
  directorio.
- `git read-tree -n -m -u` no cambia nada y detecta esos choques **salvo los 3 de ignorados**; por
  eso `-n` necesita el cruce adicional.

## Consecuencia de la corrección 4

Si el remoto trae otra selección de tema, wallpaper o fuente, estos archivos quedarán como
modificados en este equipo. Si después el remoto vuelve a cambiarlos, `ww update` parará por choque.
