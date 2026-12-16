# [❌ CAMBIOS REQUERIDOS]

La revisión adversarial Goldfish detectó **6 hallazgos materiales, 2 bloqueantes y 4 importantes**. Los riesgos principales son la pérdida de cambios locales y la recuperación incorrecta de actualizaciones interrumpidas.

## 1. Hallazgos

### 1. 🔴 Bloqueante — Pérdida de eliminaciones locales

[scripts/.local/bin/ww:278](scripts/.local/bin/ww#L278)

Si el usuario elimina un archivo versionado sin preparar la eliminación y el remoto modifica ese mismo archivo, Git puede recrearlo durante el avance. El cruce de cambios locales solo se ejecuta cuando falla `read-tree`.

**Corrección sugerida.** Comprobar siempre las eliminaciones locales sin preparar contra las rutas entrantes. Añadir pruebas con y sin `-n`.

### 2. 🔴 Bloqueante — Condición de carrera entre actualizaciones

[scripts/.local/bin/ww:92](scripts/.local/bin/ww#L92) y [ww:381](scripts/.local/bin/ww#L381)

Una segunda ejecución iniciada entre la creación del registro y el merge puede eliminar el registro de la primera porque `HEAD` todavía no contiene el SHA esperado. La primera ejecución continúa sin restaurar las preferencias locales ni marcar el tema pendiente.

**Corrección sugerida.** Adquirir un bloqueo exclusivo mediante `flock` antes de recuperar el registro y mantenerlo hasta que termine `actualizar.sh`. Probar dos ejecuciones simultáneas.

### 3. 🟠 Importante — Estado compartido entre clones y ramas

[scripts/.local/bin/ww:86](scripts/.local/bin/ww#L86) y [system/actualizar.sh:34](system/actualizar.sh#L34)

Todos los clones y ramas del usuario comparten `avance` y `tema-pendiente`. Tras una interrupción, ejecutar `ww` desde otro clon o rama puede eliminar el registro original, restaurar preferencias en el árbol equivocado o consumir su marca.

**Corrección sugerida.** Vincular el estado al árbol de trabajo y la rama. Verificar su identidad durante la recuperación y añadir pruebas con distintos clones y ramas.

### 4. 🟠 Importante — Copia de seguridad incompleta sin detectar

[scripts/.local/bin/ww:328-331](scripts/.local/bin/ww#L328)

El grupo de comandos seguido de `|| die` desactiva `errexit` dentro del bloque. Si falla `git diff` pero funciona `git ls-files`, la copia puede anunciarse como correcta aunque falten archivos modificados.

**Corrección sugerida.** Encadenar ambos comandos mediante `&&` o comprobar individualmente sus códigos de salida. Simular un fallo del primer comando y verificar que la actualización se detiene antes del snapshot.

### 5. 🟠 Importante — Errores de lectura durante la recuperación

[scripts/.local/bin/ww:392](scripts/.local/bin/ww#L392) y [ww:407](scripts/.local/bin/ww#L407)

`cmp` devuelve `2` ante errores de lectura, pero el código interpreta ese resultado como una modificación del usuario. Además, si falla la lectura de `reg/theme`, se omite la marca pendiente y se elimina el registro.

**Corrección sugerida.** Distinguir los códigos de salida de `cmp`, exigir un valor válido `yes` o `no` para `reg/theme` y conservar el registro ante errores de entrada/salida. Probar ambos fallos y su posterior recuperación.

### 6. 🟠 Importante — Conflictos entre paquetes Stow sin detectar

[system/actualizar.sh:51-59](system/actualizar.sh#L51)

La simulación individual de Stow puede pasar por alto dos paquetes que aporten una misma ruta todavía inexistente en `$HOME`. Ambos superarían la simulación, pero el segundo podría fallar después de que el primero haya creado sus enlaces.

**Corrección sugerida.** Comprobar conjuntamente los destinos de todos los paquetes antes de realizar modificaciones, manteniendo `--no-folding` para `mpd`. Añadir una prueba con dos paquetes que compartan un destino nuevo.

## 2. Verificaciones adicionales

| Comprobación | Resultado |
|---|---|
| Sintaxis Bash (`bash -n`) | ✅ Correcta |
| ShellCheck | ✅ Sin errores reportados |
| Inventario del diff y checklist | ✅ Contrastados |
| Cobertura de casos límite | ❌ Insuficiente |
| Sintaxis QML y Lua, propiedades y señales | No aplica al diff |
| API Lua de Hyprland | No aplica al diff |
| Paletas y tokens de color | No aplica al diff |
| Atajos Dvorak y colisiones | No aplica al diff |
| Documentación afectada | ✅ Revisada |
| Nuevos paquetes Stow | No se incorporan |

Se respetaron los `CONTEST` aceptados y las exclusiones registradas en el checklist.

## 3. Revisores y archivos leídos

**Revisores ejecutados: 1/1.** Goldfish Reviewer, mediante `/root/goldfish`, con `fork_turns: "none"` y contexto limpio. Finalizó correctamente.

### Plugin EGM 0.2.0

- `docs/codex.md`
- `skills/egm-lite/SKILL.md` — persona Goldfish y rúbrica de las secciones 4A y 4B.

### Artefactos de la tarea

Dentro de `.egm/2026-12-15-ww-update/`:

- [requisitos.md](.egm/2026-12-15-ww-update/requisitos.md)
- [egm_lite_checklist.md](.egm/2026-12-15-ww-update/egm_lite_checklist.md)
- [diff.patch](.egm/2026-12-15-ww-update/diff.patch)
- [pruebas.sh](.egm/2026-12-15-ww-update/pruebas.sh)

### Archivos del repositorio

- [AGENTS.md](AGENTS.md)
- [CLAUDE.md](CLAUDE.md)
- [COMANDOS.md](COMANDOS.md)
- [README.md](README.md)
- [aur.txt](aur.txt)
- [system/CLAUDE.md](system/CLAUDE.md)
- [scripts/.local/bin/ww](scripts/.local/bin/ww)
- [system/actualizar.sh](system/actualizar.sh)
- [install.sh](install.sh) — secciones correspondientes a AUR y Stow.

También contrastó los siete archivos del diff con `.codex_base` y el inventario Git.

**Limitación de la revisión.** La evaluación fue estática y en solo lectura. No se ejecutaron `pruebas.sh` ni las pruebas empíricas diferidas. No se modificaron archivos ni se recargaron programas.

**Recomendación final:** corregir los seis hallazgos, ampliar las pruebas de regresión y repetir la revisión Goldfish antes de aprobar el cambio.
