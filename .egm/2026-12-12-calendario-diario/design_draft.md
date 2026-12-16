# Diseño: tareas y notas del día en el calendario de Quickshell

* **Autor:** carlosGomezMojica
* **Fecha:** 2026-12-14 (triajes de las rondas 1, 2 y 3 de Codex aplicados; **diseño aprobado por el usuario**)
* **Requisitos:** [requisitos.md](./requisitos.md)
* **Línea base:** `56b5ba7`

## El problema

Las tareas y notas del día viven en el vault de Obsidian (`05 Diario/AAAA-MM-DD.md`), pero para apuntarlas hay que abrir Obsidian o nvim. El calendario de la barra (clic en el reloj) ya está a un clic y muestra el mes, pero no deja seleccionar un día ni ver o escribir nada de él. Hoy `05 Diario/` está vacía: el hábito no ha arrancado, en parte por ese coste de entrada.

## Resumen

Se añade al panel del calendario una segunda columna, "04 DÍA", ligada al día que se pulse en el mes (hoy por defecto). Muestra las secciones `## Tareas` y `## Notas` de la nota diaria de ese día y deja añadir, marcar, editar y borrar (hoy y futuro) o enviar tareas pendientes a hoy (días pasados). Toda lectura y escritura de la nota la hace un script Python nuevo, `quickshell/.config/quickshell/scripts/diario.py`, que el QML llama con `Process`, igual que `Ai.qml` llama a `scripts/ai-usage.py`. La nota en disco es la única fuente de verdad: el panel no guarda estado propio entre aperturas.

## Objetivos

1. Seleccionar un día pulsando su celda en el calendario; al abrir el panel vuelve a hoy.
2. Ver las tareas (`- [ ]`, `- [x]`, `- [>]`) y notas (`- texto`) de `## Tareas` y `## Notas` de la nota de ese día.
3. Hoy y días futuros: añadir tarea, añadir nota, marcar/desmarcar tarea, editar el texto en línea y borrar.
4. Días pasados: solo lectura, y por cada tarea `[ ]` un botón que la añade a `## Tareas` de hoy con un enlace al día de origen (`- [ ] texto ([[AAAA-MM-DD]])`) y la deja como `[>]` en la nota original.
5. Crear la nota desde la plantilla del vault solo cuando se añade lo primero; mirar un día no crea archivos.
6. No pisar cambios hechos en Obsidian o nvim: cada operación relee el disco, rechaza la orden si la nota cambió desde que se mostró y cambia solo el elemento afectado (salvo la ventana mínima con editores externos descrita en Riesgos).
7. Reflejar en el panel los cambios hechos fuera (Obsidian, nvim) mientras está abierto.

## No objetivos

- Mostrar o editar tareas de otras secciones de la plantilla (`Prioridades`, `Pendientes para mañana`): solo `## Tareas` y `## Notas`.
- Notas de varias líneas, Markdown enriquecido o enlaces `[[ ]]` clicables.
- Atajo de Hyprland o manejo completo con teclado (H/S/N/T); solo ratón y campos de texto.
- Cambiar la plantilla del vault, obsidian.nvim o `vault.lua`.
- Abrir la nota en Obsidian desde el panel (se puede añadir después).
- Otros calendarios (Google, CalDAV) y recordatorios.

## Plan técnico

```
ClockBar (teclado OnDemand fijo) ─clic─> CalendarPanel (PopupWindow, grabFocus)
                    └─ CalendarCard (Rectangle, ahora 2 columnas)
                          ├─ columna izquierda: 01 HOY · 02 CALENDARIO (celdas pulsables) · 03 AÑO
                          │       └─ selected: date ───────────────┐
                          └─ columna derecha: DayNotes (04 DÍA) <──┘
                                  └─ Diary (Item, uno por panel)
                                        ├─ Process leer ── /usr/bin/python3 diario.py leer AAAA-MM-DD ──> instantánea JSON
                                        ├─ Process escribir (una a la vez) ── diario.py <orden> … ──> JSON {ok, conflict, error}
                                        ├─ FileView(snapshot.path, watchChanges) ── fileChanged ──> leer
                                        └─ Timer 5 s (panel abierto) ──> leer
```

### Script `diario.py`

CLI sin dependencias fuera de la biblioteca estándar, ejecutado con `/usr/bin/python3` (no el shim de mise). Toda salida es una línea JSON en stdout; código de salida 0 siempre que pueda escribir JSON, con `{"ok": false, "error": "…"}` en los fallos para que el QML lo muestre.

**Resolución del vault**, en el mismo orden que `nvim/.config/nvim/lua/config/vault.lua:24-40`: `$OBSIDIAN_VAULT` → `~/Documentos/notas` → primer directorio (orden alfabético) dentro de `xdg-user-dir DOCUMENTS` que tenga `.obsidian/`; si `xdg-user-dir` no existe, falla o devuelve un directorio inexistente, se usa `~/Documents` (como `vault.lua:18-22`). Así nvim y el panel apuntan al mismo vault, y `OBSIDIAN_VAULT` permite probar contra una copia. **Diferencia deliberada con `vault.lua`**: si `OBSIDIAN_VAULT` está definida y no es un directorio con `.obsidian/`, el script da error en vez de seguir buscando, para que una prueba mal configurada nunca escriba en el vault real.

**Configuración del diario**, de `<vault>/.obsidian/daily-notes.json` con la misma paridad que `vault.lua:44-80`: `daily-notes.json` ausente → valores por defecto; presente pero ilegible o con JSON inválido → error de configuración en todas las órdenes (difiere de `read_json`, que lo trata como vacío, para no escribir en silencio en otra carpeta); carpeta `""`, `"/"` o que empiece por `"./"` → `diario` (como `folder()`, `vault.lua:53-58`), y se quitan `/` inicial y final; formato vacío → `YYYY-MM-DD`; plantilla (ruta con o sin `.md`, como `vault.lua:75`) inexistente → sin plantilla.
- El formato del nombre de archivo debe ser inequívoco y estable: solo se admite si contiene `YYYY`, `MM` y `DD` (meses numéricos: obsidian.nvim formatea `MMM`/`MMMM` en inglés, `daily/init.lua:27` y `moment/format.lua:123`, y el panel y nvim usarían archivos distintos), y por lo demás solo literales `[…]` y los separadores `-`, `_`, `.`, espacio y `/`. Se rechazan `YY`, `M`, `D`, `MMM`, `MMMM`, `HH`, `mm` y cualquier otro token, la `/` inicial y los segmentos `.` o `..` (en la plantilla sí valen todos los tokens). Si no, todas las órdenes devuelven error de configuración: evita que dos días compartan archivo (`YYYYMD`: 1-11 y 11-1) o que se repitan por siglo (`YY`).
- La nota y la plantilla, resueltas con `realpath`, deben quedar dentro del vault: `os.path.commonpath([vault, ruta]) == vault` (no un prefijo de texto); si no, error. Los enlaces simbólicos que creen alias se aceptan mientras el destino quede dentro del vault.
- `OBSIDIAN_VAULT` no se define hoy en ningún sitio del repo. Si se define, debe ir en el entorno de la sesión (`environment.d`) para que Quickshell y nvim lo hereden igual; se documenta en `quickshell/CLAUDE.md`.

**Formato de fecha (Moment.js)**: traductor mínimo de tokens `YYYY`, `YY`, `MMMM`, `MMM`, `MM`, `M`, `DD`, `D`, `dddd`, `ddd`, `HH`, `mm` y literales `[…]`, con nombres de días y meses en español en tablas propias (no depende del locale del sistema). Un token no soportado en el formato del nombre de archivo es un error explícito; en la plantilla se deja tal cual.

**Órdenes** (la fecha siempre `AAAA-MM-DD`):

| Orden | Efecto | Salida |
|---|---|---|
| `leer FECHA` | Lee la nota si existe | Instantánea `{ok, date, path, exists, version, tasks:[{line, raw, state, text}], notes:[{line, raw, text}]}` |
| `anadir-tarea FECHA RUTA TEXTO` | Añade `- [ ] TEXTO` al final de `## Tareas` | `{ok}` |
| `anadir-nota FECHA RUTA TEXTO` | Añade `- TEXTO` al final de `## Notas` | `{ok}` |
| `marcar FECHA VERSION LINEA RAW` | `[ ]` ↔ `[x]` en esa tarea | `{ok}` |
| `editar FECHA SECCION VERSION LINEA RAW TEXTO` | Sustituye el texto, conserva la casilla o la viñeta | `{ok}` |
| `borrar FECHA SECCION VERSION LINEA RAW` | Quita el elemento (su línea y sus líneas sangradas) | `{ok}` |
| `enviar FECHA VERSION LINEA RAW DESTINO` | Añade `- [ ] texto ([[FECHA]])` a `## Tareas` de `DESTINO` si no está ya; luego cambia la original a `[>]` | `{ok}` |

- `state` ∈ `" "`, `"x"`, `">"` (`X` se lee como `x`). `line` es el índice 0 de la línea en el archivo; `raw`, la línea literal.
- `SECCION` ∈ `tareas`, `notas` (`marcar` y `enviar` implican `tareas`). `VERSION` es el sha1 de la ruta canónica de la nota más su contenido, tal como lo devolvió `leer`; una nota inexistente tiene como versión el sha1 de su ruta más un marcador de ausencia.
- `RUTA` (altas) es `snapshot.path`: el script exige que sea igual a la ruta canónica que resuelve ahora; si no (cambió la carpeta, el formato o el vault), conflicto. El contenido sí puede haber cambiado: un alta no depende de líneas concretas. Así, un cambio de vault, carpeta o contenido entre la lectura y la orden se detecta igual.
- **Localizar la línea (versión estricta)**: si la versión actual no es igual a `VERSION`, la orden devuelve `{"ok": false, "conflict": true, "error": "la nota cambió; vuelve a intentarlo"}` sin tocar nada y el QML relee. No hay búsqueda por texto. Con la versión igual, la línea `LINEA` debe ser exactamente `RAW`, del tipo de la sección (tarea o nota) y estar dentro de la sección pedida (primera aparición reconocida); si no, error. Consecuencia aceptada: justo después de guardar en Obsidian, un clic puede devolver conflicto y hay que repetirlo (el panel ya habrá releído por `FileView`).
- **Elemento**: la línea `- …` de nivel superior más las líneas siguientes con sangría (sublistas, continuaciones) hasta la primera línea en blanco o sin sangría. Una línea que abre o cierra una cerca de código (`^ {0,3}(```|~~~)`) termina siempre el elemento y nunca es continuación. `marcar` y `editar` cambian solo la primera línea; `borrar` quita el elemento entero. Si tras el bloque hay una línea en blanco seguida de una línea con sangría (continuación separada), `borrar` devuelve error "edítala en Obsidian". `leer` devuelve en cada fila `extra` = número de líneas sangradas, que el panel muestra como "+N".
- **Secciones**: se ignoran el frontmatter (`---` … `---` al inicio) y los bloques de código cercados (```` ``` ```` / `~~~`). Una sección empieza en un encabezado `## Tareas` / `## Notas` (sin distinguir mayúsculas, recortando espacios; si se repite, cuenta el primero) y acaba en el siguiente encabezado ATX de nivel 1 o 2 (`^#{1,2}(\s|$)`, también el `##` vacío) o al final. Los `###` de dentro se conservan y no la cortan. Tareas: `^- \[([ xX>])\] (.*)$`. Notas: `^- (.+)$` que no sea tarea. Las demás líneas de la sección (texto libre, sublistas) se conservan y no se muestran. Lo que hay fuera de las dos secciones (Prioridades, Pendientes para mañana…) nunca se modifica.
- **Cercas sin cerrar**: si la nota tiene un bloque de código abierto que no se cierra, las órdenes de escritura devuelven error "la nota tiene un bloque de código sin cerrar" (`leer` sí funciona y no muestra nada tras la cerca).
- **Insertar**: tras el bloque del último elemento de la sección (o justo bajo el encabezado si está vacía), antes de las líneas en blanco finales. `anadir-nota` en una nota sin `## Notas` la crea al final. Si falta `## Tareas`, se crea antes de `## Notas` si esta existe; si faltan las dos, al final, separadas por una línea en blanco (orden: Tareas, Notas).
- **Crear la nota**: solo en `anadir-*` y en el destino de `enviar`. Se renderiza la plantilla: `{{date}}` con el formato del diario, `{{date:FMT}}` con el traductor, `{{title}}` con el nombre del archivo, `{{time}}` como `HH:mm`; cualquier otro `{{…}}` se deja intacto. Sin plantilla: `# <fecha>`. Si `05 Diario/` no existe, se crea.
- **Texto**: se recorta y se sustituyen los saltos de línea por espacios; vacío → error. Una nota (`anadir-nota`, `editar notas`) que empiece por `[ ]`, `[x]`, `[X]` o `[>]` se rechaza con "eso es una tarea: añádela en Tareas", porque al releerla se clasificaría como tarea.
- **Exclusión entre instancias**: cada orden de escritura toma un `flock` exclusivo sobre el **directorio raíz del vault** (`os.open(vault, os.O_RDONLY)` + `fcntl.flock`) durante todo leer → modificar → escribir. Es el mismo para cualquier proceso que resuelva ese vault, sea cual sea su entorno, y no crea archivos. Espera como máximo 5 s (`LOCK_EX | LOCK_NB` en bucle); si no lo consigue, error "la nota está ocupada". Cubre los paneles de varios monitores y la CLI.
- **Escritura atómica**: se escribe un temporal en la misma carpeta (`tempfile.mkstemp`). Nota existente: justo antes de publicar se **relee el contenido** y se compara con el leído; si difiere (Obsidian o nvim guardaron entretanto) → conflicto sin escribir; si es igual, `os.replace`. Nota nueva: se publica con `os.link(tmp, destino)`, que falla si el destino apareció entretanto (p. ej. Obsidian la creó); en ese caso → conflicto. El temporal se borra siempre. Las líneas se manejan con su propio final (`splitlines(keepends=True)`), así que las líneas ajenas conservan sus bytes aunque haya finales mixtos; las líneas nuevas usan el final dominante (`\r\n` o `\n`). Se conservan el salto final, los permisos (`st_mode` del original) y UTF-8. Queda una ventana mínima entre releer y `os.replace` frente a editores que no usan el `flock` (ver Riesgos).
- **Hoy**: la fecha local del sistema; para pruebas, la variable `DIARIO_HOY=AAAA-MM-DD` la sustituye.
- **Variables solo para pruebas**: `DIARIO_HOY`, `DIARIO_FALLAR_TRAS_COPIAR=1` (falla entre los dos pasos de `enviar`), `DIARIO_RETRASO_ESCRIBIR=N` (espera N s después de comprobar el estado del destino y antes de publicar con `os.replace`/`os.link`) y `DIARIO_RETRASO_LEER=N` (espera N s antes de responder a `leer`). Se documentan como tales en `quickshell/CLAUDE.md`.
- **Días pasados**: `anadir-*`, `marcar`, `editar` y `borrar` sobre una fecha anterior a hoy devuelven error (defensa en el script, además de la UI). `enviar` solo acepta tareas `[ ]`, exige `FECHA < DESTINO` y `DESTINO == hoy` (si el clic cruzó medianoche → conflicto y el panel relee) y que las rutas canónicas de origen y destino sean distintas.
- **`enviar` idempotente con procedencia**: la copia lleva un enlace de Obsidian al día de origen: `- [ ] TEXTO ([[FECHA]])`, con `FECHA` en el formato del nombre de la nota (sin carpeta), para que en Obsidian se pueda saltar al origen. Dentro del mismo `flock`, (a) se cuentan `movidas` = número de `- [>] TEXTO` en `## Tareas` del origen y `copias` = número de tareas, en cualquier estado (`[ ]`, `[x]`, `[>]`), cuyo texto sea exactamente `TEXTO ([[FECHA]])` en `## Tareas` de `DESTINO`; si `copias > movidas`, la copia de este envío ya existe (reintento) y no se añade; si no, se añade (creando la nota si hace falta); (b) se marca la original `[>]`. Si (b) falla, el botón sigue disponible y reintentar no duplica, aunque la copia se haya marcado entretanto. Una tarea independiente con el mismo texto pero sin el enlace no cuenta como copia. Para probarlo, `DIARIO_FALLAR_TRAS_COPIAR=1` hace que el script falle entre (a) y (b).

### QML

**`Diary.qml`** (nuevo, `Item` no singleton, uno por panel; `Item` porque contiene `Process`, `FileView` y `Timer`):
- Entrada: `date` (string `AAAA-MM-DD`, el día seleccionado), `active` (panel visible), `holdUpdates` (hay una edición en línea abierta).
- Toda orden se lanza con argumentos (no por stdin); el texto de las tareas aparece unos milisegundos en la línea de órdenes del proceso (ver Riesgos). Salida: `snapshot` (la instantánea de `leer`: `date`, `path`, `version`, `exists`, `tasks`, `notes`), `ready`, `busy`, `error`, `errorDate`.
- Comando: `["/usr/bin/python3", Quickshell.shellDir + "/scripts/diario.py", …]`, como `Ai.qml:12`.
- `generation` se incrementa al cambiar de día, al abrir y al cerrar el panel. Un resultado (instantánea o error) solo se publica si `active` y su `generation` es la vigente. `refresh()` lanza `Process` `leer date` con la `generation` vigente; la respuesta se descarta si su `date` no es el día seleccionado o su `generation` no es la vigente. Si se pide un `refresh()` con una lectura en curso (aviso de `FileView`, sondeo o tras una escritura), se marca un único `pending` y se relanza al terminar.
- **Lectura fallida**: la vista se conserva, `ready = false` (acciones y altas desactivadas), se vacía `pendingSnapshot` y el error se muestra; la siguiente lectura válida reactiva.
- **Instantánea atómica**: al cambiar `date`, al abrir o al cerrar el panel, se vacían `snapshot` y `pendingSnapshot` y `ready = false`; con `ready` falso las acciones de fila y los campos de alta están desactivados. Una lectura válida publica la instantánea entera de una vez y pone `ready = true`. Si `holdUpdates` es verdadero, la instantánea nueva se guarda en `pendingSnapshot` y se publica al terminar la edición, solo si sigue siendo del día seleccionado y de la `generation` vigente. Las acciones solo se aceptan si `ready` y `snapshot.date` es el día seleccionado.
- **Escritura**: una sola orden en curso por panel (sin cola). Las órdenes de fila usan `snapshot.date` y `snapshot.version`, nunca el día seleccionado; las altas usan `snapshot.date`. Mientras `busy`, los iconos de acción se atenúan y Enter en los campos no hace nada (el texto se conserva). Tras cada orden, `refresh()`. Si `ok` es falso, `error` = mensaje y `errorDate` = la fecha de la orden (se borra a los 4 s, en la siguiente acción o al cambiar de día); si `conflict`, además relee.
- **Fin del proceso**: el resultado se procesa en `Process.onExited(exitCode, exitStatus)` leyendo el texto del `StdioCollector` (si aún no ha llegado, se espera a `streamFinished`; se procesa una sola vez por ejecución). En Quickshell 0.3.2 son señales separadas; `Ai.qml` solo usa `streamFinished`, que no basta. Código ≠ 0, salida vacía o JSON inválido → `error` "no se pudo leer la nota" (o "no se pudo guardar"), sin tocar los datos mostrados.
- **Fin de una escritura**: al terminar cualquier escritura (con éxito o no) se incrementa `generation`, se vacía `pendingSnapshot`, `ready = false` y se lanza una lectura nueva; ninguna lectura anterior a la escritura se publica.
- **Comando configurable**: `property var command` (por defecto `["/usr/bin/python3", Quickshell.shellDir + "/scripts/diario.py"]`), para probar fallos en la instancia aislada; `DayNotes` expone `property alias diary`.
- **Plazo**: un `Timer` de 10 s por ejecución; si vence, `running = false` y error "tiempo agotado" (cubre también un fallo de arranque que no emita `exited`). Tras una escritura de resultado incierto (tiempo agotado, salida inválida), `ready = false` hasta la siguiente lectura válida: no se puede repetir sin releer.
- `FileView { path: active && ready && snapshot.exists ? snapshot.path : ""; watchChanges: true; onFileChanged: diary.refresh() }` para cambios externos (`Theme.qml:35-43`), y un `Timer` de 5 s que refresca mientras `active` (cubre creación, borrado y reemplazo de la nota por otros programas, que `FileView` no ve si el archivo no existía).
- Se refresca al cambiar `date` y al pasar `active` a verdadero.

**Contrato entre componentes**: `CalendarPanel` pasa `active: root.visible` a `CalendarCard`, que lo pasa a `DayNotes`, que lo pasa a `Diary`. `CalendarCard` pasa `selected` (como `AAAA-MM-DD`) y `today` (derivado de `now`) a `DayNotes`. `DayNotes` emite `closeRequested()`; `CalendarCard` la reemite y `CalendarPanel` hace `open = false`.

**`CalendarCard.qml`** (modificado):
- `property date selected: new Date()`. `resetMonth()` sigue cambiando solo el mes (lo usa el título del mes, `CalendarCard.qml:171`, que no cambia el día seleccionado). Función nueva `resetToday()` = mes actual + `selected` hoy; `CalendarPanel` la llama al abrirse en lugar de `resetMonth()`.
- Cada celda guarda su `date` y añade `selected`; `MouseArea` en la celda: pulsar selecciona ese día (si es de otro mes, también cambia `shown` a ese mes).
- Estilo: hoy conserva su anillo de 1 px `Theme.accent` con relleno `Qt.alpha(Theme.accent, 0.08)` (`CalendarCard.qml:225-233`). El día seleccionado (también si es hoy) lleva relleno sólido `Theme.accent` y el número en `Theme.bg`. Cursor de mano en las celdas.
- La tarjeta pasa a dos columnas: la actual (ancho 260 de contenido) y `DayNotes` (ancho 260), separadas por una línea vertical `Theme.panelBorder`. `implicitWidth` = 2 × 260 + separador + padding. La altura la sigue marcando la columna izquierda; `DayNotes` llena exactamente esa altura.

**`DayNotes.qml`** (nuevo):
- Cabecera "04 DÍA" con el estilo de etiqueta del calendario y la fecha seleccionada en largo (`dddd d 'de' MMMM`, capitalizada); si es pasado, `StatusPill` "solo lectura" en `Theme.muted`.
- Bloque "TAREAS": lista. Fila: icono de casilla (Nerd Font: vacía, marcada `Theme.success`, movida `Theme.muted`), texto (`Theme.text`; hecha o movida en `Theme.muted` y tachada). Al pasar el ratón por una fila editable aparecen los iconos editar y borrar; en días pasados, en las `[ ]`, el icono enviar a hoy (`Theme.accent`). Pulsar la casilla marca. Debajo, `TextInput` "Nueva tarea…" (solo editable); Enter añade, Escape vacía.
- Bloque "NOTAS": igual, viñeta `•` en lugar de casilla; sin marcar.
- Las filas con líneas sangradas muestran "+N" en `Theme.muted` tras el texto, para que se vea lo que borra `borrar`.
- Edición en línea: el texto de la fila se cambia por un `TextInput` con el texto actual y foco; Enter guarda (`editar`), Escape cancela. Solo una fila en edición a la vez; mientras dura, `Diary.holdUpdates` es verdadero, así que el sondeo no recrea la lista ni borra el borrador.
- Estado vacío: "Sin nota para este día" (`Theme.muted`). Error: una línea en `Theme.error` al pie, elidida a una línea.
- Todo texto que venga del vault se pinta con `textFormat: Text.PlainText`.
- **Alto**: cabecera y pie de error de alto fijo; Tareas y Notas se reparten el resto 60/40. Cada bloque es su título, un `ListView` (`clip: true`, scroll con la rueda) que ocupa lo que sobra y su campo de alta fijo debajo. Las listas largas nunca agrandan el panel.
- **Foco y Escape**: `forceActiveFocus()` al pulsar un campo, como `NetworkCard.qml:346`. El `TextInput` de edición en línea consume Escape (cancela) y Enter (guarda). En un campo de alta, Escape vacía el texto si lo hay y, si está vacío, emite `closeRequested()`. Fuera de los campos no hay foco de teclado; el panel se cierra con clic fuera, como hoy. Cambiar de día o cerrar el panel descarta la edición en curso y el texto de los campos de alta.
- Colores solo de `Theme`; tipografía `Theme.font`. Los componentes de etiqueta (`Label`, `Heading`) se definen localmente en `DayNotes.qml` con el mismo estilo que en `CalendarCard.qml:65-101`, como hace cada tarjeta del repo.

**`CalendarPanel.qml`** (modificado): al hacerse visible llama a `card.resetToday()` (en lugar de `resetMonth()`), pasa `active: root.visible` y atiende `closeRequested()`.

**`ClockBar.qml`** (modificado): `WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand` fijo, como `IndicatorBar.qml:27-30` y por la misma razón documentada en `quickshell/CLAUDE.md:51` (sin él Hyprland no da el teclado al popup); comentario de que no se cambia al abrir el panel (reconfigurar la capa cierra el popup). El popup no cambia de anclaje: crece hacia la izquierda porque está alineado a la derecha (`anchor.gravity: Top | Left`).

## Alternativas consideradas

- **Todo en QML/JS con `FileView.setText`** — Rechazado por el autor: la reescritura parte de la copia en memoria y puede pisar un cambio reciente de Obsidian; la plantilla y las fechas en español en JS; no se puede probar fuera del panel. El shell ya usa Python (`ai-usage.py`).
- **Script bash con sed/awk** — Rechazado por el autor: la edición por texto exacto (corchetes, tildes, espacios), el JSON y la plantilla son frágiles en shell.
- **Escribir en las secciones de la plantilla (Prioridades, Trabajo)** — Rechazado por el autor: mezcla lo escrito a mano con lo del panel; Prioridades limita a 3.
- **Dejar la tarea original igual al enviarla / borrarla** — Rechazado por el autor: duplicados al reenviar / se pierde el historial del día.
- **Bloque debajo o alternando con AÑO** — Rechazado por el autor: el panel crecería mucho en alto / esconde el bloque AÑO.
- **Leer el vault de `~/.config/obsidian/obsidian.json`** — Descartado en el diseño: divergiría de nvim (`vault.lua`) cuando haya varios vaults; se replica el orden de nvim.

## Riesgos

- **Plantilla con `- [ ]` en Prioridades y Pendientes para mañana**: no aparecen en el panel. Puede confundir que haya pendientes "invisibles"; asumido como no objetivo.
- **Obsidian con la nota abierta y sin guardar**: Obsidian guarda casi en cada tecla, así que el riesgo es bajo; nvim con el buffer modificado avisará con `W12` al volver a él. Obsidian y nvim no usan el `flock`: entre la relectura del contenido y `os.replace` queda una ventana mínima en la que un guardado externo se perdería. Se acepta.
- **Procedencia en `enviar`**: la copia se reconoce por su texto más el enlace `([[FECHA]])`. Si el usuario edita el texto de la copia tras un fallo parcial de `enviar` (requiere que falle `os.replace` entre dos escrituras) y reintenta, se añadiría otra. Se acepta.
- **Texto en la línea de órdenes**: `TEXTO` y `RAW` van como argumentos del proceso y son visibles en `/proc` unos milisegundos. Equipo de un solo usuario; se acepta frente a la complejidad de escribir por stdin (CONTEST del hallazgo 11 de la ronda 3).
- **Conflictos tras editar fuera**: con la versión estricta, un clic justo después de guardar en Obsidian puede devolver "la nota cambió"; el panel relee y basta repetirlo.
- **`[>]`**: Obsidian lo muestra como casilla marcada sin estilo especial (depende del tema). Es la convención de bullet journal; se acepta.
- **Teclado en el `PopupWindow`**: el precedente de `NetworkCard` indica que recibe teclas con `grabFocus`; si el foco falla con varios campos, habría que pasar el panel a `WlrLayershell` con foco exclusivo (fuera de este diseño).
- **Latencia**: un proceso Python por acción (~30-50 ms). Aceptable para clics.
- **Cambio de día a medianoche con el panel abierto**: `editable` se recalcula con `now` (reloj por minutos), así que un día pasa a solo lectura en el minuto siguiente.

## Implementación detallada

| Archivo | Cambio | Por qué |
|---|---|---|
| `quickshell/.config/quickshell/scripts/diario.py` (nuevo, ejecutable) | CLI descrita arriba | Lógica de lectura/escritura fuera del QML, probable desde la terminal |
| `quickshell/.config/quickshell/Diary.qml` (nuevo) | Instantánea del día + `Process` de lectura y de escritura (una a la vez) + `FileView` y `Timer` | Separar datos de la vista |
| `quickshell/.config/quickshell/DayNotes.qml` (nuevo) | Columna "04 DÍA" | Vista de tareas y notas |
| `quickshell/.config/quickshell/CalendarCard.qml` | `selected`, celdas pulsables, segunda columna | Selección de día y ubicación decidida |
| `quickshell/.config/quickshell/CalendarPanel.qml` | `resetToday()` al abrirse, `active`, `closeRequested()`; sin cambios de anclaje | Datos frescos al abrir y cierre con Escape |
| `quickshell/.config/quickshell/ClockBar.qml` | `WlrLayershell.keyboardFocus: OnDemand` fijo | Que el popup reciba teclado |
| `quickshell/CLAUDE.md` | Sección del calendario: día seleccionado, columna 04 DÍA, `diario.py` y sus órdenes, formato de la nota | Documentación por paquete |
| `COMANDOS.md` | Fila "Calendario" en "Teclas dentro de los paneles" (Enter añade o guarda; Escape cancela, vacía o cierra) y entrada de `diario.py` con su invocación completa (`/usr/bin/python3 ~/.config/quickshell/scripts/diario.py <orden> …`), la misma que usa el panel | Referencia de comandos |

Orden de implementación (la config está enlazada en vivo; cada paso deja el shell funcionando):
1. `diario.py` y pruebas en terminal con `OBSIDIAN_VAULT` apuntando a una copia del vault en el scratchpad.
2. `ClockBar` con `OnDemand` fijo y prueba de foco mínima: un `TextInput` provisional dentro de la tarjeta del calendario; el usuario confirma escribir, Enter, Escape y el cierre por clic fuera. Si no funciona, se para y se replantea.
3. `Diary.qml` + `DayNotes.qml` sin enlazar aún.
4. `CalendarCard.qml` / `CalendarPanel.qml`: selección y segunda columna.
5. Documentación.

## Validación

Pruebas del script (automatizables desde la terminal): se copia el vault a `$SCRATCH/vault` (`cp -a`), se exporta `OBSIDIAN_VAULT=$SCRATCH/vault` y `DIARIO_HOY=2026-12-20` (HOY). `F` = 2026-12-22, `P` = 2026-12-18. Antes de cada prueba que escribe, se comprueba con `os.path.commonpath` que el `path` de `leer` está dentro de `$SCRATCH/vault`; si no, se aborta.

| # | Nota de entrada | Orden | Resultado esperado |
|---|---|---|---|
| T1 | `F` no existe | `leer F` | `{ok:true, exists:false, tasks:[], notes:[]}`; no se crea archivo |
| T2 | `F` no existe | `leer F` → `R`; `anadir-tarea F R "comprar pan"` | Se crea `05 Diario/F.md` desde la plantilla: `fecha: F`, título `# <díasemana> <D> de <mes>` en español y minúsculas, secciones de la plantilla intactas, y al final `## Tareas` con `- [ ] comprar pan` |
| T3 | T2 | `anadir-nota F R "llamar a Ana"` | `## Notas` tras `## Tareas` con `- llamar a Ana` |
| T3b | `F2` = 2026-12-23 sin nota | `leer F2` → `R2`; `anadir-nota F2 R2 "idea"`; luego `anadir-tarea F2 R2 "tarea"` | Tras la primera: nota desde la plantilla con solo `## Notas` al final; tras la segunda: `## Tareas` justo antes de `## Notas`; resto de la plantilla intacto |
| T4 | T3 | `marcar F <ver> <línea> "- [ ] comprar pan"` | La línea pasa a `- [x] comprar pan`; el resto del archivo idéntico (`diff`) |
| T5 | T4 | `editar F tareas <ver> <línea> "- [x] comprar pan" "comprar pan integral"` | `- [x] comprar pan integral` |
| T6 | T5 | `borrar F notas <ver> <línea> "- llamar a Ana"` | La línea desaparece; `## Notas` queda |
| T7 | T5 + se insertan 2 líneas al principio de `## Trabajo` después de `leer` | `marcar` con la versión y línea viejas | `conflict:true`, archivo sin cambios; tras un `leer` nuevo, `marcar` funciona |
| T8 | `## Tareas` con dos `- [ ] repetida` | se borra una a mano tras `leer`; `borrar` con la versión vieja | `conflict:true`; la que queda se conserva |
| T9 | Nota con `- [ ]` en Prioridades y Pendientes para mañana, un `### sub` dentro de Tareas, una tarea con una sublista sangrada y un bloque ```` ``` ```` con `## Tareas` dentro | `leer`, `anadir-tarea`, `borrar` de la tarea con sublista | Solo se leen y tocan las de `## Tareas` real; el `###` no corta la sección; el alta va tras la sublista; `borrar` quita la tarea con su sublista; Prioridades, Pendientes y el bloque de código intactos |
| T9b | Nota con una cerca ```` ``` ```` sin cerrar | `anadir-tarea` | Error "bloque de código sin cerrar"; archivo sin cambios |
| T9d | Nota con una tarea, una línea en blanco y luego una línea sangrada; y una nota con un `##` vacío tras `## Tareas` | `borrar` esa tarea; `anadir-tarea` | Error "edítala en Obsidian" en el primero; en el segundo el `##` vacío cierra `## Tareas` y el alta va antes de él |
| T9e | Tarea seguida de una cerca ```` ``` ```` con un espacio de sangría y su bloque | `borrar` la tarea | El bloque de código queda íntegro |
| T9c | Nota con `- [ ] prio` en `## Prioridades` | `marcar` con versión válida y el índice de esa línea | Error (fuera de `## Tareas`); archivo sin cambios |
| T10 | `P` con `- [ ] vieja` | `leer P` → `RP`; `anadir-tarea P RP x`, `marcar P …`, `editar P …`, `borrar P …` | Error "día pasado"; archivo sin cambios |
| T11 | `P` con `- [ ] vieja` | `enviar P <ver> <línea> "- [ ] vieja" HOY` | HOY tiene `- [ ] vieja ([[2026-12-18]])` en `## Tareas` (nota creada si no existía); en `P`, `- [>] vieja` |
| T11c | HOY ya tiene `- [ ] vieja` (escrita a mano, sin enlace); `P` con `- [ ] vieja` | `enviar` | HOY tiene las dos: la suya y `- [ ] vieja ([[2026-12-18]])` |
| T13b | `P` con dos `- [ ] x` | `enviar` una, `leer`, `enviar` la otra | Dos copias `- [ ] x ([[2026-12-18]])` en HOY y dos `[>]` en `P` |
| T11b | `P` con `- [ ] x` | `enviar … ` con `DESTINO` = 2026-12-19 (≠ HOY) | `conflict:true`; nada cambia |
| T12 | T11 | `enviar` otra vez sobre la `[>]` | Error "la tarea ya se envió"; hoy sin duplicado |
| T13 | `P` con `- [ ] otra` | `DIARIO_FALLAR_TRAS_COPIAR=1 enviar …`; se marca a mano la copia como `[x]`; luego `enviar …` sin la variable | Primera: error, hoy con `- [ ] otra ([[2026-12-18]])`, `P` sin cambiar; segunda: `P` con `[>]` y una sola copia (la `[x]`) en hoy |
| T14 | `F` existe | `anadir-tarea F R a` con `XDG_RUNTIME_DIR` normal y `anadir-tarea F R b` con `env -u XDG_RUNTIME_DIR`, lanzadas a la vez (`&`), y lo mismo con `DIARIO_RETRASO_ESCRIBIR=1` en la primera | Las dos líneas presentes en ambos casos |
| T15 | — | `anadir-nota F R "[ ] no"` | Error "eso es una tarea"; archivo sin cambios |
| T16 | Nota con finales CRLF y modo 600 | `anadir-tarea` | Sigue en CRLF y con modo 600 |
| T17 | `daily-notes.json` de la copia con `format` = `YYYY-MM`, `YYYYMD`, `YY-MM-DD`, `YYYY/MM/../DD`, `YYYY-MM-DD HH`, `YYYY-MMM-DD` y `YYYY-MMMM-DD` (uno por ejecución) | `leer F` | Error de configuración en todos |
| T17b | `daily-notes.json` de la copia con JSON inválido | `leer F` | Error de configuración (no se usa `diario/`) |
| T18 | Nota con finales mixtos (`\n` y `\r\n`) | `anadir-tarea` | Las líneas ajenas conservan sus bytes (`cmp` fuera de la línea nueva) |
| T19 | `OBSIDIAN_VAULT=/ruta/inexistente` | `leer F` | Error "OBSIDIAN_VAULT no es un vault"; no se toca el vault real |
| T21 | `leer F` con `format` `YYYY-MM-DD`; se cambia `folder` en la copia | `anadir-tarea F <ruta vieja> x` | `conflict:true`; no se crea nada en la carpeta nueva |
| T22 | `OBSIDIAN_VAULT=$SCRATCH/vault`; existe también `$SCRATCH/vault-otro` | comprobación de pertenencia de las pruebas | Rechaza rutas de `vault-otro` (comparación por `commonpath`) |
| T20 | `F3` = 2026-12-24 sin nota | `leer F3` → `R3`; `DIARIO_RETRASO_ESCRIBIR=2 anadir-tarea F3 R3 z &`; durante la espera se crea `F3.md` a mano | `conflict:true`; la nota creada a mano queda intacta (`cmp`) |

QML (habilidad `validar-cambios`): recargar Quickshell y comprobar el registro de `qs` sin errores ni avisos de los archivos nuevos. No se arranca una segunda instancia de `qs` con `OBSIDIAN_VAULT` (duplicaría las barras).

Pruebas manuales del usuario en el panel, **sobre el vault real**: el usuario aún no lo mantiene y acepta probar en él (decisión del 2026-12-14). Antes de empezar se anota qué hay en `05 Diario/` (hoy, vacía) para borrar al final las notas de prueba. Seleccionar días (también de otro mes), añadir/marcar/editar/borrar tareas y notas en hoy y en un día futuro, Enter/Escape en cada campo, cambiar de día con una edición abierta (se descarta), editar una fila mientras pasa el sondeo de 5 s (el borrador no se pierde), editar una fila y cambiar de día (cabecera, filas y altas son del día nuevo), pulsar el título del mes (no cambia el día seleccionado), lista larga (scroll sin agrandar el panel), editar la nota en Obsidian con el panel abierto (se refleja en ≤ 5 s), día pasado (solo lectura y enviar a hoy; para tener un día pasado con tareas se crea a mano una nota de prueba con `diario.py` y `DIARIO_HOY`), dos monitores.
