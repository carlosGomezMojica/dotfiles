# Triaje de la revisión del diff, ronda 3

Origen: [codex_diff_review_r3.md](codex_diff_review_r3.md). 0 bloqueantes. Los 3: **PROPOSE FIX**,
aprobados por el usuario el 2026-12-16.

| # | Verificación | Corrección propuesta |
|---|---|---|
| 1 | Cierto al leer el código: choques y recursos del tema se comprueban antes de la contraseña. Exige cambios que traer y editar el repo durante la espera. | Repetir las dos comprobaciones después del snapshot; con la copia ya hecha, parar si `git status` cambió. |
| 2 | Cierto al leer el código: `FETCH_HEAD` es compartido. Exige otro `git fetch` en el mismo instante y una rama que descienda de HEAD. | Descargar a una ref privada única, leer su SHA y borrarla. |
| 3 | Reproducido: tras confirmar a mano un conflicto queda `sequencer/` sin `CHERRY_PICK_HEAD`. | Añadir `sequencer` a `comprobar_operaciones`. |

Estado del repo al revisarlo: sin `sequencer/` y sin commits que traer.
