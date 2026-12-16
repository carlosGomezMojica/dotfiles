# Veredicto: [❌ CAMBIOS REQUERIDOS]

> **[🛠️ 5 FIX | 🛡️ 0 CONTEST]** El plan tiene un riesgo bloqueante de pérdida de canciones de la cola de MPD cuando interviene otro cliente. También necesita concretar la recuperación ante fallos, la reconexión y el manejo de varias pantallas antes de implementar.

---

## 1. Hallazgos

### [1] [P0] 🔴 Bloqueante — Posible eliminación de canciones ajenas

**Archivo:** [design_draft.md:130–135](.egm/2026-12-15-ipod-classic/design_draft.md#L130)

Comprobar únicamente los identificadores de las canciones originales no garantiza que las canciones añadidas después pertenezcan a nuestra operación.

Ejemplo reproducible:

1. La cola contiene `[A]`.
2. Otro cliente añade `B`.
3. El script añade `C`.
4. `mpc play 2` reproduce `B`.
5. La comprobación del prefijo pasa y se elimina `A`.

Si falla la adición, el procedimiento de recuperación también podría eliminar `B`. Con una cola inicialmente vacía, la comprobación del prefijo siempre pasa.

**Corrección sugerida:** verificar el contenido completo y los identificadores antes de reproducir, limpiar o deshacer. Ante discrepancias, conservar la cola y avisar. Incorporar pruebas de inserciones concurrentes antes de `add` y durante un fallo, con cola vacía y ocupada.

### [2] [P1] 🟠 Importante — Bloqueo permanente de las operaciones

**Archivos:** [egm_lite_checklist.md:38](.egm/2026-12-15-ipod-classic/egm_lite_checklist.md#L38) · [Diary.qml:42–45](quickshell/.config/quickshell/Diary.qml#L42)

El `timeout 5` interno del script no cubre un fallo al arrancar el propio ejecutable. El precedente del repositorio documenta que `Process` puede no emitir `exited` en ese caso.

Esto dejaría `busy` activo indefinidamente, sin emitir `finished`.

**Corrección sugerida:** añadir un temporizador de arranque, garantizar una única finalización con aviso y liberar `busy`. Esperar también al fin de `stdout` para interpretar los resultados parciales `X Y`. Probar un ejecutable inaccesible y una operación posterior.

### [3] [P1] 🟠 Importante — Datos obsoletos tras reiniciar MPD

**Archivos:** [egm_lite_checklist.md:37](.egm/2026-12-15-ipod-classic/egm_lite_checklist.md#L37) · [Mpd.qml:165–192](quickshell/.config/quickshell/Mpd.qml#L165)

Si MPD se reinicia durante los cinco segundos de espera posteriores al cierre de `idle`, `available` puede permanecer verdadero.

El siguiente `status` recuperaría la escucha sin detectar una transición de disponibilidad. Podrían quedar desactualizadas la biblioteca, las listas y la lista abierta.

**Corrección sugerida:** registrar la pérdida de `idle` como desconexión y resincronizar los tres conjuntos de datos al recuperar la escucha. Añadir una prueba de reinicio rápido con reproducción pausada y cambios externos.

### [4] [P1] 🟠 Importante — Conflicto entre monitores

**Archivos:** [egm_lite_checklist.md:52–54](.egm/2026-12-15-ipod-classic/egm_lite_checklist.md#L52) · [design_draft.md:124](.egm/2026-12-15-ipod-classic/design_draft.md#L124) · [shell.qml:4–13](quickshell/.config/quickshell/shell.qml#L4)

Cada monitor tiene su propia vista, pero `Mpd` es un singleton con `watching` y `playlist` compartidos.

Si se activa la vista B antes de terminar de ocultar A, el cierre tardío de A puede ejecutar `closePlaylist()` y cancelar la lectura de B.

**Corrección sugerida:** identificar la última vista activa como propietaria de la sesión. Condicionar `closePlaylist()` y `watching` a esa identidad. Probar explícitamente la secuencia de activación B seguida de desactivación A.

### [5] [P2] 🟡 Menor — Contrato de teclado sin etiqueta EGM

**Archivos:** [egm_lite_checklist.md:66](.egm/2026-12-15-ipod-classic/egm_lite_checklist.md#L66) · [egm_lite_checklist.md:85](.egm/2026-12-15-ipod-classic/egm_lite_checklist.md#L85) · [design_draft.md:111](.egm/2026-12-15-ipod-classic/design_draft.md#L111)

El diseño reconoce que el mecanismo alternativo de entrada puede perder la composición de tildes. El checklist programa una prueba manual, pero omite la etiqueta de contrato pendiente exigida por EGM.

**Corrección sugerida:** marcar el riesgo como `[⚠️ UNVERIFIED]`, incorporar la leyenda de estados y conservar como condición de cierre de la entrega 4 la prueba de «Árbol» abriendo tanto mediante `SUPER + M` como mediante clic.

## 2. Cobertura de las reglas del repositorio

| Comprobación | Resultado |
|---|---|
| Alcance funcional y YAGNI | Sin hallazgos adicionales |
| Orden de entregas y configuración en vivo | Requiere corregir los hallazgos anteriores |
| API Quickshell `Process` | Contrastada con las definiciones instaladas |
| Hyprland Lua y LazyVim | Sin cambios propuestos en esas APIs |
| Colores mediante paleta | Sin infracciones detectadas en el plan |
| Tokens nuevos de color | No aplica |
| Dvorak y colisiones de atajos | Sin colisiones detectadas |
| Scripts de `~/.local/bin` desde Hyprland | No aplica |
| Actualización de documentación | Contemplada en la entrega 5 |
| Paquetes Stow e `install.sh` | No aplica |
| Contratos externos y pruebas diferidas | Requiere correcciones |

## 3. Revisores y archivos leídos

**Un único Goldfish Specification Reviewer**, ejecutado y completado como subagente independiente mediante `fork_turns: "none"`, con la rúbrica de `egm-lite` §2B.

### Lectura completa

**Plugin EGM 0.2.0**

- `docs/codex.md`
- `skills/egm-lite/SKILL.md`

**Instrucciones y documentación**

- `AGENTS.md`
- `CLAUDE.md`
- `quickshell/CLAUDE.md`
- `COMANDOS.md`

**Artefactos de `.egm/2026-12-15-ipod-classic/`**

- `requisitos.md`
- `egm_lite_checklist.md`
- `design_draft.md`

**Código del repositorio**

- `hypr/.config/hypr/keybinds.lua`
- `quickshell/.config/quickshell/Mpd.qml`
- `quickshell/.config/quickshell/MpdView.qml`
- `quickshell/.config/quickshell/MediaPanel.qml`
- `quickshell/.config/quickshell/MediaCard.qml`

### Lectura parcial

Dentro de `quickshell/.config/quickshell/`:

- `Diary.qml`
- `IndicatorBar.qml`
- `Levels.qml`
- `NowPlaying.qml`
- `Theme.qml`
- `shell.qml`

Definiciones de API instaladas:

- `/usr/lib/qt6/qml/Quickshell/Io/quickshell-io.qmltypes`

---

**Resultado consolidado:** 1 bloqueante, 3 importantes y 1 menor.

Revisión estática del plan, sin AST, diff ni pruebas de ejecución. No se modificaron archivos ni se interactuó con la sesión gráfica o el MPD del usuario.

**Recomendación:** corregir los cinco hallazgos en el diseño y el checklist, y solicitar otra revisión `goldfish` antes de implementar.
