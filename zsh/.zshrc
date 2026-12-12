# Configuración de zsh: powerlevel10k con los colores del tema (theme.zsh)

# Instant prompt de p10k: muestra el prompt al instante mientras carga el resto.
# Todo lo que pida entrada por consola debe ir antes de este bloque.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
    source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Scripts propios (theme, font, gitSyncBranch…) en el PATH, sin duplicar al recargar
typeset -U path
path=(~/.local/bin $path)

# Editor para git (commits, tags de git flow, rebase), crontab, etc.: sin esto git busca vi
export EDITOR=nvim VISUAL=nvim

# Historial compartido entre terminales y sin duplicados
mkdir -p ~/.cache/zsh
HISTFILE=~/.cache/zsh/history
HISTSIZE=10000
SAVEHIST=10000
setopt share_history hist_ignore_all_dups hist_ignore_space hist_reduce_blanks

# Autocompletado (menú con flechas, sin distinguir mayúsculas)
# _extract: completado del plugin extract (zsh-extract-git, AUR)
fpath+=(/usr/share/zsh/plugins/zsh-extract)
autoload -Uz compinit
compinit -d ~/.cache/zsh/zcompdump
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

setopt auto_cd interactive_comments
bindkey -e

alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias n='nvim'
alias lg='lazygit'
# bat en lugar de cat: con resaltado y números, sin paginador. El tema `ansi` usa los
# 16 colores de kitty, así que sigue al tema activo. Por tubería se comporta como cat.
if command -v bat >/dev/null; then
    export BAT_THEME=ansi
    alias cat='bat --paging=never'
fi
# lsd en lugar de ls: iconos (Nerd Font) y colores; sin él queda el ls de arriba.
command -v lsd >/dev/null && alias ls='lsd'

if command -v mise >/dev/null; then
    eval "$(mise activate zsh)"
    # Claude Code siempre el de node 24 (script en ~/.local/bin); alias porque el shim de mise
    # va antes en el PATH y buscaría claude en la versión de node del proyecto
    alias claude=~/.local/bin/claude
fi
# Organización Full-colombia en GitHub (gh clona por SSH: git_protocol = ssh en github.com).
# `fc` no se usa como prefijo solo porque es un builtin de zsh (editar el historial).
if command -v gh >/dev/null; then
    alias fcrepos='gh repo list Full-colombia -L 200'
    # Aceptan `repo` o `Full-colombia/repo` (con el dueño dos veces gh tomaría el primero por el host)
    fcclone() { gh repo clone "Full-colombia/${1#Full-colombia/}" "${@:2}"; }
    fcssh() { gh repo view "Full-colombia/${1#Full-colombia/}" --json sshUrl -q .sshUrl; }
fi
# zoxide: `z carpeta` salta a la más visitada que coincida; `zi` la elige con fzf
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"

# Prompt: el estilo lo genera `p10k configure` (~/.p10k.zsh) y los colores salen del tema
source /usr/share/zsh-theme-powerlevel10k/powerlevel10k.zsh-theme
[[ -f ~/.p10k.zsh ]] && source ~/.p10k.zsh

# Plugins (syntax-highlighting siempre el último)
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
# extract (de oh-my-zsh): `extract archivo` (o `x`) descomprime casi cualquier formato
[[ -f /usr/share/zsh/plugins/zsh-extract/extract.plugin.zsh ]] && source /usr/share/zsh/plugins/zsh-extract/extract.plugin.zsh
source ~/.config/zsh/theme.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Autocompletado de Angular CLI, solo si `ng` responde con la versión de node activa
# (el shim de mise falla y ensucia el instant prompt si no está en esa versión)
if command -v ng >/dev/null && ng_completion=$(ng completion script 2>/dev/null); then
    source <(print -r -- "$ng_completion")
fi
unset ng_completion

# Android SDK (Full Suit / Flutter)
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
