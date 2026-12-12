---
name: actualizar-paquetes
description: Regenerar packages.txt (pacman) y aur.txt (AUR) desde lo instalado, revisar el diff y reinstalar desde ellos. Usar tras instalar o quitar programas, o cuando se pida sincronizar las listas de paquetes.
---

# Actualizar las listas de paquetes

Las listas no se actualizan solas.

1. **Regenerar** desde lo instalado explícitamente:

   ```sh
   cd ~/dotfiles
   pacman -Qqen > packages.txt   # oficiales
   pacman -Qqem > aur.txt        # AUR y paquetes externos
   ```

2. **Revisar el diff** (`git diff packages.txt aur.txt`) con el usuario: quitar lo que se
   instaló solo para probar o que es exclusivo de este equipo. No mezclar paquetes AUR en
   `packages.txt` (el `pacman -S` fallaría). Los `*-debug` y `limine-*` de `aur.txt` pueden
   quedarse: `install.sh` los filtra (los `limine-*` los instala `system/limine-snapshots.sh`).
3. **Commit**: `chore: actualizar packages.txt` / `chore: añadir <paquete> a aur.txt`.

Reinstalar en otro equipo (lo hace `install.sh`):

```sh
sudo pacman -S --needed - < packages.txt
yay -S --needed - < aur.txt
```
