# Revisión Goldfish del diseño, ronda 2 (Codex, egm-review)

## Veredicto [❌ CAMBIOS REQUERIDOS]

Los cuatro revisores Goldfish completaron una sola pasada en subagentes con contexto limpio. El diseño tiene tres bloqueantes que pueden modificar la nota equivocada o marcar una tarea como trasladada sin crear su copia. La revisión fue estática y en solo lectura. El foco del popup queda pendiente de validación en una sesión gráfica.

## Hallazgos deduplicados

Las referencias a `design_draft.md` corresponden a [.egm/2026-12-12-calendario-diario/design_draft.md](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md).

### Zoom Out

1. **Bloqueante · `design_draft.md:91`, `:93`, `:76`** · Tras cambiar de día, una lectura lenta o fallida deja operables las filas del día anterior. Una orden puede combinar la fecha nueva con los datos viejos y modificar una fila idéntica en otra nota. Publicar fecha, ruta, versión y filas juntas. Invalidar las acciones al navegar o reabrir y habilitarlas tras una lectura válida. Probar retraso y error con filas idénticas en dos días. Coincidieron los cuatro revisores.
2. **Importante · `design_draft.md:77`, `:78`, `:166`** · Insertar o borrar solo la línea de una viñeta puede reasignar sus sublistas o continuaciones. Si una cerca de código queda abierta hasta el final, una sección agregada allí queda invisible para el lector. Definir límites de bloque para altas y bajas, devolver un error si no hay un punto de inserción seguro y cubrir ambos casos en T9.
3. **Menor · `design_draft.md:92`** · La cola de escrituras añade estados de espera y errores entre fechas. Para el flujo descrito basta una escritura activa por panel con indicación de espera, manteniendo `flock` entre procesos.

### Design Critic

4. **Bloqueante · `design_draft.md:72`, `:84`, `:170`** · `enviar` toma el texto como identidad. Puede fusionar dos tareas distintas y dejar una marcada `[>]` sin su copia. Si la copia se edita o se completa tras un fallo parcial, el reintento puede duplicarla. Si cruza medianoche, puede cambiar de destino. Definir una identidad persistente por traslado, fijar la fecha de destino y especificar cómo reanudarlo. Probar tareas homónimas y reintentos tras editar la copia o cruzar medianoche.
5. **Importante · `design_draft.md:76`, `:165`** · T8 exige borrar la coincidencia restante aunque el usuario ya haya borrado la fila seleccionada en Obsidian. Dos filas iguales bajo encabezados distintos pueden ser tareas independientes. Si cambia la versión, exigir evidencia de que es la misma fila o devolver conflicto. Cambiar T8 para verificar que la otra fila se conserva.
6. **Importante · `design_draft.md:53`, `:55`, `:75` y `vault.lua:24`, `:53`** · Un cambio de vault o carpeta entre lectura y escritura puede redirigir la orden a un archivo con contenido idéntico. Vincular la mutación al vault y a la ruta canónica de la lectura. Precisar la paridad con Neovim para rutas inválidas, JSON ausente o inválido, normalización de carpetas y plantillas ausentes.

### Codebase Details

7. **Importante · `design_draft.md:76`, `:77`** · Con una versión vigente, la comprobación de índice, `RAW` y tipo puede aceptar una tarea de `## Prioridades`. Exigir pertenencia a la primera sección reconocida tanto al usar el índice como al buscar por texto. Probar una orden con versión válida e índice fuera de `## Tareas`.
8. **Importante · `design_draft.md:23`, `:82`, `:128`** · La comprobación de tamaño y `mtime_ns` puede omitir cambios, y el plan no define cómo proteger una nota creada por otro editor mientras se renderiza la plantilla. Distinguir el estado esperado ausente del existente, verificar contenido e identidad para archivos existentes y evitar reemplazar un destino que apareció durante la creación. Declarar la limitación frente a editores que no comparten el bloqueo y preservar los bytes de las líneas ajenas, incluso con finales mixtos.
9. **Menor · `design_draft.md:51`, `:90`, `:144`** · La entrada propuesta de `COMANDOS.md` usa `python3` del `PATH`, mientras el panel fija `/usr/bin/python3`. Documentar la misma invocación.

### Implementation Readiness

10. **Bloqueante · `design_draft.md:56`, `:60`, `:84`, `:174`** · `YYYYMD` da el mismo nombre para el 11 de enero y el 1 de noviembre de 2026. `YY` repite nombres cada siglo. `enviar` puede encontrar la tarea original como si fuera la copia y marcarla `[>]`. Admitir formatos diarios inequívocos y estables, y rechazar el envío si las rutas canónicas coinciden. Ampliar T17 con estos casos. Coincidieron los cuatro revisores.
11. **Importante · `design_draft.md:43`, `:88`, `:111`, `:139`, `:142`** · Falta el contrato entre `Diary`, `DayNotes`, `CalendarCard` y `CalendarPanel`. Fijar el tipo raíz de `Diary`, la propagación de visibilidad, la señal de cierre con Escape, el efecto de `busy` y la fecha asociada a cada error. Definir cómo conservar el borrador durante el sondeo y comprobar el foco antes de integrar la vista completa.
12. **Importante · `design_draft.md:154`, `:176`, `:178`** · Si falla la copia de pruebas y se aplica el fallback, la CLI puede escribir en el vault real. La prueba manual también puede borrar una nota futura preexistente, y `enviar` modifica la nota de hoy. Usar un vault desechable y verificar con `leer` que las rutas están dentro de la copia antes de mutar. Aislar los escenarios de envío y fallo parcial para que cada prueba controle su destino.

## Reglas del repositorio

El diseño no introduce configuración ni despachos de Hyprland. Enter y Escape se limitan a los campos del popup y no añaden atajos globales ni navegación que interfiera con H/S/N/T. Lo contrasté con `keybinds.lua:41`, `:49` y `COMANDOS.md:72`. El script vive dentro del paquete `quickshell` y se invoca desde QML con rutas completas al intérprete y al script. Los colores propuestos existen en `Theme.qml:16` y siguientes. No se requieren tokens nuevos, cambios de paleta ni ajustes de Stow en `install.sh`. El plan incluye `quickshell/CLAUDE.md` y `COMANDOS.md` en `design_draft.md:143` y `:144`, con el ajuste de invocación del hallazgo 9.

## Revisores y lecturas

**Lecturas comunes del repositorio.** `AGENTS.md`, `CLAUDE.md`, `quickshell/CLAUDE.md`, `COMANDOS.md`, el diseño y `requisitos.md` de `.egm/2026-12-12-calendario-diario/`, y `nvim/.config/nvim/lua/config/vault.lua`. Design Critic leyó las líneas 1–133 del diseño. Los otros tres revisaron el documento completo, con énfasis desde la línea 134 en los dos revisores de implementación.

**Lecturas comunes del plugin EGM 0.2.0.** `skills/egm-review/SKILL.md`. Zoom Out, Design Critic y Codebase Details también leyeron `docs/codex.md` y `resources/execution_instructions.md`.

| Revisor | Persona y estándar del plugin | Lecturas adicionales del repositorio |
|---|---|---|
| Zoom Out | `agents/zoom_out.md`, `resources/document_standards/zoom-out-standard.md` | `ClockBar.qml`, `CalendarPanel.qml`, `NetworkBar.qml`, `Ai.qml` y búsquedas de patrones QML |
| Design Critic | `agents/design_critic.md`, `resources/document_standards/feature-spec-standard.md` | Las lecturas comunes. Recuperó un fallo inicial de lectura con consultas independientes |
| Codebase Details | `agents/codebase_details.md`, `resources/document_standards/implementation-readiness-standard.md` | `CalendarPanel.qml`, `CalendarCard.qml`, `ClockBar.qml`, `Ai.qml`, `Theme.qml`, `StatusPill.qml`, `NetworkBar.qml`, `NetworkPanel.qml`, `NetworkCard.qml`, `IndicatorBar.qml`, `shell.qml`, `nvim/CLAUDE.md`, `.claude/skills/validar-cambios/SKILL.md` y una consulta a `packages.txt` |
| Implementation Readiness | `agents/implementation_readiness.md`, `resources/document_standards/implementation-readiness-standard.md` | `CalendarPanel.qml`, `CalendarCard.qml`, `ClockBar.qml`, `Ai.qml`, `Theme.qml`, `NetworkCard.qml`, `NetworkBar.qml` y `.claude/skills/validar-cambios/SKILL.md` |

Los archivos QML de la tabla están bajo `quickshell/.config/quickshell/`. El límite de agentes hizo que el cuarto revisor arrancara después de terminar el primero. Los cuatro entregaron su informe.
