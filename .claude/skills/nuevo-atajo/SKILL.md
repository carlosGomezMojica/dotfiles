---
name: nuevo-atajo
description: Añadir o cambiar un atajo de teclado en Hyprland (keybinds.lua), Neovim, herdr o un componente de Quickshell, respetando el teclado Dvorak y sin colisiones, y actualizar COMANDOS.md. Usar siempre que se proponga o cree un atajo.
---

# Añadir o cambiar un atajo

1. **Dvorak**: el teclado es Dvorak (en el firmware). El movimiento es `H/S/N/T`
   (izq/der/arriba/abajo), no HJKL, en Hyprland, Neovim (`<C-h/s/n/t>` en splits), herdr
   (`alt+h/s/n/t`) y las listas de Quickshell (Ctrl+T abajo, Ctrl+N arriba; Ctrl+H/Ctrl+S
   izq/der). Un atajo nuevo debe seguir esa convención.
2. **Buscar colisiones** antes de elegir la tecla:

   ```sh
   grep -n 'hl.bind' hypr/.config/hypr/keybinds.lua   # Hyprland (mainMod = "SUPER")
   grep -rn 'keys\|vim.keymap.set' nvim/.config/nvim/lua   # Neovim
   grep -n '^\S* *=' herdr/.config/herdr/config.toml   # herdr, sección [keys]
   ```

   y la tabla correspondiente de `COMANDOS.md`. En Neovim, comprobar también los de LazyVim
   (`:map <tecla>` o `:lua Snacks.picker.keymaps()`).
3. **Hyprland** (`hypr/.config/hypr/keybinds.lua`, API Lua, nunca sintaxis `.conf`):
   `hl.bind(mainMod .. " + TECLA", hl.dsp.<acción>(…))` con comentario en español. Comandos
   con `hl.dsp.exec_cmd(…)`; scripts de `~/.local/bin` con ruta completa; Quickshell vía
   `qs ipc call <objetivo> <función>`. Despachos desde shell o QML con sintaxis Lua
   (`hyprctl dispatch 'hl.dsp.…'`). Ante la duda, consultar https://wiki.hypr.land.
4. **Quickshell**: si el atajo abre o alterna un componente, exponerlo con un `IpcHandler`
   (en un singleton si el componente se instancia por monitor: no puede repetirse).
5. **Aplicar**: `hyprctl reload` y `hyprctl configerrors` (vacío = bien); herdr con
   `herdr config check` y `herdr server reload-config`; Neovim al reabrir.
6. **Documentar** en `COMANDOS.md` (siempre) y, si cambia un comportamiento descrito, en
   el `CLAUDE.md` del paquete (`hypr/`, `nvim/`, `quickshell/`…).
