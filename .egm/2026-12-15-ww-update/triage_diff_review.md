# Triaje de la revisión del diff, ronda 1

Origen: [codex_diff_review.md](codex_diff_review.md). Los 6 hallazgos: **PROPOSE FIX**.

| # | Verificación | Corrección |
|---|---|---|
| 1 (bloqueante) | Reproducido: git recrea un archivo borrado sin preparar. No se pierde contenido, pero se deshace un cambio del usuario. | Con avance pendiente, cruzar siempre las rutas que llegan con `git diff --name-only --diff-filter=D`. |
| 2 (bloqueante) | Cierto al leer `completar_registro`: una segunda ejecución borra el registro de la primera. | `flock` exclusivo sin espera, antes de recuperar el registro y hasta que acabe `actualizar.sh`. |
| 3 | Cierto: `avance` y `tema-pendiente` son comunes a todos los clones. | Los dos pasan a `git rev-parse --git-path ww` (propio de cada clon y worktree). El registro guarda la rama; si no coincide, parar y conservarlo. |
| 4 | Reproducido: dentro de `{ …; } \|\| die`, un primer comando fallido no para. | Encadenar con `&&`. |
| 5 | Comprobado: `cmp` sale con 2 ante un error de lectura. | Distinguir 0, 1 y >1; exigir `yes` o `no` en `theme`; ante un error, conservar el registro. |
| 6 | Reproducido: las simulaciones individuales dan 0 y la conjunta detecta el conflicto. | Añadir `stow -n -R --no-folding` de todos los paquetes en una sola orden. En este equipo sale con 0. |

Además: la lista de cambios de `ww update -n` sale con la primera línea mal sangrada.
