-- Hyprland mínimo para el inicio de sesión (greetd lo lanza como el usuario "greeter").
-- Solo muestra el greeter de Quickshell; al iniciar sesión, quickshell termina y este
-- Hyprland se cierra para que greetd arranque la sesión elegida.

hl.env("QS_THEME_DIR", "/var/lib/quickshell-greeter/theme")
hl.env("XCURSOR_SIZE", "24")

-- Misma distribución que la sesión: la global del sistema (keyboard.lua, copiado aquí
-- por greeter/install.sh, la lee de /etc/vconsole.conf)
local kb = dofile("/etc/greetd/keyboard.lua")

hl.config({
    input = {
        kb_layout  = kb.layout,
        kb_variant = kb.variant,
        kb_model   = kb.model,
        kb_options = kb.options,
        touchpad   = { natural_scroll = false },
    },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        disable_splash_rendering = true,
    },
    animations = { enabled = false },
})

hl.on("hyprland.start", function ()
    hl.exec_cmd([[sh -c 'quickshell -p /usr/share/quickshell-greeter/greeter.qml; hyprctl dispatch "hl.dsp.exit()"']])
end)
