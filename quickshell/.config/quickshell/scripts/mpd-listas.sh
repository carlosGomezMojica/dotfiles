#!/usr/bin/env bash
# Sustituye la cola de MPD y edita listas de reproducción con mpc (lo llama Mpd.qml).
#
# Uso:
#   mpd-listas.sh reproducir <índice desde 0>        archivos por la entrada estándar
#   mpd-listas.sh crear <nombre>                      archivos que se añaden
#   mpd-listas.sh anadir <nombre>                     archivos que se añaden
#   mpd-listas.sh renombrar <nombre> <nuevo>          contenido esperado de la lista
#   mpd-listas.sh borrar <nombre>                     contenido esperado de la lista
#   mpd-listas.sh quitar <nombre> <pos>...            contenido esperado (posiciones desde 1)
#
# Los archivos viajan por la entrada estándar, uno por línea; los nombres, como argumentos
# tras `--` (sin él, un nombre como `-x` se leería como opción). Cada mpc lleva su plazo de 5 s.
#
# Códigos de salida:
#   0 bien                     2 argumentos o nombre no válidos      3 MPD no responde
#   10 ya existe               11 no existe                          12 la lista cambió
#   13 añadido en parte (imprime "X Y": añadidas y pedidas)         14 no se añadió nada
#   15 resultado desconocido   16 suena lo nuevo pero la cola vieja no se borró
#   17 no se pudo reproducir y la cola quedó como estaba
#   18 no se pudo reproducir ni deshacer (otro cliente tocó la cola)
#
# No usa `mpc load` (omite en silencio los archivos que faltan y desplaza la posición) ni
# `mpc clear` (vaciaría la cola antes de saber si lo nuevo cabe).

set -u

# mpc con plazo; MPD_HOST y MPD_PORT del entorno los respeta mpc
mp() { timeout 5 mpc "$@"; }

salir() { exit "$1"; }

# Archivos de la entrada estándar, uno por línea y sin líneas vacías
entrada=()
leer_entrada() {
    local l
    while IFS= read -r l || [ -n "$l" ]; do
        [ -n "$l" ] && entrada+=("$l")
    done
}

# Recorta espacios y rechaza vacío, "/", saltos de línea y más de 60 caracteres.
# Deja el resultado en $nombre_limpio.
nombre_limpio=""
validar_nombre() {
    local n="$1"
    n="${n#"${n%%[![:space:]]*}"}"
    n="${n%"${n##*[![:space:]]}"}"
    [ -n "$n" ] || return 1
    case "$n" in *"/"* | *$'\n'* | *$'\r'*) return 1 ;; esac
    [ "${#n}" -le 60 ] || return 1
    nombre_limpio="$n"
}

# Nombre de una lista que ya existe (la pudo crear otro cliente): va tal cual, solo no vacío.
# Deja el resultado en $nombre_limpio.
nombre_existente() {
    [ -n "$1" ] || return 1
    nombre_limpio="$1"
}

# MPD debe responder antes de empezar
comprobar_mpd() { mp status >/dev/null 2>&1 || salir 3; }

# Nombres de las listas guardadas, uno por línea; devuelve 1 si mpc falla
nombres() { mp lsplaylists 2>/dev/null; }

# ¿Existe la lista $1? 0 sí, 1 no, 3 MPD no responde (comparación exacta de línea)
existe_lista() {
    local salida l
    salida=$(nombres) || return 3
    while IFS= read -r l; do
        [ "$l" = "$1" ] && return 0
    done <<<"$salida"
    return 1
}

# Archivos de la lista $1 en $contenido (array); devuelve 1 si no se pudo leer
contenido=()
leer_lista() {
    local salida l
    contenido=()
    salida=$(mp -f '%file%' playlist -- "$1" 2>/dev/null) || return 1
    while IFS= read -r l; do
        [ -n "$l" ] && contenido+=("$l")
    done <<<"$salida"
    return 0
}

# ¿Son iguales los arrays $contenido y $entrada?
contenido_igual_entrada() {
    [ "${#contenido[@]}" -eq "${#entrada[@]}" ] || return 1
    local i
    for ((i = 0; i < ${#entrada[@]}; i++)); do
        [ "${contenido[$i]}" = "${entrada[$i]}" ] || return 1
    done
    return 0
}

# --- reproducir -------------------------------------------------------------------------
# Cola como "id<TAB>archivo" por línea en $cola_texto; devuelve 1 si mpc falla
cola_texto=""
leer_cola() {
    cola_texto=$(mp -f '%id%	%file%' playlist 2>/dev/null) || return 1
}

reproducir() {
    local indice="$1"
    [[ "$indice" =~ ^[0-9]+$ ]] || salir 2
    [ "${#entrada[@]}" -gt 0 ] || salir 2
    [ "$indice" -lt "${#entrada[@]}" ] || salir 2
    comprobar_mpd

    # 1. Cola actual (V canciones)
    leer_cola || salir 3
    local vieja="$cola_texto" v=0
    [ -n "$vieja" ] && v=$(printf '%s\n' "$vieja" | wc -l)
    local n="${#entrada[@]}"

    # 2. Añadir al final por la entrada estándar
    local rc_add=0
    printf '%s\n' "${entrada[@]}" | mp add >/dev/null 2>&1 || rc_add=$?

    # 3. La cola debe ser la vieja (mismos ids) seguida de los archivos pedidos; si add
    #    falló se admite un principio de ellos
    local intermedia
    if ! leer_cola; then
        # No se puede comprobar: no se reproduce ni se borra nada
        salir 18
    fi
    intermedia="$cola_texto"
    local -a lineas=()
    [ -n "$intermedia" ] && mapfile -t lineas <<<"$intermedia"
    local total="${#lineas[@]}" i
    [ "$total" -ge "$v" ] || salir 18
    # Las V primeras, idénticas a la cola vieja
    local prefijo=""
    if [ "$v" -gt 0 ]; then
        prefijo=$(printf '%s\n' "${lineas[@]:0:v}")
        [ "$prefijo" = "$vieja" ] || salir 18
    fi
    local nuevas=$((total - v))
    if [ "$rc_add" -eq 0 ]; then
        [ "$nuevas" -eq "$n" ] || salir 18
    else
        [ "$nuevas" -le "$n" ] || salir 18
    fi
    for ((i = 0; i < nuevas; i++)); do
        [ "${lineas[$((v + i))]#*$'\t'}" = "${entrada[$i]}" ] || salir 18
    done

    # Falló add: se deshace lo añadido (la cola sigue idéntica a la del paso 3)
    if [ "$rc_add" -ne 0 ]; then
        deshacer "$v" "$total" "$intermedia" "$vieja" && salir 17
        salir 18
    fi

    # 4. Reproducir (mpc cuenta desde 1)
    if ! mp play "$((v + indice + 1))" >/dev/null 2>&1; then
        deshacer "$v" "$total" "$intermedia" "$vieja" && salir 17
        salir 18
    fi

    # 5. Borrar las V viejas si la cola sigue idéntica a la del paso 3
    if [ "$v" -gt 0 ]; then
        leer_cola || salir 16
        [ "$cola_texto" = "$intermedia" ] || salir 16
        local -a pos=()
        for ((i = v; i >= 1; i--)); do pos+=("$i"); done
        # Entre la lectura de la cola y `del` quedan unos milisegundos en los que otro cliente
        # podría tocarla (mpc solo borra por posición): se acepta, pero el resultado se comprueba
        mp del "${pos[@]}" >/dev/null 2>&1 || salir 16
        # Debe quedar exactamente la parte nueva de la cola intermedia (ids y archivos)
        local nueva
        nueva=$(printf '%s\n' "${lineas[@]:v}")
        leer_cola || salir 16
        [ "$cola_texto" = "$nueva" ] || salir 16
    fi
    salir 0
}

# Borra las posiciones v+1..total si la cola sigue idéntica a $3 (queda como estaba) y comprueba
# que queda la cola vieja $4. Devuelve 0 si lo consiguió (o no había nada que borrar).
deshacer() {
    local v="$1" total="$2" esperada="$3" vieja="$4" i
    [ "$total" -gt "$v" ] || return 0
    leer_cola || return 1
    [ "$cola_texto" = "$esperada" ] || return 1
    local -a pos=()
    for ((i = total; i > v; i--)); do pos+=("$i"); done
    # Misma ventana que en el paso 5 entre la lectura y `del`
    mp del "${pos[@]}" >/dev/null 2>&1 || return 1
    # Debe quedar exactamente la cola vieja (ids y archivos)
    leer_cola || return 1
    [ "$cola_texto" = "$vieja" ]
}

# --- Escritura de listas ----------------------------------------------------------------
# Compara la lista $1 con antes (array global $antes) + entrada tras un addplaylist cuyo
# código fue $2, y sale con el código que toca.
antes=()
resultado_anadir() {
    local nombre="$1" rc="$2" i
    local pedidos="${#entrada[@]}"
    if ! leer_lista "$nombre"; then
        # La lista no se puede leer: si era nueva, el orden falló y no existe, no se añadió nada
        if [ "${#antes[@]}" -eq 0 ] && [ "$rc" -ne 0 ]; then
            local r=0
            existe_lista "$nombre" || r=$?
            [ "$r" -eq 1 ] && salir 14
        fi
        salir 15
    fi
    local na="${#antes[@]}" nc="${#contenido[@]}"
    # Lo anterior debe seguir intacto
    [ "$nc" -ge "$na" ] || salir 15
    for ((i = 0; i < na; i++)); do
        [ "${contenido[$i]}" = "${antes[$i]}" ] || salir 15
    done
    local nuevos=$((nc - na))
    [ "$nuevos" -le "$pedidos" ] || salir 15
    for ((i = 0; i < nuevos; i++)); do
        [ "${contenido[$((na + i))]}" = "${entrada[$i]}" ] || salir 15
    done
    if [ "$nuevos" -eq "$pedidos" ]; then salir 0; fi
    # El orden falló y no está todo
    [ "$rc" -ne 0 ] || salir 15
    if [ "$nuevos" -eq 0 ]; then salir 14; fi
    printf '%s %s\n' "$nuevos" "$pedidos"
    salir 13
}

anadir_archivos() {
    local nombre="$1" rc=0
    printf '%s\n' "${entrada[@]}" | mp addplaylist -- "$nombre" >/dev/null 2>&1 || rc=$?
    resultado_anadir "$nombre" "$rc"
}

crear() {
    validar_nombre "${1-}" || salir 2
    local nombre="$nombre_limpio" r=0
    [ "${#entrada[@]}" -gt 0 ] || salir 2
    comprobar_mpd
    existe_lista "$nombre" || r=$?
    [ "$r" -eq 0 ] && salir 10
    [ "$r" -eq 3 ] && salir 3
    antes=()
    anadir_archivos "$nombre"
}

anadir() {
    nombre_existente "${1-}" || salir 2
    local nombre="$nombre_limpio" r=0
    [ "${#entrada[@]}" -gt 0 ] || salir 2
    comprobar_mpd
    existe_lista "$nombre" || r=$?
    [ "$r" -eq 1 ] && salir 11
    [ "$r" -eq 3 ] && salir 3
    leer_lista "$nombre" || salir 15
    antes=("${contenido[@]}")
    anadir_archivos "$nombre"
}

# Comprueba que la lista $1 existe y que su contenido es la entrada; si no, sale con 11 o 12
comprobar_contenido() {
    local r=0
    existe_lista "$1" || r=$?
    [ "$r" -eq 1 ] && salir 11
    [ "$r" -eq 3 ] && salir 3
    leer_lista "$1" || salir 15
    contenido_igual_entrada || salir 12
}

renombrar() {
    nombre_existente "${1-}" || salir 2
    local nombre="$nombre_limpio"
    validar_nombre "${2-}" || salir 2
    local nuevo="$nombre_limpio" r=0
    comprobar_mpd
    existe_lista "$nuevo" || r=$?
    [ "$r" -eq 0 ] && salir 10
    [ "$r" -eq 3 ] && salir 3
    comprobar_contenido "$nombre"
    mp renplaylist -- "$nombre" "$nuevo" >/dev/null 2>&1 || salir 15
    salir 0
}

borrar() {
    nombre_existente "${1-}" || salir 2
    local nombre="$nombre_limpio"
    comprobar_mpd
    comprobar_contenido "$nombre"
    mp rm -- "$nombre" >/dev/null 2>&1 || salir 15
    salir 0
}

quitar() {
    nombre_existente "${1-}" || salir 2
    local nombre="$nombre_limpio"
    shift
    [ "$#" -gt 0 ] || salir 2
    local p
    for p in "$@"; do
        [[ "$p" =~ ^[1-9][0-9]*$ ]] || salir 2
    done
    # De mayor a menor y sin repetidas: delplaylist borra en el orden recibido y las
    # posiciones siguientes se desplazan
    local -a pos
    mapfile -t pos < <(printf '%s\n' "$@" | sort -rnu)
    [ "${pos[0]}" -le "${#entrada[@]}" ] || salir 2
    comprobar_mpd
    comprobar_contenido "$nombre"
    mp delplaylist -- "$nombre" "${pos[@]}" >/dev/null 2>&1 || salir 15
    # Debe quedar la lista esperada sin esas posiciones
    leer_lista "$nombre" || salir 15
    local -a restante=()
    local i quitada q
    for ((i = 0; i < ${#entrada[@]}; i++)); do
        quitada=0
        for q in "${pos[@]}"; do
            [ "$q" -eq "$((i + 1))" ] && quitada=1
        done
        [ "$quitada" -eq 0 ] && restante+=("${entrada[$i]}")
    done
    entrada=("${restante[@]}")
    contenido_igual_entrada || salir 15
    salir 0
}

orden="${1-}"
[ "$#" -gt 0 ] && shift
leer_entrada

case "$orden" in
    reproducir) reproducir "${1-}" ;;
    crear) crear "$@" ;;
    anadir) anadir "$@" ;;
    renombrar) renombrar "$@" ;;
    borrar) borrar "$@" ;;
    quitar) quitar "$@" ;;
    *) salir 2 ;;
esac
