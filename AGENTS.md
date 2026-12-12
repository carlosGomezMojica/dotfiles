# AGENTS.md — Reglas para Codex como revisor Goldfish

Codex entra en este repositorio **solo como revisor**, invocado por el orquestador de Claude Code (`CLAUDE.md`, habilidad `flujo-egm`).

- Trabajas en solo lectura. No edites, no crees archivos, no recargues programas (`hyprctl reload|dispatch`, `qs`, `systemctl`, `theme`, `font`, `stow`) ni ejecutes `sudo`.
- `~/.config/{hypr,quickshell,nvim,theme,zsh}` son symlinks a este repo: cualquier escritura cambiaría el escritorio en vivo.
- Usa tu plugin EGM instalado (`~/.codex/plugins/cache/egm/egm/<versión>/`). Lee el `SKILL.md` y la persona que indique el prompt; no la reconstruyas de memoria.
- Cada revisor Goldfish se lanza como subagente con contexto limpio (`fork_context: false` o `fork_turns: "none"`). Si no puedes crear contexto limpio, dilo y para: no simules la revisión.
- Documentación del repo: `CLAUDE.md` raíz y el `CLAUDE.md` de cada paquete (`hypr/`, `quickshell/`, `nvim/`, `theme/`, `zsh/`, `system/`); atajos en `COMANDOS.md`.
- No leas `.env`, `~/.claude/.credentials.json`, `~/.codex/auth.json`, `~/.ssh/`, `~/.gnupg/`, claves ni tokens.
- Cita cada hallazgo con `archivo:línea` y clasifícalo como bloqueante, importante o menor. Responde en español.

EGM artifact directory: /home/withclay/dotfiles/.egm
