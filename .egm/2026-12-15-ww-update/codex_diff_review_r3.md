## Veredicto — [❌ CAMBIOS REQUERIDOS]

El Goldfish encontró **3 defectos importantes** relacionados con la concurrencia y la protección del estado local de Git.

## 1. Hallazgos

### 1. [P1] Importante — Validaciones obsoletas después de solicitar la contraseña

**Archivo:** [scripts/.local/bin/ww:223–236](/home/withclay/dotfiles/scripts/.local/bin/ww#L223-L236)

Después de esperar la contraseña, solo se revalidan la rama, HEAD y las operaciones en curso.

Durante esa espera pueden ocurrir dos escenarios:

- El usuario elimina un archivo modificado por el remoto y Git lo recrea silenciosamente.
- El usuario selecciona un wallpaper que el remoto elimina y el registro conserva una ruta inválida.

**Corrección sugerida:** repetir la detección de colisiones y la validación de recursos inmediatamente antes de crear el registro. Añadir ambos escenarios al simulador de `sudo`.

### 2. [P1] Importante — Condición de carrera sobre `FETCH_HEAD`

**Archivo:** [scripts/.local/bin/ww:112–117](/home/withclay/dotfiles/scripts/.local/bin/ww#L112-L117)

Otro `git fetch` puede sobrescribir `FETCH_HEAD` entre la descarga y la lectura del SHA. Si la otra rama desciende de HEAD, `ww` podría avanzar hasta ella y ejecutar su `actualizar.sh`.

El bloqueo de `ww` no cubre `gitSyncBranch` ni otros clientes Git.

**Corrección sugerida:** descargar la rama explícita a una referencia privada única, resolver su SHA y eliminar la referencia al finalizar. Incorporar una prueba que intercale otra descarga entre ambas operaciones.

### 3. [P1] Importante — Detección incompleta de operaciones Git pendientes

**Archivo:** [scripts/.local/bin/ww:49–51](/home/withclay/dotfiles/scripts/.local/bin/ww#L49-L51)

Una secuencia de varios `cherry-pick` puede quedar pendiente con `sequencer/` presente y sin `CHERRY_PICK_HEAD`. Esto puede suceder después de confirmar manualmente la resolución de un conflicto.

En ese estado, `ww` permite avanzar la rama o actualizar el sistema.

**Corrección sugerida:** comprobar también la existencia del directorio devuelto por `git rev-parse --git-path sequencer`. Añadir pruebas con y sin `-n`.

## 2. Cobertura de la revisión

| Comprobación | Resultado |
|---|---|
| Correspondencia del diff con los siete archivos | ✅ Exacta |
| Cobertura del checklist e inventario Git | ✅ Revisados |
| Sintaxis Bash mediante `bash -n` | ✅ Correcta |
| ShellCheck | ✅ Sin errores |
| Concurrencia y seguridad del estado | ❌ 3 hallazgos |
| Documentación | ✅ Sin hallazgos |
| QML, Lua, señales y propiedades | No aplica |
| Paletas, tokens y atajos Dvorak | No aplica |
| Nuevos paquetes Stow | No aplica |
| Ejecución de pruebas funcionales | No realizada |

## 3. Revisores y archivos leídos

**Goldfish Reviewer** — `/root/goldfish`

- Un único subagente.
- Contexto limpio mediante `fork_turns: "none"`.
- EGM 0.2.0, `egm-lite`, sección 4 A y B.
- Revisión completada.

**Instrucciones y artefactos**

- `docs/codex.md` del plugin.
- `skills/egm-lite/SKILL.md` del plugin.
- `AGENTS.md`.
- `.egm/2026-12-15-ww-update/requisitos.md`.
- `.egm/2026-12-15-ww-update/egm_lite_checklist.md`.
- `.egm/2026-12-15-ww-update/diff.patch`.
- `pruebas.sh`.

**Archivos del diff**

- `CLAUDE.md`
- `COMANDOS.md`
- `README.md`
- `aur.txt`
- `system/CLAUDE.md`
- `scripts/.local/bin/ww`
- `system/actualizar.sh`

**Archivos complementarios consultados**

- Referencias originales de `.codex_base`.
- `.stowrc`
- `install.sh`
- `theme`
- `gitSyncBranch`
- `keybinds.lua`

La revisión fue estática y de solo lectura. No se modificaron archivos, recargaron programas ni ejecutaron las pruebas funcionales diferidas.

**Resultado final:** 0 bloqueantes, 3 importantes y 0 menores. Se recomienda corregir los tres hallazgos antes de aprobar el diff.
