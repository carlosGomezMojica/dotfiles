# shellcheck shell=bash
# Utilidades comunes de las baterías (se cargan con `source`). Todo ocurre en una carpeta
# temporal propia (`mktemp -d`): un MPD aislado con salida nula y música sintética de ffmpeg
# (puerto 6699 por defecto, nunca el 6600 del usuario) y, si hace falta, una instancia aparte
# de Quickshell con HOME propio. Al salir paran solo los procesos que ellas arrancaron.

AQUI=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)   # .../pruebas
TAREA=$(dirname "$AQUI")
REPO=$(cd "$TAREA/../.." && pwd)
# Fuente de los QML y del script (se puede apuntar a una copia de trabajo)
FUENTE=${FUENTE:-$REPO/quickshell/.config/quickshell}
PUERTO=${PUERTO_PRUEBA:-6699}
if [ "$PUERTO" = 6600 ]; then echo "ABORTA: el puerto 6600 es el MPD del usuario"; exit 99; fi
export MPD_HOST=127.0.0.1 MPD_PORT=$PUERTO
REAL=$(command -v mpc)
TMP=$(mktemp -d)
MUSICA=$TMP/música
PIDS=()

limpiar() {
    local p
    for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null; done
    [ -f "$TMP/mpd.pid" ] && kill "$(cat "$TMP/mpd.pid")" 2>/dev/null
    sleep 0.5
    rm -rf "$TMP"
}
trap limpiar EXIT

# Álbumes sintéticos: Alfa y Beta con 3 canciones; Gamma, Delta y Epsilon con una (con carátula)
crear_musica() {
    local d n
    mk() {
        ffmpeg -nostdin -loglevel error -y -f lavfi -i "sine=frequency=$2:duration=60" \
            -metadata title="$3" -metadata artist="$4" -metadata album="$5" -metadata track="$6" "$1"
    }
    mkdir -p "$MUSICA"/{Alfa,Beta,Gamma,Delta,Epsilon} "$TMP/mpd/pl" "$TMP/home/.config"
    mk "$MUSICA/Alfa/01.flac" 300 Uno "Artista X" Alfa 1
    mk "$MUSICA/Alfa/02.flac" 330 Dos "Artista X" Alfa 2
    mk "$MUSICA/Alfa/03.flac" 360 Tres "Artista X" Alfa 3
    mk "$MUSICA/Beta/01.flac" 400 Cuatro "Artista Y" Beta 1
    mk "$MUSICA/Beta/02.flac" 430 Cinco "Artista Y" Beta 2
    mk "$MUSICA/Beta/03.flac" 460 "Seis ñ" "Artista Y" Beta 3
    mk "$MUSICA/Gamma/01.flac" 500 Siete "Artista Z" Gamma 1
    mk "$MUSICA/Delta/01.flac" 520 Ocho "Artista W" Delta 1
    mk "$MUSICA/Epsilon/01.flac" 540 Nueve "Artista V" Epsilon 1
    n=0
    for d in Alfa Beta Gamma Delta Epsilon; do
        ffmpeg -nostdin -loglevel error -y -f lavfi -i "color=c=0x$(printf '%02x%02x%02x' $((n * 50 + 30)) $((200 - n * 35)) $((60 + n * 30))):s=300x300" \
            -frames:v 1 "$MUSICA/$d/cover.jpg"
        n=$((n + 1))
    done
    ln -sfn "$MUSICA" "$TMP/home/Música"
    ln -sfn "$REPO/theme/.config/theme" "$TMP/home/.config/theme"
}

escribir_conf_mpd() {
    cat >"$TMP/mpd/mpd.conf" <<CONF
music_directory "$MUSICA"
playlist_directory "$TMP/mpd/pl"
db_file "$TMP/mpd/db"
state_file "$TMP/mpd/state"
pid_file "$TMP/mpd.pid"
bind_to_address "127.0.0.1"
port "$PUERTO"
audio_output {
 type "null"
 name "n"
}
CONF
}

# Arranca el MPD aislado si no responde (también para reiniciarlo en mitad de una prueba)
arrancar_mpd() {
    local n
    if "$REAL" status >/dev/null 2>&1; then return; fi
    (cd "$TMP/mpd" && setsid -f mpd --no-daemon mpd.conf >mpd.log 2>&1 </dev/null)
    for n in 1 2 3 4 5 6 7 8 9 10 11 12; do sleep 0.5; "$REAL" status >/dev/null 2>&1 && break; done
}

# Prepara música, configuración y MPD; aborta si el puerto ya lo usa otro MPD
preparar() {
    if "$REAL" status >/dev/null 2>&1; then echo "ABORTA: el puerto $PUERTO ya responde (otro MPD)"; exit 99; fi
    command -v ffmpeg >/dev/null || { echo "ABORTA: falta ffmpeg"; exit 99; }
    crear_musica
    escribir_conf_mpd
    arrancar_mpd
    "$REAL" update -w >/dev/null 2>&1
    local ls1
    ls1=$("$REAL" -f %file% listall 2>/dev/null | head -6)
    if [ "$ls1" != $'Alfa/01.flac\nAlfa/02.flac\nAlfa/03.flac\nBeta/01.flac\nBeta/02.flac\nBeta/03.flac' ]; then
        echo "ABORTA: mpc no devuelve la música sintética (¿MPD equivocado?)"; exit 99
    fi
}

# Instancia de Quickshell aislada: carpeta $TMP/<nombre> con enlaces a los QML de FUENTE
# (más los archivos de pruebas/<nombre>, que mandan), HOME propio y el MPD aislado.
# Uso: lanzar_qs <nombre> <archivo.qml de FUENTE>...
lanzar_qs() {
    local nombre="$1" f
    shift
    mkdir -p "$TMP/$nombre"
    for f in "$@"; do ln -sfn "$FUENTE/$f" "$TMP/$nombre/$f"; done
    ln -sfn "$FUENTE/scripts" "$TMP/$nombre/scripts"
    for f in "$AQUI/$nombre"/*; do ln -sfn "$f" "$TMP/$nombre/$(basename "$f")"; done
    (HOME="$TMP/home" QT_QPA_PLATFORM=offscreen nohup setsid qs -p "$TMP/$nombre" >"$TMP/$nombre.log" 2>&1 </dev/null & echo $! >"$TMP/$nombre.pid")
    PIDS+=("$(cat "$TMP/$nombre.pid")")
    sleep 5
}

parar_qs() {
    local p
    p=$(cat "$TMP/$1.pid" 2>/dev/null) && kill "$p" 2>/dev/null
    sleep 1
}

ok=0
mal=0
# comprobar <descripción> <esperado> <obtenido>
comprobar() {
    if [ "$2" = "$3" ]; then ok=$((ok + 1)); printf 'PASA   %s\n' "$1"
    else mal=$((mal + 1)); printf 'FALLA  %s\n         esperado: [%s]\n         obtenido: [%s]\n' "$1" "$2" "$3"; fi
}

resumen() {
    echo
    echo "RESUMEN: $ok pasan, $mal fallan"
    [ "$mal" -eq 0 ]
}
