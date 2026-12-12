# Hyprland (configuración en Lua)

`~/.config/hypr` es un symlink a `hypr/.config/hypr/`. Recargar y ver errores: habilidad
`validar-cambios`.

- La config usa la **API Lua de Hyprland** (`hyprland.lua`, objeto global `hl`: `hl.config`, `hl.bind`, `hl.dsp.*`, `hl.window_rule`, `hl.curve`, `hl.animation`...), no el formato clásico `hyprland.conf`. No mezcles sintaxis `.conf` ni inventes funciones: consulta https://wiki.hypr.land. Los despachos desde shell también son Lua: `hyprctl dispatch 'hl.dsp.…'`.
- `hyprland.lua` es el punto de entrada y carga módulos con `require("keybinds")` y `require("animations")`. Las nuevas secciones grandes deben ir en su propio módulo `.lua` y requerirse desde ahí.
- `keybinds.lua` define los programas (`terminal`, `fileManager`, `menu`) y todos los atajos con `mainMod = "SUPER"`. Los scripts de `~/.local/bin` van con ruta completa (`os.getenv("HOME") .. "/.local/bin/…"`): no está en el PATH de Hyprland. Atajos nuevos: habilidad `nuevo-atajo`.
- **El teclado es Dvorak** (en el firmware del teclado): el foco se mueve con `H/S/N/T` (izq/der/arriba/abajo), no con HJKL.
- Distribución de teclado **global**: US internacional (`us` + `intl`, con teclas muertas), fijada en el sistema con `localectl` (`greeter/install.sh`: `set-x11-keymap us pc105 intl` y consola `us-acentos`, ambos con `--no-convert`). `keyboard.lua` la lee de `/etc/vconsole.conf` (`XKB*`, respaldo `us`/`intl`) y la usan el `input` de `hyprland.lua` y el Hyprland del greeter (`/etc/greetd/keyboard.lua`, que copia `greeter/install.sh`). Cambiarla: `localectl` y `hyprctl reload`, sin tocar la config.
- Colores: `local theme = require("theme")` y `theme.rgba(theme.accent, "ee")` → `"rgba(cba6f7ee)"` (`theme.lua` lee la paleta activa; ver `theme/CLAUDE.md`).
- Entorno (`hl.env`): `QT_QPA_PLATFORMTHEME=kde` y `~/.local/share/mise/shims` en el `PATH` (con guarda para no duplicarlo al recargar), repetidos de `environment.d` porque Quickshell lo lanza Hyprland y las apps que abre el lanzador heredan el entorno de Quickshell (`uwsm app` usa el de quien lo llama, no el de systemd).
- Al iniciar (`hyprland.start`): `bluetoothctl power off` (el bluetooth arranca apagado) y dos `wl-paste --watch cliphist store` (texto e imagen) para el historial del portapapeles.
- Workspaces especiales: `scratch` (`SUPER + D`, `SHIFT` mueve la ventana) y `obsidian` (`SUPER + O`): un `hl.on("workspace.created", …)` lanza `uwsm app -- obsidian` si el workspace creado es `special:obsidian` y está vacío (`ws.is_empty`; `on_created_empty` está deprecado) y la regla `obsidian-special` manda ahí toda ventana de Obsidian (clase `md.obsidian.Obsidian`). Las reglas solo se aplican al abrir: una ventana ya abierta antes no se mueve.
- Reglas de ventana flotantes: `satty-float` (clase `com.gabm.satty`, centrado, 80 % de la pantalla) y `localsend-float` (clase `org.localsend.localsend_app`, centrado, 45 % × 70 %).
- `force_default_wallpaper = 0`: el fondo lo pinta Quickshell.
- Inactividad: `hypridle.conf` (formato de hypridle, no Lua; servicio de usuario `hypridle`): a los 10 min bloquea (`loginctl lock-session`, `lock_cmd`) y apaga la pantalla (`hyprctl dispatch 'hl.dsp.dpms({ action = "disable" })'`, `enable` al volver) y a los 30 min suspende. Respeta el `IdleInhibitor` de la cafeína de Quickshell.
- `misc.allow_session_lock_restore = true` por si Quickshell se reinicia con la sesión bloqueada.
