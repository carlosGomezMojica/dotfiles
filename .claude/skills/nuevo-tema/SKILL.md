---
name: nuevo-tema
description: Añadir un tema de color nuevo (paleta JSON, wallpapers, colorscheme de Neovim) al paquete theme y comprobar que se aplica en todo el escritorio. Usar al crear, portar o ajustar una paleta completa.
---

# Añadir un tema

1. **Paleta**: copiar una existente y renombrarla:

   ```sh
   cd ~/dotfiles/theme/.config/theme
   cp palettes/catppuccin-mocha.json palettes/<nombre>.json
   ```

   JSON **plano** `"token": "#rrggbb"` (sin anidar: Lua lo parsea con `gmatch`). Rellenar
   **todos** los tokens: los semánticos (`bg`, `border`, `accent`, `muted`, `surface`, `text`,
   `success`, `error`, `warning`, `highlight`, `info`, `aqua`, `yellow`, `panel_border`,
   `border_active_2`, `border_inactive`, `shadow`…) y los de terminal (`foreground`,
   `background`, `cursor`, `color0`…`color15`). Comprobar que no falta ninguno:

   ```sh
   diff <(jq -r 'keys[]' palettes/catppuccin-mocha.json) <(jq -r 'keys[]' palettes/<nombre>.json)
   ```

   Claro u oscuro se deduce solo de la luminancia de `bg` (Neovim, KDE, Zen, iconos).
2. **Wallpapers**: `wallpapers/<nombre>/*.{jpg,png,webp}`. Sin imágenes el selector muestra
   franjas de la paleta y el fondo es el color `bg`.
3. **Neovim**: si el tema tiene colorscheme propio, añadirlo a `M.schemes` en
   `nvim/.config/nvim/lua/config/theme.lua` y su plugin (con `lazy = true` y la variante que
   coincida con el `bg`) en `nvim/.config/nvim/lua/plugins/colorscheme.lua`. Si no, no hacer
   nada: usa `mini.base16` con `color0..15`.
4. **Aplicar y revisar**: `theme <nombre>` (o `SUPER + W`). Mirar Quickshell, bordes de
   Hyprland, kitty, zsh (prompt), Neovim, lazygit, herdr, zathura (al abrir otro PDF), Dolphin
   y Zen (los colores de Zen necesitan reiniciarlo).
5. **Documentar** el tema en la lista de paletas de `theme/CLAUDE.md` y, si tiene colorscheme
   propio, en la tabla `schemes` de `nvim/CLAUDE.md`.
   No cambiar `current` / `wallpaper` en el commit salvo que se quiera dejar como activo.
