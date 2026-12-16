# Revisión Goldfish del diseño (Codex, egm-review: zoom_out, design_critic, codebase_details, implementation_readiness)

**Veredicto [❌ CAMBIOS REQUERIDOS]**

El diseño permite perder cambios concurrentes, modificar una fila distinta de la seleccionada y duplicar una tarea al reintentar un envío. Los cuatro revisores Goldfish completaron una pasada en contextos limpios. La revisión fue estática y en solo lectura.

### Hallazgos

Cada hallazgo aparece una sola vez, bajo el revisor que mejor documentó el problema. Las referencias a `design_draft.md` y `requisitos.md` corresponden a `.egm/2026-12-12-calendario-diario/`.

**`zoom_out`**

1. **Bloqueante · `design_draft.md:23`, `:77`, `:86`, `:119`.** `os.replace` publica el archivo de forma atómica, pero puede sobrescribir un cambio guardado después de la lectura. La cola pertenece a cada panel y deja fuera otras pantallas y la CLI. Serializar las instancias de `diario.py` desde la lectura hasta la publicación, revalidar la versión antes de reemplazar y documentar la ventana de carrera que queda con editores externos.
2. **Menor · `design_draft.md:74`, `requisitos.md:16`.** Si ya existe `## Notas`, el diseño inserta `## Tareas` antes de ella. El requisito sitúa las secciones faltantes al final. Alinear la regla de inserción con el requisito.

**`design_critic`**

3. **Bloqueante · `design_draft.md:67`, `:72`.** `editar` y `borrar` carecen de una sección explícita. Una coincidencia por índice y texto puede apuntar a otra fila idéntica, y la búsqueda alternativa puede elegir una fila homónima si se eliminó la original. Vincular la acción a la sección y a la versión leída, verificar el tipo de fila y devolver un conflicto si su identidad es ambigua.
4. **Bloqueante · `design_draft.md:79`, `requisitos.md:37`.** Si se añade la tarea a hoy y falla el marcado del origen, el botón sigue disponible y reintentar vuelve a copiarla. Definir un envío idempotente y recuperable, y probar el fallo entre las dos escrituras.
5. **Importante · `design_draft.md:53`, `:55`, `:57`, `:75`.** Quickshell y Neovim pueden heredar valores distintos de `OBSIDIAN_VAULT`. Además, formatos admitidos como `YYYY-MM` asignan el mismo archivo a varios días y eluden la restricción de fechas pasadas. Definir la resolución y los errores de configuración, validar que la escritura apunta al mismo archivo mostrado dentro del vault y exigir un formato que identifique un día completo. Usar la carpeta configurada al crear la nota.
6. **Menor · `design_draft.md:77`, `:109`.** Precisar la conservación de finales CRLF y permisos durante el reemplazo. En las alternativas, enlazar las decisiones atribuidas al autor cuando estén documentadas o expresar directamente el motivo técnico.

**`codebase_details`**

7. **Bloqueante · `design_draft.md:73`, `:74`.** La regla literal de `#` seguido de espacio reconoce `# Título`, pero omite `## Notas` y los demás encabezados de segundo nivel. El parser puede tratar listas de otras secciones como tareas y modificarlas. Delimitar las secciones con encabezados Markdown del nivel adecuado fuera de bloques cercados, definir qué ocurre con encabezados repetidos y probar que se preservan secciones ajenas.
8. **Importante · `design_draft.md:65`, `:67`, `:73`, `:98`.** Una nota con texto `[ ] comprar` se guarda con éxito y desaparece al releer porque el parser la clasifica como tarea. Definir un escape reversible o rechazar el texto antes de guardar. Mostrar el contenido del vault con `Text.PlainText`.
9. **Menor · `design_draft.md:93`, `:129`, `:135`, `CalendarCard.qml:225`, `COMANDOS.md:74`.** Precisar que el estilo actual de hoy usa borde y relleno tenue de `Theme.accent`. En la documentación prevista, incluir la invocación completa de `diario.py` y el comportamiento local de Enter y Escape. Para la invocación desde QML, indicar la ruta basada en `Quickshell.shellDir`, como en `Ai.qml`.

**`implementation_readiness`**

10. **Importante · `design_draft.md:85`–`:88`, `:130`, `requisitos.md:17`.** Una lectura que termina tarde puede mostrar los datos de otro día. Una nota creada externamente tampoco aparece si el archivo no existía al abrir el panel. Asociar las peticiones a una fecha y una generación, descartar respuestas obsoletas, capturar la fecha al encolar escrituras y conservar un refresco pendiente. Definir cómo detectar creación, borrado y reemplazo, y cómo tratar fallos del proceso o JSON inválido.
11. **Importante · `design_draft.md:94`, `:100`–`:103`, `:131`–`:133`.** Falta definir el reparto de altura de las listas y el contrato de foco y cierre entre los componentes. Precisar quién consume Escape, cuándo se descarta la edición al cambiar de día o cerrar y cómo se contienen listas largas y errores dentro del alto actual.
12. **Importante · `design_draft.md:137`–`:143`.** La validación enumera acciones sin entradas ni resultados esperados. Añadir datos reproducibles y aserciones para dos escrituras concurrentes, filas idénticas, creación externa, cambio rápido de fecha, fallo parcial de `enviar` y manejo del foco. Especificar cómo arrancar la instancia gráfica de prueba con `OBSIDIAN_VAULT` apuntando a la copia.

### Reglas del repositorio

El plan circunscribe la implementación a Quickshell y su documentación. No propone sintaxis de `hyprland.conf`, llamadas nuevas a `hl.*`, atajos globales ni scripts de `~/.local/bin` invocados desde Hyprland. Por tanto, no introduce colisiones con los atajos Dvorak H/S/N/T de `keybinds.lua:48`–`:52` ni con `COMANDOS.md`. Los colores propuestos existen en `Theme.qml:16`–`:33`, sin hex fijos ni tokens nuevos que propagar a las paletas o a `theme.lua`. `diario.py` queda dentro del paquete Quickshell existente, que ya cubre `install.sh:64`–`:80`, sin requerir un directorio real adicional ni `--no-folding`. El borrador prevé actualizar `quickshell/CLAUDE.md` y `COMANDOS.md`. La revisión no incluyó el vault externo ni pruebas en el escritorio.

### Revisores y archivos consultados

Los cuatro leyeron `AGENTS.md`, `CLAUDE.md`, `COMANDOS.md`, `quickshell/CLAUDE.md`, `design_draft.md`, `requisitos.md`, `nvim/.config/nvim/lua/config/vault.lua` y `skills/egm-review/SKILL.md` del plugin. Las listas siguientes indican las demás lecturas. Los nombres QML corresponden a `quickshell/.config/quickshell/`.

- **`zoom_out`** — `README.md`, `nvim/CLAUDE.md`, `Ai.qml`, `CalendarCard.qml`, `CalendarPanel.qml`, `ClockBar.qml`, `NetworkCard.qml`, `Theme.qml`, `shell.qml`. Del plugin, `agents/zoom_out.md`, `resources/document_standards/zoom-out-standard.md`, `docs/codex.md` y `resources/execution_instructions.md`.
- **`design_critic`** — `nvim/CLAUDE.md`, `Ai.qml`, `Theme.qml`, `CalendarPanel.qml`, `CalendarCard.qml`, `ClockBar.qml`, `NetworkPanel.qml`, `NetworkBar.qml`, `NetworkCard.qml`, `shell.qml`. Del plugin, `agents/design_critic.md` y `resources/document_standards/feature-spec-standard.md`.
- **`codebase_details`** — `hypr/CLAUDE.md`, `nvim/CLAUDE.md`, `system/CLAUDE.md`, `theme/CLAUDE.md`, `install.sh`, `packages.txt`, `aur.txt`, `.claude/skills/validar-cambios/SKILL.md`, `hypr/.config/hypr/keybinds.lua`, `nvim/.config/nvim/lua/plugins/obsidian.lua`, `Ai.qml`, `CalendarCard.qml`, `CalendarPanel.qml`, `ClockBar.qml`, `NetworkCard.qml`, `NetworkPanel.qml`, `StatusPill.qml`, `Theme.qml`, `shell.qml`. Del plugin, `agents/codebase_details.md` y `resources/document_standards/implementation-readiness-standard.md`. Dos salidas agrupadas se truncaron y el revisor consultó después los pasajes pertinentes.
- **`implementation_readiness`** — `.claude/skills/validar-cambios/SKILL.md`, `CalendarPanel.qml`, `CalendarCard.qml`, `Theme.qml`, `Ai.qml` y fragmentos de `NetworkCard.qml` y `ClockBar.qml`. Del plugin, `agents/implementation_readiness.md`, `resources/document_standards/implementation-readiness-standard.md` y `docs/codex.md`.
