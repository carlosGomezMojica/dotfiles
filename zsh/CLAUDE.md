# zsh

`zsh/.zshrc`, `zsh/.p10k.zsh` y `zsh/.config/zsh/theme.zsh` → zsh (shell por defecto).

- Prompt con powerlevel10k (`zsh-theme-powerlevel10k-git`, AUR), más `zsh-autosuggestions` y `zsh-syntax-highlighting`.
- El estilo del prompt lo genera `p10k configure` en `.p10k.zsh`; los colores **no** se tocan ahí: `theme.zsh` lee la paleta activa (`palettes/$(<current).json`) y sobrescribe `POWERLEVEL9K_*`, `ZSH_HIGHLIGHT_STYLES` y `ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE` en hex (deduce lean/classic/rainbow de `POWERLEVEL9K_BACKGROUND`: vacío, con valor o sin definir). Un hook `precmd` vigila la fecha de `current` y, si cambia, relee y hace `p10k reload`.
- Excepción: el formateador de git del estilo lean (`my_git_formatter` en `.p10k.zsh`) lleva sus colores dentro de la función, así que ahí se leen de `theme_color[success|warning|info|error|muted]` (`p10k configure` lo pierde: habilidad `p10k-reconfigurar`).
- `.zshrc` pone `~/.local/bin` en el `PATH`.
- `EDITOR`/`VISUAL` = `nvim` (git lo usa para commits, mensajes de tag de `git flow finish` y rebase; sin ellos busca `vi`, que no está instalado).
- Alias: `cat` → `bat --paging=never` (con `BAT_THEME=ansi`, que usa los 16 colores de kitty y sigue al tema), `ls` → `lsd`, `n` → `nvim`, `lg` → `lazygit`, `claude` → `~/.local/bin/claude` (el shim de mise va antes en el PATH y buscaría claude en la versión de node del proyecto). Los alias de herramientas no instaladas no se definen.
- El alias `codex` apunta a `~/.local/bin/codex` para usar Node 24 de mise en cualquier proyecto.
- `zoxide init zsh` (`z`, `zi` con fzf) y `mise activate zsh` (versiones por proyecto con `mise.toml`).
- Plugin `extract` de oh-my-zsh sin oh-my-zsh: `zsh-extract-git` (AUR) en `/usr/share/zsh/plugins/zsh-extract` (su `_extract` va al `fpath` antes de `compinit`).
