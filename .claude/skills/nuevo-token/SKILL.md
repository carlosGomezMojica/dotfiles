---
name: nuevo-token
description: Añadir un token de color semántico nuevo al sistema de temas (todas las paletas, Theme.qml, theme.lua y theme/CLAUDE.md). Usar cuando un componente necesita un color que ningún token existente expresa.
---

# Añadir un token semántico

Antes, comprobar que de verdad hace falta: reutilizar `accent`, `muted`, `surface`, `info`,
`aqua`, `yellow`, etc. si el significado encaja. Los tokens de terminal (`color0..15`…) no se
añaden aquí: solo los usa el script `theme`.

1. **Todas las paletas** (`theme/.config/theme/palettes/*.json`): añadir `"<token>": "#rrggbb"`
   con un valor adecuado a cada tema. Ninguna puede quedarse sin él.
2. **Quickshell** (`quickshell/.config/quickshell/Theme.qml`), en dos sitios:
   - la propiedad pública en camelCase: `readonly property color <tokenCamel>: colors.<token>`;
   - el valor por defecto (Mocha) en el `JsonAdapter`: `property string <token>: "#rrggbb"`.
3. **Hyprland** (`hypr/.config/hypr/theme.lua`): el valor por defecto (Mocha) sin `#` en la
   tabla de respaldo, alineado con los demás.
4. **Neovim** (`nvim/.config/nvim/lua/config/theme.lua`) y scripts (`theme`, `kde-colors`,
   `zen-colors`, `captura`, `zsh/.config/zsh/theme.zsh`): solo si lo van a usar; leen la paleta
   directamente.
5. **Documentar** en la lista de tokens semánticos de `theme/CLAUDE.md` con su uso.
6. **Probar**: aplicar cada tema con `theme <nombre>` y comprobar el componente; `qs` en una
   terminal avisa si una propiedad no existe.
