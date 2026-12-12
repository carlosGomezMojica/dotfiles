---
name: nuevo-paquete
description: Añadir una herramienta nueva a los dotfiles como paquete de GNU Stow (config en <herramienta>/.config/<herramienta>/, enlace, install.sh y documentación). Usar al versionar la configuración de un programa nuevo o al mover archivos de un paquete existente.
---

# Añadir un paquete stow

Cada directorio de primer nivel del repo es un paquete que replica la ruta relativa a `$HOME`.

1. **Crear la estructura**: `<herramienta>/.config/<herramienta>/<archivo>` (o la ruta que use el
   programa, p. ej. `zsh/.zshrc`). Copiar ahí la config real si ya existe y borrar el original
   antes de enlazar (stow no pisa archivos reales).
2. **Decidir cómo se enlaza**:
   - Si el programa escribe archivos generados, sockets, logs o sesión en su directorio
     (como kitty, zathura y herdr), el directorio de destino tiene que ser **real**: crearlo
     antes de `stow` y añadirlo al `mkdir -p ~/.config/{…}` del paso 5 de `install.sh`.
   - Si hay un `*.service.d` de systemd, va con `--no-folding` (systemd ignora un drop-in
     enlazado como directorio): añadir el paquete a la condición de `flags` de `install.sh`,
     como `mpd`.
   - Si los ajustes van mezclados con datos o identidad del equipo (como LocalSend), no crear
     paquete: solo versionar lo que no es personal (reglas de ventana, etc.).
3. **Enlazar** en seco y luego de verdad:

   ```sh
   cd ~/dotfiles && stow -n -R -t ~ <paquete>   # comprobar conflictos
   stow -R -t ~ <paquete>                       # crear o re-enlazar
   stow -D -t ~ <paquete>                       # quitar (si hace falta deshacer)
   ```

4. **`install.sh`**: el paquete entra solo en el bucle de stow. Hay que añadir a mano:
   servicios (`systemctl --user enable …` en el paso 6), directorios reales, pasos de
   configuración (`xdg-mime`, `chsh`…).
5. **Paquetes del sistema**: si el programa no está en `packages.txt` / `aur.txt`, usar la
   habilidad `actualizar-paquetes`.
6. **Colores**: si el programa admite colores, que sigan al tema (ver `theme/CLAUDE.md`):
   nombres ANSI (lazygit), tema `terminal` (herdr) o un archivo generado por el script `theme`.
   Nunca hex fijos.
7. **Documentar**: una entrada en la lista de paquetes del `CLAUDE.md` raíz (ruta → destino y lo no
   evidente) y, si trae atajos o comandos, en `COMANDOS.md`. Si el paquete es grande, mejor su
   propio `<paquete>/CLAUDE.md` (stow no lo enlaza por el `.stowrc` de la raíz; ejecutar stow
   siempre desde ahí) y una línea en la lista "Documentación por directorio" del raíz.
8. Validar con la habilidad `validar-cambios`.
