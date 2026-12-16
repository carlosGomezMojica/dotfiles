# Veredicto: [❌ CAMBIOS REQUERIDOS]

La revisión adversarial Goldfish de `egm-lite` detectó **5 hallazgos materiales**. Tres importantes y dos menores. Ninguno bloqueante.

## 1. Hallazgos

### 1. [P1] Importante — Posible actualización de la rama equivocada

**[scripts/.local/bin/ww:215–223](scripts/.local/bin/ww#L215-L223)**

Mientras `sudo` espera la contraseña para crear el snapshot, otro proceso puede cambiar a una rama distinta que apunte al mismo commit. El merge podría avanzar esa rama antes de que la comprobación del registro detecte el cambio.

**Corrección sugerida:** revalidar la rama, el SHA y las operaciones Git pendientes después del snapshot, inmediatamente antes del merge o de ejecutar `actualizar.sh`. Añadir una prueba que simule el cambio de rama durante la espera.

### 2. [P1] Importante — Archivos nuevos sin respaldo

**[scripts/.local/bin/ww:179–182](scripts/.local/bin/ww#L179-L182)** y **[scripts/.local/bin/ww:368](scripts/.local/bin/ww#L368)**

Con `status.showUntrackedFiles=no`, una rama actualizada y únicamente archivos nuevos, `git status --porcelain` devuelve una salida vacía. Esto provoca que se omita toda la copia de seguridad.

El revisor comprobó que esa configuración oculta incluso el nuevo ejecutable `ww`.

**Corrección sugerida:** utilizar `git status --porcelain --untracked-files=all` en ambas comprobaciones y añadir una prueba de recuperación con esa configuración.

### 3. [P1] Importante — La simulación puede modificar el índice Git

**[scripts/.local/bin/ww:289](scripts/.local/bin/ww#L289)**

Cuando existe un avance remoto, `ww update -n` ejecuta `git update-index --refresh` sobre el índice real. Puede reescribirlo aunque el estado visible permanezca idéntico.

**Corrección sugerida:** utilizar un índice temporal durante la simulación y desactivar las escrituras opcionales de `git status`. Comprobar mediante una prueba que los bytes del índice permanecen intactos.

### 4. [P2] Menor — Enumeración incompleta de conflictos

**[scripts/.local/bin/ww:295–324](scripts/.local/bin/ww#L295-L324)**

Si coinciden un borrado local sin preparar que el remoto modifica y un archivo ignorado que el remoto añade, solamente se informa del primer conflicto. Las salidas anticipadas impiden enumerar todos los archivos afectados.

**Corrección sugerida:** acumular las rutas detectadas por las tres comprobaciones y finalizar una sola vez. Añadir una prueba con conflictos simultáneos en ejecución normal y con `-n`.

### 5. [P2] Menor — Falso mensaje de ausencia de actualizaciones

**[system/actualizar.sh:101–106](system/actualizar.sh#L101-L106)**

Si `yay -Qu` termina con código 2 y sin salida, la simulación anuncia «Nada pendiente». Esto puede ocultar un fallo de consulta.

**Corrección sugerida:** reservar ese mensaje para los códigos 0 y 1 sin salida ni diagnóstico. Advertir sobre cualquier otro fallo y cubrir el caso mediante una prueba sin `stderr`.

## 2. Comprobaciones adicionales

| Comprobación | Resultado |
|---|---|
| Correspondencia del parche con la línea base | ✅ Verificada |
| Inventario de los siete archivos del parche | ✅ Verificado |
| Permisos ejecutables de ambos scripts | ✅ Correctos |
| Sintaxis con `bash -n` | ✅ Sin errores |
| Análisis con ShellCheck | ✅ Sin errores |
| Sintaxis QML/Lua, propiedades y señales | No aplica al diff |
| API `hl.*`, colores y tokens de paleta | No aplica al diff |
| Atajos Dvorak y colisiones | No aplica al diff |
| Nuevos paquetes Stow | No aplica al diff |
| Pruebas de integración y empíricas diferidas | ⚠️ Sin ejecutar por la restricción de solo lectura |

Los cambios preexistentes de Quickshell, Zsh y wallpaper quedaron excluidos conforme al checklist.

## 3. Revisores y archivos leídos

**Un único Goldfish Reviewer**, ejecutado mediante `spawn_agent` con `fork_turns: "none"`. El subagente completó la revisión independientemente, aplicando las subsecciones A y B de la sección 4 de EGM Lite 0.2.0.

### Goldfish Reviewer

**Protocolo e instrucciones**

- `~/.codex/plugins/cache/egm/egm/0.2.0/docs/codex.md`
- `~/.codex/plugins/cache/egm/egm/0.2.0/skills/egm-lite/SKILL.md`
- [AGENTS.md](AGENTS.md)

**Artefactos leídos íntegramente**

- [requisitos.md](.egm/2026-12-15-ww-update/requisitos.md)
- [egm_lite_checklist.md](.egm/2026-12-15-ww-update/egm_lite_checklist.md)
- [diff.patch](.egm/2026-12-15-ww-update/diff.patch)
- [pruebas.sh](.egm/2026-12-15-ww-update/pruebas.sh)

**Archivos del parche verificados contra el repositorio y las copias de `.codex_base/`**

- [CLAUDE.md](CLAUDE.md)
- [COMANDOS.md](COMANDOS.md)
- [README.md](README.md)
- [aur.txt](aur.txt)
- [system/CLAUDE.md](system/CLAUDE.md)
- [scripts/.local/bin/ww](scripts/.local/bin/ww)
- [system/actualizar.sh](system/actualizar.sh)

**Archivos adicionales consultados, en sus secciones pertinentes**

- `.stowrc`, `.gitignore`, `install.sh`
- `theme/.local/bin/theme`
- `hypr/CLAUDE.md`, `quickshell/CLAUDE.md`, `nvim/CLAUDE.md`, `theme/CLAUDE.md`, `zsh/CLAUDE.md` y `system/CLAUDE.md`.

### Advertencia fuera del alcance del diff

El revisor también detectó que [pruebas.sh:4–10](.egm/2026-12-15-ww-update/pruebas.sh#L4-L10) podría ejecutar `git init` en el directorio de partida si falla `mktemp` o `cd`. Conviene añadir una salida inmediata ante cualquiera de esos errores antes de ejecutar las pruebas. Esta observación queda fuera de los cinco hallazgos del parche.

---

**Recomendación:** corregir los cinco hallazgos y solicitar otra revisión Goldfish del diff actualizado, especialmente por los riesgos relacionados con la rama activa, los respaldos y la integridad del índice.

No se modificaron archivos, no se recargaron programas y no se ejecutó `sudo`.
