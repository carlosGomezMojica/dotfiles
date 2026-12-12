#!/usr/bin/env bash
# Lanza una revisión Goldfish en Codex usando el plugin EGM instalado en Codex.
# Codex corre en solo lectura (sin --write) y devuelve los hallazgos por stdout.
#
# Uso: codex-goldfish.sh <plan|diff|diseno> <carpeta-de-tarea> [--background]
#   plan   -> revisa requisitos.md + egm_lite_checklist.md      (egm-lite §2B)
#   diff   -> revisa diff.patch contra checklist y requisitos    (egm-lite §4)
#   diseno -> revisa design_draft.md con los revisores de egm-review
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../.." && pwd)

tipo=${1:?Uso: codex-goldfish.sh <plan|diff|diseno> <carpeta-tarea> [--background]}
tarea=$(realpath "${2:?Falta la carpeta de tarea (.egm/<tarea>)}")
modo=${3:-}

CODEX_EGM=$(printf '%s\n' "$HOME"/.codex/plugins/cache/egm/egm/*/ | sort -V | tail -1)
CODEX_EGM=${CODEX_EGM%/}
[ -d "$CODEX_EGM" ] || { echo "codex-goldfish: EGM no está instalado en Codex (~/.codex/plugins/cache/egm)." >&2; exit 2; }
COMPANION="$(jq -r '.plugins["codex@openai-codex"][0].installPath' "$HOME/.claude/plugins/installed_plugins.json")/scripts/codex-companion.mjs"
[ -f "$COMPANION" ] || { echo "codex-goldfish: plugin codex de Claude Code no encontrado. Corre /codex:setup." >&2; exit 2; }

need() { [ -f "$tarea/$1" ] || { echo "codex-goldfish: falta $tarea/$1" >&2; exit 2; }; }

comun="Eres el orquestador de una revisión Goldfish del Elephant-Goldfish Model (EGM).
Usa tu plugin EGM instalado en: $CODEX_EGM
Primero lee $CODEX_EGM/docs/codex.md y respeta sus reglas de aislamiento: cada revisor es un subagente con contexto limpio (fork_context: false o fork_turns: \"none\"). Si no puedes crear subagentes con contexto limpio, dilo y para; no simules la revisión.
Lee también $ROOT/AGENTS.md (reglas del proyecto).
Contexto mínimo para los revisores (rutas absolutas, solo lectura):
- Repositorio de dotfiles de Arch Linux + Hyprland (API Lua) + Quickshell (QML), paquetes de GNU Stow: $ROOT
- Su documentación: $ROOT/CLAUDE.md y el CLAUDE.md del paquete afectado ($ROOT/hypr, quickshell, nvim, theme, zsh, system); atajos en $ROOT/COMANDOS.md.
- Los directorios ~/.config/{hypr,quickshell,nvim,theme,zsh} son symlinks a ese repo: lo que hay en el repo es lo que corre.
Estás en solo lectura: no edites ni crees archivos, no recargues programas (hyprctl reload/dispatch, qs, systemctl, theme, font, stow), no ejecutes sudo. No leas .env, ~/.claude/.credentials.json, ~/.codex/auth.json, ~/.ssh, ~/.gnupg, claves ni tokens.
Devuelve en tu respuesta final, en español:
1. Veredicto: [✅ LGTM] o [❌ CAMBIOS REQUERIDOS].
2. Hallazgos numerados, cada uno con severidad (bloqueante/importante/menor), archivo:línea y la corrección sugerida.
3. Qué revisores corrieron y qué archivos leyó cada uno."

reglas="Comprueba además las reglas del repositorio: Hyprland solo con su API Lua (hl.*), nunca sintaxis hyprland.conf ni funciones inventadas; colores siempre de la paleta (Theme.* en QML, require(\"theme\") en Lua, nombres ANSI), nunca hex fijos; atajos con la convención Dvorak (H/S/N/T) y sin colisiones con keybinds.lua y COMANDOS.md; scripts de ~/.local/bin con ruta completa desde Hyprland; un token de color nuevo en todas las paletas, Theme.qml y theme.lua; COMANDOS.md y el CLAUDE.md del paquete actualizados si cambian atajos o comportamiento; un paquete stow nuevo que necesite directorio real o --no-folding reflejado en install.sh."

case "$tipo" in
  plan)
    need requisitos.md; need egm_lite_checklist.md
    prompt="$comun

Tarea: revisión del PLAN (egm-lite, sección '2B. Stateless Spec Review Invocation').
Lee $CODEX_EGM/skills/egm-lite/SKILL.md y aplica la rúbrica de esa sección con UN Goldfish de contexto limpio.
Entradas del Goldfish: $tarea/requisitos.md y $tarea/egm_lite_checklist.md. Debe verificar contra el código real del repositorio que el checklist cubre los requisitos, que las APIs que propone existen (Hyprland Lua, Quickshell, LazyVim) y que el orden de los pasos no deja la configuración rota a medias.
$reglas"
    ;;
  diff)
    need requisitos.md; need egm_lite_checklist.md; need diff.patch
    prompt="$comun

Tarea: revisión ADVERSARIAL DEL DIFF (egm-lite, sección '4. ADVERSARIAL DIFF REVIEW', subsecciones A y B).
Lee $CODEX_EGM/skills/egm-lite/SKILL.md y aplica 'The Diff Review Rubric' con UN Goldfish de contexto limpio.
Entradas del Goldfish: $tarea/requisitos.md, $tarea/egm_lite_checklist.md y $tarea/diff.patch (diff del repo $ROOT). Puede leer cualquier archivo del repositorio para verificar. Revisar además: errores de sintaxis QML/Lua/shell, propiedades o señales que no existen, que nada quede fuera del checklist.
$reglas"
    ;;
  diseno)
    need design_draft.md
    prompt="$comun

Tarea: revisión del DISEÑO con los revisores de egm-review, en una sola pasada y sin modificar el documento.
Lee $CODEX_EGM/skills/egm-review/SKILL.md para conocer las etapas y lanza, cada uno en su propio subagente de contexto limpio y con su persona de $CODEX_EGM/agents/: zoom_out.md, design_critic.md, codebase_details.md e implementation_readiness.md. Pásales las rutas absolutas de su persona, de los estándares que pida la skill en $CODEX_EGM/resources/ y del objetivo $tarea/design_draft.md.
Espera a que terminen todos, deduplica y agrupa los hallazgos por revisor.
$reglas"
    ;;
  *) echo "codex-goldfish: tipo inválido: $tipo (plan|diff|diseno)" >&2; exit 2 ;;
esac

pf=$(mktemp "$tarea/.codex_prompt_${tipo}_XXXX.md")
printf '%s\n' "$prompt" > "$pf"

args=(task --fresh --cwd "$ROOT" --prompt-file "$pf")
[ "$modo" = "--background" ] && args+=(--background)
exec node "$COMPANION" "${args[@]}"
