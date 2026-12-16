# system/ (no es paquete stow)

Archivos de sistema que instala `install.sh` (o los scripts de aquí) con `sudo`.

- `snap-pac.ini` → `/etc/snap-pac.ini`: snapshot pre/post de `/` en cada transacción de pacman/yay (`/home` no). snapper tiene configs `root` y `home`.
- `limine-snapshots.sh` (como usuario, pide confirmación salvo `--yes`): pasa el menú de Limine a **limine-entry-tool** (`limine-mkinitcpio-hook`) + **limine-snapper-sync** (submenú *Snapshots*).
  - Hace snapshot y copia cada `limine.conf` del ESP como `.orig`.
  - Instala `limine` en `/etc/default/limine`: sin UKI, `ENABLE_LIMINE_FALLBACK=yes` porque el equipo arranca por `EFI/BOOT/BOOTX64.EFI`, `MAX_SNAPSHOT_ENTRIES=auto` con `LIMIT_USAGE_PERCENT=85` por el ESP de 1 GiB, sin snapshots `post`; el cmdline sale de `/etc/kernel/cmdline`.
  - Añade `btrfs-overlayfs` tras `filesystems` en un drop-in `/etc/mkinitcpio.conf.d/btrfs-overlayfs.conf`.
  - Rehace `/boot/limine.conf` con solo las opciones globales del anterior (las entradas viejas apuntan a `/boot/vmlinuz-*`, que limine-mkinitcpio-hook deja de actualizar) y aparta como `.disabled` los `limine.conf` de otras rutas.
  - Luego instala los dos paquetes, `limine-update`, `limine-snapper-sync` y el servicio. Si falla tras migrar, restaura los `.orig`.
- Toca el arranque: no ejecutar sin pedírselo al usuario.
- `actualizar.sh [-n]` (como usuario; lo ejecuta `ww update` tras traer el repo): enlaza con stow todos los paquetes versionados en HEAD (menos `greeter`, `system` y los ocultos; primero en seco, paquete a paquete y todos juntos con `--no-folding`, y, si hay conflicto, sale con 1 sin enlazar nada; sin `--adopt`), `yay -Syu` sin `--noconfirm`, instala con `yay -S --needed` lo que falte de `packages.txt` y `aur.txt` (menos `-debug` y `limine-*`) y, solo si existe `.git/ww/tema-pendiente` (ruta de `git rev-parse --git-path ww`), aplica `theme` con el tema y el wallpaper actuales. Al final solo informa de `hyprctl configerrors` y de los `.pacnew`/`.pacsave` de `/etc`. No ejecuta `install.sh`, `greeter/install.sh` ni `limine-snapshots.sh`, ni corrige nada. `-n` muestra el resultado de `stow -n`, `yay -Qu`, los paquetes que faltan y si hay tema pendiente, sin cambiar nada.
