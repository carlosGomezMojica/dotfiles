#!/usr/bin/env bash
# Pruebas de MpdView con eventos reales (TestEvent de QtTest) en una instancia aislada de
# Quickshell (pruebas/qs-eventos, con un Levels simulado: aquí sí se puede girar la rueda en
# `playing`) y el MPD aislado; más NowPlaying suelto (pruebas/qs-nowplaying). Todo en una carpeta
# temporal propia; nunca toca el MPD del usuario (6600) ni el Quickshell en vivo.
# Uso: pruebas_eventos.sh   (FUENTE=<carpeta> prueba una copia de trabajo)
# Si casi todo falla y ninguna tecla hace efecto, la ventana de prueba no tenía el foco: repetir.
AQUI_SCRIPT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=pruebas/comun.sh
source "$AQUI_SCRIPT/pruebas/comun.sh"
AQUI=$AQUI_SCRIPT/pruebas
preparar

# El intermediario de mpc va delante en el PATH de Quickshell; se gobierna con $SHIM_CTL
export SHIM_CTL="$TMP/shim.ctl" MPC_REAL=$REAL
PATH="$AQUI/shim:$PATH" lanzar_qs qs-eventos CenteredText.qml CoverArt.qml CoverFlow.qml IpodList.qml \
    IpodWheel.qml Mpd.qml MpdView.qml Theme.qml TimeBar.qml
LOG=$TMP/qs-eventos.log

i() { qs -p "$TMP/qs-eventos" ipc call t "$@"; }
campo() { i ev "find(view,o=>o.maximumLength===60).activeFocus"; }
# avisos no vacíos desde la última llamada, uno por línea
avisos() { i log | python3 -c 'import sys,json; print("|".join(x for x in json.load(sys.stdin) if x))'; }
lista() { "$REAL" -f %file% playlist -- "$1" 2>/dev/null | tr '\n' ' '; }
nombres() { "$REAL" lsplaylists | sort | tr '\n' '|'; }
errores() { grep -c 'TypeError\|ReferenceError' "$LOG"; }
pausa() { sleep "$(python3 -c "print(max(${1:-0.45}, 0.5))")"; }
tipo() { i ev view.type | tr -d '"'; }
shim_ctl() { printf '%s\n' "$@" >"$SHIM_CTL"; }
shim_limpiar() { rm -f "$SHIM_CTL"; }
# Vuelve al menú con Esc (MENU) sin reiniciar la vista
al_menu() { local n; for n in 1 2 3 4 5 6; do [ "$(tipo)" = menu ] && return; i rk esc >/dev/null; pausa .3; done; }
# Menú -> Cover Flow (Alfa, 3 canciones) -> canciones
ir_canciones() { al_menu; i rk up >/dev/null; pausa .2; i rk enter >/dev/null; pausa .3; i rk right >/dev/null; pausa .3; i rk right >/dev/null; pausa .3; i rk enter >/dev/null; pausa .5; }
ir_listas() { al_menu; i rk down >/dev/null; pausa .3; i rk enter >/dev/null; pausa .8; }

# Las teclas de TestEvent van a la ventana enfocada: sin foco no hay nada que probar
for _ in $(seq 1 40); do [ "$(i activa)" = true ] && break; sleep 0.5; done
if [ "$(i activa)" != true ]; then echo "ABORTA: la ventana de prueba no tiene el foco del compositor (repetir sin tocar el teclado)"; exit 98; fi
i act false >/dev/null; i act true >/dev/null; pausa .6; avisos >/dev/null
comprobar "abre en el menú" "menu sel=0" "$(i stack)"

echo "== Crear una lista (teclado real) =="
ir_canciones
comprobar "canciones del álbum" "menu>albums>tracks sel=0" "$(i stack)"
i rk a >/dev/null; pausa; i rk enter >/dev/null; pausa .6
comprobar "pantalla de nombre" "name" "$(i ev view.type | tr -d '"')"
comprobar "el campo tiene el foco" "true" "$(campo)"
i rc 'Árbol' >/dev/null
comprobar "texto escrito con tilde" "Árbol" "$(i ev view.nameText | tr -d '"')"
i rk enter >/dev/null; pausa 1.5
comprobar "tras guardar, vuelve a las canciones" "menu>albums>tracks sel=0" "$(i stack)"
comprobar "la lista existe" "Árbol|" "$(nombres)"
comprobar "un solo aviso, de éxito" "Lista «Árbol» creada" "$(avisos)"
comprobar "el campo ya no tiene el foco" "false" "$(campo)"

pruebas_teclado() {   # $1 etiqueta
    local t0
    t0=$(i ev view.nameText)
    i rk a >/dev/null; pausa
    comprobar "$1: A abre addTo" "addTo" "$(i ev view.type | tr -d '"')"
    i rk esc >/dev/null; pausa
    i rk p >/dev/null; pausa
    comprobar "$1: P sin música no cambia de pantalla" "tracks" "$(i ev view.type | tr -d '"')"
    i rk space >/dev/null; pausa
    comprobar "$1: el texto del campo no cambió" "$t0" "$(i ev view.nameText)"
    comprobar "$1: sin foco en el campo" "false" "$(campo)"
    i rk down >/dev/null; pausa .2
    comprobar "$1: flecha abajo mueve la selección" "1" "$(i ev view.cur.selected)"
    i rk up >/dev/null; pausa .2
    comprobar "$1: sin avisos nuevos" "" "$(avisos)"
}
echo "== Teclado tras crear =="
pruebas_teclado "tras crear"
comprobar "sin errores de QML" "0" "$(errores)"

echo "== Renombrar =="
ir_listas
comprobar "pantalla de listas" "menu>playlists sel=0" "$(i stack)"
i rk a >/dev/null; pausa .8; i rk enter >/dev/null; pausa .6
comprobar "pantalla de nombre (renombrar)" "name" "$(tipo)"
i rc '2' >/dev/null
comprobar "texto de partida más lo escrito" "Árbol2" "$(i ev view.nameText | tr -d '"')"
i rk enter >/dev/null; pausa 1.5
comprobar "de vuelta en listas" "menu>playlists sel=0" "$(i stack)"
comprobar "renombrada" "Árbol2|" "$(nombres)"
comprobar "un solo aviso, de éxito" "Lista renombrada a «Árbol2»" "$(avisos)"
comprobar "el campo ya no tiene el foco" "false" "$(campo)"
echo "== Teclado tras renombrar =="
ir_canciones
comprobar "canciones" "menu>albums>tracks sel=0" "$(i stack)"
pruebas_teclado "tras renombrar"

echo "== Cancelar con Esc =="
ir_canciones
i rk a >/dev/null; pausa; i rk enter >/dev/null; pausa .6
comprobar "en name" "name" "$(tipo)"
i rc 'xyz' >/dev/null; i rk esc >/dev/null; pausa .5
comprobar "Esc vuelve a addTo" "addTo" "$(i ev view.type | tr -d '"')"
comprobar "Esc: sin foco en el campo" "false" "$(campo)"
comprobar "Esc no creó nada" "Árbol2|" "$(nombres)"
comprobar "Esc: sin avisos" "" "$(avisos)"
pruebas_teclado "tras Esc"

echo "== MENU con la rueda desde name =="
ir_canciones
i rk a >/dev/null; pausa; i rk enter >/dev/null; pausa .6
i tap 85 25 1 >/dev/null; pausa .5
comprobar "MENU vuelve a addTo" "addTo" "$(i ev view.type | tr -d '"')"
comprobar "MENU: sin foco en el campo" "false" "$(campo)"
pruebas_teclado "tras MENU"

echo "== Cerrar el panel estando en name y reabrir =="
ir_canciones
i rk a >/dev/null; pausa; i rk enter >/dev/null; pausa .6
comprobar "en name" "name" "$(tipo)"
i act false >/dev/null; pausa .4; i act true >/dev/null; pausa .6
comprobar "reabierto en el menú" "menu sel=0" "$(i stack)"
comprobar "reabierto: sin foco en el campo" "false" "$(campo)"
ir_canciones; avisos >/dev/null
pruebas_teclado "tras cerrar y reabrir"
i rk enter >/dev/null; pausa 1.2   # Enter en canciones reproduce: nunca debe llamar a submitName
comprobar "sin errores de QML" "0" "$(errores)"

echo "== Nombre repetido =="
"$REAL" -q stop; "$REAL" -q clear
i act false >/dev/null; i act true >/dev/null; pausa .6
ir_canciones; avisos >/dev/null
i rk a >/dev/null; pausa; i rk enter >/dev/null; pausa .6
i rc 'Árbol2' >/dev/null; i rk enter >/dev/null; pausa 1.2
comprobar "el error se ve" "Ya existe una lista con ese nombre [E]" "$(avisos)"
comprobar "sigue en name" "name" "$(tipo)"
comprobar "el texto se conserva" "Árbol2" "$(i ev view.nameText | tr -d '"')"
comprobar "el campo conserva el foco" "true" "$(campo)"
sleep 3.5; avisos >/dev/null   # el error caduca a los 3 s; un error pendiente taparía el aviso de éxito
i rk back >/dev/null
i rc '3' >/dev/null; pausa .5
i rk enter >/dev/null; pausa 1.5
comprobar "al corregirlo se guarda" "Árbol2|Árbol3|" "$(nombres)"
comprobar "vuelve a las canciones" "tracks" "$(tipo)"
comprobar "un solo aviso, de éxito" "Lista «Árbol3» creada" "$(avisos)"

echo "== Añadir desde playing =="
"$REAL" -q add Alfa/02.flac; "$REAL" -q play; pausa 1
i act false >/dev/null; i act true >/dev/null; pausa .6
comprobar "abre en playing" "menu>playing sel=0" "$(i stack)"
i rk a >/dev/null; pausa; i rk down >/dev/null; pausa .2; i rk enter >/dev/null; pausa 1.5
comprobar "vuelve a playing" "menu>playing sel=0" "$(i stack)"
comprobar "la canción actual está en la lista" "Alfa/01.flac Alfa/02.flac " "$(lista Árbol2)"
comprobar "aviso de éxito" "Añadido a «Árbol2»" "$(avisos)"

echo "== Rueda en playing (Levels simulado) =="
t0=$(i ev Levels.total)
i turn 60 >/dev/null; t1=$(i ev Levels.total)
comprobar "girar la rueda 60° cambia el volumen" "si" "$([ "$t0" != "$t1" ] && echo si || echo no)"
i wh 120 >/dev/null; t2=$(i ev Levels.total)
comprobar "la rueda del ratón también" "si" "$([ "$t1" != "$t2" ] && echo si || echo no)"

echo "== Quitar canción, quitar álbum y borrar =="
"$REAL" -q stop; "$REAL" -q clear
printf 'Alfa/01.flac\nAlfa/02.flac\nAlfa/03.flac\nBeta/01.flac\n' | "$REAL" addplaylist -- Mezcla
i ev 'Mpd.reloadPlaylists()' >/dev/null; pausa 1
i act false >/dev/null; i act true >/dev/null; pausa .6
i rk down >/dev/null; pausa .3; i rk enter >/dev/null; pausa .8
# listas: Árbol2, Árbol3, Mezcla
i rk down >/dev/null; pausa .2; i rk down >/dev/null; pausa .2
comprobar "Mezcla seleccionada" "Mezcla" "$(i ev 'view.cur.selName' | tr -d '"')"
i rk enter >/dev/null; pausa 1
comprobar "dentro de Mezcla" "menu>playlists>playlist sel=0" "$(i stack)"
i rk down >/dev/null; pausa .2   # Alfa/02
i rk a >/dev/null; pausa .8
comprobar "acciones de la lista" '["Quitar canción","Quitar álbum (3)"]' "$(i ev 'view.rows.map(r=>r.text)')"
i rk enter >/dev/null; pausa 1.5
comprobar "quitar canción" "Alfa/01.flac Alfa/03.flac Beta/01.flac " "$(lista Mezcla)"
i rk a >/dev/null; pausa .8
comprobar "ahora Quitar álbum (2)" '["Quitar canción","Quitar álbum (2)"]' "$(i ev 'view.rows.map(r=>r.text)')"
i rk down >/dev/null; pausa .2; i rk enter >/dev/null; pausa 1.5
comprobar "quitar álbum" "Beta/01.flac " "$(lista Mezcla)"
i rk esc >/dev/null; pausa .5
i rk down >/dev/null; pausa .2; i rk down >/dev/null; pausa .2
i rk a >/dev/null; pausa .9
comprobar "las acciones de listas no están atenuadas al estar listas" "false|false" "$(i ev 'view.rows.map(r=>r.dim).join("|")' | tr -d '"')"
i rk down >/dev/null; pausa .2; i rk enter >/dev/null; pausa .6
comprobar "confirmar borrado" "menu>playlists>actions>confirm sel=0" "$(i stack)"
i rk down >/dev/null; pausa .2; i rk enter >/dev/null; pausa 1.5
comprobar "borrada" "Árbol2|Árbol3|" "$(nombres)"
comprobar "de vuelta en listas" "menu>playlists" "$(i stack | cut -d' ' -f1)"


echo "== Actions abierta antes de la lectura, P y volver con MENU =="
"$REAL" -q stop; "$REAL" -q clear
"$REAL" lsplaylists | while IFS= read -r n; do "$REAL" -q rm -- "$n"; done
printf 'Alfa/01.flac\nBeta/01.flac\n' | "$REAL" addplaylist -- Lenta1
printf 'Alfa/03.flac\n' | "$REAL" addplaylist -- Otra
"$REAL" -q add Alfa/02.flac; "$REAL" -q play
i ev 'Mpd.reloadPlaylists()' >/dev/null; pausa 1
i act false >/dev/null; i act true >/dev/null; pausa .6
ir_listas
comprobar "listas Lenta1 y Otra" '["Lenta1","Otra"]' "$(i ev 'Mpd.playlists')"
shim_ctl "RETRASO_SUB=playlist" "RETRASO=3"
i rk a >/dev/null; pausa .5
comprobar "actions abierta sin contenido capturado" "null" "$(i ev 'view.cur.expected')"
i rk p >/dev/null; pausa .5
comprobar "P abre playing encima" "menu>playlists>actions>playing sel=0" "$(i stack)"
sleep 4; shim_limpiar
i rk esc >/dev/null; pausa .8
comprobar "MENU vuelve a actions" "menu>playlists>actions sel=0" "$(i stack)"
comprobar "el contenido se capturó al volver" '["Alfa/01.flac","Beta/01.flac"]' "$(i ev 'view.cur.expected')"
comprobar "filas utilizables" "false|false" "$(i ev 'view.rows.map(r=>r.dim).join("|")' | tr -d '"')"
i rk down >/dev/null; pausa .3; i rk enter >/dev/null; pausa .6; i rk down >/dev/null; pausa .3; i rk enter >/dev/null; pausa 1.5
comprobar "se puede borrar" "Otra|" "$(nombres)"
comprobar "vuelve a listas" "menu>playlists" "$(i stack | cut -d' ' -f1)"
avisos >/dev/null

echo "== La lista desaparece mientras playing está encima =="
printf 'Alfa/01.flac\nBeta/01.flac\n' | "$REAL" addplaylist -- Efimera
i ev 'Mpd.reloadPlaylists()' >/dev/null; pausa 1
"$REAL" -q stop; "$REAL" -q clear
i act false >/dev/null; i act true >/dev/null; pausa .6
ir_listas
comprobar "Efimera seleccionada" "Efimera" "$(i ev 'view.cur.selName' | tr -d '"')"
i rk enter >/dev/null; pausa 1
comprobar "dentro de la lista" "menu>playlists>playlist sel=0" "$(i stack)"
i rk enter >/dev/null; pausa 1.5
comprobar "playing encima" "menu>playlists>playlist>playing sel=0" "$(i stack)"
"$REAL" -q rm -- Efimera; sleep 2
comprobar "con playing encima no se expulsa" "menu>playlists>playlist>playing sel=0" "$(i stack)"
i rk esc >/dev/null; pausa 1
comprobar "al recuperar la entrada vuelve a listas" "menu>playlists" "$(i stack | cut -d' ' -f1)"
comprobar "sin avisos de error" "" "$(avisos)"
"$REAL" -q stop; "$REAL" -q clear

# --- Ronda 2 del diff: destino de addTo por nombre, conflicto 12, playIndex y lectura fallida ---
borrar_listas() { "$REAL" lsplaylists | while IFS= read -r n; do "$REAL" -q rm -- "$n"; done; }
# Crea una lista con los archivos dados (uno por argumento)
crear_lista() { local n=$1; shift; printf '%s\n' "$@" | "$REAL" addplaylist -- "$n"; }
# Mueve la selección de la pantalla de listas hasta la lista indicada
sel_lista() {
    local k m
    m=$(i ev "Mpd.playlists.indexOf(\"$1\")")
    for k in 1 2 3 4 5 6 7 8; do i rk up >/dev/null; pausa .15; done
    for ((k = 0; k < m; k++)); do i rk down >/dev/null; pausa .15; done
}
recargar_vista() { i ev 'Mpd.reloadPlaylists()' >/dev/null; pausa 1; i act false >/dev/null; i act true >/dev/null; pausa .6; }

echo "== addTo conserva el destino por nombre =="
"$REAL" -q stop; "$REAL" -q clear; borrar_listas
crear_lista Mb Beta/01.flac; crear_lista Mc Beta/02.flac; crear_lista Otra Beta/03.flac
recargar_vista
ir_canciones; avisos >/dev/null
i rk a >/dev/null; pausa .5
i rk down >/dev/null; pausa .2; i rk down >/dev/null; pausa .3
comprobar "elegida Mc" '"Mc"' "$(i ev 'view.cur.selName')"
crear_lista Ma Beta/01.flac; pausa 1.2   # otra lista que va antes en el orden
comprobar "tras crear otra, la selección sigue en Mc" '"Mc"' "$(i ev 'Mpd.playlists[view.cur.selected - 1]')"
i rk enter >/dev/null; pausa 1.5
comprobar "se añade a la elegida" "Beta/02.flac Alfa/01.flac " "$(lista Mc)"
comprobar "Mb sin cambios" "Beta/01.flac " "$(lista Mb)"
comprobar "Ma sin cambios" "Beta/01.flac " "$(lista Ma)"
avisos >/dev/null
# El destino se borra por fuera: no se añade a ninguna
ir_canciones; avisos >/dev/null
i rk a >/dev/null; pausa .5
i rk down >/dev/null; pausa .2; i rk down >/dev/null; pausa .2; i rk down >/dev/null; pausa .3
comprobar "elegida Mc (otra vez)" '"Mc"' "$(i ev 'view.cur.selName')"
"$REAL" -q rm -- Mc; pausa 1.5
comprobar "al desaparecer vuelve a «Nueva lista…»" "0" "$(i ev 'view.cur.selected')"
comprobar "y lo avisa" "La lista ya no existe [E]" "$(avisos)"
i rk enter >/dev/null; pausa .8
comprobar "Enter abre «Nueva lista» y no añade a otra" "name" "$(tipo)"
comprobar "Ma sin cambios (2)" "Beta/01.flac " "$(lista Ma)"
comprobar "Mb sin cambios (2)" "Beta/01.flac " "$(lista Mb)"
comprobar "Otra sin cambios" "Beta/03.flac " "$(lista Otra)"
i rk esc >/dev/null; pausa .4; al_menu; avisos >/dev/null

echo "== Conflicto 12: confirm =="
borrar_listas
crear_lista Cx Alfa/01.flac Alfa/02.flac; crear_lista Cy Beta/01.flac
recargar_vista
ir_listas; sel_lista Cx
i rk a >/dev/null; pausa 1
comprobar "acciones de Cx listas" "false|false" "$(i ev 'view.rows.map(r=>r.dim).join("|")' | tr -d '"')"
i rk down >/dev/null; pausa .3; i rk enter >/dev/null; pausa .7
comprobar "confirmar borrado" "menu>playlists>actions>confirm sel=0" "$(i stack)"
crear_lista Cx Alfa/03.flac; pausa 1.2   # la lista cambia por fuera
avisos >/dev/null
i rk down >/dev/null; pausa .3; i rk enter >/dev/null; pausa 1.5
comprobar "conflicto: vuelve a la pantalla de listas" "menu>playlists" "$(i stack | cut -d' ' -f1)"
comprobar "la lista sigue existiendo" "Cx|Cy|" "$(nombres)"
comprobar "aviso del conflicto" "La lista cambió; vuelve a intentarlo [E]" "$(avisos)"
sleep 3.2; avisos >/dev/null
i rk a >/dev/null; pausa 1
comprobar "segundo intento: acciones sobre el contenido actual" '["Alfa/01.flac","Alfa/02.flac","Alfa/03.flac"]' "$(i ev 'view.cur.expected')"
i rk down >/dev/null; pausa .3; i rk enter >/dev/null; pausa .7
i rk down >/dev/null; pausa .3; i rk enter >/dev/null; pausa 1.5
comprobar "el segundo intento borra" "Cy|" "$(nombres)"

echo "== Conflicto 12: quitar canción =="
borrar_listas
crear_lista Cz Alfa/01.flac Alfa/02.flac Beta/01.flac
recargar_vista
ir_listas; sel_lista Cz
i rk enter >/dev/null; pausa 1
comprobar "dentro de Cz" "menu>playlists>playlist sel=0" "$(i stack)"
i rk down >/dev/null; pausa .3   # Alfa/02
i rk a >/dev/null; pausa .8
comprobar "acciones de la canción" '["Quitar canción","Quitar álbum (2)"]' "$(i ev 'view.rows.map(r=>r.text)')"
crear_lista Cz Beta/02.flac; pausa 1.2
avisos >/dev/null
i rk enter >/dev/null; pausa 1.5
comprobar "conflicto: vuelve a la lista" "menu>playlists>playlist" "$(i stack | cut -d' ' -f1)"
comprobar "no se quitó nada" "Alfa/01.flac Alfa/02.flac Beta/01.flac Beta/02.flac " "$(lista Cz)"
comprobar "aviso del conflicto" "La lista cambió; vuelve a intentarlo [E]" "$(avisos)"
sleep 3.2; avisos >/dev/null
i rk a >/dev/null; pausa 1
comprobar "acciones con el contenido actual" '["Alfa/01.flac","Alfa/02.flac","Beta/01.flac","Beta/02.flac"]' "$(i ev 'view.cur.expected')"
i rk enter >/dev/null; pausa 1.5
comprobar "el segundo intento quita" "Alfa/01.flac Beta/01.flac Beta/02.flac " "$(lista Cz)"
comprobar "vuelve a la lista" "menu>playlists>playlist" "$(i stack | cut -d' ' -f1)"

echo "== Conflicto 12: renombrar =="
borrar_listas
crear_lista Cw Alfa/01.flac
recargar_vista
ir_listas; sel_lista Cw
i rk a >/dev/null; pausa .8; i rk enter >/dev/null; pausa .6
comprobar "pantalla de nombre" "name" "$(tipo)"
i rc '2' >/dev/null
comprobar "texto" "Cw2" "$(i ev view.nameText | tr -d '"')"
crear_lista Cw Alfa/02.flac; pausa 1.2
avisos >/dev/null
shim_ctl "RETRASO_SUB=playlist" "RETRASO=3"   # la nueva lectura tarda: Enter debe avisar, no lanzar
i rk enter >/dev/null; sleep 4
comprobar "conflicto: se queda en el nombre" "name" "$(tipo)"
comprobar "el texto se conserva" "Cw2" "$(i ev view.nameText | tr -d '"')"
comprobar "aviso del conflicto" "La lista cambió; vuelve a intentarlo [E]" "$(avisos)"
comprobar "el contenido esperado se descarta mientras no llega la lectura" "null" "$(i ev 'view.cur.expected')"
comprobar "la entrada de debajo tampoco lo conserva" "null" "$(i ev 'view.stack[view.stack.length - 2].expected')"
i rk enter >/dev/null; pausa .5
comprobar "Enter sin lectura avisa" "La lista aún se está leyendo [E]" "$(avisos)"
comprobar "y no renombra" "Cw|" "$(nombres)"
for _ in $(seq 1 30); do [ "$(i ev 'view.cur.expected')" != null ] && break; sleep 0.5; done   # la lectura tarda 3 s por lectura pendiente
shim_limpiar
comprobar "llega la lectura: el contenido esperado se actualiza" '["Alfa/01.flac","Alfa/02.flac"]' "$(i ev 'view.cur.expected')"
comprobar "también en la entrada de debajo" '["Alfa/01.flac","Alfa/02.flac"]' "$(i ev 'view.stack[view.stack.length - 2].expected')"
sleep 3.2; avisos >/dev/null
i rk enter >/dev/null; pausa 1.5
comprobar "el segundo intento renombra" "Cw2|" "$(nombres)"
comprobar "vuelve a listas" "menu>playlists" "$(i stack | cut -d' ' -f1)"

echo "== Conflicto 12: renombrar con la relectura fallida =="
borrar_listas
crear_lista Cv Alfa/01.flac
recargar_vista
ir_listas; sel_lista Cv
i rk a >/dev/null; pausa .8; i rk enter >/dev/null; pausa .6
i rc '2' >/dev/null
crear_lista Cv Alfa/02.flac; pausa 1.2
avisos >/dev/null
# La orden del script lee la lista bien (da 12) y, justo después, las lecturas siguientes fallan
shim_ctl "HOOK_SUB=playlist" "HOOK_WHEN=after" "HOOK_FLAG=$TMP/hook.flag" "HOOK_CMD='echo FAIL_SUB=playlist > \"\$SHIM_CTL\"'"
i rk enter >/dev/null; pausa 2
comprobar "conflicto: se queda en el nombre" "name" "$(tipo)"
comprobar "la relectura falló" '"error"' "$(i ev 'Mpd.playlist.state')"
sleep 3.2; avisos >/dev/null
i rk enter >/dev/null; pausa .6
comprobar "Enter avisa del fallo, no de que se está leyendo" "No se pudo leer la lista [E]" "$(avisos)"
comprobar "y no renombra" "Cv|" "$(nombres)"
shim_limpiar; sleep 3.2; avisos >/dev/null
i rk enter >/dev/null; pausa 1.5   # relee la lista
comprobar "el reintento relee y el contenido esperado llega" '["Alfa/01.flac","Alfa/02.flac"]' "$(i ev 'view.cur.expected')"
sleep 3.2; avisos >/dev/null
i rk enter >/dev/null; pausa 1.5
comprobar "después renombra" "Cv2|" "$(nombres)"

echo "== Conflicto 12: renombrar con lectura retrasada y la biblioteca recargada en medio =="
borrar_listas
crear_lista Cu Alfa/01.flac
recargar_vista
ir_listas; sel_lista Cu
i rk a >/dev/null; pausa .8; i rk enter >/dev/null; pausa .6
i rc '2' >/dev/null
crear_lista Cu Alfa/02.flac; pausa 1.2
avisos >/dev/null
# El script lee la lista a tiempo (da 12) y, justo después, las lecturas de la vista tardan 3 s
shim_ctl "HOOK_SUB=playlist" "HOOK_WHEN=after" "HOOK_FLAG=$TMP/hook2.flag" "HOOK_CMD='printf \"RETRASO_SUB=playlist\\nRETRASO=3\\n\" > \"\$SHIM_CTL\"'"
i rk enter >/dev/null; pausa 1.2
comprobar "conflicto: se queda en el nombre" "name" "$(tipo)"
i ev 'Mpd.reloadLibrary()' >/dev/null; pausa 1.2   # republica la lista con lo que hubiera
comprobar "con la lectura nueva en camino, expected sigue en null" "null" "$(i ev 'view.cur.expected')"
comprobar "y la entrada de debajo también" "null" "$(i ev 'view.stack[view.stack.length - 2].expected')"
for _ in $(seq 1 30); do [ "$(i ev 'view.cur.expected')" != null ] && break; sleep 0.5; done
shim_limpiar
comprobar "llega la lectura nueva" '["Alfa/01.flac","Alfa/02.flac"]' "$(i ev 'view.cur.expected')"
sleep 3.2; avisos >/dev/null
i rk enter >/dev/null; pausa 1.5
comprobar "el segundo intento renombra" "Cu2|" "$(nombres)"

echo "== Conflicto 12: quitar canción con lectura retrasada =="
borrar_listas
crear_lista Ct Alfa/01.flac Alfa/02.flac Beta/01.flac
recargar_vista
ir_listas; sel_lista Ct
i rk enter >/dev/null; pausa 1
i rk down >/dev/null; pausa .3   # Alfa/02
i rk a >/dev/null; pausa .8
crear_lista Ct Beta/02.flac; pausa 1.2
avisos >/dev/null
shim_ctl "HOOK_SUB=playlist" "HOOK_WHEN=after" "HOOK_FLAG=$TMP/hook3.flag" "HOOK_CMD='printf \"RETRASO_SUB=playlist\\nRETRASO=3\\n\" > \"\$SHIM_CTL\"'"
i rk enter >/dev/null; pausa 1.2
comprobar "conflicto: vuelve a la lista" "menu>playlists>playlist" "$(i stack | cut -d' ' -f1)"
i rk a >/dev/null; pausa .5
comprobar "A con la lista releyéndose no abre acciones" "playlist" "$(tipo)"
for _ in $(seq 1 30); do [ "$(i ev 'Mpd.playlist.state' | tr -d '"')" = ready ] && break; sleep 0.5; done
shim_limpiar; pausa .5
comprobar "al llegar la lectura la selección se conserva" "1" "$(i ev 'view.cur.selected')"
sleep 3.2; avisos >/dev/null
i rk a >/dev/null; pausa .8
comprobar "ahora abre acciones con el contenido nuevo" '["Alfa/01.flac","Alfa/02.flac","Beta/01.flac","Beta/02.flac"]' "$(i ev 'view.cur.expected')"
i rk enter >/dev/null; pausa 1.5
comprobar "el segundo intento quita" "Alfa/01.flac Beta/01.flac Beta/02.flac " "$(lista Ct)"

echo "== Enter en playlist con otra lista abierta por fuera =="
borrar_listas
"$REAL" -q stop; "$REAL" -q clear
crear_lista Pa Alfa/01.flac Alfa/02.flac; crear_lista Pb Beta/02.flac Beta/03.flac
"$REAL" -q add Alfa/03.flac
recargar_vista
ir_listas; sel_lista Pa
i rk enter >/dev/null; pausa 1
comprobar "dentro de Pa" "menu>playlists>playlist sel=0" "$(i stack)"
i ev 'Mpd.openPlaylist("Pb")' >/dev/null; pausa 1.2
comprobar "Mpd tiene Pb abierta" '"Pb"' "$(i ev 'Mpd.playlist.name')"
i rk enter >/dev/null; pausa 1.5
comprobar "Enter no cambia la cola" "Alfa/03.flac " "$("$REAL" -f %file% playlist | tr '\n' ' ')"
comprobar "la vista sigue en la lista" "playlist" "$(tipo)"
al_menu; i act false >/dev/null; i act true >/dev/null; pausa .6

echo "== Lectura fallida de la lista con actions abierta =="
ir_listas; sel_lista Pa
shim_ctl "FAIL_SUB=playlist"
i rk a >/dev/null; pausa 1.5
comprobar "actions abierta" "menu>playlists>actions" "$(i stack | cut -d' ' -f1)"
comprobar "filas atenuadas con la lista en error" "true|true" "$(i ev 'view.rows.map(r=>r.dim).join("|")' | tr -d '"')"
avisos >/dev/null
i rk enter >/dev/null; pausa 1
comprobar "Enter avisa del fallo" "No se pudo leer la lista [E]" "$(avisos)"
comprobar "sigue en actions" "actions" "$(tipo)"
shim_limpiar; sleep 3.2; avisos >/dev/null
i rk enter >/dev/null; pausa 1.5
comprobar "el reintento relee la lista: filas utilizables" "false|false" "$(i ev 'view.rows.map(r=>r.dim).join("|")' | tr -d '"')"
comprobar "y el contenido esperado llega" '["Alfa/01.flac","Alfa/02.flac"]' "$(i ev 'view.cur.expected')"
i rk enter >/dev/null; pausa .8
comprobar "ahora Renombrar funciona" "name" "$(tipo)"
i rk esc >/dev/null; pausa .4; al_menu
borrar_listas; "$REAL" -q stop; "$REAL" -q clear; avisos >/dev/null
comprobar "sin errores de QML (ronda 2)" "0" "$(errores)"

echo "== Aviso: temporizador con la vista oculta, reabrir, y dos avisos seguidos =="
i act false >/dev/null; pausa .5; avisos >/dev/null
i aviso "Error oculto" true >/dev/null
sleep 5
comprobar "con la vista oculta el aviso espera" "Error oculto" "$(i ev 'Mpd.notice.text' | tr -d '"')"
i act true >/dev/null; sleep 1
comprobar "al reabrir se ve" "Error oculto" "$(i ev 'Mpd.notice.text' | tr -d '"')"
sleep 3
comprobar "se borra a los 3 s de verse" "" "$(i ev 'Mpd.notice.text' | tr -d '"')"
i aviso "Primero" true >/dev/null; sleep 2
i aviso "Segundo" true >/dev/null; sleep 2
comprobar "el segundo reinicia los 3 s (a 4 s del primero sigue)" "Segundo" "$(i ev 'Mpd.notice.text' | tr -d '"')"
sleep 2
comprobar "y se borra 3 s después del segundo" "" "$(i ev 'Mpd.notice.text' | tr -d '"')"

echo "== Clic derecho en playing =="
"$REAL" -q add Alfa/02.flac; "$REAL" -q play; pausa 1
i act false >/dev/null; i act true >/dev/null; pausa .6
comprobar "abre en playing" "menu>playing sel=0" "$(i stack)"
i lclick 78 94 >/dev/null; pausa .4
comprobar "clic izquierdo en la carátula no hace nada" "playing" "$(tipo)"
i rclick 78 94 >/dev/null; pausa .5
comprobar "clic derecho en la carátula añade a una lista" "addTo" "$(tipo)"
i rk esc >/dev/null; pausa .5
i rclick 158 74 >/dev/null; pausa .5
comprobar "clic derecho en el texto añade a una lista" "addTo" "$(tipo)"
i rk esc >/dev/null; pausa .5
e0=$("$REAL" status '%currenttime%')
i lclick 160 171 >/dev/null; pausa .8
e1=$("$REAL" status '%currenttime%')
comprobar "el clic izquierdo en la barra de tiempo sigue saltando" "si" "$([ "$e0" != "$e1" ] && echo si || echo no)"
comprobar "y no abre nada" "playing" "$(tipo)"
"$REAL" -q stop; "$REAL" -q clear

echo "== NowPlaying suelto =="
"$REAL" -q add Alfa/02.flac Alfa/03.flac; "$REAL" -q play; pausa 1
lanzar_qs qs-nowplaying NowPlaying.qml Mpd.qml Media.qml Theme.qml CoverArt.qml PlayerControls.qml
n() { qs -p "$TMP/qs-nowplaying" ipc call t "$@"; }
sleep 2
comprobar "título" "Dos" "$(n ev 'np.title' | tr -d '"')"
comprobar "visible" "true" "$(n ev 'np.visible')"
comprobar "carátula" "si" "$([ "$(n ev 'np.cover' | tr -d '"')" != "" ] && echo si || echo no)"
n shot "$TMP/nowplaying.png" >/dev/null; sleep 1
comprobar "captura guardada" "si" "$([ -s "$TMP/nowplaying.png" ] && echo si || echo no)"
n boton pausa >/dev/null; pausa .8
comprobar "pausa" "paused" "$("$REAL" status '%state%')"
n boton pausa >/dev/null; pausa .8
comprobar "de nuevo reproduce" "playing" "$("$REAL" status '%state%')"
n boton siguiente >/dev/null; pausa 1
comprobar "siguiente" "Alfa/03.flac" "$("$REAL" -f %file% current)"
n boton anterior >/dev/null; pausa 1
comprobar "anterior" "Alfa/02.flac" "$("$REAL" -f %file% current)"
parar_qs qs-nowplaying
"$REAL" -q stop; "$REAL" -q clear

echo "== Registro =="
comprobar "sin TypeError ni ReferenceError" "0" "$(errores)"
comprobar "sin avisos de QML en el registro de la instancia" "0" "$(grep -E 'WARN' "$LOG" | grep -vcE 'textinput|Levels|WARNING|WAYLAND_DISPLAY|QT_QPA_PLATFORM|window masks')"
grep -E 'WARN' "$LOG" | grep -vE 'textinput|Levels|WARNING|WAYLAND_DISPLAY|QT_QPA_PLATFORM|window masks' | sed 's/\x1b\[[0-9;]*m//g' | head -5

resumen
