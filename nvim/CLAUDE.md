# Neovim (LazyVim)

`nvim/.config/nvim/` → `~/.config/nvim` (symlink). Añadir lenguajes, LSP o extras: habilidad
`nvim-lenguaje`.

## Base

- Estructura del starter de LazyVim: `lua/config/{lazy,options,keymaps,autocmds}.lua` y `lua/plugins/`.
- Los extras se importan en `lazy.lua` (`lang.*`, `linting.eslint`, `formatting.prettier`, `ai.claudecode`), no con `:LazyExtras`, para que sea reproducible; `lazy-lock.json` y `lazyvim.json` se versionan. `rocks` desactivado (sin luarocks).
- Portapapeles compartido con Wayland: `clipboard = "unnamedplus"` explícito en `options.lua` (LazyVim lo quita por SSH y no lo aplica hasta `VeryLazy`, así que en headless sale vacío); el proveedor es `wl-copy`/`wl-paste`, y lo copiado entra en cliphist.
- Splits como el foco Dvorak de Hyprland: `<C-h/s/n/t>` = izq/der/arriba/abajo en modo normal (además de los `<C-h/j/k/l>` de LazyVim), así que `<C-s>` solo guarda en insert/visual y `<C-t>` ya no vuelve de un tag (usar `<C-o>`).
- `plugins/ui.lua`: bufferline desactivado (sin pestañas de buffers arriba; se cambia con `<S-h>/<S-l>` o `<leader>,`).
- `plugins/oil.lua`: oil.nvim abre los directorios (`nvim .`, `-` = directorio del archivo) con los ocultos visibles (`view_options.show_hidden`, `g.` alterna); por eso el explorador de snacks lleva `replace_netrw = false` (sigue en `<leader>e`).

## Tema

- `lua/config/theme.lua` sigue el tema del sistema: traduce `current` con la tabla `schemes` (`catppuccin-mocha` → catppuccin, `gruvbox-dark` y `gruvbox-light` → gruvbox con contraste "hard", `kanagawa` → kanagawa.nvim en su variante "wave"); los plugins están en `plugins/colorscheme.lua`. Antes de aplicarlo pone `background` en `light`/`dark` según la luminancia del `bg` de la paleta (`theme.background()`, que también decide `darkMode` en mermaid), que es lo que distingue las dos variantes de gruvbox; un tema que no esté en la tabla usa `mini.base16` con `color0..15` de su paleta.
- Vigila `~/.config/theme` con `vim.uv.new_fs_event` y recambia en caliente al ejecutar `theme` (respaldo en `FocusGained`).
- Dashboard (`plugins/dashboard.lua`, secciones de snacks): cabecera NEOVIM troceada por columnas, cada letra con un grupo `DashboardLetter1..6` que `theme.highlights()` pinta con los tokens `header_colors` (error, warning, yellow, success, aqua, info) de la paleta activa y redefine en cada `ColorScheme`.

## Claude Code

- Extra `ai.claudecode` (coder/claudecode.nvim) con `lazy = false` en `plugins/claudecode.lua`, porque el servidor WebSocket (el protocolo de la extensión de VS Code, anunciado en `~/.claude/ide/<puerto>.lock`) tiene que estar arrancado para que un Claude Code de otra terminal lo encuentre con `/ide`. `terminal_cmd` es la ruta completa del script `~/.local/bin/claude` (node 24 de mise).
- `<leader>ac` lo abre en un split (terminal de snacks), los diffs se abren en nvim y se aceptan con `<leader>aa` o `:w` (rechazar `<leader>ad`), y `<leader>as` manda la selección (o, en oil, el archivo).

## Markdown y notas

- `plugins/markdown.lua`: render-markdown y markdown-preview vienen del extra; `latex` desactivado.
- `snacks.image` pinta en el buffer las imágenes con el protocolo de kitty y convierte con imagemagick; como snacks solo lo arranca en `BufReadPre`, un `init` lo arranca también en `BufNewFile` (archivos creados desde nvim). En `:checkhealth snacks` los errores de `gs` y LaTeX son opcionales (PDF, fórmulas), y en headless siempre falla la detección de kitty.
- img-clip pega imágenes con `<leader>ip`: fuera del vault en `assets/` junto al `.md` con `![](...)` y dentro, por `dirs[vault]`, en la carpeta de adjuntos del vault con `![[nombre]]`.
- Los bloques ```mermaid los convierte `mmdc` (paquete `mermaid-cli`, trae chromium) con `-c` apuntando a `theme.mermaid_config()`, que escribe `~/.cache/nvim/mermaid-theme.json` (tema `base` con los tokens de la paleta y la fuente); snacks cachea por contenido, así que tras cambiar de tema un diagrama solo se recolorea al editarlo.
- `plugins/obsidian.lua`: obsidian.nvim, fork `obsidian-nvim`, `legacy_commands = false` (solo `:Obsidian <subcomando>`).
  - Vault fuera del repo, detectado por `lua/config/vault.lua`: `$OBSIDIAN_VAULT`, si no `~/Documentos/notas`, si no el primer directorio con `.obsidian/` en `xdg-user-dir DOCUMENTS` (en este equipo `~/Documents/Vault Ingeniería`). Sin vault, `cond = false` y el plugin no se carga, porque obsidian.nvim descarta los workspaces cuya carpeta no existe y sin ninguno falla al abrir cualquier markdown ("At least one workspace is required").
  - Las carpetas las lee de la config del propio vault (`.obsidian/app.json`: notas nuevas y adjuntos; `.obsidian/daily-notes.json`: diario, formato y plantilla), con respaldo `diario/`, `assets/` y fechas moment `YYYY-MM-DD`; nombre de archivo con `builtin.title_id`; `ui.enable = false` porque la interfaz la pinta render-markdown; picker de snacks; atajos en `<leader>o`.
  - `<leader>oa` abre la nota en la app con `:Obsidian open` (URI `obsidian://`, solo notas del vault; guarda antes) y, si `special:obsidian` no está a la vista en el monitor enfocado, lo muestra con `hyprctl dispatch 'hl.dsp.workspace.toggle_special("obsidian")'`.
- Ortografía: `spelllang = es,en`; LazyVim activa `spell` en markdown, texto y commits; `spellfile` apunta a `nvim/.config/nvim/spell/es.utf-8.add` (versionado junto con su `.add.spl` compilado).
- Linter de markdown: `markdownlint-cli2` (del extra) con `nvim/.config/nvim/.markdownlint.yaml` pasado por `--config` al linter (nvim-lint) y al formateo al guardar (conform, que con `--fix` corrige líneas en blanco y tablas); solo se desactiva MD013 (longitud de línea).

## Lenguajes de programación

- Extras `lang.rust` (rustaceanvim; `rust-analyzer` del PATH, de `rustup component add rust-analyzer`, no de mason), `lang.tailwind`, `linting.eslint` (LSP de ESLint, solo en proyectos con config y `eslint` instalado; en TS necesita typescript-eslint en el proyecto) y `formatting.prettier` (también en markdown, por delante de markdownlint; `plugins/web.lua` le añade `--prose-wrap preserve` en markdown para no repartir párrafos).
- `plugins/web.lua`: `html`, `cssls` y `emmet_language_server` por mason.
- Dart/Flutter: `plugins/flutter.lua` con flutter-tools (`flutter_lookup_cmd = "mise where flutter"`, atajos `<leader>F`), y **no** el extra `lang.dart`, porque los dos arrancarían `dartls`.
- `plugins/lang.lua`: `bashls` (también para zsh, que usa el parser de bash), `qmlls` del sistema (`/usr/lib/qt6/bin/qmlls`, `mason = false`), shellcheck/shfmt y parsers `qmljs`, `bash`, `lua`…
- Los parsers de treesitter se compilan con `tree-sitter-cli`; node/npm (para los LSP de mason) vienen de mise.
