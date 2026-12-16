# Veredicto: [❌ CAMBIOS REQUERIDOS]

**1 bloqueante, 6 importantes y 1 menor.** El plan todavía no garantiza la conservación de la configuración local ante interrupciones y determinados fallos de actualización.

## 1. Hallazgos

### Bloqueante

**1. [P0] La selección local puede perderse tras una interrupción.**

[egm_lite_checklist.md:94–102](.egm/2026-12-15-ww-update/egm_lite_checklist.md#L94) · [Theme.qml:47–71](quickshell/.config/quickshell/Theme.qml#L47)

Si el proceso termina después del merge y antes de restaurar los archivos, la siguiente ejecución encontrará el repositorio actualizado y omitirá la restauración. Podría aplicar el tema, wallpaper y fuente remotos. Además, Quickshell observa esos archivos en vivo.

**Corrección:** guardar la selección y ambos SHA en un registro persistente antes del merge. Recuperar cualquier restauración pendiente al iniciar. Añadir una prueba que interrumpa el proceso inmediatamente después del avance y lo vuelva a ejecutar.

### Importantes

**2. [P1] La marca anticipada puede regenerar configuraciones sin que haya habido avance.**

[egm_lite_checklist.md:94–98](.egm/2026-12-15-ww-update/egm_lite_checklist.md#L94) · [egm_lite_checklist.md:41–45](.egm/2026-12-15-ww-update/egm_lite_checklist.md#L41)

Si Git rechaza el merge, `tema-pendiente` queda creada. Una ejecución posterior podría consumirla sin haber incorporado cambios en `theme/`.

**Corrección:** asociar la marca al SHA entrante y activarla únicamente después de comprobar el avance. Preservar las marcas pendientes anteriores.

**3. [P1] Una rama upstream eliminada puede pasar por vigente.**

[egm_lite_checklist.md:60–65](.egm/2026-12-15-ww-update/egm_lite_checklist.md#L60)

Un `git fetch` general exitoso puede conservar una referencia remota obsoleta. El script podría continuar actualizando el sistema aunque la rama remota haya desaparecido.

**Corrección:** obtener explícitamente la rama upstream configurada y comprobar el SHA recibido en esa operación. Probar la eliminación remota conservando la referencia local anterior.

**4. [P1] La detección de choques no cubre completamente los requisitos.**

[egm_lite_checklist.md:67–74](.egm/2026-12-15-ww-update/egm_lite_checklist.md#L67) · [requisitos.md:30–31](.egm/2026-12-15-ww-update/requisitos.md#L30)

Git puede aceptar un avance cuando el índice ya contiene la versión entrante, haciendo que el cambio deje de estar preparado. Tampoco se garantiza enumerar todos los conflictos.

**Corrección:** cruzar explícitamente las rutas entrantes, incluidas eliminaciones, con los cambios del índice, del árbol de trabajo, archivos nuevos e ignorados. Probar cambios preparados idénticos al remoto, eliminaciones coincidentes y conflictos simultáneos.

**5. [P1] Falta proteger wallpapers absolutos ubicados dentro del repositorio.**

[egm_lite_checklist.md:75–79](.egm/2026-12-15-ww-update/egm_lite_checklist.md#L75) · [Theme.qml:56–60](quickshell/.config/quickshell/Theme.qml#L56)

Quickshell admite rutas absolutas. El plan únicamente comprueba wallpapers relativos, por lo que podría permitir la eliminación del fondo activo.

**Corrección:** resolver la ruta efectiva, incluidos los enlaces simbólicos, y comprobar que el recurso versionado permanece en el árbol remoto cuando pertenece al repositorio.

**6. [P1] El código de salida de `theme` puede ocultar fallos parciales.**

[theme:99–110](theme/.local/bin/theme#L99) · [egm_lite_checklist.md:41–45](.egm/2026-12-15-ww-update/egm_lite_checklist.md#L41)

El script actual ignora mediante `|| true` los errores de Satty, greeter, KDE y Zen. Podría devolver cero y provocar que se elimine la marca pendiente pese a una aplicación incompleta.

**Corrección:** definir una señal verificable de fallo parcial o comprobar los resultados antes de retirar la marca. Etiquetar este contrato como `[⚠️ UNVERIFIED]` y probar un generador fallido con salida global cero.

**7. [P1] Las pruebas pueden solicitar privilegios reales y no ejercitan correctamente el reintento.**

[egm_lite_checklist.md:128–141](.egm/2026-12-15-ww-update/egm_lite_checklist.md#L128) · [egm_lite_checklist.md:151–154](.egm/2026-12-15-ww-update/egm_lite_checklist.md#L151)

El `sudo` simulado aparece únicamente en la segunda batería, aunque todas las actualizaciones reales requieren snapshot. Asimismo, un actualizador falso que solo imprime su versión no puede reproducir el fallo de `yay` y posterior recuperación del tema.

**Corrección:** aislar `HOME`, `XDG_STATE_HOME`, `PATH` y `sudo` desde la primera prueba. Para comprobar el reintento, utilizar el actualizador real dentro del clon con sus dependencias simuladas.

### Menor

**8. [P2] El modo de simulación puede confundir errores con ausencia de actualizaciones.**

[egm_lite_checklist.md:49–51](.egm/2026-12-15-ww-update/egm_lite_checklist.md#L49)

Una consulta fallida de `yay -Qu` con diagnóstico únicamente en stderr podría interpretarse como ausencia de paquetes pendientes.

**Corrección:** verificar los códigos de salida y canales efectivos, distinguir consulta fallida de resultado vacío y contemplar tiempos de espera. Mantener el contrato como `[⚠️ UNVERIFIED]` hasta comprobarlo.

## 2. Reglas específicas del repositorio

| Regla | Resultado |
|---|---|
| Hyprland exclusivamente mediante Lua `hl.*` | Sin nuevas llamadas propuestas |
| APIs de Quickshell y LazyVim | Sin nuevas APIs propuestas |
| Colores derivados de la paleta | Sin cambios de colores |
| Tokens en todas las paletas | No aplica |
| Dvorak y colisiones de atajos | Sin nuevos atajos |
| Rutas completas desde Hyprland | No aplica |
| Actualización de documentación | Contemplada en el plan |
| Nuevos paquetes Stow y `--no-folding` | Sin paquetes nuevos |
| Instalación de `ttf-ms-fonts` mediante `aur.txt` | Compatible con el instalador existente |

## 3. Revisores y archivos consultados

**Un Goldfish Specification Reviewer**, `/root/goldfish`, ejecutado con `fork_turns: "none"`. Completó la revisión independiente utilizando la sección 2B de EGM Lite 0.2.0.

### Archivos leídos por el Goldfish

**Plugin EGM**
- `docs/codex.md`
- `skills/egm-lite/SKILL.md`, sección 2B.

**Plan y requisitos**
- `.egm/2026-12-15-ww-update/requisitos.md`
- `.egm/2026-12-15-ww-update/egm_lite_checklist.md`
- `.egm/2026-12-15-ww-update/triage_plan_review.md`

**Repositorio**
- `AGENTS.md`
- `CLAUDE.md`
- `system/CLAUDE.md`
- `COMANDOS.md`
- `.stowrc`
- `install.sh`
- `aur.txt`
- `theme/.local/bin/theme`
- `theme/.config/theme/{current,wallpaper,font}`

**Consultas parciales**
- `theme/CLAUDE.md`
- `quickshell/.config/quickshell/Theme.qml`
- `packages.txt`
- Directorios versionados en HEAD.

La revisión fue estática. Las pruebas empíricas quedan pendientes. No se modificaron archivos, ejecutaron actualizaciones, recargaron programas ni realizaron comprobaciones AST o de diff.

**Recomendación:** corregir los ocho hallazgos en el checklist y repetir la revisión Goldfish antes de implementar.
