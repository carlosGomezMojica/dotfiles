# EGM Lite Checklist: fuentes de Microsoft y `ww update`

Requisitos: [requisitos.md](requisitos.md). Ronda 1 de Codex aplicada:
[triage_plan_review.md](triage_plan_review.md). Ronda 2:
[triage_plan_review_r2.md](triage_plan_review_r2.md).

## Línea base

- Rama `main`, HEAD `56b5ba723233b7cfee54f5728657292330f806e5`, 7 commits por delante de
  `origin/main`.
- Cambios **ajenos**, que no se tocan ni se revierten: `CLAUDE.md`, `COMANDOS.md`,
  `quickshell/` (`CalendarCard`, `CalendarPanel`, `ClockBar`, `DayNotes`, `Diary`,
  `scripts/diario.py`, `CLAUDE.md`), `theme/.config/theme/wallpaper`, `zsh/.zshrc`,
  `zsh/CLAUDE.md`, `scripts/.local/bin/codex` y `.egm/2026-12-12-calendario-diario/`.
- `CLAUDE.md` y `COMANDOS.md` mezclan cambios ajenos con los de esta tarea.

## Preparación

- [x] Copiar `CLAUDE.md`, `COMANDOS.md`, `system/CLAUDE.md`, `README.md` y `aur.txt` a
      `.egm/2026-12-15-ww-update/.codex_base/` (ignorado por git) antes de editar. El diff de
      revisión de esos cinco archivos sale de comparar con esa copia, no con HEAD.

## Implementación (en este orden)

### 1. [`system/actualizar.sh`](../../system/actualizar.sh) (nuevo, ejecutable)

- [x] `#!/usr/bin/env bash`, `set -euo pipefail`, comentario de uso en español, `step` y `warn`
      como en [`install.sh`](../../install.sh). Rechaza root. Acepta solo `-n`. Raíz del repo:
      el directorio padre del script; `cd` a ella para que stow lea `.stowrc`.
- [x] Todo dentro de `main()`, con `main "$@"; exit` en la última línea.
- [x] Comprobar `stow`, `yay` y `pacman` antes de empezar; si falta alguno, remitir a `install.sh`.
- [x] **Enlaces**: paquetes = `git ls-tree -d --name-only HEAD`, sin los que empiezan por `.` ni
      `greeter` y `system` (así `node_modules/` no entra). Primero `stow -n -R -t "$HOME"` de
      todos; si hay algún conflicto, nombrar los paquetes y salir con 1 sin enlazar nada. Luego
      `mkdir -p` de los mismos directorios reales que `install.sh` y `stow -R`. `mpd` siempre
      con `--no-folding`. Nunca `--adopt`.
- [x] **Sistema**: `yay -Syu`, sin `--noconfirm`. Si falla o el usuario lo rechaza, parar.
- [x] **Paquetes que faltan**: `pacman -T` con los nombres de `packages.txt` y `aur.txt` (menos
      `-debug$` y `^limine-`). Aceptar los códigos 0 y 127; cualquier otro es error. Mostrar la
      lista y pasarla a `yay -S --needed` como argumentos, no por stdin, para que las
      confirmaciones lean el terminal. Si no falta nada, decirlo.
- [x] **Tema**, solo si existe la marca `${XDG_STATE_HOME:-$HOME/.local/state}/ww/tema-pendiente`:
      leer en ese momento `~/.config/theme/current` y `~/.config/theme/wallpaper` y ejecutar
      `~/.local/bin/theme "$tema" "$fondo"`. Borrar la marca solo si termina con 0. Si alguno está
      vacío, no hay `HYPRLAND_INSTANCE_SIGNATURE` o `theme` falla: avisar, conservar la marca y
      seguir con la comprobación final.
- [x] **Comprobación final**, solo informativa: `hyprctl configerrors` si hay sesión de Hyprland,
      y `.pacnew`/`.pacsave` en `/etc` (`find`, ignorando los errores de permisos). Lista lo que
      haya y no modifica ni borra nada.
- [x] **`-n`**: resultado de `stow -n`, `yay -Qu` (código 1 sin salida ni stderr = nada
      pendiente; distinto de 0 con stderr = consulta fallida, avisar; las versiones oficiales
      dependen de la última sincronización),
      paquetes que faltan y si hay un tema pendiente. Sin `mkdir`, sudo ni cambios.

### 2. [`scripts/.local/bin/ww`](../../scripts/.local/bin/ww) (nuevo, ejecutable)

- [x] Mismo encabezado y estructura `main()`. Es imprescindible: el merge puede reemplazar el
      script mientras se ejecuta. Errores a stderr con prefijo `ww:`.
- [x] Órdenes por `case`: `update [-n]`, `help`, `-h` y sin argumentos. Lo demás, error y código 1.
- [x] Raíz del repo: `readlink -f "$0"` y `git -C <su directorio> rev-parse --show-toplevel`. Así
      un clon de prueba opera sobre sí mismo. Rechaza root.
- [x] Parar si: HEAD suelto; rama sin upstream; existe `MERGE_HEAD`, `CHERRY_PICK_HEAD`,
      `REVERT_HEAD`, `rebase-merge` o `rebase-apply` (rutas con `git rev-parse --git-path`).
- [x] Recuperar primero un avance interrumpido (ver «Registro»). Con `-n`, solo avisar de que existe.
- [x] `git fetch` con la ref explícita de `branch.<rama>.remote` y `branch.<rama>.merge`: un fetch
      general no falla si la rama remota ya no existe. Si falla, parar. `remoto` es el SHA de
      `FETCH_HEAD`, no `@{u}`.
- [x] Fijar `local` y `remoto` como SHA tras el fetch y usar esos SHA hasta el final. Con
      `merge-base --is-ancestor`: `remoto` contenido en `local` → nada que traer; `local`
      contenido en `remoto` → avance; si no, divergente → parar con `git log --oneline` de ambos
      lados.
- [x] Choques, **solo si hay avance pendiente** (nunca si la rama está al día o por delante):
  - `git read-tree -n -m -u "$local" "$remoto"`: no cambia nada y detecta choques con archivos
    modificados, preparados o sin seguimiento, también archivo contra directorio. Si falla, parar,
    mostrar su mensaje y enumerar **todas** las rutas que cambian en `local..remoto` (incluidas las
    eliminadas) y además tienen cambios en el índice, en el árbol de trabajo o son nuevas.
  - `read-tree` no ve los ignorados: cruzar las rutas que el avance añade o modifica
    (`git diff --name-only --no-renames --diff-filter=d -z "$local" "$remoto"`) con
    `git ls-files -o -i --exclude-standard -z`. Es choque si las rutas son iguales o una contiene
    a la otra (`a` y `a/b`). Enumerarlos y parar.
- [x] Recursos del tema, solo si hay avance: parar si `$remoto` no contiene
      `theme/.config/theme/palettes/<current>.json`, o si el wallpaper activo está versionado en
      `$local` y no en `$remoto`. Ruta del wallpaper: la absoluta tal cual, o relativa a
      `theme/.config/theme/wallpapers/`; resolverla con `realpath -e` y comprobarla solo si cae
      dentro del repo. Se usan los valores del árbol de trabajo; si falta alguno, se omite.
- [x] Copia, si hay cambios locales o commits sin subir: `umask 077`, carpeta
      `${XDG_STATE_HOME:-$HOME/.local/state}/ww/<AAAA-MM-DD_HHMMSS>/`, que no debe existir ya.
  - `commits.bundle`: `git bundle create … "$remoto..$rama"`, solo si el rango no está vacío;
    después, `git bundle verify`.
  - `archivos.tar.gz`: archivos distintos de HEAD que existen (`--diff-filter=d`) y los nuevos
    (`ls-files -o --exclude-standard`), con `tar --null --verbatim-files-from -T -`. Los
    ignorados (`.env`, claves) no se copian: el merge nunca los toca.
  - `indice.patch`: `git diff --cached --binary --full-index`, si hay algo preparado.
  - `estado.txt`: HEAD, rama y `git status --short`.
  - Imprimir la ruta. Cualquier fallo para antes del merge.
- [x] Snapshot de `/home`, siempre, antes del merge y de `actualizar.sh`, aunque no haya nada que
      traer: `sudo snapper -c home create -c number -d "antes de ww update"`. Si falla por
      cualquier causa (sin snapper, sin config `home`, sin permisos), parar: ni merge ni
      actualización.
- [x] **Registro**, solo si hay avance: carpeta persistente
      `${XDG_STATE_HOME:-$HOME/.local/state}/ww/avance/` con el SHA `remoto`, si el avance toca
      `theme/`, y los bytes de `theme/.config/theme/{current,wallpaper,font}` que existan. Se
      prepara en un directorio temporal del mismo nivel y se renombra, para que nunca quede a medias.
- [x] Merge: `git merge --ff-only --no-autostash --no-overwrite-ignore "$remoto"`. Si git lo
      rechaza, parar y mostrar su mensaje.
- [x] Una sola función completa el registro, justo después del merge y también al iniciar `ww`:
  - Si HEAD no contiene el SHA registrado, el avance no ocurrió: borrar el registro y nada más.
  - Si lo contiene: reponer cada archivo de selección **solo si su contenido es el de `remoto`**
    (`git show`), para no pisar un cambio posterior del usuario. Escribir a un temporal en el mismo
    directorio y `mv`. Si el avance tocaba `theme/`, crear `tema-pendiente`. Borrar el registro al
    final. Si algo falla, parar y conservarlo.
  - Si git rechaza el merge, no se crea `tema-pendiente`; una marca anterior se conserva.
- [x] `exec "$repo/system/actualizar.sh"`, con `-n` si procede, solo si todo lo anterior fue bien.
- [x] `-n`: todas las comprobaciones, commits y archivos que llegarían, y qué se copiaría. Sin
      copia ni merge. Si hay un choque, código 1 y no sigue. Avisar de que usa el
      `actualizar.sh` actual, no el que llegaría.

### 3. Fuentes

- [x] [`aur.txt`](../../aur.txt): `ttf-ms-fonts` entre `localsend-bin` y `yay-bin`. `install.sh`
      no cambia.

### 4. Documentación

- [x] [`COMANDOS.md`](../../COMANDOS.md): `ww update` y `ww update -n` en «Scripts».
- [x] [`CLAUDE.md`](../../CLAUDE.md): `ww` en la lista de `scripts/.local/bin`, con sus garantías.
- [x] [`system/CLAUDE.md`](../../system/CLAUDE.md): `actualizar.sh`, qué hace y qué no.
- [x] [`README.md`](../../README.md): sección «Actualizar», cómo recuperar una copia
      (`tar -xzf …/archivos.tar.gz -C <carpeta nueva>`; `git fetch …/commits.bundle
      <rama>:recuperado`) y `ttf-ms-fonts` en la línea de fuentes.

### 5. Enlace

- [x] `stow -n -R -t ~ scripts` y, si no hay conflictos, `stow -R -t ~ scripts`.

## Validación

- [x] `shellcheck` y `bash -n` de los dos scripts, sin avisos.
- [x] Pruebas en el scratchpad, **todas** con `HOME`, `XDG_STATE_HOME`, `PATH` y `sudo` aislados:
      remoto `--bare` y clones, con, en el
      remoto, un `system/actualizar.sh` falso que solo imprime su versión. Nunca contra este repo
      ni GitHub.
  - [x] Por detrás y limpio: avanza y ejecuta la versión **nueva** de `actualizar.sh`.
  - [x] Por detrás con cambios en otros archivos: avanza y los cambios quedan idénticos (`cmp`).
  - [x] Choque con un archivo modificado, uno nuevo y uno ignorado: código 1, HEAD y archivos
        intactos, `actualizar.sh` no se ejecuta.
  - [x] Solo por delante: no hay merge y ejecuta `actualizar.sh`.
  - [x] Divergente, sin upstream, HEAD suelto, rebase a medias y fetch fallido: código 1 sin cambios.
  - [x] Copia: extraer el tar y recuperar el bundle en un clon da los mismos contenidos. Incluir
        nombres con espacios, `ñ` y guion inicial, un archivo borrado y otro en el índice.
  - [x] El propio `ww` cambia en el commit que llega: termina bien.
  - [x] `-n`: mismos HEAD, `git status` y archivos; no crea ninguna copia.
- [x] Más casos con los mismos clones y `sudo` falso en el PATH:
  - [x] Solo por delante y con cambios sin commit en los mismos archivos que los commits locales
        (el caso de hoy): no para.
  - [x] Choques archivo/directorio, en ambos sentidos, con archivos nuevos e ignorados: código 1 y
        todo intacto, con y sin `-n`.
  - [x] Archivo preparado y vuelto a modificar: se recuperan las dos versiones desde la copia.
  - [x] Snapshot que falla, config ausente y `snapper` inexistente: ni merge ni `actualizar.sh`.
        Si va bien, se pide antes del merge.
  - [x] El remoto cambia `current`, `wallpaper` y `font`: tras el merge siguen los locales.
  - [x] El remoto elimina la paleta o el wallpaper activos: para antes del merge.
  - [x] Llega un cambio en `theme/` y `yay` falla: la marca sigue; al repetir sin commits nuevos
        se aplica `theme` y la marca desaparece. Sin cambios en `theme/`, no se crea ni se ejecuta.
  - [x] Interrumpir justo después del merge y repetir: vuelve la selección local y el tema queda
        pendiente. Si el usuario cambió de tema entre medias, se respeta el suyo.
  - [x] Merge rechazado: no aparece `tema-pendiente`.
  - [x] Rama remota borrada con la ref local aún presente: para.
  - [x] Dos choques a la vez: enumera los dos. Wallpaper absoluto dentro del repo que el remoto
        elimina: para.
  - [x] El reintento tras fallar `yay` usa el `actualizar.sh` real con `yay` y `theme` simulados.
- [x] `actualizar.sh` con `HOME` temporal y `yay` y `theme` falsos: orden de los pasos, conflicto
      de stow que para antes de enlazar, `yay` que falla, y `theme` que recibe el wallpaper actual.
- [x] En este equipo, solo `ww update -n`: `git status --short` igual antes y después.
- [x] `git status --short`: solo se añaden los archivos de esta tarea.

Batería: [pruebas.sh](pruebas.sh), 322 comprobaciones correctas y 0 fallidas. Encontró y cerró tres
errores: `umask 077` heredada por el merge y yay, `cp` fallido ignorado en el registro, y mensaje
falso si git muere tras avanzar.

## Correcciones de la revisión del diff, ronda 1

Detalle en [triage_diff_review.md](triage_diff_review.md).

- [x] `ww`: parar si llega un cambio para un archivo borrado en local sin preparar, con y sin `-n`.
- [x] `ww`: bloqueo exclusivo en `${XDG_STATE_HOME:-$HOME/.local/state}/ww/bloqueo`, heredado por
      `actualizar.sh`. `-n` no bloquea ni lo crea.
- [x] `ww` y `actualizar.sh`: `avance/` y `tema-pendiente` en `git rev-parse --git-path ww`
      (sustituye a las rutas de `~/.local/state/ww` de arriba). El registro guarda la rama.
- [x] `ww`: lista de la copia encadenada con `&&`; códigos de `cmp` y valor de `theme` validados.
- [x] `actualizar.sh`: simulación conjunta de stow además de las individuales.
- [x] Documentación con las rutas nuevas.
- [x] Pruebas nuevas para los seis casos.

Batería ampliada: 372 comprobaciones correctas y 0 fallidas.

## Correcciones de la revisión del diff, ronda 2

Detalle en [triage_diff_review_r2.md](triage_diff_review_r2.md).

- [x] `ww`: revalidar rama, HEAD y operaciones a medias después del snapshot.
- [x] `ww`: `--untracked-files=all` al decidir la copia y en `estado.txt`.
- [x] `ww`: enumerar juntos los tres tipos de choque.
- [x] `actualizar.sh -n`: «Nada pendiente» solo con código 0 o 1 sin salida ni stderr.

Batería: 422 comprobaciones correctas y 0 fallidas.

## Correcciones de la revisión del diff, ronda 3

Detalle en [triage_diff_review_r3.md](triage_diff_review_r3.md). Aprobadas por el usuario el
2026-12-16. Solo se tocan `scripts/.local/bin/ww` y `pruebas.sh`.

- [x] `ww`, operaciones a medias: añadir `sequencer` a la lista de `comprobar_operaciones`.
- [x] `ww`, fetch: descargar a una ref privada en vez de leer `FETCH_HEAD`:
      `git fetch --no-tags "$nombre_remoto" "+$rama_remota:refs/ww/fetch-$$"`. Leer de ella
      `remoto_sha` y borrarla enseguida con `git update-ref -d`. La ref va en una variable global,
      como `tmp`, y `limpiar` la borra si sigue ahí; el `trap` se instala antes del fetch. No debe
      quedar ninguna `refs/ww/*` al acabar, tampoco con `-n`, si hay error o tras el `exec`.
- [x] `ww`, recursos del tema: extraer el bloque de paleta y wallpaper activos a una función
      `comprobar_recursos <local_sha> <remoto_sha>`, sin cambiar su comportamiento ni sus mensajes.
- [x] `ww`, después del snapshot: si `estado` es `avance`, y tras las comprobaciones de rama, HEAD y
      operaciones, repetir en este orden `comprobar_choques`, `comprobar_recursos` y la comparación
      de `git status --porcelain --untracked-files=all` con `cambios`. Si difiere, parar antes de
      crear el registro: la copia ya no refleja el árbol. Sin avance no se repite nada.
- [x] `pruebas.sh`: la carpeta de trabajo no puede depender del scratchpad de una sesión; usar
      `mktemp -d "${TMPDIR:-/tmp}/ww-pruebas.XXXXXX"`.
- [x] `pruebas.sh`, casos nuevos:
  - `sequencer/` presente, con y sin `-n`: para y todo intacto.
  - Otro fetch entre la descarga y la lectura (`git` falso que, tras el `fetch` de `ww`, descarga
        otra rama que desciende de HEAD): avanza a `main` del remoto, no a la otra rama.
  - Sin `refs/ww/*` al acabar: con avance, con `-n` y con el fetch fallido.
  - Durante la contraseña (`sudo` falso): se borra un archivo que el remoto modifica; se elige un
        wallpaper que el remoto elimina (estando `wallpaper` ya modificado antes, para que
        `git status` no cambie); aparece un archivo nuevo que no choca. Los tres: código 1, sin
        avance, sin registro, sin `yay`, y el archivo borrado sigue borrado.
- [x] `pruebas.sh`, «git rechaza el merge»: el cambio hecho desde `sudo` lo detendría ahora la
      revalidación. Provocarlo con un `git` falso que modifique `f` justo antes del `merge`, y
      comprobar que sale el mensaje «git rechazó el merge».
- [x] Los casos nuevos fallan con el `ww` anterior y pasan con el nuevo. Batería completa sin
      fallos, `shellcheck` y `bash -n` sin avisos en `ww`.

Batería: 478 comprobaciones correctas y 0 fallidas. Con el `ww` anterior fallan 23.

## Correcciones de la revisión del diff, ronda 4

Detalle en [triage_diff_review_r4.md](triage_diff_review_r4.md). Aprobadas por el usuario el
2026-12-16, sin ronda 5. Solo se tocan `scripts/.local/bin/ww` y `pruebas.sh`.

- [x] `ww`, después del snapshot: guardar el segundo `git status` en una variable y parar con su
      propio mensaje si git falla, antes de compararlo con `cambios`.
- [x] `ww`, `comprobar_recursos`: la paleta y el wallpaper deben ser un archivo en el remoto
      (`git cat-file -t` = `blob`), no solo existir. Mismos mensajes, o ajustados si dejan de ser
      ciertos.
- [x] `pruebas.sh`: el remoto sustituye por un directorio la paleta activa y el wallpaper activo
      (con y sin `-n`); el segundo `git status` falla sin salida con el árbol limpio (`git` falso
      que solo falla después de `sudo`). Todos: código 1, sin avance, sin registro y sin `yay`.
- [x] Los casos nuevos fallan con el `ww` anterior y pasan con el nuevo; batería completa sin
      fallos; `shellcheck` y `bash -n` sin avisos.

Batería: 508 comprobaciones correctas y 0 fallidas. Con el `ww` anterior fallan 18.

## Pruebas diferidas

- [ ] `[⏳ ACK]` `ww update` real. Lo ejecuta el usuario: pide sudo y actualiza el sistema, también
      los `limine-*`. Esperado: snapshots pre/post, fuentes instaladas (`fc-match Arial` → Arial),
      mismo wallpaper, mismos cambios sin commit, snapshot «antes de ww update» en
      `sudo snapper -c home list` y `hyprctl configerrors` sin errores. Abrir después kitty,
      Neovim, Zen y Dolphin.
- [ ] `[⏳ ACK]` Descarga de `ttf-ms-fonts` desde SourceForge: depende de un servidor externo. En
      `install.sh`, si falla, se para el instalador, como con cualquier paquete de AUR; se puede
      repetir.

## Hallazgos de Codex descartados (CONTEST)

- Volver a editar durante la contraseña un archivo ya modificado no detiene `ww`: el merge no toca
  ese archivo, o para si el remoto también lo cambia. Solo la copia queda con la versión anterior.
- `theme` sale con 0 aunque fallen satty, greeter, KDE o Zen: es su diseño actual y no se cambia.
- `ww update -n` puede renovar los datos de stat del índice (`update-index --refresh`), como hace
  cualquier `git status`. No cambia archivos, contenido preparado ni ramas.
- Un cambio preparado idéntico al que llega no detiene el avance: git no pierde nada.

## Riesgos asumidos

- Si `yay` falla después del merge, el repo ya está avanzado. Basta con repetir `ww update`.
- `ww update` exige snapper con config `home`: no funciona en un equipo sin btrfs.
- Un tema, wallpaper o fuente elegidos en otro equipo no se aplican aquí. Los archivos de selección
  quedan como modificados, y si el remoto los vuelve a cambiar, `ww update` para por choque.
- Las páginas que piden Arial, Times, Verdana o Georgia se verán con las fuentes reales en vez de
  Liberation.
- Las copias de `~/.local/state/ww` no se borran solas; los snapshots sí (máximo 50).
- Una versión nueva de una aplicación puede cambiar el formato de su propia configuración. No se
  puede impedir, pero se detecta en Hyprland y se recupera con los snapshots.

## Cierre

- [ ] Commit solo con aprobación. `CLAUDE.md` y `COMANDOS.md` llevan cambios ajenos: añadir solo
      los fragmentos de esta tarea, o hacer antes el commit del calendario.

---

### 🔍 Assumption Lifecycle Legend:

- `[⚠️ UNVERIFIED]`: Siloed external contract. Requires indisputable evidence to verify.
- `[⏳ ACK]`: Acknowledged assumption. Factual evidence unavailable; risk accepted and
  opaque-box empirical test strictly scheduled.
