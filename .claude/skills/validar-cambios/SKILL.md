---
name: validar-cambios
description: Validar en vivo un cambio de los dotfiles (no hay build ni tests) recargando el programa afectado y leyendo sus errores: Hyprland, Quickshell, greeter, bloqueo, notificaciones, herdr, zsh, Neovim, servicios y temas. Usar después de editar cualquier configuración y antes de dar un cambio por terminado.
---

# Validar un cambio

`~/.config/hypr` y `~/.config/quickshell` son symlinks al repo: editar aquí ya aplica.
Usar solo los pasos del programa tocado.

## Hyprland

```sh
hyprctl reload
hyprctl configerrors     # vacío = bien
```

## Quickshell

- `qs` (o `quickshell`) en una terminal: muestra errores de QML y recarga en caliente al
  guardar. Si ya corre como servicio, mirar su salida o lanzar uno de prueba.
- IPC: `qs ipc show` lista objetivos; `qs ipc call <objetivo> <función>` para abrir paneles.
- Notificaciones de prueba:

  ```sh
  busctl --user call org.freedesktop.Notifications /org/freedesktop/Notifications \
    org.freedesktop.Notifications Notify susssasa{sv}i App 0 icono Título Cuerpo 0 0 -- 5000
  ```

- **Bloqueo**: no probarlo bloqueando de verdad (si `WlSessionLock` falla no hay forma de
  entrar). Lanzar una instancia de prueba con `AuthScreen` dentro de una `PanelWindow`.
- **Greeter**: sin greetd, `QS_THEME_DIR=~/.config/theme qs -p greeter.qml` (modo
  demostración). Tras cambiar QML que use el greeter, reinstalarlo con
  `sudo greeter/install.sh` (copia la shell a `/usr/share/quickshell-greeter`; el usuario
  `greeter` no puede leer el home).
- Variables de entorno nuevas (`environment.d`, `hl.env`): reiniciar Quickshell o la sesión
  para que las herede.

## Temas y fuente

`theme <tema>` / `font <familia>` y revisar Quickshell, kitty, Neovim, zsh, Zen (reiniciar
para la paleta), Dolphin y zathura (siguiente PDF).

## Otros

- **herdr**: `herdr config check` y `herdr server reload-config`.
- **zsh**: `zsh -n zsh/.zshrc` y abrir una terminal nueva.
- **Scripts**: `shellcheck <script>`.
- **Neovim**: `nvim --headless "+Lazy! sync" +qa` y `:checkhealth`. En headless la detección
  de kitty de `snacks.image` siempre falla y los errores de `gs`/LaTeX son opcionales.
  Ortografía: tras editar `spell/es.utf-8.add` a mano, `:mkspell! %` para regenerar el `.spl`.
- **Servicios de usuario**: `systemctl --user daemon-reload`,
  `systemctl --user restart <servicio>` y `journalctl --user -u <servicio> -e`.
- **stow**: `stow -n -R -t ~ <paquete>` para ver conflictos sin tocar nada.

Si algo no se puede probar desde aquí (necesita la sesión gráfica o interacción), decirlo
explícitamente en vez de darlo por validado.
