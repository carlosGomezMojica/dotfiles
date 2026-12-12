---
name: flujo-egm
description: Flujo de trabajo EGM de los dotfiles para cualquier cambio de configuración, QML, Lua o scripts. Haiku lee, Sonnet implementa, Opus dirige y revisa, y Codex (con su plugin EGM) hace de Goldfish. Usar SIEMPRE que el usuario pida una feature, un arreglo o un cambio en el repo, o al recibir "checklist", "exec", "review" o "goldfish".
---

# Flujo EGM: Opus dirige, Haiku lee, Sonnet implementa, Codex revisa

Roles (ver `CLAUDE.md` raíz): **Opus** = hilo principal, Elephant y revisor final.
**Haiku** = agente `lector-haiku`. **Sonnet** = agente `implementador-sonnet`.
**Goldfish** = Codex vía `.claude/scripts/codex-goldfish.sh`.

El protocolo EGM se lee del plugin, no de memoria:
`P=$(jq -r '.plugins["egm@egm"][0].installPath' ~/.claude/plugins/installed_plugins.json)`;
leer `P/docs/claude.md` y el `SKILL.md` de la ruta elegida. Las skills de EGM no se invocan con
`Skill` (tienen `disable-model-invocation`): se leen y se siguen en el hilo.

Una fase por turno. Al terminar cada una, decir qué orden sigue y esperar.

---

## Fase 0 — Preflight (una vez por sesión)

1. `node "$(jq -r '.plugins["codex@openai-codex"][0].installPath' ~/.claude/plugins/installed_plugins.json)/scripts/codex-companion.mjs" setup --json` → `ready: true`.
2. `ls ~/.codex/plugins/cache/egm/egm/` → EGM instalado en Codex.
3. `git status --short`: anotar los cambios ajenos que ya hay, para no mezclarlos.

Si algo falla, avisar y parar. No sustituir a Codex por una revisión en el mismo hilo.

## Fase 1 — Descubrir (Haiku)

1. Opus delimita qué paquetes toca la petición (`hypr`, `quickshell`, `nvim`, `theme`, `zsh`…).
2. Lanzar `lector-haiku` (uno por paquete o por fuente de documentación, en paralelo si aplica)
   con preguntas concretas: qué existe hoy, qué API documentada se usaría, qué atajos o tokens
   hay. Pedir el formato de su definición.
3. Opus verifica lo que importa (abre los archivos y URLs citados) y presenta al usuario lo
   encontrado y las **decisiones abiertas** con opciones concretas y una recomendada (tecla
   del atajo, token de color, dónde va en la barra…).

## Fase 2 — Elegir ruta EGM

| Caso | Ruta |
|---|---|
| Ajuste acotado: un componente, un atajo, un script, una opción | **Lite** (`egm-lite`) |
| Componente nuevo de Quickshell, paquete stow nuevo, cambio que cruza varios paquetes o con decisiones de diseño abiertas | **Completa** (`egm-brainstorm` → `egm-draft` → revisión de diseño en Codex → Lite por entregas) |
| Trivial: una línea, documentación, un valor | **Directo**, solo si el usuario lo acepta: Opus lo hace, valida (`validar-cambios`) y no hay Goldfish |

Decir la ruta en una línea y por qué.

Crear `.egm/<AAAA-MM-DD>-<tarea>/` y escribir `requisitos.md`: qué se quiere, comportamiento
esperado, archivos y paquetes afectados (con `archivo:línea`), decisiones del usuario y qué
queda fuera.

## Fase 3 — Crítica y plan (Opus)

Seguir `egm-lite` §1 y §2A:
- Crítica: leer el código afectado (o pedir a `lector-haiku` el recorrido), detectar riesgos.
- `checklist`: escribir `.egm/<tarea>/egm_lite_checklist.md` con: archivos por tocar y en qué
  orden (que la config no quede rota a medias: están enlazados en vivo), APIs exactas
  (Hyprland Lua, QML), colores por token, atajos con tecla comprobada, documentación a
  actualizar (`COMANDOS.md`, `CLAUDE.md` del paquete), pasos de `install.sh` si los hay, la
  validación (habilidad `validar-cambios`) y la **línea base**: `git rev-parse HEAD` y
  `git status --short`.
- Si la tarea encaja con una habilidad de procedimiento (`nuevo-atajo`, `nuevo-token`,
  `nuevo-tema`, `nuevo-paquete`, `nuevo-script`, `nvim-lenguaje`…), el checklist incorpora sus
  pasos.

Ruta completa: el diseño se guarda en `.egm/<tarea>/design_draft.md` y antes del checklist se
revisa con Codex: `.claude/scripts/codex-goldfish.sh diseno .egm/<tarea>` (con
`run_in_background: true`; tarda). El usuario aprueba el diseño de forma explícita.

## Fase 4 — Revisión del plan (Codex Goldfish)

Orden `goldfish` / `review`:

```sh
.claude/scripts/codex-goldfish.sh plan .egm/<tarea>
```

Correr con `Bash` en background y esperar la notificación. Guardar la salida literal en
`.egm/<tarea>/codex_plan_review.md` (rondas siguientes: `_r2`, `_r3`…).
Opus verifica cada hallazgo en el código y lo clasifica `PROPOSE FIX` / `CONTEST`
(egm-lite §5) en `.egm/<tarea>/triage_plan_review.md`. Con el visto bueno del usuario,
actualizar el checklist. Repetir si hubo bloqueantes.

## Fase 5 — Implementación (Sonnet)

Solo con `exec` explícito del usuario (un "ok" ambiguo no vale).
1. Lanzar `implementador-sonnet` con las rutas absolutas del checklist y de `requisitos.md`.
   Nada más de la conversación.
2. Opus revisa el resultado: lee el diff completo, comprueba que no tocó nada fuera del
   checklist ni rompió las reglas del repo, y valida en vivo con la habilidad
   `validar-cambios` (recargas, `hyprctl configerrors`, `qs`…). Si falta algo, devolvérselo a
   Sonnet con instrucciones concretas.

## Fase 6 — Revisión del diff (Codex Goldfish)

Orden `review`:

```sh
git add -N <archivos nuevos del checklist>
git diff <HEAD_base> -- <rutas del checklist> > .egm/<tarea>/diff.patch
.claude/scripts/codex-goldfish.sh diff .egm/<tarea>
```

Solo las rutas del checklist: los cambios ajenos anotados en la Fase 0 no entran. Guardar la
salida en `.egm/<tarea>/codex_diff_review.md` y el triaje en `triage_diff_review.md`.
Opcional, segunda opinión nativa de Codex: `/codex:adversarial-review --scope working-tree`
(lo lanza el usuario).
Las correcciones las hace `implementador-sonnet` y se vuelve a revisar hasta `[✅ LGTM]` o
hasta que el usuario acepte los hallazgos descartados.

## Fase 7 — Cierre (Opus)

1. Entregar al usuario las pruebas manuales que no se pueden hacer desde aquí (interacción con
   la barra, atajos, aspecto) con el resultado esperado; el usuario prueba.
2. Proponer commit (Conventional Commits en español, `git add` con rutas explícitas, sin push)
   y hacerlo solo con aprobación. Los artefactos de `.egm/<tarea>/` van en el mismo commit
   (los `.codex_*` están en `.gitignore`).

---

## No hacer

- Editar código antes de `exec` (salvo la ruta Directo aceptada por el usuario).
- Hacer la revisión Goldfish en el mismo hilo o con un fork: el Goldfish es Codex.
- Darle a Codex `--write` o pedirle que corrija.
- Dar por buena una afirmación de Haiku, Sonnet o Codex sin verificarla en el código.
- Ampliar el alcance: otras mejoras que aparezcan se anotan en `requisitos.md` como
  "fuera de alcance", no se hacen.
