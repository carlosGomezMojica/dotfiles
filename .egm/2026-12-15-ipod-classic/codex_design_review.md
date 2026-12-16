# [❌ CAMBIOS REQUERIDOS]

Los cuatro revisores Goldfish completaron la revisión en contextos independientes. La consolidación arroja **2 bloqueantes, 7 importantes y 5 menores**.

El diseño necesita resolver principalmente la eliminación de álbumes, la protección de la cola de reproducción y la gestión de operaciones asíncronas de MPD.

**Documento revisado:** [design_draft.md](/home/withclay/dotfiles/.egm/2026-12-15-ipod-classic/design_draft.md).

Las referencias a `design_draft.md` y `requisitos.md` corresponden a `.egm/2026-12-15-ipod-classic/`. Los archivos QML corresponden a `quickshell/.config/quickshell/`.

## 1. Hallazgos consolidados

Los hallazgos coincidentes aparecen una sola vez, agrupados bajo el revisor más directamente relacionado.

### 🔭 Zoom Out — `egm-zoom-out`

**1. 🔴 Bloqueante — Falta quitar álbumes completos**

`design_draft.md:14,55-61,120` · `requisitos.md:14`

Los requisitos incluyen añadir y quitar canciones y álbumes. El diseño únicamente contempla quitar canciones individuales.

**Corrección sugerida:** definir cómo seleccionar y retirar un álbum, incluyendo canciones repetidas, intercaladas y ausentes. Verificar los archivos afectados y eliminar las posiciones en orden descendente.

Coinciden los cuatro revisores.

**2. 🟡 Importante — Estado compartido entre vistas y respuestas obsoletas**

`design_draft.md:50,101-104,124` · `shell.qml:4-13` · `Diary.qml:186-204`

Cada monitor dispone de una vista, pero `Mpd` guarda una única lista abierta. Incluso con un monitor, una respuesta tardía de la lista A podría reemplazar el contenido de B.

**Corrección sugerida:** identificar cada solicitud mediante vista, nombre y generación. Descartar respuestas obsoletas y reutilizar el mecanismo de lecturas pendientes de `Diary.qml`.

**3. 🟢 Menor — Pantalla intermedia innecesaria**

`design_draft.md:55-61` · `requisitos.md:20`

El gesto confirmado debería abrir directamente «Añadir a…». El diseño intercala una pantalla con una sola acción.

**Corrección sugerida:** abrir `addTo` directamente desde álbumes y canciones. Reservar `actions` para elementos con varias operaciones disponibles.

**4. 🟢 Menor — Reutilización del control de volumen**

`design_draft.md:81` · `Levels.qml:32-39`

Ya existe una función que ajusta el volumen relativamente y conserva sus límites.

**Corrección sugerida:** utilizar `Levels.nudgeVolume(0.02 * delta)`.

### 🔍 Design Critic — `egm-design`

**5. 🔴 Bloqueante — Posible pérdida de la cola de reproducción**

`design_draft.md:108,132` · `Mpd.qml:53-56`

La secuencia actual ejecuta `clear`, `add` y `play` mediante `execDetached`. Un fallo después de vaciar la cola puede dejarla vacía o incompleta sin informar al usuario. Tampoco se define qué sucede si todas las canciones están ausentes.

**Corrección sugerida:**

- Validar selección, índice y archivos disponibles antes de `clear`.
- Serializar las sustituciones de cola.
- Supervisar el resultado de cada comando.
- Transmitir listas grandes por entrada estándar desde el origen.
- Entrar en `playing` únicamente tras confirmar la reproducción.
- Definir el tratamiento de fallos posteriores a `clear`.

Probar expresamente que una lista sin canciones reproducibles conserva la cola existente.

**6. 🟡 Importante — Los errores pueden desaparecer al cerrar el popup**

`design_draft.md:15,112,124` · `MediaPanel.qml:40-55`

La escritura puede durar diez segundos, mientras que el aviso permanece tres segundos. Cerrar el panel o cambiar de pestaña durante la operación puede ocultar el fallo.

**Corrección sugerida:** asociar cada resultado a su operación y sesión de vista. Conservar los errores pendientes en `Mpd` hasta mostrarlos en una vista activa o emitir una notificación.

**7. 🟡 Importante — Resultado parcial de escritura indeterminado**

`design_draft.md:112-126,140`

El mensaje «Solo se añadió una parte» presupone que se guardó alguna canción. También puede fallar la primera, perderse la conexión o vencer el plazo sin conocer el resultado.

**Corrección sugerida:** comparar el contenido anterior y posterior respetando los duplicados. Distinguir éxito, fallo total, incorporación parcial y resultado desconocido. Evitar reintentos automáticos que puedan duplicar canciones.

**8. 🟡 Importante — Confirmación destructiva sobre una lista reemplazada**

`design_draft.md:67,116-122`

Mientras permanece abierta la confirmación, otro cliente podría borrar y volver a crear una lista con el mismo nombre. La operación terminaría borrando la nueva lista.

La ventana de riesgo abarca toda la interacción del usuario, además de los milisegundos reconocidos en el diseño.

**Corrección sugerida:** invalidar confirmaciones ante cambios relevantes y volver a comprobar la instantánea antes de ejecutar la operación destructiva.

**9. 🟢 Menor — Un giro puede terminar activando un botón**

`design_draft.md:77-78`

Si el usuario gira 40° y retrocede 40°, el desplazamiento angular neto es cero. La condición actual podría interpretar la liberación como clic.

**Corrección sugerida:** cancelar definitivamente el clic cuando se supere el umbral durante el gesto y reiniciar la referencia angular al regresar del centro al anillo.

### 🧩 Codebase Details — `egm-codebase-details`

**10. 🟡 Importante — Ciclo de actualización incompleto**

`design_draft.md:100-104,132` · `Mpd.qml:76-101,165-186`

El diseño identifica `stored_playlist` como disparador de actualización, pero deja sin definir la carga inicial y la reconexión. Además, `missing` depende de una biblioteca que puede cambiar independientemente de las listas.

**Corrección sugerida:** cargar los nombres al conectar, releer la lista vigente al reconectar y recalcular `missing` cuando se publique la biblioteca. Distinguir estados de carga, error y lista vacía.

**11. 🟡 Importante — Posible regresión del progreso de reproducción**

`design_draft.md:34,59,134` · `MpdView.qml:85-91,434-441` · `Mpd.qml:195-200`

La reescritura omite documentar el enlace entre `active` y `Mpd.watching`. El temporizador que actualiza el progreso depende de ese enlace.

**Corrección sugerida:** conservar explícitamente:

- El enlace de `active` con `Mpd.watching`.
- `TimeBar.position` con `Mpd.elapsed`.
- `TimeBar.length` con `Mpd.duration`.
- `onSeek` con `Mpd.seek`.

Verificar que el progreso avance durante la reproducción y que la actualización se detenga al cerrar la vista.

**12. 🟡 Importante — Cover Flow no cabe con sus dimensiones actuales**

`design_draft.md:42` · `MpdView.qml:19,154,170,285-316`

| Elemento | Altura |
|---|---:|
| Pantalla | 200 px |
| Cabecera | −22 px |
| Espacio disponible | 178 px |
| Cover Flow actual | −158 px |
| Margen | −6 px |
| Espacio para álbum y artista | **14 px** |

Las dos líneas actuales utilizan fuentes de 13 y 9 px, además de separación.

**Corrección sugerida:** especificar un tamaño reducido de carátula. Por ejemplo, 88 px permiten reservar 38 px para los metadatos manteniendo la fórmula actual del flujo.

**13. 🟢 Menor — Atribución incorrecta de consumidores**

`design_draft.md:34,38` · `MediaCard.qml:24,275-280` · `MpdView.qml:85` · `NowPlaying.qml:8-15,76-78`

`MediaCard` no invoca directamente `reset()`. Asimismo, `NowPlaying` no consume todas las propiedades enumeradas.

**Corrección sugerida:** corregir la descripción de dependencias y conservar las interfaces públicas necesarias.

### 🛠️ Implementation Readiness — `egm-implementation-readiness`

**14. 🟢 Menor — El plan necesita contratos y comprobaciones por entrega**

`design_draft.md:28-36,94,130-143,155-156` · `quickshell/CLAUDE.md:79`

El plan identifica las entregas, pero deja decisiones de integración y validación pendientes.

**Corrección sugerida:**

- Enumerar las rutas relativas completas y marcar cada archivo como creación o modificación.
- Definir propiedades y señales de selección, activación y clic derecho de `CoverFlow` e `IpodList`.
- Verificar `--` en cada comando de `mpc` antes de integrar las escrituras.
- Probar el foco mediante el recorrido real cápsula → popup. Exigir que «Árbol» se guarde exactamente una vez, incluidas las tildes, y resolver el camino alternativo si falla.
- Añadir comprobaciones por entrega y una prueba del componente de bloqueo sin bloquear la sesión.

La escritura con tildes merece especial atención durante la implementación, porque la alternativa propuesta ya reconoce esa limitación.

## 2. Comprobación de las reglas del repositorio

| Regla | Resultado | Evidencia |
|---|---|---|
| Hyprland exclusivamente mediante API Lua | ✅ Cumple | No propone cambios de configuración de Hyprland. |
| Colores procedentes de la paleta | ✅ Cumple | `design_draft.md:46`, `Theme.qml:16-29`. Todos los tokens indicados existen. |
| Ausencia de colores hexadecimales fijos | ✅ Cumple | `design_draft.md:46`. |
| Convención Dvorak H/S/N/T | ✅ Cumple | `design_draft.md:87-88`, `COMANDOS.md:3,78-80`. |
| Colisiones de atajos | ✅ Sin colisiones detectadas | `keybinds.lua:27,31,45`, `COMANDOS.md:18,78-80`. `A` y `P` son locales al reproductor. |
| Scripts con ruta completa desde Hyprland | ➖ No aplica | No introduce scripts ni llamadas nuevas desde Hyprland. |
| Tokens nuevos en todas las paletas, QML y Lua | ➖ No aplica | El diseño reutiliza tokens existentes. |
| Actualización documental | ✅ Prevista | `design_draft.md:36,136` incluye ambos documentos requeridos. |
| Stow e `install.sh` | ➖ No aplica | Los componentes pertenecen al paquete `quickshell` existente. |

La comprobación corresponde al diseño. La implementación y la actualización efectiva de documentación quedan pendientes.

## 3. Revisores ejecutados y archivos leídos

Los cuatro se ejecutaron mediante `spawn_agent` con `fork_turns: "none"`. Todos finalizaron satisfactoriamente.

### Lecturas comunes

Los cuatro revisores leyeron los siguientes archivos del plugin EGM 0.2.0:

- `docs/codex.md`
- `skills/egm-review/SKILL.md`
- `resources/execution_instructions.md`

Y del repositorio:

- `AGENTS.md`
- `CLAUDE.md`
- `quickshell/CLAUDE.md`
- `COMANDOS.md`
- `.egm/2026-12-15-ipod-classic/requisitos.md`
- `.egm/2026-12-15-ipod-classic/design_draft.md`

### Lecturas particulares

| Revisor | Persona | Estándar |
|---|---|---|
| Zoom Out | `agents/zoom_out.md` | `zoom-out-standard.md` |
| Design Critic | `agents/design_critic.md` | `feature-spec-standard.md` |
| Codebase Details | `agents/codebase_details.md` | `implementation-readiness-standard.md` |
| Implementation Readiness | `agents/implementation_readiness.md` | `implementation-readiness-standard.md` |

Los estándares pertenecen a `resources/document_standards/` del plugin instalado.

**Zoom Out**

Consultas y lecturas selectivas de:

- `Mpd.qml`, `MpdView.qml`, `MediaPanel.qml`, `MediaCard.qml`.
- `IndicatorBar.qml`, `Levels.qml`, `NowPlaying.qml`.
- `ThemePicker.qml`, `CalendarCard.qml`, `CalendarPanel.qml`.
- `DayNotes.qml`, `NetworkCard.qml`, `Diary.qml`, `shell.qml`.

**Design Critic**

- Lectura de `Mpd.qml` y `MediaPanel.qml`.
- Consultas parciales de `IndicatorBar.qml`, `MediaCard.qml` y `mpd/.config/mpd/mpd.conf`.

**Codebase Details**

- Lectura de `Mpd.qml`, `MpdView.qml`, `MediaCard.qml`, `MediaPanel.qml`, `NowPlaying.qml`, `Diary.qml` y `TimeBar.qml`.
- Consultas parciales de `shell.qml`, `IndicatorBar.qml`, `Levels.qml`, `DayNotes.qml`, `NetworkCard.qml`, `Theme.qml`, `mpd/.config/mpd/mpd.conf`, `install.sh` y `system/actualizar.sh`.

**Implementation Readiness**

- `Mpd.qml`.
- `MediaCard.qml:1-90`.

**Orquestador**

Además de los documentos comunes, comprobé directamente `hypr/.config/hypr/keybinds.lua`, `Theme.qml`, `Mpd.qml`, `MpdView.qml`, `MediaCard.qml`, `MediaPanel.qml`, `IndicatorBar.qml`, `Levels.qml`, `Diary.qml`, `NowPlaying.qml` y `shell.qml`.

## 4. Criterio para aprobar el diseño

Recomiendo resolver los dos bloqueantes y los siete importantes antes de iniciar la implementación. Los menores pueden incorporarse durante la siguiente revisión del borrador.

La revisión fue estática, en una sola pasada y limitada a los cuatro especialistas solicitados. Se tomó la sección «Entregas» de la línea 128 como inicio del plan de implementación.

**No se modificó ni creó ningún archivo, no se recargaron programas y no se ejecutaron pruebas contra el escritorio o MPD en vivo.**
