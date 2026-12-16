# EGM Lite Checklist: tareas y notas del día en el calendario de Quickshell

Requisitos: [requisitos.md](requisitos.md). Revisión del plan, ronda 1: [codex_plan_review.md](codex_plan_review.md), triaje [triage_plan_review.md](triage_plan_review.md) (aplicado). Ronda 2: [codex_plan_review_r2.md](codex_plan_review_r2.md), triaje [triage_plan_review_r2.md](triage_plan_review_r2.md) (aplicado, sin bloqueantes). `exec` del usuario: 2026-12-14. Diseño aprobado: [design_draft.md](design_draft.md) (triajes [r1](triage_design_review.md), [r2](triage_design_review_r2.md), [r3](triage_design_review_r3.md)). Ruta Completa, entregas en Lite.

El diseño es la especificación: cada tarea remite a su sección y no repite su contenido. Ante una duda, manda `design_draft.md`.

## Línea base

- Repo `/home/withclay/dotfiles`, rama `main`, HEAD `56b5ba723233b7cfee54f5728657292330f806e5`.
- `git status --short` al empezar: ` M theme/.config/theme/wallpaper` (ajeno a esta tarea, no se toca ni entra en el diff) y `?? .egm/2026-12-12-calendario-diario/`.
- `05 Diario/` del vault real (`~/Documents/Vault Ingeniería`) vacía.
- Archivos de `quickshell/.config/quickshell/` están enlazados en vivo (`~/.config/quickshell`): Quickshell recarga al guardar. Por eso los componentes nuevos se crean antes de enlazarlos desde `CalendarCard`, y cada entrega deja el shell funcionando.

## Entrega 1: script `diario.py` (sin tocar QML)

- [x] Crear [`quickshell/.config/quickshell/scripts/diario.py`](../../quickshell/.config/quickshell/scripts/diario.py) (ejecutable, `#!/usr/bin/python3`, solo biblioteca estándar, comentarios en español) según el diseño, sección "Script `diario.py`":
  - Resolución del vault y diferencia deliberada con `vault.lua` (`OBSIDIAN_VAULT` inválida → error).
  - Configuración del diario: paridad con `vault.lua:44-80`, `daily-notes.json` inválido → error, validación del formato del nombre (tokens y separadores admitidos, sin `..`).
  - Traductor Moment con tablas en español.
  - Órdenes `leer`, `anadir-tarea`, `anadir-nota`, `marcar`, `editar`, `borrar`, `enviar` con los argumentos y salidas de la tabla del diseño; instantánea con `date`, `path`, `version`, `exists`, filas con `line`, `raw`, `state`, `text`, `extra`.
  - Versión estricta (sha1 de ruta canónica + contenido); `RUTA` en altas; pertenencia al vault con `commonpath`.
  - Secciones (frontmatter, cercas, `^#{1,2}(\s|$)`), elementos con líneas sangradas, cercas sin cerrar, inserción, creación desde plantilla.
  - Validación de texto (notas que parecen tareas), días pasados, `enviar` con `DESTINO`, procedencia `([[FECHA]])` e idempotencia.
  - `flock` sobre el directorio raíz del vault con espera máxima de 5 s, escritura atómica (relectura del contenido, `os.replace` / `os.link` para notas nuevas), finales de línea por línea, permisos.
  - `anadir-nota` sin `## Notas` la crea al final; `## Tareas` siempre antes de `## Notas`.
  - Variables de prueba `DIARIO_HOY`, `DIARIO_FALLAR_TRAS_COPIAR`, `DIARIO_RETRASO_ESCRIBIR` (tras comprobar el destino, antes de publicar), `DIARIO_RETRASO_LEER`.
  - Salida: siempre una línea JSON; `{"ok": false, "error": …}` y `conflict: true` cuando corresponda.
- [x] Ejecutar la tabla de pruebas T1–T22 (con T3b, T9b–e, T11b–c, T13b, T17b) del diseño; cada alta pasa la `RUTA` de un `leer` previo (sección "Validación") con un script de pruebas **en el scratchpad** (no en el repo), sobre una copia `cp -a` del vault en `$SCRATCH/vault`, con `OBSIDIAN_VAULT` y `DIARIO_HOY=2026-12-20`, comprobando la pertenencia con `commonpath` antes de cada escritura. Guardar la salida del script de pruebas en `.egm/2026-12-12-calendario-diario/pruebas_diario.txt`.

## Entrega 2: teclado en el popup (prueba de foco)

- [x] [`ClockBar.qml:7-24`](../../quickshell/.config/quickshell/ClockBar.qml#L7-L24): añadir `WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand` fijo, con el comentario de `IndicatorBar.qml:27-29` adaptado (y el `import Quickshell.Wayland` si hace falta, como en `IndicatorBar.qml`). Motivo: diseño, "ClockBar.qml (modificado)"; `quickshell/CLAUDE.md:51`.
- [x] Prueba de foco **provisional** (usuario 2026-12-14: todo funciona; registro con `diario-foco: enter hola` y `escape`; `TextInput` retirado con `git restore CalendarCard.qml`): un `TextInput` temporal al final de la columna de `CalendarCard.qml` con `forceActiveFocus()` al pulsarlo, como `NetworkCard.qml:346-372`. Recargar y pedir al usuario que compruebe: escribir, Enter, Escape y cierre por clic fuera. **Si falla, parar** y volver al diseño. El `TextInput` temporal se quita **siempre**, funcione o no (no queda en el diff). Si el foco falla o la recarga da errores: `git restore quickshell/.config/quickshell/ClockBar.qml quickshell/.config/quickshell/CalendarCard.qml`, recargar y parar.

## Entrega 3: componentes nuevos (sin enlazar)

- [x] Crear [`quickshell/.config/quickshell/Diary.qml`](../../quickshell/.config/quickshell/Diary.qml) (`Item`) según el diseño, "Diary.qml" y "Contrato entre componentes": `date`, `active`, `holdUpdates`; `snapshot`, `pendingSnapshot`, `ready`, `busy`, `error`, `errorDate`; `generation` solo por cambio de día o apertura; un único `pending`; instantánea atómica; lectura fallida; una escritura a la vez; `FileView` con la ruta de la instantánea; `Timer` de 5 s mientras `active`; fin del proceso en `onExited` + texto del `StdioCollector` (una sola vez por ejecución), plazo de 10 s por ejecución y `ready = false` tras un resultado incierto; `generation` también al cerrar y publicación solo con `active` y `generation` vigente; lectura fallida vacía `pendingSnapshot`; `property var command` con valor por defecto `["/usr/bin/python3", Quickshell.shellDir + "/scripts/diario.py"]` (como `Ai.qml:12`); al terminar cualquier escritura, `generation++`, `pendingSnapshot` vacío, `ready = false` y lectura nueva; parseo de JSON como `Ai.qml:55-62`. Funciones públicas para la vista: `addTask(text)`, `addNote(text)`, `toggle(row)`, `edit(section, row, text)`, `remove(section, row)`, `send(row)`.
- [x] Crear [`quickshell/.config/quickshell/DayNotes.qml`](../../quickshell/.config/quickshell/DayNotes.qml) según el diseño, "DayNotes.qml": propiedades `selected` (`AAAA-MM-DD`), `today`, `active`, `property alias diary`; señal `closeRequested()`; contiene un `Diary`. Cabecera "04 DÍA" + fecha larga + `StatusPill` "solo lectura" en días pasados; bloques TAREAS (60 %) y NOTAS (40 %) con `ListView` (`clip`), campo de alta fijo debajo de cada uno; casillas Nerd Font (vacía / marcada `Theme.success` / movida `Theme.muted`), tachado para hechas y movidas, "+N" para `extra`; iconos editar/borrar al pasar el ratón (hoy y futuro) y enviar (`Theme.accent`, pasado, solo `[ ]`); edición en línea con `holdUpdates`; estado vacío; pie de error en `Theme.error`; `textFormat: Text.PlainText`; foco y Escape según el diseño; acciones desactivadas si `!ready` o `busy`. `Label` y `Heading` definidos localmente con el estilo de `CalendarCard.qml:65-84`. Solo tokens de `Theme`.
- [x] Instancia **aislada** en el scratchpad: `$SCRATCH/qs-prueba/` con enlaces simbólicos a `Theme.qml`, `StatusPill.qml`, `Diary.qml`, `DayNotes.qml` y `scripts/` de `quickshell/.config/quickshell/`, y un `shell.qml` propio con un `FloatingWindow` que contiene `DayNotes` (con `selected`, `today` y `active: true` fijados, y botones simples para cambiar de día y para alternar `active`). Lanzar con `OBSIDIAN_VAULT=$SCRATCH/vault DIARIO_HOY=2026-12-20 qs -p $SCRATCH/qs-prueba` en segundo plano (una ventana flotante, no duplica barras), revisar su registro sin errores ni avisos y cerrarla por su PID. El `shell.qml` de prueba no entra en el repo.
- [x] En esa instancia, probar los fallos de `Diary` (diseño, "Fin del proceso" y "Plazo"): `diary.command` con un script inexistente (Python sale con error), con un ejecutable inexistente (`FailedToStart`, sin `exited`: el plazo libera `busy`), un doble que imprime basura, un doble que duerme 15 s y un doble que ejecuta el alta real y luego imprime basura (las acciones siguen desactivadas hasta la lectura nueva, que muestra el alta una sola vez) (enlace `scripts/` a una carpeta de dobles en el scratchpad); `DIARIO_RETRASO_LEER=3` + cerrar (`active: false`) con la lectura en curso → no se repuebla; reabrir el mismo día; lectura válida → editar fila → `daily-notes.json` de la copia con JSON inválido → Escape → no se publica la instantánea vieja, queda el error y `ready` falso. El usuario mira la ventana para lo visual; Opus revisa el registro.

## Entrega 4: integración en el calendario

- [x] [`CalendarCard.qml`](../../quickshell/.config/quickshell/CalendarCard.qml): `selected`, `resetToday()` (y `resetMonth()` sin tocar el día, `:40`, usado por el título `:171`), `date` y `selected` en `cells` (`:21-36`), `MouseArea` en las celdas (`:216-246`) que selecciona y cambia `shown` si es de otro mes, estilo del seleccionado (relleno `Theme.accent`, número `Theme.bg`) manteniendo el anillo de hoy (`:225-233`); dos columnas de 260 con separador `Theme.panelBorder`, `implicitWidth` nuevo y `DayNotes` a la altura de la columna izquierda; propiedad `active` y señal `closeRequested()` reemitida. Motivo: diseño, "CalendarCard.qml".
- [x] (no hizo falta) Si la recarga de la configuración activa da errores tras tocar `CalendarCard`/`CalendarPanel`: `git restore quickshell/.config/quickshell/CalendarCard.qml quickshell/.config/quickshell/CalendarPanel.qml quickshell/.config/quickshell/ClockBar.qml`, recargar, corregir y repetir.
- [x] [`CalendarPanel.qml:36-47`](../../quickshell/.config/quickshell/CalendarPanel.qml#L36-L47): `card.resetToday()` en lugar de `card.resetMonth()`; pasar `active: root.visible`; `onCloseRequested: root.open = false`. Anclaje sin cambios.

## Entrega 5: documentación

- [x] [`quickshell/CLAUDE.md:58`](../../quickshell/CLAUDE.md#L58): ampliar la entrada del reloj/calendario: `ClockBar` con teclado `OnDemand` fijo y por qué; día seleccionado y `resetToday()`; columna "04 DÍA" (`DayNotes` + `Diary`); `scripts/diario.py`: órdenes, formato de la nota (`## Tareas`, `## Notas`, `[>]`, enlace de procedencia), versión estricta y conflictos, resolución del vault (y que `OBSIDIAN_VAULT`, si se define, debe estar en el entorno de la sesión), variables solo para pruebas.
- [x] [`COMANDOS.md:72-80`](../../COMANDOS.md#L72-L80): fila "Calendario" en "Teclas dentro de los paneles" (Enter añade o guarda; Escape cancela la edición, vacía el campo o cierra) y entrada de `diario.py` con `/usr/bin/python3 ~/.config/quickshell/scripts/diario.py <orden> …` y sus órdenes.

## Validación (habilidad `validar-cambios`)

- [x] Entrega 1: todas las pruebas T1–T22 pasan; `python3 -m py_compile` sin errores; `git status` del vault real sin cambios (no hay repo: comprobar que `05 Diario/` sigue vacía).
- [ ] Entregas 2–4: tras cada una, recargar Quickshell según la habilidad y revisar el registro de `qs` (sin errores ni avisos de `ClockBar`, `CalendarCard`, `CalendarPanel`, `Diary`, `DayNotes`).
- [ ] `grep` en los archivos tocados: sin colores hex (`#[0-9a-fA-F]{3,8}`) fuera de comentarios.
- [ ] `git diff --stat 56b5ba7 -- . ':!theme/.config/theme/wallpaper'` solo con `ClockBar.qml`, `CalendarCard.qml`, `CalendarPanel.qml`, `quickshell/CLAUDE.md` y `COMANDOS.md`; `git status --short --untracked-files=all` con solo estos nuevos: `scripts/diario.py`, `Diary.qml`, `DayNotes.qml` y los artefactos de `.egm/2026-12-12-calendario-diario/` (sin `.codex_*`).

## Pruebas diferidas (usuario, en el escritorio y el vault real)

- [x] `[⏳ ACK]` Foco del popup (Entrega 2): el usuario lo confirma antes de seguir.
- [ ] `[⏳ ACK]` Lista de pruebas manuales del diseño (sección "Validación", último párrafo) sobre el vault real, con la decisión del usuario del 2026-12-14; al acabar se borran las notas de prueba de `05 Diario/` (estaba vacía).
- [ ] `[⏳ ACK]` Dos monitores: cada panel con su `Diary`; una edición en uno se ve en el otro en ≤ 5 s.

## Riesgos sin verificar

- `[⚠️ UNVERIFIED]` Que el `PopupWindow` reciba teclado con `OnDemand` en `ClockBar`: hay precedente (`IndicatorBar` + `MediaPanel`), se confirma en la Entrega 2.
- `[⚠️ UNVERIFIED]` Comportamiento de `FileView.watchChanges` cuando `os.replace` sustituye el archivo (nuevo inodo): si no avisa, el sondeo de 5 s lo cubre; se observa en la prueba manual de edición externa.

## Exclusiones acordadas

- No objetivos del diseño (otras secciones de la plantilla, varias líneas, atajo de Hyprland, abrir en Obsidian, otros calendarios).
- CONTEST aceptados: `OBSIDIAN_VAULT` como bloqueo (r1 #5, r3 #5), atribución de alternativas (r1 #6), identidad persistente por traslado (r2 #4, sustituida por el enlace de procedencia en r3 #14), texto por stdin (r3 #11).
- No se añade `xdg-user-dirs` a `packages.txt` (instalado; el script tiene respaldo a `~/Documents`).

---

### 🔍 Assumption Lifecycle Legend:

- `[⚠️ UNVERIFIED]`: Siloed external contract. Requires indisputable evidence to verify.
- `[⏳ ACK]`: Acknowledged assumption. Factual evidence unavailable; risk accepted and opaque-box empirical test strictly scheduled.
