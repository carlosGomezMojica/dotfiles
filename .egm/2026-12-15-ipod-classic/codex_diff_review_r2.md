# Veredicto: [❌ CAMBIOS REQUERIDOS]

El Goldfish identificó **5 hallazgos importantes**, incluidos dos riesgos de operar sobre una lista distinta de la seleccionada.

## 1. Hallazgos

### 1. [Importante] «Añadir a…» puede escribir en otra lista

[MpdView.qml:198-212](quickshell/.config/quickshell/MpdView.qml#L198-L212) · [MpdView.qml:410-417](quickshell/.config/quickshell/MpdView.qml#L410-L417)

La selección se conserva por nombre únicamente en `playlists`. En `addTo` se resuelve por posición. Si otro cliente crea una lista que altera el orden antes de confirmar, la canción puede terminar en otra lista.

**Corrección sugerida:** conservar el nombre seleccionado también en `addTo`, considerar la posición reservada para «Nueva lista…» y exigir una nueva selección si desaparece el destino.

### 2. [Importante] Los reintentos tras un conflicto pueden fallar indefinidamente

[MpdView.qml:109-115](quickshell/.config/quickshell/MpdView.qml#L109-L115) · [MpdView.qml:287-302](quickshell/.config/quickshell/MpdView.qml#L287-L302) · [MpdView.qml:403-406](quickshell/.config/quickshell/MpdView.qml#L403-L406)

Tras recibir el código de conflicto `12`, se conserva la instantánea obsoleta de `expected`. Las operaciones de borrar, quitar y renombrar pueden repetir el mismo conflicto incluso después de recargar la lista.

**Corrección sugerida:** propagar el código de conflicto a la vista, invalidar la operación y solicitar una nueva confirmación sobre el contenido actualizado. Conservar el texto introducido al renombrar.

### 3. [Importante] Una vista puede reproducir la lista de otra

[MpdView.qml:87-90](quickshell/.config/quickshell/MpdView.qml#L87-L90) · [MpdView.qml:187](quickshell/.config/quickshell/MpdView.qml#L187) · [MpdView.qml:317-319](quickshell/.config/quickshell/MpdView.qml#L317-L319) · [Mpd.qml:97-103](quickshell/.config/quickshell/Mpd.qml#L97-L103)

Las vistas comparten el estado global de la lista. Si una segunda vista abre otra lista, la primera todavía puede activar la reproducción y sustituir la cola con las pistas de la segunda.

**Corrección sugerida:** comprobar propietario (`Mpd.viewer`), nombre y estado `ready` antes de reproducir. Restringir la apertura y el cierre al propietario correspondiente. Añadir una prueba de regresión con dos vistas simultáneas.

### 4. [Importante] Los errores de lectura quedan ocultos en «Acciones»

[Mpd.qml:395-399](quickshell/.config/quickshell/Mpd.qml#L395-L399) · [MpdView.qml:188](quickshell/.config/quickshell/MpdView.qml#L188) · [MpdView.qml:397-399](quickshell/.config/quickshell/MpdView.qml#L397-L399)

Cuando falla la lectura de una lista, el modelo publica `error`, pero la interfaz continúa mostrando las acciones. Renombrar y Borrar pueden quedar inertes sin informar al usuario.

**Corrección sugerida:** representar explícitamente los estados de carga y error, deshabilitar las acciones indisponibles y ofrecer un reintento.

### 5. [Importante] Validación incompleta y pruebas de regresión no reproducibles

[egm_lite_checklist.md:84-92](.egm/2026-12-15-ipod-classic/egm_lite_checklist.md#L84-L92)

Quedan comprobaciones pendientes en el checklist.

- Registro de Quickshell y apertura y cierre del panel.
- MPRIS con el ancho nuevo.
- Apariencia con temas claro y oscuro.
- Carga independiente de `NowPlaying`.
- Prueba `[⚠️ UNVERIFIED]` de creación de «Árbol» mediante teclado y ratón.

El parche tampoco incorpora las pruebas declaradas en el entorno temporal.

**Corrección sugerida:** conservar pruebas reproducibles para los casos anteriores y registrar los resultados de las validaciones pendientes antes de cerrar la entrega.

## 2. Comprobaciones técnicas

| Comprobación | Resultado |
|---|---|
| Sintaxis shell mediante `bash -n` | ✅ Correcta |
| ShellCheck | ✅ Superado |
| Sintaxis Lua mediante `luac -p` | ✅ Correcta |
| Sintaxis de los seis QML mediante `qmlformat` | ✅ Correcta |
| Propiedades y tipos mediante `qmllint` | ⚠️ Advertencias de resolución de singletons |
| Paleta y colores fijos | ✅ Sin infracciones detectadas |
| Hyprland, Dvorak, rutas y Stow | ✅ Sin infracciones detectadas |
| Alcance y documentación | ✅ Sin cambios ajenos detectados |
| Validaciones empíricas del checklist | ❌ Pendientes |

Las advertencias de `qmllint` impiden certificar completamente la resolución de propiedades y señales. No se ejecutaron Quickshell, MPD ni pruebas interactivas.

## 3. Revisores ejecutados y archivos leídos

**Un único Goldfish Reviewer**, ejecutado mediante `spawn_agent` con `fork_turns: "none"`. Completó la revisión independiente con la rúbrica de `egm-lite` §4 A/B.

### Plugin EGM 0.2.0

- `docs/codex.md`
- `skills/egm-lite/SKILL.md`

### Artefactos EGM

Dentro de `.egm/2026-12-15-ipod-classic/`:

- `requisitos.md`
- `egm_lite_checklist.md`
- `design_draft.md`
- `diff.patch` — 2701 líneas completas.

### Archivos del parche

El revisor verificó los hashes de los nueve archivos.

| Archivo | Revisión |
|---|---|
| `COMANDOS.md` | ✅ |
| `quickshell/.config/quickshell/CoverFlow.qml` | ✅ |
| `quickshell/.config/quickshell/IpodList.qml` | ✅ |
| `quickshell/.config/quickshell/IpodWheel.qml` | ✅ |
| `quickshell/.config/quickshell/MediaCard.qml` | ✅ |
| `quickshell/.config/quickshell/Mpd.qml` | ✅ |
| `quickshell/.config/quickshell/MpdView.qml` | ✅ |
| `quickshell/.config/quickshell/scripts/mpd-listas.sh` | ✅ |
| `quickshell/CLAUDE.md` | ✅ |

### Archivos adicionales consultados

- `AGENTS.md`, `CLAUDE.md`, `install.sh`.
- `keybinds.lua`.
- `MediaPanel.qml`, `IndicatorBar.qml`, `CenteredText.qml`, `Theme.qml`, `Levels.qml`, `TimeBar.qml`, `NowPlaying.qml`.
- Manual local de `mpc`.

**Resultado final:** 0 bloqueantes, 5 importantes y 0 menores. Revisión exclusivamente de lectura, sin modificaciones ni recargas del escritorio.
