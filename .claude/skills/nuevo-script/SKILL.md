---
name: nuevo-script
description: Añadir un script ejecutable a ~/.local/bin desde los dotfiles (paquete scripts o theme), con su documentación y, si hace falta, su atajo de Hyprland. Usar al crear o renombrar un comando de automatización personal.
---

# Añadir un script a `~/.local/bin`

1. **Elegir el paquete**:
   - `theme/.local/bin/`: si aplica colores, fuente o wallpaper (lo llaman `theme` o `font`).
   - `scripts/.local/bin/`: el resto de automatizaciones.
   Los dos comparten `~/.local/bin`, que es un directorio real: no convertirlo en symlink.
2. **Escribirlo**: shebang (`#!/bin/sh` o `#!/usr/bin/env bash` con `set -euo pipefail`),
   comentario inicial con uso y propósito en español, mensajes de error a stderr con el nombre
   del script y `exit` distinto de 0. Sin secretos en argumentos visibles (`ps`): pasarlos por
   entorno o stdin, como `p12-pfx`. No sobrescribir archivos del usuario sin preguntar.
3. `chmod +x` y `cd ~/dotfiles && stow -R -t ~ <paquete>`.
4. Comprobar con `shellcheck <script>` y probarlo a mano.
5. **Si lo usa Hyprland o Quickshell**: llamarlo con la ruta completa
   (`os.getenv("HOME") .. "/.local/bin/<script>"`), porque `~/.local/bin` no está en el PATH de
   Hyprland (sí en el de zsh, que lo añade `.zshrc`). Para un atajo, usar la habilidad
   `nuevo-atajo`.
6. **Si lo usa `theme` o `font`**: añadir la llamada en el script correspondiente y en el paso 8
   de `install.sh` no hace falta nada (lo ejecutan ellos).
7. **Documentar**: en la entrada `scripts/.local/bin` del `CLAUDE.md` raíz o en `theme/CLAUDE.md`,
   con la sinopsis y lo no evidente; en `COMANDOS.md`, la sección de scripts.
