# EGM Lite Checklist — avisos de shellcheck en `font`

Requisitos: [requisitos.md](requisitos.md). Ruta Lite, opción A.

Revisión del diff, ronda 1 (Codex): [codex_diff_review.md](codex_diff_review.md). [✅ LGTM], sin hallazgos: no hace falta triaje. **Diff Review Status: cerrada.**

## Línea base

- Repo: `/home/withclay/dotfiles`, rama `main`, HEAD `0a6768fafed651d05aa2fd261fe42ca290f0f7ad`.
- `theme/.local/bin/font` sin cambios respecto a HEAD.
- El resto de `git status --short` (CLAUDE.md, quickshell/Ai*, nvim, .claude/, etc.) es ajeno a
  esta tarea: no se toca ni entra en el diff.
- Fuente activa: `JetBrainsMonoNL Nerd Font Mono`; `~/.config/kitty/current-font.conf` contiene
  `# Generado por `font`: no editar` + `font_family JetBrainsMonoNL Nerd Font Mono`.

## Tareas

- [x] Editar [`theme/.local/bin/font:49`](../../theme/.local/bin/font#L49): sustituir
      `` printf '# Generado por `font`: no editar\nfont_family %s\n' "$font" > "$kitty_font" ``
      por
      `` printf "# Generado por \`font\`: no editar\nfont_family %s\n" "$font" > "$kitty_font" ``.
      Motivo: quita SC2016 y sigue el estilo de [`font:37`](../../theme/.local/bin/font#L37).
      Nada más cambia en el archivo; no se toca la línea 23 (fuera de alcance).

## Validación

- [x] `shellcheck theme/.local/bin/font` → sin salida, código 0.
- [x] `bash -n theme/.local/bin/font` → código 0.
- [x] Equivalencia sin tocar el sistema: ejecutar la línea vieja y la nueva con
      `font="JetBrainsMonoNL Nerd Font Mono"` y también con una familia que contenga `%`, `\` y
      `$` (p. ej. `A%sB\\n$HOME`), redirigiendo a dos archivos del scratchpad, y `cmp` entre
      ellos → idénticos. El `%s` recibe la familia como argumento, así que sus caracteres no se
      interpretan en ninguno de los dos casos.
- [x] `~/.local/bin/font` sin argumentos: misma salida antes y después (`diff`); solo lista, no
      aplica nada.
- [x] `git diff --stat` → solo `theme/.local/bin/font`, 1 línea cambiada.

## Pruebas diferidas

- [ ] `[⏳ ACK]` Aplicar de verdad `font "JetBrainsMonoNL Nerd Font Mono"` (la misma fuente
      activa: reescribe los archivos generados y recarga kitty) y comprobar que
      `current-font.conf` no cambia. Opcional; lo hace el usuario o Opus con su permiso, porque
      modifica el sistema.

## Exclusiones acordadas

- Opción B (`# shellcheck disable=SC2016`) descartada por el usuario.
- `font:23` (`grep -q` + `pipefail` con salidas de más de ~64 KB): fuera de alcance, anotado en
  `requisitos.md`.

---

### 🔍 Assumption Lifecycle Legend:

- `[⚠️ UNVERIFIED]`: Siloed external contract. Requires indisputable evidence to verify.
- `[⏳ ACK]`: Acknowledged assumption. Factual evidence unavailable; risk accepted and
  opaque-box empirical test strictly scheduled.
