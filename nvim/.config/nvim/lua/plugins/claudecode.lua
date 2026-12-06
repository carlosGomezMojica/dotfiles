-- claudecode.nvim (extra ai.claudecode en config/lazy.lua): nvim hace de IDE para Claude Code con
-- el protocolo de la extensión de VS Code. Claude Code se abre en un split (<leader>ac) o, desde
-- otra terminal, se conecta con `/ide`; ve el archivo y la selección actuales y abre los diffs aquí
return {
  {
    "coder/claudecode.nvim",
    -- Sin cargar al arrancar, el servidor no existe hasta pulsar un atajo y `/ide` no ve este nvim
    lazy = false,
    -- Ruta completa: abierto desde el lanzador, nvim no tiene ~/.local/bin en el PATH y el shim
    -- de mise buscaría claude en la versión de node del proyecto (el script fija node 24)
    opts = { terminal_cmd = vim.fn.expand("~/.local/bin/claude") },
  },
}
