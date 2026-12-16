# Requisitos: fuentes de Microsoft y `ww update`

Ruta Lite. Decisiones del usuario (2026-12-15): «recomendadas» = 1A, 2A, 3A.

## Qué se quiere

1. `install.sh` instala las fuentes de Microsoft.
2. `ww update` trae el repositorio y después ejecuta un script que actualiza el sistema.
3. **Ni los cambios ni la información del usuario se pierden**: hoy hay archivos modificados y
   nuevos sin commit y 7 commits sin subir.
4. **No se pierde nada de `/home/withclay` y ninguna aplicación queda con la configuración rota**
   (añadido por el usuario al revisar el plan).

## Decisiones

- **1A**: `ttf-ms-fonts` (AUR: Arial, Times New Roman, Verdana, Georgia…). Sin Calibri, Cambria
  ni Segoe UI.
- **2A**: si el repositorio no se puede traer sin riesgo, se para todo (tampoco se actualiza el
  sistema) y se dice por qué.
- **3A**: pacman y yay preguntan antes de instalar; nada de `--noconfirm` en `ww update`.

## Comportamiento

`ww update`:

1. Comprueba que hay rama con upstream y ningún merge, rebase o cherry-pick a medias.
2. `git fetch`. Si falla, para.
3. Decide sin tocar nada: al día o solo por delante → no hay merge; por detrás → avance rápido;
   divergente → para.
4. Si lo que llega toca un archivo con cambios locales, sin seguimiento o ignorado, para y
   enumera los archivos.
5. Antes del merge guarda una copia en `${XDG_STATE_HOME:-~/.local/state}/ww/<fecha>/`: commits
   sin subir, archivos modificados y nuevos, y el estado de git. Si la copia falla, para.
   Además crea un snapshot de todo `/home` con snapper; sin él no hay merge ni actualización.
   Si el remoto elimina la paleta o el wallpaper en uso, para antes del merge.
6. Avanza solo por fast-forward. Nunca `stash`, `reset`, `clean`, `checkout`, `rebase` ni push.
7. Ejecuta `system/actualizar.sh` **ya actualizado**: enlaces de stow, `yay -Syu`, paquetes de
   las listas que falten y, **solo si el pull trae cambios en `theme/`**, el tema activo con el
   wallpaper actual. Si no los trae, no se reescribe ninguna configuración generada. Si la
   actualización falla antes, el tema queda pendiente para la siguiente ejecución. El tema, el
   wallpaper y la fuente elegidos en este equipo mandan sobre los que traiga el remoto.
8. Al final comprueba y avisa, sin corregir nada: errores de Hyprland y archivos `.pacnew` o
   `.pacsave` en `/etc`.

`ww update -n`: enseña qué haría. Solo ejecuta `git fetch` (no cambia archivos ni ramas
locales). Sin merge, copia, sudo, instalación, stow real ni tema.

`ww`, `ww -h` y `ww help` muestran la ayuda; una orden u opción desconocida da error.

## Hechos comprobados

En repositorios desechables, con git 2.56.0 y stow 2.4.1:

- Un `git merge --ff-only` normal **sobrescribe en silencio un archivo ignorado** si el remoto
  añade esa ruta. Con `--no-overwrite-ignore` aborta y lo conserva.
- Con cambios locales en un archivo que llega, o uno sin seguimiento con la misma ruta, git
  aborta antes de escribir nada, y nombra los archivos. Los cambios en otros archivos se
  conservan.
- `git bundle create` falla si el rango está vacío (código 128).
- `stow -R` sobre un directorio ya enlazado cancela el par quitar/poner: conserva el mismo enlace.

En el código y el sistema:

- `/home` es btrfs con config `home` de snapper (hasta 50 snapshots numerados) y snapshots
  horarios. `ALLOW_USERS` está vacío: crear uno requiere sudo.
- `stow` sin `--adopt` no sobrescribe archivos reales: declara conflicto.
- `theme` reescribe la configuración generada de kitty, zathura, satty, KDE y Zen; por eso solo se
  ejecuta cuando hace falta.
- Línea base: `hyprctl configerrors` sin errores y ningún `.pacnew` ni `.pacsave` en `/etc`.

- `install.sh` (paso 3) ya instala todo `aur.txt` salvo `-debug` y `limine-`: basta con añadir
  la línea.
- `theme/.local/bin/theme`: sin segundo argumento pone el primer wallpaper de la carpeta y lo
  guarda. Hay que pasarle el actual.
- `node_modules/` (vacío, sin seguimiento) está en la raíz: un bucle `*/` lo trata como paquete.
- `pacman -T` imprime lo que falta y sale con 127. Hoy faltan `ttf-ms-fonts` (recién añadido) y
  `usb_modeswitch`, que está en `packages.txt` y no instalado: yay pedirá confirmación para ambos.

## Archivos

`aur.txt`, `scripts/.local/bin/ww` (nuevo), `system/actualizar.sh` (nuevo), `COMANDOS.md`,
`CLAUDE.md`, `system/CLAUDE.md`, `README.md`.

## Fuera de alcance

- Arreglar en `install.sh` el bucle que incluye `node_modules/` y el `theme` sin wallpaper (al
  re-ejecutarlo cambia el fondo). Es la misma trampa, pero es otra tarea.
- `greeter/install.sh`, `system/limine-snapshots.sh`, mise, Rust y plugins de Neovim: `ww update`
  no los ejecuta. `theme` sí sincroniza los colores del greeter, como siempre.
- Commit o push automáticos, y borrar copias antiguas.
- `orca-slicer-bin` y `rustdesk-bin` instalados pero fuera de `aur.txt`.
