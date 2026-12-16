# Veredicto: [❌ CAMBIOS REQUERIDOS]

La revisión Goldfish detectó **dos hallazgos importantes y uno menor**. Los dos primeros afectan a las garantías de seguridad de `ww update`.

## 1. Hallazgos

### 1. [P1] Importante — La copia de seguridad puede quedar desactualizada

**Ubicación:** [scripts/.local/bin/ww:223](scripts/.local/bin/ww#L223)

La comparación mediante `git status --porcelain` no detecta cambios de contenido que conservan las mismas rutas y estados.

Si durante la espera de la contraseña se vuelve a modificar un archivo que ya estaba modificado, el avance puede continuar con una copia desactualizada.

Además, si la segunda consulta falla sin producir salida y el árbol inicial estaba limpio, la comprobación puede pasar incorrectamente.

**Corrección sugerida:** comprobar explícitamente el código de salida de Git y comparar el contenido efectivo del índice y los archivos con la copia guardada. Añadir una prueba que modifique dos veces el mismo archivo sin cambiar su estado Git.

### 2. [P1] Importante — La validación de recursos acepta directorios

**Ubicación:** [scripts/.local/bin/ww:263](scripts/.local/bin/ww#L263) y [ww:271](scripts/.local/bin/ww#L271).

`git cat-file -e` comprueba la existencia del objeto, pero también acepta árboles Git.

Si el remoto sustituye la paleta o el wallpaper activo por un directorio del mismo nombre, la comprobación permite el avance. Después del merge, el recurso deja de ser válido para [theme:21](theme/.local/bin/theme#L21) o [theme:34](theme/.local/bin/theme#L34).

**Corrección sugerida:** validar el tipo y modo de la entrada remota antes del avance. Incorporar pruebas de sustitución por directorio para ambos recursos.

### 3. [P2] Menor — El parche incluye cambios ajenos a la tarea

**Ubicación:** [diff.patch:13](.egm/2026-12-15-ww-update/diff.patch#L13) y [COMANDOS.md:78](COMANDOS.md#L78).

El parche incluye los atajos de MPD ya incorporados por el commit `2a5ce65`. Esto mezcla dos tareas y provoca que ese fragmento falle al aplicar el parche sobre dicho commit.

**Corrección sugerida:** regenerar el parche excluyendo únicamente el fragmento de MPD.

## 2. Comprobaciones realizadas

| Comprobación | Resultado |
|---|---|
| Sintaxis Bash de ambos scripts y `pruebas.sh` | ✅ |
| ShellCheck de ambos scripts | ✅ |
| Seguridad del estado y concurrencia | ❌ Hallazgo 1 |
| Condiciones límite de recursos activos | ❌ Hallazgo 2 |
| Alcance del checklist | ⚠️ Hallazgo 3 |
| QML, Lua, propiedades y señales | Sin cambios aplicables |
| Paletas, tokens y colores | Sin cambios aplicables |
| Atajos Dvorak y API de Hyprland | Sin cambios funcionales aplicables |
| Batería de pruebas funcionales | No ejecutada por la restricción de solo lectura |

## 3. Revisores y archivos leídos

**Goldfish Reviewer — `/root/goldfish`**

- Un único subagente independiente.
- Aislamiento mediante `fork_turns: "none"`.
- Revisión completada con EGM 0.2.0, `egm-lite`, sección 4 A y B.

**Archivos leídos por el revisor**

| Grupo | Archivos |
|---|---|
| Plugin EGM | `docs/codex.md`, `skills/egm-lite/SKILL.md` |
| Reglas y documentación | `AGENTS.md`, `CLAUDE.md`, `system/CLAUDE.md`, `COMANDOS.md` |
| Artefactos EGM | `requisitos.md`, `egm_lite_checklist.md`, `diff.patch`, `triage_diff_review_r3.md` |
| Implementación | `scripts/.local/bin/ww`, `system/actualizar.sh` |
| Verificación adicional | `pruebas.sh`, `install.sh`, `theme/.local/bin/theme`, historial Git |

El revisor también consultó el triaje de la tercera ronda anterior, además de las tres entradas solicitadas.

**No se modificaron archivos ni se recargaron programas.** La aprobación queda pendiente de resolver los hallazgos identificados.
