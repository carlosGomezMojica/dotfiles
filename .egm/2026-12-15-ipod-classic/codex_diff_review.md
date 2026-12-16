## 1. Veredicto: [❌ CAMBIOS REQUERIDOS]

El Goldfish detectó **cinco hallazgos, cuatro importantes y uno menor**. El principal riesgo es borrar canciones equivocadas si otro cliente modifica concurrentemente la cola de MPD.

## 2. Hallazgos

### 1. Importante — Borrado inseguro ante modificaciones concurrentes

[mpd-listas.sh:166–175](quickshell/.config/quickshell/scripts/mpd-listas.sh#L166) y [mpd-listas.sh:185–193](quickshell/.config/quickshell/scripts/mpd-listas.sh#L185)

Tanto el reemplazo de la cola como su recuperación borran canciones por posición y después únicamente comprueban la cantidad restante. Si otro cliente reordena canciones entre la lectura y `del`, pueden eliminarse pistas equivocadas y comunicarse éxito.

**Corrección sugerida:** borrar mediante los identificadores capturados y verificar la secuencia completa de identificadores y archivos resultante. Añadir una prueba concurrente que conserve la longitud de la cola.

### 2. Importante — Acciones de listas deshabilitadas indefinidamente

[MpdView.qml:239–246](quickshell/.config/quickshell/MpdView.qml#L239) y [MpdView.qml:87–90](quickshell/.config/quickshell/MpdView.qml#L87)

Si se pulsa `P` mientras se carga una lista para renombrarla o eliminarla, `onPlaylistChanged` descarta la respuesta porque `playing` está encima. Al regresar con MENU, el nombre solicitado sigue siendo el mismo y la lectura no se repite.

También puede quedar una entrada obsoleta si llega `gone` durante ese intervalo.

**Corrección sugerida:** al recuperar la entrada, comprobar `gone` y completar la instantánea pendiente si ya está disponible, preservando las instantáneas previamente capturadas.

### 3. Importante — Pérdida de avisos con el panel cerrado

[MpdView.qml:800](quickshell/.config/quickshell/MpdView.qml#L800)

Cada cambio de aviso ejecuta `noticeTimer.restart()` incluso con la vista oculta. Un fallo de escritura posterior al cierre del panel puede desaparecer antes de que el usuario regrese. Además, `clearNotice()` asigna otro objeto vacío y vuelve a disparar el manejador.

**Corrección sugerida:** reiniciar el temporizador únicamente cuando la vista esté activa y exista texto pendiente. Detenerlo en los demás casos. Verificar que un error producido con el panel cerrado permanezca visible al reabrirlo después de tres segundos.

### 4. Importante — Cobertura de pruebas incompleta

[egm_lite_checklist.md:84–92](.egm/2026-12-15-ipod-classic/egm_lite_checklist.md#L84)

Siguen pendientes las verificaciones del panel real, MPRIS, los dos temas, `NowPlaying` y la creación única de «Árbol» mediante ambas vías de apertura.

El parche tampoco incluye pruebas automatizadas reproducibles de las operaciones de cola y las transiciones asíncronas.

**Corrección sugerida:** conservar casos reproducibles contra el MPD aislado, incorporar las regresiones de los hallazgos anteriores y completar la validación pendiente antes de cerrar la entrega.

### 5. Menor — Falta el clic derecho en la pantalla de reproducción

[MpdView.qml:633–699](quickshell/.config/quickshell/MpdView.qml#L633)

La pantalla `playing` carece de manejador de clic derecho. Solo `CoverFlow` e `IpodList` emiten `held`. La canción actual puede añadirse mediante `A` o pulsación larga, pero falta el tercer gesto aprobado.

**Corrección sugerida:** añadir un `TapHandler` para `Qt.RightButton` que invoque `root.hold()` sin interferir con el salto mediante la barra de tiempo.

## 3. Revisores y archivos leídos

**Un único Goldfish Reviewer**, ejecutado mediante `spawn_agent` con `fork_turns: "none"`. El subagente completó la revisión independiente aplicando los cinco ejes de la rúbrica EGM-Lite 4B.

### Lectura íntegra declarada por el revisor

| Grupo | Archivos |
|---|---|
| Plugin EGM 0.2.0 | `docs/codex.md`, `skills/egm-lite/SKILL.md` |
| Reglas y documentación | `AGENTS.md`, `CLAUDE.md`, `quickshell/CLAUDE.md`, `COMANDOS.md` |
| Artefactos de la tarea | `requisitos.md`, `egm_lite_checklist.md`, `design_draft.md`, `diff.patch` completo (2675 líneas) |
| Atajos | `hypr/.config/hypr/keybinds.lua` |

### Archivos cubiertos por el parche

- `COMANDOS.md`
- `quickshell/CLAUDE.md`
- `quickshell/.config/quickshell/CoverFlow.qml`
- `quickshell/.config/quickshell/IpodList.qml`
- `quickshell/.config/quickshell/IpodWheel.qml`
- `quickshell/.config/quickshell/MediaCard.qml`
- `quickshell/.config/quickshell/Mpd.qml`
- `quickshell/.config/quickshell/MpdView.qml`
- `quickshell/.config/quickshell/scripts/mpd-listas.sh`

También realizó consultas puntuales de los archivos afectados, `install.sh`, `Theme.qml`, `Levels.qml`, `TimeBar.qml`, `IndicatorBar.qml`, `MediaPanel.qml` y `NowPlaying.qml`.

### Verificaciones realizadas

| Comprobación | Resultado |
|---|---|
| `git apply --reverse --check` | ✅ Correcto |
| `bash -n` | ✅ Correcto |
| ShellCheck | ✅ Código de salida 0 |
| `qmllint` sobre los seis QML | ⚠️ Código de salida 0, con 160 avisos |
| Colores hex fijos añadidos | ✅ Ninguno detectado |
| Atajos Dvorak y colisiones | ✅ Ninguna detectada |
| Tokens nuevos, Lua nuevo y paquetes Stow nuevos | No aplicable |
| Documentación de comportamiento y atajos | ✅ Actualizada |

Los avisos de `qmllint` corresponden a resolución de tipos y accesos no cualificados. La existencia de todas las propiedades y señales en ejecución queda **sin confirmar**.

Se respetó el modo de solo lectura. No se modificaron archivos ni se ejecutaron MPD, Quickshell o pruebas sobre el escritorio activo.

**Recomendación final:** corregir los cuatro hallazgos funcionales y completar la cobertura pendiente antes de solicitar otra revisión Goldfish.
