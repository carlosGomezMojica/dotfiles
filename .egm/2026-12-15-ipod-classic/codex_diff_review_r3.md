## 1. Veredicto: [❌ CAMBIOS REQUERIDOS]

El Goldfish encontró **dos defectos importantes** relacionados con la actualización asíncrona de las listas de reproducción después de un conflicto. Ambos pueden provocar que una operación vuelva a fallar incluso después del refresco solicitado.

## 2. Hallazgos

### 1. [P1] Importante — Renombrar puede reutilizar datos obsoletos

**Ubicación:** [MpdView.qml:344–350](quickshell/.config/quickshell/MpdView.qml#L344), [Mpd.qml:245](quickshell/.config/quickshell/Mpd.qml#L245) y [Mpd.qml:375](quickshell/.config/quickshell/Mpd.qml#L375).

Después de un conflicto con código 12, `fillExpected()` acepta cualquier actualización de `playlist` en estado `ready`. Si termina primero una recarga de la biblioteca, puede capturar las pistas anteriores y desactivar `awaitFresh` prematuramente.

La lectura correcta posterior queda ignorada y el siguiente intento de renombrar puede repetir el conflicto.

**Corrección sugerida:** vincular `fillExpected()` a una generación de lectura posterior al conflicto o a una señal emitida al completar la lectura de pistas en [Mpd.qml:412](quickshell/.config/quickshell/Mpd.qml#L412).

**Prueba de regresión:** retrasar la lectura de pistas e intercalar una recarga de biblioteca. La prueba actual de [pruebas_eventos.sh:330–345](.egm/2026-12-15-ipod-classic/pruebas_eventos.sh#L330) oculta esta condición de carrera.

### 2. [P1] Importante — Quitar canciones permite seleccionar pistas obsoletas

**Ubicación:** [MpdView.qml:329](quickshell/.config/quickshell/MpdView.qml#L329), [Mpd.qml:373–377](quickshell/.config/quickshell/Mpd.qml#L373) y [MpdView.qml:433–443](quickshell/.config/quickshell/MpdView.qml#L433).

Tras un conflicto, la vista vuelve a la lista y solicita su actualización. Mientras la lectura sigue pendiente, conserva el estado `ready`.

Si el usuario pulsa `A` inmediatamente, se vuelven a capturar las posiciones y los archivos antiguos. El segundo intento puede fallar aunque posteriormente llegue la lista actualizada.

**Corrección sugerida:** invalidar la lista publicada al forzar la relectura después del código 12 y bloquear la selección hasta que termine. Esta modificación también podría resolver el primer hallazgo.

**Prueba de regresión:** retrasar el refresco automático y pulsar `A` inmediatamente, eliminando las esperas que actualmente protegen el escenario en [pruebas_eventos.sh:308–316](.egm/2026-12-15-ipod-classic/pruebas_eventos.sh#L308).

## 3. Revisores y cobertura

Se ejecutó **un Goldfish Reviewer**, mediante `spawn_agent` con `fork_turns: "none"`, y se recibió su resultado completo.

### Archivos leídos por el Goldfish

**Plugin EGM 0.2.0**
- `docs/codex.md`
- `skills/egm-lite/SKILL.md` — persona y rúbrica de revisión de la sección 4.

**Documentación del repositorio**
- `AGENTS.md`
- `CLAUDE.md`
- `quickshell/CLAUDE.md`
- `COMANDOS.md`

**Artefactos de `.egm/2026-12-15-ipod-classic/`**
- `requisitos.md`
- `egm_lite_checklist.md`
- `diff.patch`
- `triage_diff_review.md`
- `triage_diff_review_r2.md`
- `pruebas_eventos.sh` — fragmentos relevantes.

**Implementación en `quickshell/.config/quickshell/`**
- `Mpd.qml`
- `MpdView.qml`
- `IpodList.qml`
- `Theme.qml` — fragmentos relevantes.
- `scripts/mpd-listas.sh` — fragmentos relevantes.

También consultó `hypr/.config/hypr/keybinds.lua` parcialmente y buscó consumidores de `finished` en los QML versionados.

### Resultado de las comprobaciones

| Comprobación | Resultado |
|---|---|
| Correspondencia de los tres archivos con los hashes del parche | ✅ |
| Sintaxis QML mediante `qmlformat` de Qt 6 | ✅ |
| Sintaxis Lua mediante `luac -p` | ✅ |
| Sintaxis shell mediante `bash -n` | ✅ |
| Propiedades y señales mediante `qmllint` | ⚠️ Advertencias de resolución de `Theme` y `Mpd` |
| Convenciones del repositorio y alcance del checklist | Sin hallazgos adicionales |
| Seguridad del estado asíncrono | ❌ Dos defectos |
| Cobertura de regresiones | ❌ Dos escenarios pendientes |

**Limitaciones:** la revisión fue estática. Las advertencias de `qmllint` impiden certificar completamente la resolución de propiedades y señales. No se ejecutaron Quickshell, MPD ni las baterías de pruebas. Tampoco se modificaron archivos ni se recargó el escritorio.

**Recomendación:** corregir ambos defectos y añadir las dos pruebas de regresión antes de aprobar el parche.
