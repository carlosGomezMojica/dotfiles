# Temas, fuente y scripts de apariencia

Paquete stow `theme/`: una sola fuente de colores, wallpapers y fuente compartida por todo el
escritorio. `theme/.config/theme/` → `~/.config/theme` (symlink) y `theme/.local/bin/` →
`~/.local/bin` (directorio real, compartido con el paquete `scripts`). Añadir un tema o un
token: habilidades `nuevo-tema` y `nuevo-token`.

## Paletas

- `.config/theme/palettes/<nombre>.json`: JSON **plano** `"token": "#rrggbb"` (sin anidar: Lua lo parsea con un `gmatch`). Hoy: `catppuccin-mocha`, `gruvbox-dark`, `gruvbox-light`, `kanagawa`.
- `.config/theme/current`: nombre del tema activo.
- `.config/theme/wallpapers/<tema>/*.{jpg,png,webp}`: wallpapers de cada tema (dentro del repo).
- `.config/theme/wallpaper`: wallpaper activo, relativo a `wallpapers/` (o ruta absoluta); vacío = solo el color `bg`. En QML, `Theme.wallpaper` da la ruta absoluta.
- Tokens semánticos: `bg`, `border` (cápsula), `accent` (activo), `muted` (ocupado), `surface` (vacío), `text`, `success`, `error`, `warning`, `highlight` (selección en el lanzador), `info` (azul: bluetooth conectado), `aqua` (medidor de audio), `yellow` (brillo), `panel_border` (borde de las tarjetas de paneles, cuyo fondo es `bg`; en QML `Theme.panelBorder`), `border_active_2`, `border_inactive`, `shadow` (bordes y sombra de ventanas).
- Tokens de terminal: `foreground`, `background`, `cursor`, `color0`…`color15`. Solo los usa el script `theme` para generar `~/.config/kitty/current-theme.conf` (incluido desde `kitty.conf`), así que **no** se repiten en `Theme.qml` ni en `theme.lua`.
- Consumidores: Quickshell (`Theme.qml` lee los archivos con `FileView` + `JsonAdapter` y se actualiza en caliente), Hyprland (`hypr/.config/hypr/theme.lua`), Neovim (`lua/config/theme.lua`), zsh (`zsh/.config/zsh/theme.zsh`). Los valores por defecto (Mocha) están repetidos en `Theme.qml` y `theme.lua` como respaldo.
- Claro u oscuro se deduce de la luminancia de `bg` (Neovim, KDE, Zen, mermaid).

## Script `theme`

- `theme <nombre> [wallpaper]` (sin wallpaper usa la primera imagen del tema; sin argumentos lista los temas). Escribe `current` y `wallpaper`, regenera los colores de kitty (`SIGUSR1` para recargar) y hace `hyprctl reload`. Es la única lógica de "aplicar": el selector de Quickshell lo llama. También llama a `kde-colors`, `zen-colors`, `captura --satty-config` y `greeter-sync`.
- herdr: no genera nada; usa el tema `terminal` (colores de kitty) y `theme`, tras recargar kitty, manda `SIGWINCH` a cada cliente de herdr (no a `herdr server`) para que vuelva a leerlos. herdr trae también `catppuccin`, `gruvbox`, `gruvbox-light` y `kanagawa` propios, pero usarlos obligaría a reescribir `config.toml` (no admite includes).
- zathura: genera `~/.config/zathura/theme` (fondo `bg`, barra `surface`, selección e índice `accent`, búsqueda `yellow`, errores `error`; `recolor` con `bg`/`text` para el modo oscuro con Ctrl+R). zathura no recarga solo: se aplica al abrir el siguiente PDF.

## `kde-colors` (Dolphin / apps KDE)

Genera `~/.local/share/color-schemes/Theme.colors` desde la paleta (formato `r,g,b`) y reemplaza los grupos `[Colors:*]` y `[WM]` de `~/.config/kdeglobals` (sin tocar las fuentes de `font`), con `widgetStyle=Breeze` e iconos `breeze-dark`/`breeze` según la luminancia de `bg`. Tokens: fondo de ventana y vista `bg` (alterno `border`), botones y tooltips `surface`, texto `text`/`muted`, foco y selección `accent` (texto de la selección `bg`), enlaces `info`, negativo/neutro/positivo `error`/`warning`/`success`. Avisa a las apps abiertas con la señal D-Bus `org.kde.KGlobalSettings.notifyChange` (0 = paleta).

## `zen-colors` (Zen Browser)

En cada perfil de `~/.config/zen/profiles.ini` genera `chrome/theme.css` con las variables de Zen (`--zen-primary-color` `accent`, `--zen-colors-*` y paneles `surface`/`bg`/`border`, `--zen-main-browser-background` `bg`, texto `text`, enlaces `info`; nombres sacados de `zen-styles/zen-theme.css` del `omni.ja`), todas con `!important` porque el degradado del espacio de trabajo va como estilo en línea en `:root`. Añade `@import "theme.css";` al principio de `chrome/userChrome.css` si falta, y en `user.js` reescribe solo el bloque entre `// theme: inicio` y `// theme: fin` (`toolkit.legacyUserProfileCustomizations.stylesheets` y `zen.view.window.scheme = 2`, automático). Claro/oscuro va en vivo: según la luminancia de `bg` pone `gsettings … color-scheme prefer-light|prefer-dark`, que el portal anuncia y Zen sigue sin reiniciar; los colores de la paleta (userChrome) sí necesitan reiniciar Zen. Solo la interfaz, no las webs (`layout.css.prefers-color-scheme.content-override` no se toca).

## `font`

`font` lista las familias (`fc-list : family`, primer nombre) y `font <familia>` la aplica a todo: escribe `~/.config/theme/font` (Quickshell se actualiza solo), genera `~/.config/fontconfig/conf.d/50-theme-font.conf` (la familia por delante en sans-serif, serif y monospace: navegador y apps sin fuente propia), `~/.config/kitty/current-font.conf` (incluido desde `kitty.conf`, recarga con SIGUSR1), GTK con `gsettings` (font-name, monospace-font-name, document-font-name) y Qt/KDE con `kwriteconfig6` en `kdeglobals`. Tamaño 11 (`FONT_SIZE` para cambiarlo). Los archivos generados no están en el repo. Conviene una Nerd Font: los iconos de Quickshell son sus glifos.

## `captura`

`captura region|window|output` (atajos `Print`, `SHIFT + Print`, `CTRL + Print` y `SUPER + SHIFT + P` con ruta completa en `keybinds.lua`). Usa `hyprshot --silent` (guarda en `~/Imágenes/Capturas` y copia al portapapeles) y manda su propia notificación con `notify-send -c screenshot -h string:image-path:… -A default/edit/copy/folder --wait -t 0`: según la acción abre satty sobre el archivo, vuelve a copiarlo o abre la carpeta. satty abre flotante (regla `satty-float` en `hyprland.lua`). `captura --satty-config` genera `~/.config/satty/config.toml` (colores del tema y fuente de `~/.config/theme/font`); lo llaman `theme` y `font`.

## `greeter-sync`

Copia a `/var/lib/quickshell-greeter` tema, fuente, wallpaper, usuario y avatar para el greeter (que no puede leer el home); lo llaman `theme` y `font`. Ver `quickshell/CLAUDE.md`.
