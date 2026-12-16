#!/usr/bin/env bash
# Actualiza el sistema con lo que ya trae el repositorio: enlaces de stow, yay -Syu, paquetes
# de las listas que falten y, si ww lo dejó pendiente, el tema. Lo ejecuta `ww update` tras
# traer el repositorio, pero también se puede lanzar solo.
#   system/actualizar.sh        como usuario (yay pide sudo y confirmación)
#   system/actualizar.sh -n     en seco: solo enseña qué haría, sin cambiar nada
set -euo pipefail

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33mactualizar.sh: %s\033[0m\n' "$*" >&2; }
die() { printf 'actualizar.sh: %s\n' "$*" >&2; exit 1; }

main() {
    [[ $EUID -ne 0 ]] || die "ejecútalo como usuario, no con sudo"

    local seco=no
    case $# in
        0) ;;
        1) [[ $1 == -n ]] || die "opción desconocida: $1 (solo se acepta -n)" ;;
        *) die "demasiados argumentos (solo se acepta -n)" ;;
    esac
    [[ $# -eq 0 ]] || seco=yes

    local cmd
    for cmd in stow yay pacman; do
        command -v "$cmd" >/dev/null || die "falta '$cmd': ejecuta ./install.sh primero"
    done

    # La raíz del repo es el padre de system/; stow lee ahí el .stowrc
    local repo
    repo="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)" || die "no encuentro la raíz del repo"
    cd "$repo"

    # La marca del tema pendiente vive en .git/ww (ruta absoluta), como el registro de ww
    local marca
    marca="$(git rev-parse --path-format=absolute --git-path ww)/tema-pendiente" \
        || die "no puedo resolver la ruta .git/ww"
    local conflictos=no

    # ---- Enlaces ----
    # Paquetes: directorios versionados en HEAD (así node_modules/ y similares no entran)
    local paquetes=() p arbol
    arbol="$(git ls-tree -d --name-only HEAD)" || die "no puedo listar los paquetes"
    mapfile -t paquetes <<<"$arbol"
    local filtrados=()
    for p in "${paquetes[@]}"; do
        [[ $p == .* || $p == greeter || $p == system ]] || filtrados+=("$p")
    done
    paquetes=("${filtrados[@]}")
    [[ ${#paquetes[@]} -gt 0 ]] || die "no hay paquetes de stow en HEAD"

    step "Enlaces (stow en seco)"
    local flags salida malos=()
    for p in "${paquetes[@]}"; do
        flags=()
        [[ $p == mpd ]] && flags=(--no-folding)
        if ! salida="$(stow -n -R "${flags[@]}" -t "$HOME" "$p" 2>&1)"; then
            warn "conflictos en '$p':"
            printf '%s\n' "$salida" >&2
            malos+=("$p")
        fi
    done
    # Una sola simulación con todos los paquetes: detecta dos paquetes que aporten la misma ruta
    if ! salida="$(stow -n -R --no-folding -t "$HOME" "${paquetes[@]}" 2>&1)"; then
        warn "conflicto al simular todos los paquetes juntos:"
        printf '%s\n' "$salida" >&2
        malos+=("(simulación conjunta)")
    fi
    if [[ ${#malos[@]} -gt 0 ]]; then
        conflictos=yes
        warn "paquetes con conflictos: ${malos[*]}"
        if [[ $seco == no ]]; then
            warn "mueve o borra esos archivos y vuelve a ejecutar; no se ha enlazado nada"
            exit 1
        fi
    else
        echo "Sin conflictos en ${#paquetes[@]} paquetes."
    fi

    if [[ $seco == no ]]; then
        step "Enlaces (stow)"
        # Directorios que deben ser reales, como en install.sh
        mkdir -p ~/.config/{kitty,zathura,herdr,systemd/user,environment.d} ~/.local/bin
        for p in "${paquetes[@]}"; do
            flags=()
            [[ $p == mpd ]] && flags=(--no-folding)
            stow -R "${flags[@]}" -t "$HOME" "$p"
        done

        # ---- Sistema ----
        step "Sistema (yay -Syu)"
        yay -Syu || die "yay -Syu ha fallado o se ha rechazado: no sigo"
    else
        step "Actualizaciones pendientes (yay -Qu)"
        local pendientes="" rc=0 errores
        errores="$(mktemp)" || die "no puedo crear un temporal"
        pendientes="$(yay -Qu 2>"$errores")" || rc=$?
        if [[ -n $pendientes ]]; then
            printf '%s\n' "$pendientes"
        fi
        if [[ $rc -gt 1 || ( $rc -eq 1 && -s $errores ) ]]; then
            # Cualquier otro código, o 1 con stderr, es una consulta fallida
            warn "la consulta de yay -Qu ha fallado (código $rc):"
            cat -- "$errores" >&2
        elif [[ -z $pendientes ]]; then
            # yay -Qu sale con 1 y sin salida ni stderr cuando no hay nada pendiente
            echo "Nada pendiente."
        fi
        rm -f -- "$errores"
        echo "(las versiones oficiales dependen de la última sincronización de pacman)"
    fi

    # ---- Paquetes que faltan ----
    step "Paquetes de packages.txt y aur.txt que faltan"
    local nombres=() faltan=() lista
    lista="$(cat -- packages.txt aur.txt)" || die "no puedo leer packages.txt y aur.txt"
    # grep devuelve 1 si no queda ninguna línea: es normal
    lista="$(printf '%s\n' "$lista" | grep -v -e '-debug$' -e '^limine-' -e '^[[:space:]]*$' -e '^#' || true)"
    mapfile -t nombres <<<"$lista"
    local salida_t="" rc_t=0
    # pacman -T sale con 127 si falta algo: es normal
    salida_t="$(pacman -T "${nombres[@]}")" || rc_t=$?
    [[ $rc_t -eq 0 || $rc_t -eq 127 ]] || die "pacman -T falló (código $rc_t)"
    if [[ -n $salida_t ]]; then
        mapfile -t faltan <<<"$salida_t"
        printf '  %s\n' "${faltan[@]}"
        if [[ $seco == no ]]; then
            # Como argumentos, no por stdin: las confirmaciones leen el terminal
            yay -S --needed "${faltan[@]}" || die "yay -S ha fallado o se ha rechazado: no sigo"
        fi
    else
        echo "No falta ninguno."
    fi

    # ---- Tema ----
    if [[ -e $marca ]]; then
        if [[ $seco == yes ]]; then
            step "Tema"
            echo "Hay un tema pendiente: se aplicaría con el wallpaper actual."
        else
            aplicar_tema "$marca"
        fi
    elif [[ $seco == yes ]]; then
        step "Tema"
        echo "Sin tema pendiente."
    fi

    # ---- Comprobación final (solo informa) ----
    if [[ $seco == no ]]; then
        comprobar
    fi

    if [[ $conflictos == yes ]]; then
        exit 1
    fi
    step "Listo"
}

# Aplica el tema activo con el wallpaper actual. Si algo falla, conserva la marca
aplicar_tema() {
    local marca="$1" tema fondo
    step "Tema pendiente"
    tema="$(cat ~/.config/theme/current 2>/dev/null || true)"
    fondo="$(cat ~/.config/theme/wallpaper 2>/dev/null || true)"
    if [[ -z $tema || -z $fondo ]]; then
        warn "no encuentro el tema o el wallpaper actuales: dejo el tema pendiente"
    elif [[ -z ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
        warn "fuera de Hyprland no se puede recargar: ejecútalo dentro de la sesión; dejo el tema pendiente"
    elif "$HOME/.local/bin/theme" "$tema" "$fondo" 9>&-; then
        rm -f -- "$marca"
    else
        warn "theme ha fallado: dejo el tema pendiente"
    fi
}

# Solo informa: no corrige ni borra nada
comprobar() {
    step "Comprobación final"
    if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] && command -v hyprctl >/dev/null; then
        echo "Errores de Hyprland:"
        hyprctl configerrors || warn "hyprctl configerrors falló"
    else
        echo "Sin sesión de Hyprland: no se comprueban los errores de configuración."
    fi
    local nuevos
    nuevos="$(find /etc \( -name '*.pacnew' -o -name '*.pacsave' \) 2>/dev/null || true)"
    if [[ -n $nuevos ]]; then
        warn "archivos .pacnew/.pacsave en /etc (revísalos a mano):"
        printf '  %s\n' "$nuevos" >&2
    else
        echo "Sin .pacnew ni .pacsave en /etc."
    fi
}

main "$@"; exit
