#!/usr/bin/env bash
# Batería de scripts/mpd-listas.sh contra un MPD aislado (salida nula, música sintética), con
# otros clientes simulados por un intermediario de `mpc` (pruebas/shim). Todo en una carpeta
# temporal propia; nunca toca el MPD del usuario (6600) y para solo lo que arranca.
# Uso: pruebas_listas.sh [ruta-del-script]   (FUENTE=<carpeta> prueba una copia de trabajo)
AQUI_SCRIPT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=pruebas/comun.sh
source "$AQUI_SCRIPT/pruebas/comun.sh"
AQUI=$AQUI_SCRIPT/pruebas
SCRIPT=${1:-$FUENTE/scripts/mpd-listas.sh}
preparar

A1=Alfa/01.flac A2=Alfa/02.flac A3=Alfa/03.flac B1=Beta/01.flac B2=Beta/02.flac B3=Beta/03.flac

lineas() { printf '%s\n' "$@"; }
cola() { "$REAL" -f %file% playlist | tr '\n' ' '; }
ids() { "$REAL" -f %id% playlist | sort | tr '\n' ' '; }
lista() { "$REAL" -f %file% playlist -- "$1" 2>/dev/null | tr '\n' ' '; }
nombres() { "$REAL" lsplaylists | sort | tr '\n' '|'; }

reiniciar() {
    local n
    arrancar_mpd
    "$REAL" -q stop; "$REAL" -q clear
    "$REAL" lsplaylists | while IFS= read -r n; do "$REAL" -q rm -- "$n"; done
    rm -f "$TMP/hook-flag"
    unset HOOK_SUB HOOK_WHEN HOOK_CMD FAIL_SUB
}
cola_con() { "$REAL" -q add "$@"; }

# ejecutar <archivos separados por espacio, "-" ninguno> <args...>: deja RC y SALIDA
RC=0 SALIDA=""
ejecutar() {
    local fs="$1"
    shift
    if [ "$fs" = "-" ]; then
        SALIDA=$(PATH="$AQUI/shim:$PATH" HOOK_FLAG="$TMP/hook-flag" "$SCRIPT" "$@" </dev/null 2>/dev/null); RC=$?
    else
        # shellcheck disable=SC2086  # separar los archivos por espacios es intencionado
        SALIDA=$(lineas $fs | PATH="$AQUI/shim:$PATH" HOOK_FLAG="$TMP/hook-flag" "$SCRIPT" "$@" 2>/dev/null); RC=$?
    fi
}

echo "== Argumentos y nombres =="
reiniciar
ejecutar "$A1" crear ""; comprobar "crear nombre vacío -> 2" 2 $RC
ejecutar "$A1" crear "   "; comprobar "crear solo espacios -> 2" 2 $RC
ejecutar "$A1" crear "a/b"; comprobar "crear con / -> 2" 2 $RC
ejecutar "$A1" crear $'a\nb'; comprobar "crear con salto de línea -> 2" 2 $RC
ejecutar "$A1" crear "$(printf 'x%.0s' $(seq 61))"; comprobar "crear 61 caracteres -> 2" 2 $RC
ejecutar "$A1" crear "$(printf 'x%.0s' $(seq 60))"; comprobar "crear 60 caracteres -> 0" 0 $RC
ejecutar - crear "sin archivos"; comprobar "crear sin archivos -> 2" 2 $RC
ejecutar "$A1" ordenmala x; comprobar "orden desconocida -> 2" 2 $RC
ejecutar "$A1" reproducir x; comprobar "reproducir índice no numérico -> 2" 2 $RC
ejecutar "$A1" reproducir -1; comprobar "reproducir índice negativo -> 2" 2 $RC
comprobar "ninguna lista rara quedó (solo la de 60)" 1 "$("$REAL" lsplaylists | wc -l)"

echo "== Crear =="
reiniciar
ejecutar "$A1 $A2" crear "Mi lista"; comprobar "crear 'Mi lista' -> 0" 0 $RC
comprobar "contenido" "$A1 $A2 " "$(lista 'Mi lista')"
ejecutar "$A1" crear "Mi lista"; comprobar "crear repetida -> 10" 10 $RC
comprobar "no se tocó la repetida" "$A1 $A2 " "$(lista 'Mi lista')"
ejecutar "$A3" crear "  Árbol ñ  "; comprobar "crear con tilde y espacios -> 0" 0 $RC
comprobar "recortada" "$A3 " "$(lista 'Árbol ñ')"
ejecutar "$A1" crear "it's \"q\""; comprobar "crear con comillas -> 0" 0 $RC
comprobar "comillas" "$A1 " "$(lista "it's \"q\"")"
ejecutar "$A1" crear -x; comprobar "crear '-x' -> 0" 0 $RC
comprobar "-x" "$A1 " "$(lista -x)"
ejecutar "$A1 $A1 $B1" crear "Repes"; comprobar "crear con repetidas -> 0" 0 $RC
comprobar "repetidas" "$A1 $A1 $B1 " "$(lista Repes)"
ejecutar "$A1 Falta/no.flac $A2" crear "Parcial"
comprobar "crear con un archivo inexistente en medio -> 13" 13 $RC
comprobar "salida X Y" "1 3" "$SALIDA"
comprobar "quedó el principio" "$A1 " "$(lista Parcial)"
ejecutar "Falta/no.flac" crear "Nada"; comprobar "crear solo con inexistente -> 14" 14 $RC
comprobar "no se creó 'Nada'" "" "$(lista Nada)"
echo "   nombres: $(nombres)"

echo "== Añadir =="
reiniciar
ejecutar "$A1" anadir "Nueva"; comprobar "añadir a inexistente -> 11" 11 $RC
comprobar "no se creó" "" "$(nombres)"
ejecutar "$A1" crear "L"; ejecutar "$A2 $B1" anadir "L"; comprobar "añadir -> 0" 0 $RC
comprobar "contenido" "$A1 $A2 $B1 " "$(lista L)"
ejecutar "$A3 Falta/no.flac $B2" anadir "L"; comprobar "añadir con inexistente en medio -> 13" 13 $RC
comprobar "salida X Y" "1 3" "$SALIDA"
comprobar "contenido tras parcial" "$A1 $A2 $B1 $A3 " "$(lista L)"
ejecutar "Falta/no.flac" anadir "L"; comprobar "añadir solo inexistente -> 14" 14 $RC
comprobar "contenido igual" "$A1 $A2 $B1 $A3 " "$(lista L)"
ejecutar "$A1" anadir "  L  "; comprobar "añadir con nombre con espacios: ya no se recorta, no existe -> 11" 11 $RC

echo "== Renombrar =="
reiniciar
ejecutar "$A1 $A2" crear "R"
ejecutar "$A1 $A2" renombrar "R" "Árbol"; comprobar "renombrar -> 0" 0 $RC
comprobar "nombres" "Árbol|" "$(nombres)"
ejecutar "$A1 $A2" crear "S"
ejecutar "$A1 $A2" renombrar "S" "Árbol"; comprobar "renombrar a existente -> 10" 10 $RC
ejecutar "$A1 $A2" renombrar "NoEsta" "Z"; comprobar "renombrar inexistente -> 11" 11 $RC
ejecutar "$A1" renombrar "S" "Z"; comprobar "renombrar con contenido distinto -> 12" 12 $RC
comprobar "S sigue" "$A1 $A2 " "$(lista S)"
ejecutar "$A1 $A2" renombrar "S" "a/b"; comprobar "renombrar a nombre con / -> 2" 2 $RC
ejecutar "$A1 $A2" renombrar "S" -x; comprobar "renombrar a -x -> 0" 0 $RC
comprobar "-x" "$A1 $A2 " "$(lista -x)"

echo "== Borrar =="
reiniciar
ejecutar "$A1 $A2" crear "B"
ejecutar "$A1 $A2" borrar "B"; comprobar "borrar -> 0" 0 $RC
comprobar "ninguna" "" "$(nombres)"
ejecutar "$A1 $A2" borrar "B"; comprobar "borrar inexistente -> 11" 11 $RC
ejecutar "$A1 $A2" crear "B"; "$REAL" -q rm -- B
ejecutar "$A3" crear "B"          # recreada con otro contenido
ejecutar "$A1 $A2" borrar "B"; comprobar "borrar lista recreada con otro contenido -> 12" 12 $RC
comprobar "no se borró" "$A3 " "$(lista B)"
ejecutar "$A3" borrar "B"; comprobar "borrar con contenido igual -> 0" 0 $RC
ejecutar "$A1" crear "-x"; ejecutar "$A1" borrar -x; comprobar "borrar '-x' -> 0" 0 $RC
comprobar "ninguna" "" "$(nombres)"
ejecutar "$A1" crear "Vacía"; "$REAL" -q rm -- Vacía; ejecutar - borrar "Vacía"; comprobar "borrar inexistente sin contenido -> 11" 11 $RC

echo "== Quitar =="
reiniciar
ejecutar "$A1 $A2 $A3 $B1 $A1" crear "Q"
ejecutar "$A1 $A2 $A3 $B1 $A1" quitar "Q" 2; comprobar "quitar 2 -> 0" 0 $RC
comprobar "contenido" "$A1 $A3 $B1 $A1 " "$(lista Q)"
ejecutar "$A1 $A3 $B1 $A1" quitar "Q" 1 3; comprobar "quitar 1 3 -> 0" 0 $RC
comprobar "contenido" "$A3 $A1 " "$(lista Q)"
ejecutar "$A3 $A1" quitar "Q" 5; comprobar "posición fuera de rango -> 2" 2 $RC
ejecutar "$A3 $A1" quitar "Q" 0; comprobar "posición 0 -> 2" 2 $RC
ejecutar "$A3 $A1" quitar "Q" a; comprobar "posición no numérica -> 2" 2 $RC
ejecutar "$A3 $A1" quitar "Q"; comprobar "sin posiciones -> 2" 2 $RC
ejecutar "$A1 $A1" quitar "Q" 1; comprobar "contenido cambiado por fuera -> 12" 12 $RC
comprobar "no se tocó" "$A3 $A1 " "$(lista Q)"
ejecutar "$A1" quitar "NoEsta" 1; comprobar "quitar de inexistente -> 11" 11 $RC
echo "-- posiciones '1 2' en cualquier orden --"
for orden in "1 2" "2 1"; do
    ejecutar "$A1 $A2 $A3 $B1" crear "Ord"
    # shellcheck disable=SC2086  # las posiciones van como argumentos separados
    ejecutar "$A1 $A2 $A3 $B1" quitar "Ord" $orden; comprobar "quitar '$orden' -> 0" 0 $RC
    comprobar "quedan las dos últimas ($orden)" "$A3 $B1 " "$(lista Ord)"
    "$REAL" -q rm -- Ord
done
ejecutar "$A1 $A2 $A3 $B1" crear "Ord"
ejecutar "$A1 $A2 $A3 $B1" quitar "Ord" 2 2 1; comprobar "quitar con repetidas '2 2 1' -> 0" 0 $RC
comprobar "contenido" "$A3 $B1 " "$(lista Ord)"
ejecutar "$A1 $A2 $A3 $A1" crear "Intercaladas"
ejecutar "$A1 $A2 $A3 $A1" quitar "Intercaladas" 1 4; comprobar "quitar álbum con repetidas e intercaladas (1 4) -> 0" 0 $RC
comprobar "contenido" "$A2 $A3 " "$(lista Intercaladas)"

echo "== Reproducir: casos básicos =="
for caso in "vacía" "ocupada" "ausentes"; do
    for pos in primera última; do
        reiniciar
        case "$caso" in
            vacía) ;;
            ocupada) cola_con $B1 $B2 $B3 ;;
            ausentes) cola_con $B1 $B2 ;;
        esac
        if [ "$caso" = "ausentes" ]; then
            # canciones ausentes antes de la elegida: inexistentes en medio no caben en la cola,
            # así que la lista es la misma de 4 pero se pide la última para comprobar el desplazamiento
            archivos="$A1 $A2 $A3 $B3"
        else archivos="$A1 $A2 $A3"; fi
        n=$(wc -w <<<"$archivos")
        [ "$pos" = primera ] && idx=0 || idx=$((n - 1))
        ejecutar "$archivos" reproducir "$idx"
        comprobar "reproducir $pos, cola $caso -> 0" 0 $RC
        comprobar "  la cola es solo lo pedido" "$archivos " "$(cola)"
        esp=$(tr ' ' '\n' <<<"$archivos" | sed -n "$((idx + 1))p")
        comprobar "  suena la elegida" "$esp" "$("$REAL" -f %file% current)"
        comprobar "  estado play" playing "$("$REAL" status '%state%')"
    done
done
reiniciar
ejecutar "$A1 $A2" reproducir 2; comprobar "índice fuera de rango -> 2" 2 $RC
ejecutar - reproducir 0; comprobar "sin archivos -> 2" 2 $RC
comprobar "cola sin tocar" "" "$(cola)"
reiniciar; cola_con $B1 $B2
ejecutar "$A1 $A2" reproducir 5; comprobar "fuera de rango con cola ocupada -> 2" 2 $RC
comprobar "cola sin tocar" "$B1 $B2 " "$(cola)"
reiniciar; cola_con $B1 $B2; "$REAL" -q play 1
ejecutar "$A1 Falta/no.flac $A2" reproducir 0; comprobar "archivo inexistente en medio -> 17" 17 $RC
comprobar "la cola quedó como estaba" "$B1 $B2 " "$(cola)"
comprobar "sigue sonando lo anterior" "$B1" "$("$REAL" -f %file% current)"
reiniciar
ejecutar "Falta/no.flac $A1" reproducir 1; comprobar "inexistente al principio, cola vacía -> 17" 17 $RC
comprobar "cola vacía" "" "$(cola)"
echo "-- orden aleatorio --"
reiniciar; cola_con $B1 $B2; "$REAL" -q random on
ejecutar "$A1 $A2 $A3" reproducir 1; comprobar "aleatorio activo -> 0" 0 $RC
comprobar "suena la elegida" "$A2" "$("$REAL" -f %file% current)"
"$REAL" -q random off

echo "== Reproducir: otro cliente interviene (cola vacía y ocupada) =="
interferir() {
    # $1 etiqueta, $2 cola previa (vacía|ocupada), $3 momento, $4 orden, $5 acción, $6 esperado
    local etiqueta="$1" previa="$2" cuando="$3" sub="$4" accion="$5" esp="$6"
    reiniciar
    [ "$previa" = ocupada ] && cola_con $B1 $B2 $B3
    local antes_ids; antes_ids=$(ids)
    local cmd
    case "$accion" in
        anade) cmd="$REAL add $B3" ;;
        mueve) cmd="$REAL move 1 2" ;;
    esac
    export HOOK_SUB="$sub" HOOK_WHEN="$cuando" HOOK_CMD="$cmd"
    ejecutar "$A1 $A2" reproducir 0
    unset HOOK_SUB HOOK_WHEN HOOK_CMD
    comprobar "$etiqueta: código" "$esp" $RC
    # Ninguna canción de la cola anterior se perdió
    local despues; despues=$(ids)
    local perdidas=0 id
    for id in $antes_ids; do case " $despues " in *" $id "*) ;; *) perdidas=$((perdidas + 1)) ;; esac; done
    comprobar "$etiqueta: canciones de la cola anterior perdidas" 0 $perdidas
}
for previa in vacía ocupada; do
    p=${previa/vacía/vacia}
    interferir "$previa, añade antes de add" "$p" before add anade 18
    interferir "$previa, añade después de add" "$p" after add anade 18
    # Con la cola vacía no hay nada que borrar tras play: 0 es lo correcto
    esperado_play=16
    [ "$p" = vacia ] && esperado_play=0
    interferir "$previa, añade después de play" "$p" after play anade "$esperado_play"
    if [ "$p" = ocupada ]; then
        interferir "$previa, mueve antes de add" "$p" before add mueve 18
        interferir "$previa, mueve después de add" "$p" after add mueve 18
        interferir "$previa, mueve después de play" "$p" after play mueve 16
    fi
done
echo "-- fallo a medias --"
reiniciar; cola_con $B1 $B2
ejecutar "$A1 Falta/no.flac $A2" reproducir 0; comprobar "fallo a medias sin otro cliente -> 17" 17 $RC
comprobar "  cola como estaba" "$B1 $B2 " "$(cola)"
reiniciar; cola_con $B1 $B2
export HOOK_SUB=add HOOK_WHEN=after HOOK_CMD="$REAL add $B3"
ejecutar "$A1 Falta/no.flac $A2" reproducir 0; unset HOOK_SUB HOOK_WHEN HOOK_CMD
comprobar "fallo a medias con otro cliente -> 18" 18 $RC
for f in $B1 $B2; do case " $(cola)" in *" $f "*) ;; *) comprobar "  se perdió $f" no sí ;; esac; done
echo "-- play falla --"
reiniciar; cola_con $B1 $B2
export FAIL_SUB=play
ejecutar "$A1 $A2" reproducir 0; unset FAIL_SUB
comprobar "play falla, sin otro cliente -> 17" 17 $RC
comprobar "  cola como estaba" "$B1 $B2 " "$(cola)"
reiniciar; cola_con $B1 $B2
export FAIL_SUB=play HOOK_SUB=play HOOK_WHEN=before HOOK_CMD="$REAL add $B3"
ejecutar "$A1 $A2" reproducir 0; unset FAIL_SUB HOOK_SUB HOOK_WHEN HOOK_CMD
comprobar "play falla y otro cliente añadió -> 18" 18 $RC
comprobar "  nada se perdió" "$B1 $B2 $A1 $A2 $B3 " "$(cola)"
echo "-- borrado de la cola vieja falla --"
reiniciar; cola_con $B1 $B2
export FAIL_SUB=del
ejecutar "$A1 $A2" reproducir 0; unset FAIL_SUB
comprobar "del falla -> 16" 16 $RC
comprobar "  lo nuevo suena y la vieja sigue" "$B1 $B2 $A1 $A2 " "$(cola)"

echo "== Listas existentes con nombre no válido para crear (creadas por otro cliente) =="
largo=$(printf 'L%.0s' $(seq 70))
for raro in " Esp" "$largo"; do
    etq="[${raro:0:6}…${#raro}]"
    reiniciar
    guardar() { printf 'Alfa/01.flac\nAlfa/02.flac\n' > "$TMP/mpd/pl/$raro.m3u"; }
    guardar; ejecutar "$A3" anadir "$raro"; comprobar "anadir a lista existente $etq -> 0" 0 $RC
    comprobar "  contenido $etq" "$A1 $A2 $A3 " "$(lista "$raro")"
    rm -f "$TMP/mpd/pl/$raro.m3u"; guardar
    ejecutar "$A1 $A2" renombrar "$raro" "Nuevo"; comprobar "renombrar existente $etq -> 0" 0 $RC
    comprobar "  nombre nuevo $etq" "$A1 $A2 " "$(lista Nuevo)"
    "$REAL" -q rm -- Nuevo; guardar
    ejecutar "$A1 $A2" quitar "$raro" 1; comprobar "quitar de existente $etq -> 0" 0 $RC
    comprobar "  contenido $etq" "$A2 " "$(lista "$raro")"
    rm -f "$TMP/mpd/pl/$raro.m3u"; guardar
    ejecutar "$A1 $A2" borrar "$raro"; comprobar "borrar existente $etq -> 0" 0 $RC
    comprobar "  ya no está $etq" "" "$(nombres)"
done

echo "== Otro cliente reordena la cola (misma longitud) justo antes de del =="
# Camino del paso 5 (borrar la cola vieja): el resultado se comprueba y se avisa (16), nunca 0
reiniciar; cola_con $B1 $B2 $B3
export HOOK_SUB=del HOOK_WHEN=before HOOK_CMD="$REAL move 1 4"
ejecutar "$A1 $A2" reproducir 0; unset HOOK_SUB HOOK_WHEN HOOK_CMD
comprobar "reordena antes de del (paso 5) -> 16" 16 $RC
# Camino de deshacer tras fallar add: nunca 0 ni 17
reiniciar; cola_con $B1 $B2 $B3
export HOOK_SUB=del HOOK_WHEN=before HOOK_CMD="$REAL move 1 4"
ejecutar "$A1 Falta/no.flac $A2" reproducir 0; unset HOOK_SUB HOOK_WHEN HOOK_CMD
comprobar "reordena antes de del (deshacer tras add fallido) -> 18" 18 $RC
# Camino de deshacer tras fallar play
reiniciar; cola_con $B1 $B2 $B3
export FAIL_SUB=play HOOK_SUB=del HOOK_WHEN=before HOOK_CMD="$REAL move 1 4"
ejecutar "$A1 $A2" reproducir 0; unset FAIL_SUB HOOK_SUB HOOK_WHEN HOOK_CMD
comprobar "reordena antes de del (deshacer tras play fallido) -> 18" 18 $RC

echo "== MPD parado =="
reiniciar
kill "$(cat "$TMP/mpd.pid")"; sleep 1
for orden in "reproducir 0" "crear X" "anadir X"; do
    # shellcheck disable=SC2086  # orden y argumento van separados
    ejecutar "$A1" $orden; comprobar "MPD parado antes: $orden -> 3" 3 $RC
done
ejecutar "$A1" renombrar X Y; comprobar "MPD parado antes: renombrar -> 3" 3 $RC
ejecutar "$A1" borrar X; comprobar "MPD parado antes: borrar -> 3" 3 $RC
ejecutar "$A1" quitar X 1; comprobar "MPD parado antes: quitar -> 3" 3 $RC
arrancar_mpd; reiniciar
echo "-- durante la orden --"
cola_con $B1
pid_mpd=$(cat "$TMP/mpd.pid")
export HOOK_SUB=add HOOK_WHEN=after HOOK_CMD="kill $pid_mpd"
ejecutar "$A1 $A2" reproducir 0; unset HOOK_SUB HOOK_WHEN HOOK_CMD
echo "   reproducir con MPD parado tras add -> $RC (esperado 18: no se puede comprobar la cola)"
comprobar "reproducir, MPD cae tras add -> 18" 18 $RC
sleep 1; arrancar_mpd; reiniciar
ejecutar "$A1" crear "Z"
pid_mpd=$(cat "$TMP/mpd.pid")
export HOOK_SUB=addplaylist HOOK_WHEN=after HOOK_CMD="kill $pid_mpd"
ejecutar "$A1" anadir "Z"; unset HOOK_SUB HOOK_WHEN HOOK_CMD
comprobar "añadir, MPD cae tras addplaylist -> 15" 15 $RC
sleep 1; arrancar_mpd; reiniciar

reiniciar
resumen
