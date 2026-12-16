# Requisitos: tareas y notas del día en el calendario de Quickshell

Ruta EGM: **Completa** (componente nuevo de Quickshell, escribe fuera del repo en el vault de Obsidian, decisiones de diseño abiertas).
Línea base: `56b5ba723233b7cfee54f5728657292330f806e5`, árbol limpio.

## Qué se quiere

En el panel del calendario (clic en el reloj) añadir una interfaz para crear una lista de tareas y notas de un día. Lo que se añade se guarda en el vault de Obsidian como nota diaria.

## Comportamiento decidido por el usuario

- **Día**: las celdas del calendario pasan a seleccionarse (por defecto, hoy).
  - Hoy y días futuros: se pueden añadir tareas y notas, y marcar tareas como hechas.
  - Días pasados: solo lectura (ver tareas y notas) y una acción para **enviar las tareas pendientes a la nota de hoy**.
- **Ubicación**: columna nueva a la derecha de la tarjeta actual (bloque "04 DÍA"); la tarjeta se ensancha, no crece en alto.
- **Secciones**: `## Tareas` (líneas `- [ ] …` / `- [x] …` / `- [>] …`) y `## Notas` (`- …`). Si falta `## Tareas`, se crea antes de `## Notas`; si faltan las dos, al final de la nota, en ese orden. No se toca el resto de la plantilla.
- **Lectura**: el panel muestra las tareas que ya hay en la nota del día y permite marcarlas (`[ ]` ↔ `[x]`), reescribiendo solo esa línea. Si la nota cambia desde Obsidian o nvim, el panel se actualiza.

## Datos del entorno (verificados)

- Vault: `~/Documents/Vault Ingeniería`. nvim lo detecta en `nvim/.config/nvim/lua/config/vault.lua:24-40` (`$OBSIDIAN_VAULT` → `~/Documentos/notas` → primer directorio de `xdg-user-dir DOCUMENTS` con `.obsidian/`).
- `<vault>/.obsidian/daily-notes.json`: `folder "05 Diario"`, `format "YYYY-MM-DD"`, `template "99 Sistema/Plantillas/Nota diaria"` (sin `.md`). `05 Diario/` está vacía.
- Plantilla `Nota diaria.md`: frontmatter `tipo: diario`, `fecha: {{date}}`; título `# {{date:dddd D [de] MMMM}}`; secciones Prioridades, Trabajo, Estudio, Aprendí hoy, Pendientes para mañana.
- Calendario: `quickshell/.config/quickshell/ClockBar.qml:44,126-130` (abre), `CalendarPanel.qml` (`PopupWindow`, `grabFocus: true`), `CalendarCard.qml` (ancho 300; celdas `:194-247` sin `MouseArea`; sin estado de día seleccionado).
- Entrada de texto dentro de un `PopupWindow` con `grabFocus` ya existe: `NetworkCard.qml:346-372` (`TextInput` + `forceActiveFocus`).
- Lectura de archivos: `FileView` con `watchChanges` (`Theme.qml:35-71`). Procesos: `Process` + `StdioCollector` (`Ai.qml:53-70`). No hay escritura de archivos en el shell hoy.
- Colores: tokens de `Theme.qml:16-29` (`bg`, `panelBorder`, `text`, `muted`, `accent`, `surface`, `success`…).

## Archivos y paquetes afectados (previstos)

- `quickshell/.config/quickshell/`: `CalendarCard.qml`, `CalendarPanel.qml`, componentes nuevos del bloque del día.
- Posible script auxiliar para crear y editar la nota (paquete `scripts` o dentro de `quickshell/`): por decidir en el diseño.
- Documentación: `quickshell/CLAUDE.md`, `COMANDOS.md` (si hay atajos o un comando nuevo).

## Decisiones de la segunda ronda

- **Enviar pendientes (días pasados)**: una a una, con un botón por tarea pendiente. La tarea se añade a `## Tareas` de hoy como `- [ ] … ([[AAAA-MM-DD de origen]])` (decisión del usuario tras la ronda 3) y en la nota antigua queda como `- [>] …` (movida); una tarea `[>]` ya no se puede volver a enviar.
- **Notas**: viñeta de una línea (`- texto`) bajo `## Notas`; campo de una línea, Enter añade.
- **Edición (hoy y futuros)**: marcar `[ ]` ↔ `[x]`, editar el texto en línea y borrar, tanto tareas como notas. Días pasados: solo lectura + enviar.
- **Teclado**: ratón y campos de texto; Enter añade, Escape cancela la edición o cierra. Sin atajo nuevo de Hyprland para abrir el calendario.
- **Nota inexistente** (propuesta de Opus, por confirmar en el diseño): se crea solo al añadir la primera tarea o nota, a partir de la plantilla del vault (con `{{date}}` y el título en español resueltos); mirar un día sin nota no crea archivos.
- **Arquitectura**: script Python `quickshell/.config/quickshell/scripts/diario.py` (como `ai-usage.py`) llamado con `Process`; `FileView` solo vigila la nota para refrescar. (El usuario eligió primero "todo en QML/JS" y cambió a Python.)
- **Cambios concurrentes** (actualizado tras la ronda 2): cada operación relee el archivo del disco; si cambió desde que el panel lo leyó (versión = sha1 de ruta + contenido), devuelve conflicto sin tocar nada y el panel relee. No hay búsqueda por texto. Las altas solo exigen que la ruta de la nota sea la misma.

## Fuera de alcance

- Cambiar la plantilla del vault o la config de obsidian.nvim.
- Sincronizar con otros calendarios (Google, CalDAV).
