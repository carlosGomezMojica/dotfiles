-- Distribución de teclado del sistema: la que fija `localectl set-x11-keymap`
-- (en install.sh / greeter/install.sh), leída de /etc/vconsole.conf. Así Hyprland,
-- el greeter, X11 y la consola usan la misma. Si falta el archivo: us + intl.
--   local kb = require("keyboard")  →  kb.layout, kb.variant, kb.model, kb.options

local kb = { layout = "us", variant = "intl", model = "", options = "" }

local f = io.open("/etc/vconsole.conf", "r")
if f then
	local keys = { XKBLAYOUT = "layout", XKBVARIANT = "variant", XKBMODEL = "model", XKBOPTIONS = "options" }
	for line in f:lines() do
		local k, v = line:match("^%s*(XKB%u+)%s*=%s*\"?([^\"]*)\"?%s*$")
		if k and keys[k] then
			kb[keys[k]] = v
		end
	end
	f:close()
end

return kb
