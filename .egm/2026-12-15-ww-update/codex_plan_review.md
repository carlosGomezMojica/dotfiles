## 1. Veredicto: [❌ CAMBIOS REQUERIDOS]

El Goldfish independiente detectó **5 hallazgos materiales: 1 bloqueante y 4 importantes**. El plan todavía no garantiza la conservación de los datos y la configuración activa en todos los escenarios previstos.

## 2. Hallazgos

Las referencias al checklist corresponden a [egm_lite_checklist.md](.egm/2026-12-15-ww-update/egm_lite_checklist.md).

### 1. 🔴 Bloqueante [P0] — Actualización sin snapshot de `/home`

**Archivo:** `egm_lite_checklist.md:77–79`

El plan permite continuar si no existe la configuración de Snapper. También puede interpretar una configuración inaccesible por permisos como inexistente.

Esto incumple la garantía de protección de `/home`.

**Corrección sugerida:** exigir que la creación del snapshot termine correctamente antes de cualquier avance o actualización. Añadir pruebas con configuración ausente e inaccesible y `sudo` simulado.

### 2. 🟠 Importante [P1] — Detección incorrecta de conflictos

**Archivo:** `egm_lite_checklist.md:64–67`

Cuando la rama local solo está por delante, comparar ambos extremos puede interpretar los commits locales como cambios entrantes y bloquear innecesariamente la actualización.

Además, `-n` no detectaría conflictos archivo/directorio que el plan delega al merge real.

**Corrección sugerida:** calcular conflictos únicamente cuando exista un avance rápido pendiente. Detectar también colisiones entre rutas de archivos y directorios. Añadir pruebas para ambos escenarios.

### 3. 🟠 Importante [P1] — Copia incompleta del índice de Git

**Archivo:** `egm_lite_checklist.md:68–75`

Si un archivo tiene una versión preparada mediante `git add` y posteriormente recibe otras modificaciones, el tar conserva únicamente su contenido actual. `git status` resulta insuficiente para recuperar la versión preparada.

**Corrección sugerida:** guardar adicionalmente el contenido preparado mediante:

```bash
git diff --cached --binary --full-index
```

Considerar el índice al detectar cambios y probar la recuperación independiente de las versiones preparada y modificada.

### 4. 🟠 Importante [P1] — Posible pérdida del tema y wallpaper activos

**Archivos:** `egm_lite_checklist.md:40–42`, `theme/.local/bin/theme:19–42`

Los archivos `current` y `wallpaper` están versionados. Leerlos después del avance puede recuperar la selección del remoto y sustituir la configuración activa del usuario.

**Corrección sugerida:** capturar ambos valores antes del merge y comprobar que la revisión entrante conserva la paleta y el wallpaper utilizados. Detener el avance si elimina alguno de esos recursos.

Añadir pruebas donde el remoto cambie la selección o elimine el recurso activo.

### 5. 🟠 Importante [P1] — Reintento incompleto después de un fallo de yay

**Archivo:** `egm_lite_checklist.md:82–83, 143`

Si el avance incorpora cambios en `theme/` y después falla `yay`, el repositorio ya estará actualizado. Al repetir `ww update`, los SHA coincidirán y se omitirá `-t`.

La configuración generada puede quedar desactualizada indefinidamente.

**Corrección sugerida:** registrar la reaplicación pendiente del tema antes del avance y conservarla hasta completarla correctamente. Añadir una prueba de fallo seguida de un reintento sin nuevos commits.

## 3. Revisores y archivos consultados

| Revisor | Estado | Aislamiento |
|---|---|---|
| Goldfish Specification Reviewer | ✅ Completado | `fork_turns: "none"` |

Se ejecutó exactamente un Goldfish independiente mediante la sección 2B de EGM Lite 0.2.0.

### Archivos leídos por el Goldfish

**Plugin EGM**

- `docs/codex.md`
- `skills/egm-lite/SKILL.md`

**Requisitos y planificación**

- `.egm/2026-12-15-ww-update/requisitos.md`
- `.egm/2026-12-15-ww-update/egm_lite_checklist.md`

**Documentación y código del repositorio**

- `AGENTS.md`
- `CLAUDE.md`
- `system/CLAUDE.md`
- `COMANDOS.md`
- `theme/.local/bin/theme`
- `.stowrc`
- `aur.txt`
- `install.sh` — secciones relativas a Snapper, Stow, yay y creación de directorios.

También comprobó mediante `git ls-files` el seguimiento de `current` y `wallpaper`.

### Alcance de la verificación

El plan no introduce APIs nuevas de Hyprland Lua, Quickshell o LazyVim, atajos, tokens de color ni paquetes Stow nuevos. El Goldfish no realizó una auditoría independiente de sus configuraciones existentes.

La revisión fue exclusivamente estática y en lectura. No se modificaron archivos, ejecutaron actualizaciones, recargaron programas ni realizaron pruebas sobre el escritorio activo.

**Recomendación:** corregir los cinco hallazgos y repetir la revisión Goldfish 2B antes de autorizar la implementación.
