-- obsidian.nvim: notas del vault (enlaces [[...]], diario, etiquetas, backlinks). La ruta y
-- las carpetas salen de config/vault.lua; sin vault en este equipo el plugin no se carga
-- (si no, falla al abrir cualquier markdown: "At least one workspace is required").
local vault = require("config.vault")

-- Abre la nota actual (o la del enlace bajo el cursor) en la app de Obsidian con
-- `:Obsidian open` (URI obsidian://, que el vault reconoce por el nombre de su carpeta) y,
-- como la ventana vive en el workspace especial `obsidian` de Hyprland, lo muestra si está
-- oculto. Si Obsidian no estaba abierto, lo arranca el propio URI.
local function open_in_app()
  local file = vim.api.nvim_buf_get_name(0)
  local root = vault.path and vim.fs.normalize(vault.path) .. "/"
  if not root or vim.fs.normalize(file):sub(1, #root) ~= root then
    vim.notify("Obsidian solo abre notas del vault (" .. (vault.path or "no hay vault") .. ")", vim.log.levels.WARN)
    return
  end
  if vim.bo.modified then
    vim.cmd("silent write")   -- que Obsidian vea lo último
  end
  vim.cmd("Obsidian open")
  if vim.env.HYPRLAND_INSTANCE_SIGNATURE then
    local out = vim.fn.system({ "hyprctl", "monitors", "-j" })
    local ok, monitors = pcall(vim.json.decode, out)
    for _, m in ipairs(ok and monitors or {}) do
      if m.focused and (m.specialWorkspace or {}).name ~= "special:obsidian" then
        vim.fn.jobstart({ "hyprctl", "dispatch", 'hl.dsp.workspace.toggle_special("obsidian")' })
      end
    end
  end
end

return {
  {
    "obsidian-nvim/obsidian.nvim",
    version = "*",
    cond = vault.path ~= nil,
    ft = "markdown",
    cmd = "Obsidian",
    keys = {
      { "<leader>oa", open_in_app, desc = "Abrir en la app de Obsidian" },
      { "<leader>on", "<cmd>Obsidian new<cr>", desc = "Nueva nota" },
      { "<leader>oo", "<cmd>Obsidian quick_switch<cr>", desc = "Buscar nota" },
      { "<leader>os", "<cmd>Obsidian search<cr>", desc = "Buscar en las notas" },
      { "<leader>ot", "<cmd>Obsidian today<cr>", desc = "Nota de hoy" },
      { "<leader>oy", "<cmd>Obsidian yesterday<cr>", desc = "Nota de ayer" },
      { "<leader>ob", "<cmd>Obsidian backlinks<cr>", desc = "Backlinks" },
      { "<leader>ol", "<cmd>Obsidian links<cr>", desc = "Enlaces de la nota" },
      { "<leader>og", "<cmd>Obsidian tags<cr>", desc = "Etiquetas" },
      { "<leader>or", "<cmd>Obsidian rename<cr>", desc = "Renombrar nota" },
      { "<leader>oc", "<cmd>Obsidian toggle_checkbox<cr>", desc = "Alternar casilla" },
    },
    opts = {
      legacy_commands = false, -- solo `:Obsidian <subcomando>`
      workspaces = { { name = vim.fs.basename(vault.path or "notas"), path = vault.path } },
      -- Nombre del archivo = título legible (no el id aleatorio por defecto)
      note_id_func = function(title)
        return require("obsidian.builtin").title_id(title)
      end,
      -- Notas nuevas en la carpeta que usa Obsidian (p. ej. "00 Inbox") o en la raíz
      notes_subdir = vault.notes,
      new_notes_location = vault.notes and "notes_subdir" or "current_dir",
      picker = { name = "snacks.picker" },
      daily_notes = {
        folder = vault.daily,
        date_format = vault.daily_format,
        template = vault.daily_template,
        workdays_only = false,
        default_tags = { "diario" },
      },
      templates = vault.templates and { folder = vault.templates } or nil,
      -- Las imágenes las pega img-clip en la misma carpeta; esto solo afecta a `:Obsidian paste_img`
      attachments = { folder = vault.attachments },
      -- La interfaz (casillas, enlaces, títulos) la pinta render-markdown
      ui = { enable = false },
    },
  },
  {
    "folke/which-key.nvim",
    opts = { spec = { { "<leader>o", group = "obsidian", icon = "󰠮" } } },
  },
}
