---
name: nvim-lenguaje
description: Añadir soporte de un lenguaje, LSP, linter, formateador o extra de LazyVim a Neovim de forma reproducible (lazy.lua, plugins/, mason, treesitter, lazy-lock.json). Usar al configurar un lenguaje o herramienta nueva en nvim.
---

# Añadir un lenguaje o herramienta a Neovim

1. **¿Hay extra de LazyVim?** Importarlo en `nvim/.config/nvim/lua/config/lazy.lua` con
   `{ import = "lazyvim.plugins.extras.<grupo>.<nombre>" }`, antes de `{ import = "plugins" }`.
   **Nunca** con `:LazyExtras` (escribe en `lazyvim.json` y no es reproducible). Revisar que no
   arranque un LSP que ya arranca otro plugin (p. ej. `lang.dart` y flutter-tools, los dos
   `dartls`).
2. **Sin extra o con ajustes**: un archivo en `lua/plugins/` (por tema: `lang.lua`, `web.lua`,
   `flutter.lua`…) con `nvim-lspconfig` `opts.servers`, `conform` `formatters_by_ft`,
   `nvim-lint` `linters_by_ft` y `nvim-treesitter` `ensure_installed`. Comentarios en español
   explicando lo no evidente.
3. **Origen del binario**:
   - de mason (por defecto);
   - del sistema con `mason = false` y ruta explícita si viene de pacman (`qmlls`) o de
     rustup (`rust-analyzer`);
   - herramientas de mise (`flutter`, `node`): por `mise where <herramienta>`, porque nvim
     abierto desde el lanzador no tiene el entorno de zsh.
4. **Instalar sin interfaz** (`:MasonInstall` no existe hasta cargar mason):

   ```sh
   nvim --headless "+Lazy! sync" +qa
   nvim --headless -c 'lua local r=require("mason-registry") r.refresh(function() for _,n in ipairs({"<paquete>"}) do r.get_package(n):install() end end)' -c 'sleep 60' -c qa
   ```

   Los parsers de treesitter se compilan con `tree-sitter-cli`.
5. **Comprobar**: abrir un archivo del lenguaje, `:LspInfo`, `:ConformInfo`,
   `:checkhealth <plugin>`.
6. **Versionar** `lazy-lock.json` (y `lazyvim.json` si cambió) junto con la config. Si el
   lenguaje necesita paquetes del sistema, habilidad `actualizar-paquetes`.
7. **Documentar** en `nvim/CLAUDE.md` y los atajos nuevos en `COMANDOS.md`.
