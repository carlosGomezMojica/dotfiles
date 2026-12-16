#!/usr/bin/env bash
# Batería aislada de ww y actualizar.sh: HOME, estado, PATH y sudo falsos; remoto --bare local
set -uo pipefail
SRC=/home/withclay/dotfiles; W=$(mktemp -d "${TMPDIR:-/tmp}/ww-pruebas.XXXXXX") || exit 2
umask 022
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
ok=0; mal=0
v(){ local d=$1; shift; if "$@" >/dev/null 2>&1; then ok=$((ok+1)); else mal=$((mal+1)); echo "  FALLA: $d"; fi; }
no(){ ! "$@"; }
mkdir -p $W/bin $W/plantilla; cd $W/plantilla || exit 2; git init -q -b main
mkdir -p scripts/.local/bin system theme/.local/bin theme/.config/theme/{palettes,wallpapers/kan} mpd/.config/x
cp $SRC/scripts/.local/bin/ww scripts/.local/bin/; cp $SRC/system/actualizar.sh system/; cp $SRC/.stowrc .
printf 'paqa\n' >packages.txt; printf 'limine-x\npaqb\npaqc-debug\n' >aur.txt; printf 'ign*\n.env\n' >.gitignore
printf '#!/bin/sh\nprintf "theme|%%s|%%s\\n" "$1" "$2" >>"$LOG"\nexit ${THEME_RC:-0}\n' >theme/.local/bin/theme; chmod +x theme/.local/bin/theme
echo kan >theme/.config/theme/current; echo kan/b.jpg >theme/.config/theme/wallpaper; echo Mono >theme/.config/theme/font
echo '{}' >theme/.config/theme/palettes/kan.json; echo '{}' >theme/.config/theme/palettes/otro.json; echo a >theme/.config/theme/wallpapers/kan/a.jpg; echo b >theme/.config/theme/wallpapers/kan/b.jpg
echo 1 >f; echo 1 >g; echo 1 >borrame; echo m >mpd/.config/x/y; git add -f .; git commit -qm base
cat >$W/bin/sudo <<'X'
#!/bin/sh
echo "sudo|$*|HEAD=$(git rev-parse HEAD)" >>"$LOG"; exit ${SUDO_RC:-0}
X
cat >$W/bin/yay <<'X'
#!/bin/sh
echo "yay|$*|umask=$(umask)" >>"$LOG"; [ "$1" = -Qu ] && { [ -n "$QU_ERR" ] && echo "$QU_ERR" >&2; exit ${QU_RC:-1}; }; exit ${YAY_RC:-0}
X
cat >$W/bin/pacman <<'X'
#!/bin/sh
shift; for p; do echo "$p"; done; exit 127
X
printf '#!/bin/sh\necho "hyprctl|$*" >>"$LOG"\n' >$W/bin/hyprctl; chmod +x $W/bin/*
cp $W/bin/sudo $W/sudo.ok
N=0
nuevo(){ echo "· $1"; N=$((N+1)); E=$W/$N; mkdir -p $E/home; git clone -q --bare $W/plantilla $E/r.git; git clone -q $E/r.git $E/otro; git clone -q $E/r.git $E/c
  export LOG=$E/log HOME=$E/home XDG_STATE_HOME=$E/estado HYPRLAND_INSTANCE_SIGNATURE=x; : >$LOG; unset SUDO_RC YAY_RC THEME_RC QU_ERR; C=$E/c; S=$E/estado/ww; R=$C/.git/ww; cd $C || exit 2; }
remoto(){ ( cd $E/otro; eval "$1"; git add -f -A; git commit -qm remoto; git push -q ); }
ww(){ ( cd /; PATH=$W/bin:$PATH "$C/scripts/.local/bin/ww" "$@" ) >$E/out 2>&1; RC=$?; }
foto(){ ( cd $C; git rev-parse HEAD; git status --porcelain --ignored; git diff --cached | sha1sum; find . -path ./.git -prune -o -type f -printf '%m ' -exec sha1sum {} + | sort ); }
copia(){ ls -d $S/2* 2>/dev/null | tail -1; }
para(){ v "$1: código 1" test $RC -eq 1; v "$1: intacto" test "$(foto)" = "$A"; v "$1: sin yay" no grep -q '^yay' $LOG; v "$1: sin tema-pendiente" test ! -e $R/tema-pendiente; v "$1: sin registro" test ! -e $R/avance; }

nuevo "por detrás y limpio; llega actualizar.sh y ww nuevos"; remoto 'sed -i "s/^main() {/&\n    echo VERSION-NUEVA/" system/actualizar.sh; sed -i "2i # otra linea\n# otra" scripts/.local/bin/ww; echo 2 >f'; ww update
v "código 0" test $RC -eq 0; v "versión nueva" grep -q VERSION-NUEVA $E/out; v "avanza" test "$(cat f)" = 2; v "snapshot antes" grep -q "HEAD=$(git rev-parse HEAD~1)" $LOG
v "sin copia" test -z "$(copia)"; v "enlaces" test -L $HOME/.local/bin/ww; v "mpd real" test -d $HOME/.config/x -a ! -L $HOME/.config/x; v "paquetes sin limine/debug" grep -q '^yay|-S --needed paqa paqb|' $LOG; v "sin theme" no grep -q '^theme' $LOG

nuevo "cambios en otros archivos"; remoto 'echo 2 >f; echo n >llega'; echo mio >g; echo n >"ñ con espacio"; echo n >-guion; rm borrame; echo idx >mpd/.config/x/y; git add mpd; echo wt >mpd/.config/x/y; echo s >.env; ww update
v "código 0" test $RC -eq 0; v "avanza" test "$(cat f)" = 2; v "g igual" test "$(cat g)" = mio; v "borrado sigue" test ! -e borrame; v "índice sigue" test "$(git show :mpd/.config/x/y)" = idx; v "wt sigue" test "$(cat mpd/.config/x/y)" = wt
K=$(copia); mkdir $E/rec; tar -xzf $K/archivos.tar.gz -C $E/rec; v "copia g" cmp g $E/rec/g; v "copia ñ" cmp "ñ con espacio" "$E/rec/ñ con espacio"; v "copia -guion" cmp ./-guion $E/rec/-guion; v "copia sin .env" test ! -e $E/rec/.env
git clone -q $E/otro $E/idx; v "índice se recupera" bash -c "cd $E/idx && git apply --cached $K/indice.patch && test \"\$(git show :mpd/.config/x/y)\" = idx"
v "borrado en estado" grep -q 'D borrame' $K/estado.txt; v "copia 700" test "$(stat -c %a $K)" = 700
v "permisos de lo que llega" test "$(stat -c %a llega)" = 644; v "umask de yay" grep -q 'umask=0022' $LOG

nuevo "caso de hoy: por delante y cambios en los mismos archivos"; echo L >g; git commit -qam local; echo M >g; A=$(foto); ww update
v "código 0" test $RC -eq 0; v "intacto" test "$(foto)" = "$A"; v "yay" grep -q 'yay|-Syu' $LOG; K=$(copia); v "bundle" bash -c "git clone -q $E/r.git $E/b && cd $E/b && git fetch -q $K/commits.bundle main:rec && test \"\$(git show rec:g)\" = L"
A=$(foto); ls -R $E/estado >$E/e1; ww update -n; v "-n código 0" test $RC -eq 0; v "-n intacto" test "$(foto)" = "$A"; v "-n sin copias" test "$(ls -R $E/estado)" = "$(cat $E/e1)"

choque(){ local n=$1 r=$2 l=$3; shift 3; for m in "" -n; do nuevo "choque: $n $m"; remoto "$r"; eval "$l"; A=$(foto); ww update $m; para "$n $m"; for x; do v "$n enumera $x" grep -q -- "^  $x" $E/out; done; v "$n sin sudo" test ! -s $LOG; done; }
choque "modificados (dos)" 'echo 2 >f; echo 2 >g' 'echo m >f; echo m >g' f g
choque nuevo 'echo r >n' 'echo m >n' n
choque ignorado 'echo r >ign1' 'echo m >ign1' ign1
choque "nuevo dir/archivo" 'echo r >n' 'mkdir n; echo m >n/s' n
choque "nuevo archivo/dir" 'mkdir n; echo r >n/s' 'echo m >n' n/s
choque "ignorado dir/archivo" 'echo r >ignd' 'mkdir ignd; echo m >ignd/s' ignd
choque "ignorado archivo/dir" 'mkdir ignd; echo r >ignd/s' 'echo m >ignd' ignd/s
choque "remoto borra uno modificado" 'rm g' 'echo m >g' g
choque "remoto quita la paleta" 'rm theme/.config/theme/palettes/kan.json' ':'
choque "remoto quita el wallpaper" 'rm theme/.config/theme/wallpapers/kan/b.jpg' ':'
choque "wallpaper absoluto" 'rm theme/.config/theme/wallpapers/kan/b.jpg' 'echo $C/theme/.config/theme/wallpapers/kan/b.jpg >theme/.config/theme/wallpaper'
choque divergente 'echo 2 >f' 'echo 3 >g; git commit -qam l'
choque "sin upstream" 'echo 2 >f' 'git branch -q --unset-upstream'
choque "HEAD suelto" 'echo 2 >f' 'git checkout -q --detach'
choque "rebase a medias" 'echo 2 >f' 'mkdir .git/rebase-merge'
choque "fetch fallido" 'echo 2 >f' 'git remote set-url origin /no/existe'
choque "rama remota borrada" ':; touch z' 'git -C $E/r.git update-ref -d refs/heads/main'

for c in 1 127; do nuevo "snapshot falla ($c)"; remoto 'echo 2 >f'; export SUDO_RC=$c; A=$(foto); ww update; para "snapshot $c"; done
nuevo "copia falla"; remoto 'echo 2 >f'; echo m >g; mkdir -p $E/estado; echo x >$E/estado/ww; A=$(foto); ww update; v "código 1" test $RC -eq 1; v "intacto" test "$(foto)" = "$A"; v "sin sudo" test ! -s $LOG

SEL='echo otro >theme/.config/theme/current; echo kan/a.jpg >theme/.config/theme/wallpaper; echo Sans >theme/.config/theme/font'
nuevo "remoto cambia la selección"; remoto "$SEL"; ww update; v "código 0" test $RC -eq 0; v "selección local" test "$(cat theme/.config/theme/{current,wallpaper,font} | tr '\n' ' ')" = "kan kan/b.jpg Mono "
v "theme con el fondo actual" grep -qx 'theme|kan|kan/b.jpg' $LOG; v "marca borrada" test ! -e $R/tema-pendiente; v "sin registro" test ! -e $R/avance; v "sin temporales" test -z "$(ls -A theme/.config/theme | grep '^\.')"; v "orden" test "$(cut -d'|' -f1 $LOG | tr '\n' ' ')" = "sudo yay yay theme hyprctl "

nuevo "yay falla y se repite"; remoto "echo '{ }' >theme/.config/theme/palettes/otro.json"; export YAY_RC=1; ww update; v "código 1" test $RC -eq 1; v "marca" test -e $R/tema-pendiente; v "sin theme" no grep -q '^theme' $LOG
unset YAY_RC; export THEME_RC=1; ww update; v "theme falla: marca sigue" test -e $R/tema-pendiente; unset THEME_RC; ww update; v "repite: 0" test $RC -eq 0; v "marca fuera" test ! -e $R/tema-pendiente

for u in no si; do nuevo "interrumpido tras el merge (usuario cambia tema: $u)"; remoto "$SEL"; printf '#!/bin/sh\nkill -9 $(ps -o ppid= -p $PPID)\n' >.git/hooks/post-merge; chmod +x .git/hooks/post-merge; ww update
v "interrumpido" test $RC -ge 128 -a -d $R/avance; v "remoto en el árbol" test "$(cat theme/.config/theme/current)" = otro; rm .git/hooks/post-merge; [ $u = si ] && echo mio >theme/.config/theme/current
A=$(foto); ww update -n; v "-n solo avisa" test -d $R/avance -a "$(foto)" = "$A"; ww update; v "código 0" test $RC -eq 0; v "recuperado" test "$(cat theme/.config/theme/current)" = $([ $u = si ] && echo mio || echo kan); v "fondo" test "$(cat theme/.config/theme/wallpaper)" = kan/b.jpg; v "theme" grep -q '^theme|' $LOG; v "registro fuera" test ! -e $R/avance; done

nuevo "git rechaza el merge"; remoto "echo 2 >f; $SEL"; RG=$(command -v git); printf '#!/bin/sh\ncase "$1" in merge) echo m >%s/f;; esac\nexec %s "$@"\n' $C $RG >$W/bin/git; chmod +x $W/bin/git; ww update; rm $W/bin/git
v "código 1" test $RC -eq 1; v "lo dice" grep -q 'git rechazó el merge' $E/out; v "cambio a salvo" test "$(cat f)" = m; v "sin marca" test ! -e $R/tema-pendiente; v "sin registro" test ! -e $R/avance; v "sin yay" no grep -q ^yay $LOG

nuevo "git muere tras avanzar"; remoto "$SEL"; printf '#!/bin/sh\nkill -9 $PPID\n' >.git/hooks/post-merge; chmod +x .git/hooks/post-merge; ww update; rm .git/hooks/post-merge
v "código 1" test $RC -eq 1; v "lo dice" grep -q 'avance sí ocurrió' $E/out; v "selección local" test "$(cat theme/.config/theme/current)" = kan; v "sin yay" no grep -q ^yay $LOG; v "marca" test -e $R/tema-pendiente; ww update; v "repite: 0" test $RC -eq 0; v "theme" grep -q '^theme|kan|kan/b.jpg' $LOG

nuevo "registro que no se puede guardar"; remoto "$SEL"; printf '#!/bin/sh\ncase "$*" in *theme/current*) exit 1;; esac\nexec /usr/bin/cp "$@"\n' >$W/bin/cp; chmod +x $W/bin/cp; A=$(foto); ww update; rm $W/bin/cp; v "código 1" test $RC -eq 1; v "sin merge" test "$(foto)" = "$A"

choque "borrado sin preparar" 'echo 2 >g' 'rm g' g
nuevo "borrado en ambos lados"; remoto 'rm g; echo 2 >f'; rm g; ww update; v "código 0" test $RC -eq 0; v "sigue borrado" test ! -e g; v "avanza" test "$(cat f)" = 2

nuevo "dos ejecuciones a la vez"; remoto "$SEL"; printf '#!/bin/sh\necho "sudo|x" >>$LOG; touch %s/espera; while [ -e %s/espera ]; do sleep 0.1; done\n' $E $E >$W/bin/sudo
( cd /; PATH=$W/bin:$PATH exec $C/scripts/.local/bin/ww update ) >$E/out1 2>&1 & P=$!; for i in $(seq 100); do [ -e $E/espera ] && break; sleep 0.1; done
ww update; v "la segunda para" test $RC -eq 1; v "lo dice" grep -q 'ya hay otro' $E/out; ww update -n; v "-n no bloquea" test $RC -eq 0
rm $E/espera; wait $P; v "la primera acaba" test $? -eq 0; cp $W/sudo.ok $W/bin/sudo; v "selección local" test "$(cat theme/.config/theme/current)" = kan; v "theme" grep -q '^theme|kan|kan/b.jpg' $LOG

nuevo "bloqueo durante actualizar.sh y no retenido por theme"; remoto "$SEL"; git -C $C config x.y z; cp $W/bin/yay $W/yay.ok; printf '#!/bin/sh\n%s/scripts/.local/bin/ww update >%s/dentro 2>&1; echo "rc=$?" >>%s/dentro; exit 0\n' $C $E $E >$W/bin/yay
mkdir -p $HOME; ww update; cp $W/yay.ok $W/bin/yay; v "bloqueado dentro" grep -q 'ya hay otro' $E/dentro
nuevo "theme deja un proceso vivo"; remoto "printf '#!/bin/sh\nsleep 8 >/dev/null 2>&1 &\n' >theme/.local/bin/theme; $SEL"; ww update; v "código 0" test $RC -eq 0; ww update; v "no retiene el bloqueo" test $RC -eq 0

nuevo "otro clon no toca el registro"; remoto "$SEL"; printf '#!/bin/sh\nkill -9 $(ps -o ppid= -p $PPID)\n' >.git/hooks/post-merge; chmod +x .git/hooks/post-merge; ww update; rm .git/hooks/post-merge; v "registro" test -d $R/avance
git clone -q $E/r.git $E/c2; ( cd /; PATH=$W/bin:$PATH HOME=$E/home2 $E/c2/scripts/.local/bin/ww update -n ) >/dev/null 2>&1; mkdir -p $E/home2; ( cd /; PATH=$W/bin:$PATH HOME=$E/home2 $E/c2/scripts/.local/bin/ww update ) >$E/out2 2>&1; v "c2 acaba" test $? -eq 0; v "registro de c intacto" test -d $R/avance; v "c2 sin tocar" test -z "$(git -C $E/c2 status --porcelain)"
git branch -q otra; git symbolic-ref HEAD refs/heads/otra; git config branch.otra.remote origin; git config branch.otra.merge refs/heads/main; ww update; v "otra rama: para" test $RC -eq 1; v "registro conservado" test -d $R/avance; git symbolic-ref HEAD refs/heads/main; ww update; v "vuelve: 0" test $RC -eq 0; v "recuperado" test "$(cat theme/.config/theme/current)" = kan

nuevo "copia: falla el primer comando de la lista"; remoto 'echo 2 >f'; echo m >g; RG=$(command -v git); printf '#!/bin/sh\ncase "$*" in "diff --name-only --no-renames --diff-filter=d -z HEAD") exit 1;; esac\nexec %s "$@"\n' $RG >$W/bin/git; chmod +x $W/bin/git; A=$(foto); ww update; rm $W/bin/git; v "código 1" test $RC -eq 1; v "sin snapshot" test ! -s $LOG; v "intacto" test "$(foto)" = "$A"

for q in cmp theme; do nuevo "recuperación con error de lectura: $q"; remoto "$SEL"; printf '#!/bin/sh\nkill -9 $(ps -o ppid= -p $PPID)\n' >.git/hooks/post-merge; chmod +x .git/hooks/post-merge; ww update; rm .git/hooks/post-merge
if [ $q = cmp ]; then printf '#!/bin/sh\nexit 2\n' >$W/bin/cmp; chmod +x $W/bin/cmp; else mv $R/avance/theme $E/t; fi; ww update; v "$q: código 1" test $RC -eq 1; v "$q: registro conservado" test -d $R/avance; v "$q: sin yay" no grep -q ^yay $LOG
rm -f $W/bin/cmp; [ $q = theme ] && mv $E/t $R/avance/theme; ww update; v "$q: recupera" test $RC -eq 0 -a "$(cat theme/.config/theme/current)" = kan; v "$q: theme" grep -q '^theme|kan' $LOG; done

nuevo "dos paquetes con la misma ruta nueva"; remoto 'mkdir -p p1/.config/nv p2/.config/nv; echo 1 >p1/.config/nv/x; echo 2 >p2/.config/nv/x'; ww update; v "código 1" test $RC -eq 1; v "nada enlazado" test ! -e $HOME/.config; v "sin yay" no grep -q ^yay $LOG

choque "tres tipos a la vez" 'echo 2 >f; echo 2 >g; echo r >ign1' 'echo m >f; rm g; echo m >ign1' f g ign1
choque "borrado e ignorado" 'echo 2 >g; echo r >ign1' 'rm g; echo m >ign1' g ign1
nuevo "solo archivos nuevos con showUntrackedFiles=no"; git config status.showUntrackedFiles no; echo n >unico; ww update; v "código 0" test $RC -eq 0; v "copiado" bash -c "tar -xOzf $(copia)/archivos.tar.gz unico | grep -qx n"; v "en estado.txt" grep -q unico $(copia)/estado.txt
for q in 'git symbolic-ref HEAD refs/heads/otra' 'git commit -q --allow-empty -m x' 'mkdir .git/rebase-merge'; do nuevo "durante la contraseña: $q"; remoto 'echo 2 >f'; git branch -q otra; git config branch.otra.remote origin; git config branch.otra.merge refs/heads/main
printf '#!/bin/sh\n%s\n' "$q" >$W/bin/sudo; ww update; cp $W/sudo.ok $W/bin/sudo; v "código 1" test $RC -eq 1; v "sin avance" test "$(cat f)" = 1; v "sin yay" no grep -q ^yay $LOG; v "sin registro" test ! -e $R/avance; done
choque sequencer 'echo 2 >f' 'mkdir .git/sequencer'
sinrefs(){ v "$1: sin refs/ww" test -z "$(git -C $C for-each-ref refs/ww)"; }
nuevo "sin refs/ww: avance"; remoto 'echo 2 >f'; ww update; v "código 0" test $RC -eq 0; v "avanza" test "$(cat f)" = 2; sinrefs avance
nuevo "sin refs/ww: -n"; remoto 'echo 2 >f'; ww update -n; v "código 0" test $RC -eq 0; sinrefs "-n"
nuevo "sin refs/ww: fetch fallido"; remoto 'echo 2 >f'; git remote set-url origin /no/existe; ww update; v "código 1" test $RC -eq 1; sinrefs "fetch fallido"
nuevo "sin refs/ww: divergente"; remoto 'echo 2 >f'; echo 3 >g; git commit -qam l; ww update; v "código 1" test $RC -eq 1; sinrefs divergente
nuevo "otro fetch entre la descarga y la lectura"; ( cd $E/otro; git checkout -q -b rama2; echo x >h; git add h; git commit -qm r2; git push -q origin rama2; git checkout -q main ); remoto 'echo 2 >f'; RG=$(command -v git)
printf '#!/bin/sh\n%s "$@"; rc=$?\ncase "$1" in fetch) if [ ! -e %s/yahecho ]; then touch %s/yahecho; %s for-each-ref refs/ww >%s/refs.visto; %s fetch -q origin refs/heads/rama2 >/dev/null 2>&1; fi;; esac\nexit $rc\n' $RG $E $E $RG $E $RG >$W/bin/git; chmod +x $W/bin/git
PM=$(git -C $E/r.git rev-parse main); ww update; rm $W/bin/git
v "código 0" test $RC -eq 0; v "se coló el otro fetch" test -e $E/yahecho; v "avanza a main" test "$(git rev-parse HEAD)" = "$PM"; v "f de main" test "$(cat f)" = 2; v "no trae la otra rama" test ! -e h; v "ref privada usada" test -s $E/refs.visto; sinrefs "otro fetch"
durante(){ local n=$1 r=$2 pre=$3 d=$4; nuevo "durante la contraseña: $n"; remoto "$r"; eval "$pre"; H=$(git rev-parse HEAD); d=${d//@C@/$C}; printf '#!/bin/sh\necho "sudo|x" >>%s\n%s\n' $LOG "$d" >$W/bin/sudo; ww update; cp $W/sudo.ok $W/bin/sudo
  v "$n: código 1" test $RC -eq 1; v "$n: sudo corrió" grep -q '^sudo|x' $LOG; v "$n: sin avance" test "$(git rev-parse HEAD)" = "$H"; v "$n: sin registro" test ! -e $R/avance; v "$n: sin tema-pendiente" test ! -e $R/tema-pendiente; v "$n: sin yay" no grep -q ^yay $LOG; sinrefs "$n"; }
durante "borra lo que el remoto modifica" 'echo 2 >g' ':' 'rm @C@/g'; v "g sigue borrado" test ! -e g; v "f intacto" test "$(cat f)" = 1
durante "elige el wallpaper que el remoto elimina" 'rm theme/.config/theme/wallpapers/kan/b.jpg' 'echo kan/a.jpg >theme/.config/theme/wallpaper' 'echo kan/b.jpg >@C@/theme/.config/theme/wallpaper'; v "wallpaper elegido sigue" test "$(cat theme/.config/theme/wallpaper)" = kan/b.jpg; v "b.jpg sigue" test -e theme/.config/theme/wallpapers/kan/b.jpg
durante "archivo nuevo sin choque" 'echo 2 >f' ':' 'echo n >@C@/nuevo_local'; v "nuevo sigue" test "$(cat nuevo_local)" = n; v "f intacto" test "$(cat f)" = 1
choque "paleta sustituida por directorio" 'rm theme/.config/theme/palettes/kan.json; mkdir theme/.config/theme/palettes/kan.json; echo x >theme/.config/theme/palettes/kan.json/z' ':'
choque "wallpaper sustituido por directorio" 'rm theme/.config/theme/wallpapers/kan/b.jpg; mkdir theme/.config/theme/wallpapers/kan/b.jpg; echo x >theme/.config/theme/wallpapers/kan/b.jpg/z' ':'
nuevo "segundo git status falla sin salida"; remoto 'echo 2 >f'; RG=$(command -v git); A=$(foto)
printf '#!/bin/sh\ncase "$*" in "status --porcelain --untracked-files=all") if [ -s %s/log ]; then exit 1; fi;; esac\nexec %s "$@"\n' $E $RG >$W/bin/git; chmod +x $W/bin/git; ww update; rm $W/bin/git
v "código 1" test $RC -eq 1; v "sudo corrió" grep -q '^sudo' $LOG; v "lo dice" grep -q 'git status falló' $E/out; v "intacto" test "$(foto)" = "$A"; v "sin registro" test ! -e $R/avance; v "sin yay" no grep -q ^yay $LOG
nuevo "yay -Qu sale con 2 en silencio"; export QU_RC=2; ww update -n; unset QU_RC; v "avisa" no grep -q 'Nada pendiente' $E/out

nuevo "conflicto de stow"; mkdir -p $HOME/.local/bin; echo mio >$HOME/.local/bin/ww; ww update; v "código 1" test $RC -eq 1; v "archivo intacto" test "$(cat $HOME/.local/bin/ww)" = mio; v "nada enlazado" test ! -e $HOME/.config; v "sin yay" no grep -q ^yay $LOG
nuevo "yay -Qu falla"; export QU_ERR=boom; ww update -n; v "avisa" grep -q 'ha fallado' $E/out; unset QU_ERR; ww update -n; v "nada pendiente" grep -q 'Nada pendiente' $E/out; v "sin sudo" no grep -q sudo $LOG
nuevo órdenes; for a in "update -x" "update -n -n" foo; do ww $a; v "$a" test $RC -eq 1; done; for a in "" -h help; do ww $a; v "ayuda $a" test $RC -eq 0; done
echo; echo "bien: $ok · mal: $mal · $W"; [ $mal -eq 0 ]
