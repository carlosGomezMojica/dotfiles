-- Vault de Obsidian de este equipo y sus carpetas, para obsidian.nvim e img-clip.
--
-- Ruta: $OBSIDIAN_VAULT si existe; si no, ~/Documentos/notas; si no, el primer directorio
-- con `.obsidian/` dentro de la carpeta de documentos (xdg-user-dir DOCUMENTS, en este
-- equipo ~/Documents). Sin vault, `path` es nil y obsidian.nvim no se carga.
--
-- Carpetas: las que tenga configuradas el propio vault en Obsidian (`.obsidian/app.json` y
-- `.obsidian/daily-notes.json`); si no, las de siempre (diario/, assets/).
local M = {}

local uv = vim.uv

local function is_dir(path)
  local stat = path and uv.fs_stat(path)
  return stat ~= nil and stat.type == "directory"
end

local function documents_dir()
  local out = vim.fn.systemlist({ "xdg-user-dir", "DOCUMENTS" })
  local dir = vim.v.shell_error == 0 and out[1] or nil
  return is_dir(dir) and dir or vim.fn.expand("~/Documents")
end

local function find_vault()
  local env = vim.env.OBSIDIAN_VAULT
  if env and is_dir(vim.fn.expand(env)) then
    return vim.fn.expand(env)
  end
  local default = vim.fn.expand("~/Documentos/notas")
  if is_dir(default) then
    return default
  end
  local docs = documents_dir()
  local names = {}
  for name, type in vim.fs.dir(docs) do
    if type == "directory" and is_dir(docs .. "/" .. name .. "/.obsidian") then
      table.insert(names, name)
    end
  end
  table.sort(names)
  return names[1] and (docs .. "/" .. names[1]) or nil
end

local function read_json(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return {}
  end
  local decoded_ok, data = pcall(vim.json.decode, table.concat(lines, "\n"))
  return decoded_ok and type(data) == "table" and data or {}
end

-- "" o "/" = raíz del vault; "./" = junto a la nota (Obsidian) -> nil
local function folder(value)
  if type(value) ~= "string" or value == "" or value == "/" or value:sub(1, 2) == "./" then
    return nil
  end
  return (value:gsub("^/", ""):gsub("/$", ""))
end

M.path = find_vault()

if M.path then
  local app = read_json(M.path .. "/.obsidian/app.json")
  local daily = read_json(M.path .. "/.obsidian/daily-notes.json")

  -- Notas nuevas: la carpeta que use Obsidian (p. ej. "00 Inbox") o la raíz
  M.notes = app.newFileLocation == "folder" and folder(app.newFileFolderPath) or nil
  M.attachments = folder(app.attachmentFolderPath) or "assets"
  M.daily = daily.folder and folder(daily.folder) or "diario"
  M.daily_format = daily.format and daily.format ~= "" and daily.format or "YYYY-MM-DD"

  -- Plantilla del diario: Obsidian guarda la ruta sin `.md`; obsidian.nvim pide la
  -- carpeta de plantillas y el nombre por separado
  if type(daily.template) == "string" and daily.template ~= "" then
    local template = daily.template:gsub("%.md$", "") .. ".md"
    if uv.fs_stat(M.path .. "/" .. template) then
      M.templates = vim.fs.dirname(template)
      M.daily_template = vim.fs.basename(template)
    end
  end
end

return M
