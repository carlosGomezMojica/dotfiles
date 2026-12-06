
-------------------
---MIS PROGRAMAS---
-------------------

local terminal = "kitty"
local fileManager = terminal .. " -e yazi" -- yazi es de terminal: necesita abrirse dentro de kitty
local menu = "qs ipc call launcher toggle" -- lanzador propio de Quickshell (Launcher.qml)
local clipboard = "qs ipc call clipboard toggle" -- historial del portapapeles (Clipboard.qml, cliphist)
local lock = "loginctl lock-session" -- bloqueo (Lock.qml; hypridle lo traduce a `qs ipc call lock lock`)
local themePicker = "qs ipc call themes toggle" -- selector de tema y wallpaper (ThemePicker.qml)
local dismissNotifications = "qs ipc call notifications dismissAll" -- cerrar notificaciones (Notifications.qml)
-- Capturas: hyprshot + notificación con editar (satty) / copiar / carpeta. Ruta completa:
-- ~/.local/bin no está en el PATH de Hyprland
local screenshot = os.getenv("HOME") .. "/.local/bin/captura"


------------------
---KEYBINDINGS----
------------------

local mainMod = "SUPER"

local closeWindowBind = hl.bind(mainMod .. " + Q", hl.dsp.window.close())-- close windows
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd(lock)) -- bloquear la sesión

hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("qs ipc call indicators music")) -- reproductor MPD
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'")) -- kill hyprland

hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(themePicker))
hl.bind(mainMod .. " + comma", hl.dsp.exec_cmd(dismissNotifications))

-- Capturas de pantalla: Print región, SHIFT ventana, CTRL pantalla completa
-- (SUPER + SHIFT + P: región, para teclados sin Print)
hl.bind("Print", hl.dsp.exec_cmd(screenshot .. " region"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd(screenshot .. " window"))
hl.bind("CTRL + Print", hl.dsp.exec_cmd(screenshot .. " output"))
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd(screenshot .. " region"))
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal))


hl.bind(mainMod .. " + F", hl.dsp.window.float({ action = "toggle"}))
hl.bind(mainMod .. " + P",hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))

-- Movefocus with mainMod + htns=dvorak
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left"}))
hl.bind(mainMod .. " + S", hl.dsp.focus({ direction = "right"}))
hl.bind(mainMod .. " + N", hl.dsp.focus({ direction = "up"}))
hl.bind(mainMod .. " + T", hl.dsp.focus({ direction = "down"}))

-- switch workspaces with moinMod + [0-9]
--
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT +" .. key, hl.dsp.window.move({ workspace = i}))
end

-- Workspaces especiales (se superponen al actual; las reglas están en hyprland.lua)
-- scratch: el bloc de usar y tirar
hl.bind(mainMod .. " + D", hl.dsp.workspace.toggle_special("scratch"))
hl.bind(mainMod .. " + SHIFT + D", hl.dsp.window.move({workspace = "special:scratch"}))
-- obsidian: abre Obsidian solo la primera vez que se muestra vacío (on_created_empty)
hl.bind(mainMod .. " + O", hl.dsp.workspace.toggle_special("obsidian"))
hl.bind(mainMod .. " + SHIFT + O", hl.dsp.window.move({workspace = "special:obsidian"}))

-- atajos para cambiar el workspace con Super + rueda mouse(raton)
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1"}))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1"}))

-- atajos para cambiar el workspace con Super + Shift + H/S (izq/der en dvorak)
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.focus({ workspace = "e-1"}))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.focus({ workspace = "e+1"}))

-- copiar / pegar con Super + C/V (envia Ctrl + Shift + C/V a la ventana activa)
hl.bind(mainMod .. " + C", hl.dsp.send_shortcut({ mods = "CTRL SHIFT", key = "C"}))
hl.bind(mainMod .. " + V", hl.dsp.send_shortcut({ mods = "CTRL SHIFT", key = "V"}))

-- Historial del portapapeles (elige una entrada y pasa a ser lo copiado; pegar con SUPER + V)
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd(clipboard))

-- Move / resize con click de mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),{mouse = true})
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(),{mouse = true})

-- Teclas multimedia del portátil: volumen y micrófono (wpctl, de wireplumber).
-- locked: funcionan con la pantalla bloqueada; repeating: mantener pulsado repite.
-- El subir tiene tope en 100% (-l 1).
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })

-- Brillo de pantalla (brightnessctl, vía systemd-logind: sin sudo ni grupo video).
-- -e4: escala exponencial, más natural al ojo con poco brillo; -n2: mínimo para no apagar la pantalla.
-- sysfs no avisa a Quickshell de los cambios: el IPC muestra el aviso amarillo (IndicatorBar).
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+ && qs ipc call indicators brightness"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%- && qs ipc call indicators brightness"),                  { locked = true, repeating = true })

-- Requires playerctl
--hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
--hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
--hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
--hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


