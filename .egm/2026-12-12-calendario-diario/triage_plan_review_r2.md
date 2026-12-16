# Triaje de la revisión del plan (ronda 2)

Fuente: [codex_plan_review_r2.md](./codex_plan_review_r2.md). Veredicto de Codex: ❌ CAMBIOS REQUERIDOS (0 bloqueantes, 6 importantes).
Verificado por Opus contra `design_draft.md`, `egm_lite_checklist.md` y el código.

| # | Sev. | Veredicto | Verificación | Corrección propuesta |
|---|---|---|---|---|
| 1 | Imp. | PROPOSE FIX | Cierto: con dos `- [ ] x` en el mismo día, el segundo `enviar` ve la copia del primero, no añade y marca `[>]`: se pierde una. | Idempotencia por **recuento**: en (a), `movidas` = número de `- [>] TEXTO` en `## Tareas` del origen y `copias` = número de tareas `TEXTO ([[FECHA]])` (cualquier estado) en `## Tareas` del destino. Si `copias > movidas`, ya hay una copia pendiente de este envío (reintento) y no se añade; si no, se añade. Pruebas: T13 (reintento) sigue igual; T13b: `P` con dos `- [ ] x` → enviar las dos → dos copias en HOY y dos `[>]` en `P`. |
| 2 | Imp. | PROPOSE FIX | Cierto: una lectura lanzada antes de la escritura puede terminar después y reactivar `ready`. | Al **terminar** cualquier escritura (con éxito o no) se incrementa `generation`, se vacía `pendingSnapshot` y `ready = false`; luego se lanza una lectura nueva. Así ninguna lectura anterior a la escritura se publica. Prueba en la instancia aislada con un doble de `diario.py` que ejecuta el alta real y después imprime basura: tras el error las acciones quedan desactivadas hasta la lectura nueva, que muestra el alta una sola vez. |
| 3 | Imp. | PROPOSE FIX | Cierto: CommonMark admite hasta 3 espacios antes de una cerca de nivel superior; la regla de sangría la absorbería en el elemento. | Una línea que abre o cierra una cerca (`^ {0,3}(```|~~~)`) termina siempre el elemento y nunca se considera continuación. Prueba T9e: tarea seguida de ` ```` ` con un espacio de sangría y su bloque → `borrar` la tarea deja el bloque íntegro. |
| 4 | Imp. | PROPOSE FIX | Cierto y verificado: `daily/init.lua:27` y `moment/format.lua:123` de obsidian.nvim formatean los meses en inglés; con `MMM`/`MMMM` el panel y nvim usarían archivos distintos. | En el formato del **nombre** solo se admite `MM` para el mes (con `YYYY` y `DD`); `MMM` y `MMMM` se rechazan ahí y siguen valiendo en la plantilla (en español). T17 amplía con `YYYY-MMM-DD` y `YYYY-MMMM-DD`. |
| 5 | Imp. | PROPOSE FIX | Cierto: si falta `diario.py`, Python arranca y sale con código 2 (camino `exited`); si falta el ejecutable, Quickshell emite `FailedToStart` sin `exited`. | `Diary` expone `property var command` (por defecto `["/usr/bin/python3", Quickshell.shellDir + "/scripts/diario.py"]`) y `DayNotes` expone `property alias diary`. En la instancia aislada se prueban los dos: `command` con un script inexistente (error por código de salida) y con un ejecutable inexistente (el plazo de 10 s libera `busy` y muestra "tiempo agotado"). |
| 6 | Imp. | PROPOSE FIX | Cierto: la Entrega 2 solo quitaba el `TextInput` temporal si la prueba pasaba. | El `TextInput` temporal se quita siempre, pase o no. Si el foco falla o la recarga da errores: `git restore quickshell/.config/quickshell/ClockBar.qml quickshell/.config/quickshell/CalendarCard.qml`, recargar y parar. |

## Resultado

PROPOSE FIX: todos (1–6). Sin CONTEST. Ningún bloqueante: según el flujo, tras aplicarlo el plan queda listo para `exec` sin otra ronda obligatoria.

## Decisión del usuario (2026-12-14)

`exec`: triaje aplicado a `design_draft.md` y `egm_lite_checklist.md` y comienzo de la implementación.
