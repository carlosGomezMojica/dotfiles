# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Idioma

Todo el contexto de este repositorio es en español: responde, comenta el código y escribe los mensajes de commit en español (los commits siguen Conventional Commits, p. ej. `feat(hypr): ...`, `chore: ...`).

## Qué es este repositorio

Dotfiles personales para **Arch Linux + Hyprland**, con **Quickshell** como barra/shell/fondo y un paquete `theme` con las paletas de color y los wallpapers compartidos. No hay build, lint ni tests: los "cambios" se validan recargando los programas en vivo.

## Sistema de trabajo (EGM)

Todo cambio en el repo sigue la habilidad `flujo-egm` (Elephant-Goldfish Model): descubrir → plan (checklist) → revisión del plan → `exec` → implementación → revisión del diff → cierre.

| Quién | Modelo | Rol | Cómo se invoca |
|---|---|---|---|
| **Director** | Opus (hilo principal) | Elephant: planea, decide qué se delega, escribe requisitos y checklist, revisa todo lo que devuelven los demás, lo verifica en el código, valida en vivo y hace commit | Esta sesión (`/model opus`) |
| **Lector** | Haiku | Leer documentación (los `CLAUDE.md`, `COMANDOS.md`, wiki de Hyprland, docs de Quickshell/LazyVim) y el código afectado; resume con `archivo:línea` o URL | Agente `lector-haiku` (`.claude/agents/`) |
| **Implementador** | Sonnet | Programar el checklist aprobado, nada más | Agente `implementador-sonnet` (`.claude/agents/`) |
| **Revisores Goldfish** | Codex (con su plugin EGM) | Revisar plan, diseño y diff con contexto limpio, en solo lectura | `.claude/scripts/codex-goldfish.sh` (reglas para Codex en `AGENTS.md`) |

- Lo que reporta un subagente o Codex es un insumo, no un hecho: Opus lo verifica en el código antes de que acabe en un checklist, un commit o una respuesta.
- No se edita código hasta que el usuario dé `exec` sobre un checklist revisado por Codex. Excepción: cambios triviales (una línea, documentación) si el usuario acepta la ruta Directo.
- Si Codex no está disponible, **no** se sustituye por una revisión en el mismo hilo: se avisa y el usuario decide (esperar o usar los revisores `egm:egm-*` de Claude).
- Las decisiones de diseño (tecla, color, ubicación, comportamiento) se le preguntan al usuario con opciones concretas y una recomendada.
- Artefactos de cada tarea en `.egm/<AAAA-MM-DD>-<tarea>/` (oculto para que `install.sh` no lo enlace con stow; los `.codex_*` en bruto no se versionan).
- Nunca push; commit solo con aprobación, `git add` con rutas explícitas.

## Documentación por directorio

Los paquetes grandes tienen su propio `CLAUDE.md` con el detalle; léelo antes de tocar ese paquete:

- `hypr/CLAUDE.md`: Hyprland (API Lua, módulos, teclado, workspaces especiales, reglas, hypridle).
- `quickshell/CLAUDE.md`: barra, paneles, lanzador, notificaciones, reproductores, bloqueo y greeter.
- `nvim/CLAUDE.md`: Neovim con LazyVim (tema, Claude Code, markdown y Obsidian, lenguajes).
- `theme/CLAUDE.md`: paletas, tokens y los scripts `theme`, `font`, `kde-colors`, `zen-colors`, `captura` y `greeter-sync`.
- `zsh/CLAUDE.md`: zsh, powerlevel10k y alias.
- `system/CLAUDE.md`: snapper, snap-pac y el menú de Limine con snapshots.

`.stowrc` (raíz) pasa `--ignore=CLAUDE\.md` a stow para que esos archivos no se enlacen en `$HOME` (`zsh/CLAUDE.md` acabaría como `~/CLAUDE.md`). Ejecutar stow siempre desde la raíz del repo, que es donde lo lee.

## Habilidades (procedimientos)

Las tareas repetibles están en `.claude/skills/`; usar la habilidad en vez de improvisar los pasos:

- `validar-cambios`: recargar y comprobar lo editado (Hyprland, Quickshell, greeter, bloqueo, notificaciones, herdr, zsh, Neovim, servicios). Siempre antes de dar un cambio por terminado.
- `nuevo-paquete`: versionar la config de un programa como paquete stow (directorios reales, `--no-folding`, `install.sh`).
- `nuevo-script`: añadir un comando a `~/.local/bin` (paquete `scripts` o `theme`).
- `nuevo-atajo`: añadir o cambiar un atajo (Dvorak, colisiones, `COMANDOS.md`).
- `nuevo-tema` y `nuevo-token`: añadir una paleta o un token de color semántico.
- `nvim-lenguaje`: añadir un lenguaje, LSP, linter, formateador o extra de LazyVim.
- `actualizar-paquetes`: regenerar `packages.txt` y `aur.txt`.
- `p10k-reconfigurar`: volver a ejecutar `p10k configure` sin perder los colores del tema.

## Reglas que valen en todo el repo

- **El teclado es Dvorak** (en el firmware): el movimiento es `H/S/N/T` (izq/der/arriba/abajo), no HJKL, en Hyprland, Neovim, herdr y las listas de Quickshell. Tenlo en cuenta al proponer atajos y evita colisiones con los existentes.
- Hyprland se configura con su **API Lua** (`hl.*`), nunca con sintaxis `hyprland.conf`; también los despachos desde shell o QML (`hyprctl dispatch 'hl.dsp.…'`). Consulta https://wiki.hypr.land en vez de inventar funciones.
- Los colores salen siempre de la paleta activa (`Theme` en QML, `require("theme")` en Lua, archivos generados por `theme`, nombres ANSI): nunca hex fijos en componentes ni configs.
- `COMANDOS.md` (raíz) es la referencia de todos los atajos y comandos (Hyprland, Quickshell e IPC, scripts, zsh, Neovim): al añadir o cambiar uno, actualízala también.
- `~/.config/hypr`, `~/.config/quickshell`, `~/.config/nvim`, `~/.config/theme` y `~/.config/zsh` son symlinks a este repo: editar aquí aplica directamente en el sistema.

## Paquetes de GNU Stow

Cada directorio de primer nivel (salvo `greeter` y `system`) es un paquete de `stow` que replica la ruta relativa a `$HOME`:

- `hypr/`, `quickshell/`, `nvim/`, `theme/`, `zsh/`: ver su `CLAUDE.md`.
- `kitty/.config/kitty/` → `~/.config/kitty` (solo `kitty.conf`; el directorio es real, así que el `current-theme.conf` y `current-font.conf` generados quedan fuera del repo).
- `scripts/.local/bin/` → `~/.local/bin`: scripts de automatización que no son del tema (los del tema siguen en `theme/.local/bin`; los dos paquetes comparten `~/.local/bin`, que por eso es un directorio real).
  - `gitSyncBranch [-r remoto] [-u] [-n]`: `git fetch --prune` y crea con `--track` cada rama remota que falte en local; con `-u` avanza por fast-forward las que existen (la actual con `merge --ff-only`, el resto con `update-ref`; nunca las divergentes ni las abiertas en otro worktree).
  - `claude`: ejecuta el Claude Code instalado con npm en node 24 de mise (`mise where node@24`), aunque el proyecto fije otra versión de node; lo usan zsh (alias) y claudecode.nvim (`terminal_cmd` con la ruta completa).
  - `codex`: el alias de zsh ejecuta `@openai/codex` con el intérprete de Node 24 de mise sin cambiar el PATH del proyecto.
  - `ww update [-n]`: `git fetch` de la rama con su ref explícita y avance solo por fast-forward (nunca `stash`, `reset`, `clean`, `checkout`, `rebase` ni push); para si hay HEAD suelto, rama sin upstream, operación a medias, divergencia, choque con archivos modificados, nuevos o ignorados, o si el remoto elimina la paleta o el wallpaper activos. Antes del merge guarda en `~/.local/state/ww/<fecha>/` los commits sin subir, los archivos modificados y nuevos, el índice y el estado, y crea un snapshot de `/home` con snapper (sin él no hay merge). `theme/.config/theme/{current,wallpaper,font}` mandan los locales (registro `.git/ww/avance/`, que se completa tras el merge o al volver a ejecutar `ww`; también para si el remoto modifica un archivo que borraste en local). Un bloqueo `flock` en `~/.local/state/ww/bloqueo` impide dos `ww update` a la vez (`-n` no bloquea). Después ejecuta `system/actualizar.sh` (ver `system/CLAUDE.md`). `-n` solo hace el fetch.
  - `p12-pfx <archivo.p12> <clave>`: crea `<archivo>.pfx` junto al original con la misma clave (`openssl pkcs12`, con `-legacy` si el `.p12` usa algoritmos antiguos; la clave va por `env:` y el PEM intermedio solo en memoria; no sobrescribe).
- `herdr/.config/herdr/config.toml` → herdr (`herdr-bin`, AUR). **Enlazar con `~/.config/herdr` como directorio real** (como kitty): ahí deja sockets, logs y la sesión. Atajos sin prefijo en `[keys]` (`alt+1..9` pestañas, `alt+up/down` espacios de trabajo, `alt+h/s/n/t` foco entre paneles). Colores: `theme.name = "terminal"`, que toma la paleta ANSI de kitty (y por tanto la del tema activo).
- `lazygit/.config/lazygit/config.yml` → colores con nombres ANSI (`green`, `blue`…), no hex, para que sigan al tema como kitty.
- `mise/.config/mise/config.toml` → herramientas de mise globales (node, flutter; `mise use -g <herramienta>` lo reescribe aquí: el formato largo de `flutter` lo genera mise, no tocarlo) y `mise/.config/environment.d/mise.conf` → `~/.local/share/mise/shims` en el PATH de la sesión (repetido con `hl.env` en `hyprland.lua`: sin ello nvim abierto desde el lanzador no ve node/dart/flutter). `mise activate zsh` en `.zshrc` cambia versiones por proyecto (`mise.toml`). Rust no va con mise: `rustup` de pacman (toolchains en `~/.rustup`, versión por proyecto con `rust-toolchain.toml`).
- `qt/.config/environment.d/qt.conf` → `QT_QPA_PLATFORMTHEME=kde` (plasma-integration + estilo Breeze) para que Dolphin y las apps Qt/KDE lean colores, fuente e iconos de `kdeglobals`. También como `hl.env` en `hyprland.lua` (ver `hypr/CLAUDE.md`). Tras añadir la variable hay que reiniciar Quickshell (o la sesión) para que la herede.
- `zathura/.config/zathura/zathurarc` → **enlazar teniendo `~/.config/zathura` como directorio real** (como kitty): incluye `theme`, que genera el script `theme` y queda fuera del repo. Es la app por defecto de `application/pdf` (`xdg-mime default org.pwmt.zathura-pdf-mupdf.desktop application/pdf`, en `~/.config/mimeapps.list`, fuera del repo).
- `yazi/.config/yazi/yazi.toml` → opener `pdf` (`zathura %s`, `orphan = true`) puesto delante de las reglas por defecto con `[open] prepend_rules` por `mime = "application/pdf"`. Yazi 26 usa `%s`/`%s1` en `run`, no `$@`.
- `bluetooth/.config/systemd/user/bt-agent.service` → agente de BlueZ (`bt-agent --capability=NoInputNoOutput`, de `bluez-tools`). Quickshell no registra agente y sin uno el emparejamiento se queda a medias (`Paired: no`) y la conexión se cae. Activar con `systemctl --user enable --now bt-agent`.
- `mpd/.config/mpd/mpd.conf` y `mpd/.config/systemd/user/mpd-mpris.service.d/restart.conf` → **enlazar con `stow --no-folding mpd`**: systemd ignora un directorio `*.service.d` que sea un symlink (solo acepta el archivo enlazado dentro de un directorio real). El drop-in reinicia siempre `mpd-mpris` y fuerza TCP 127.0.0.1:6600, porque prefiere el socket de `mpd.socket`, donde MPD no escucha.
- LocalSend (`localsend-bin`, AUR): sin paquete stow, porque sus ajustes (`~/.local/share/org.localsend.localsend_app/shared_preferences.json`) van mezclados con la identidad del equipo (alias, certificado y huella). Solo la regla `localsend-float` en `hyprland.lua`. Usa el puerto 53317 (TCP/UDP, multicast); hoy no hay cortafuegos activo, pero si se añade hay que abrirlo.
- `greeter/`: greetd + Quickshell, lo instala `greeter/install.sh` con sudo (ver `quickshell/CLAUDE.md`).

## Instalación

`install.sh` (raíz, como usuario, re-ejecutable):

1. Instala `packages.txt` y `aur.txt` (compila `yay-bin` si falta; filtra `-debug` y deja los `limine-*` para su script). No mezclar paquetes AUR en `packages.txt`, o el `pacman -S` falla.
2. Configura snapper y snap-pac, y llama a `system/limine-snapshots.sh` (ver `system/CLAUDE.md`).
3. Enlaza con stow todos los directorios de primer nivel salvo `greeter` y `system` (`stow -n` antes; `mpd` con `--no-folding`; crea reales `~/.config/{kitty,zathura,herdr,systemd/user,environment.d}` y `~/.local/bin`).
4. Habilita servicios y ejecuta `theme`, `font` y `greeter/install.sh --enable`.

Un paquete stow nuevo entra solo; un servicio o un paso nuevo hay que añadirlo a `install.sh` (habilidad `nuevo-paquete`).
