# Comandos y atajos

Referencia de todo lo que hay configurado en estos dotfiles. `SUPER` es la tecla Windows; el teclado es **Dvorak** (en su firmware; el sistema usa US internacional, que se cambia con `sudo localectl --no-convert set-x11-keymap us pc105 <variante>` y `hyprctl reload`), por eso el movimiento usa `H/S/N/T` (izquierda / derecha / arriba / abajo) en lugar de HJKL.

## Hyprland (escritorio)

### Programas y paneles

| Atajo | Función |
| --- | --- |
| `SUPER + RETURN` | Abrir terminal (kitty) |
| `SUPER + E` | Gestor de archivos (yazi en kitty) |
| `SUPER + A` | Lanzador de aplicaciones |
| `SUPER + W` | Selector de tema y wallpaper |
| `SUPER + SHIFT + V` | Historial del portapapeles |
| `SUPER + ,` | Cerrar todas las notificaciones |
| `SUPER + L` | Bloquear la sesión |
| `SUPER + M` | Reproductor de música (MPD) |
| `SUPER + SHIFT + M` | Salir de Hyprland |

### Ventanas y workspaces

| Atajo | Función |
| --- | --- |
| `SUPER + Q` | Cerrar la ventana |
| `SUPER + F` | Alternar ventana flotante |
| `SUPER + P` | Pseudo-tiling |
| `SUPER + J` | Cambiar la orientación del split |
| `SUPER + H / S / N / T` | Foco a la izquierda / derecha / arriba / abajo |
| `SUPER + 1…0` | Ir al workspace 1…10 |
| `SUPER + SHIFT + 1…0` | Mover la ventana al workspace 1…10 |
| `SUPER + SHIFT + H / S` | Workspace anterior / siguiente |
| `SUPER + rueda` | Workspace anterior / siguiente |
| `SUPER + D` | Mostrar / ocultar el workspace especial `scratch` |
| `SUPER + SHIFT + D` | Mover la ventana a `scratch` |
| `SUPER + O` | Mostrar / ocultar el workspace especial `obsidian` (abre Obsidian si está vacío) |
| `SUPER + SHIFT + O` | Mover la ventana a `obsidian` |
| `SUPER + clic izquierdo` (arrastrar) | Mover ventana |
| `SUPER + clic derecho` (arrastrar) | Redimensionar ventana |

### Portapapeles

| Atajo | Función |
| --- | --- |
| `SUPER + C` | Copiar (envía `Ctrl+Shift+C`, vale también en la terminal) |
| `SUPER + V` | Pegar (envía `Ctrl+Shift+V`) |
| `SUPER + SHIFT + V` | Historial: `↑↓` / `Ctrl+N/T` moverse, `Enter` copia, `Shift+Supr` borra, `Esc` cierra |

### Capturas de pantalla

| Atajo | Función |
| --- | --- |
| `Print` o `SUPER + SHIFT + P` | Captura de una región |
| `SHIFT + Print` | Captura de una ventana |
| `CTRL + Print` | Captura de la pantalla completa |

Se guardan en `~/Imágenes/Capturas` y se copian al portapapeles. La notificación ofrece **EDITAR** (satty), **COPIAR** y **CARPETA**.

### Teclas multimedia

| Tecla | Función |
| --- | --- |
| Subir / bajar volumen | ±5 % (tope en 100 %) |
| Silenciar | Silenciar la salida de audio |
| Silenciar micrófono | Silenciar la entrada |
| Subir / bajar brillo | ±5 % |

## Quickshell (barra y paneles)

La cápsula de abajo a la izquierda (símbolo de apagado) muestra al pasar el ratón **bloquear, cerrar sesión, suspender, hibernar, reiniciar y apagar**; todas salvo bloquear piden un segundo clic para confirmar.

### Teclas dentro de los paneles

| Panel | Teclas |
| --- | --- |
| Lanzador | `↑↓`, `Ctrl+T` (abajo), `Ctrl+N` (arriba), `Ctrl+J/K`; `Enter`/`Tab` abre; `Esc` cierra. Escribe `/font` para cambiar la fuente |
| Selector de tema | `←→`, `Ctrl+H` / `Ctrl+S`, rueda o clic; `Enter` aplica; `Esc` cierra |
| Reproductor MPD: menú y listas | `↑↓`, `Ctrl+N` / `Ctrl+T` mueven; `→`, `Ctrl+S` o `Enter` entran; `←`, `Ctrl+H` o `Esc` vuelven (MENU); `A` acciones (renombrar o borrar una lista, quitar canción o álbum de ella) |
| Reproductor MPD: cover flow | `←→`, `Ctrl+H` / `Ctrl+S` o rueda; `Enter` o `↓` abre las canciones del álbum; `A` o clic derecho: añadir el álbum a una lista |
| Reproductor MPD: reproduciendo | `Espacio` pausa; `←→` canción anterior / siguiente; la rueda del ratón o el anillo ajustan el volumen un 2 %; `P` abre «Reproduciendo» desde cualquier pantalla; `A` o clic derecho en la carátula o el texto: añadir a una lista |
| Reproductor MPD: acciones y nombre | `A` o mantener el centro / clic derecho abren las acciones; en «Nombre» se escribe, `Enter` guarda y `Esc` cancela; en «Confirmar» está seleccionado Cancelar |
| Red (contraseña) | `Enter` conecta, `Esc` cancela |
| Calendario | Clic en un día lo selecciona; `Enter` añade o guarda la tarea / nota; `Esc` cancela la edición, vacía el campo o, vacío, cierra el panel |

### Comandos IPC (`qs ipc call <destino> <función>`)

| Comando | Función |
| --- | --- |
| `qs ipc call launcher toggle\|open\|close` | Lanzador |
| `qs ipc call launcher openWith <texto>` | Abrir el lanzador con un texto escrito (p. ej. `/font`) |
| `qs ipc call themes toggle\|open\|close` | Selector de tema |
| `qs ipc call clipboard toggle\|open\|close` | Historial del portapapeles |
| `qs ipc call notifications dismissAll\|dismissLatest` | Cerrar todas / la última notificación |
| `qs ipc call lock lock` | Bloquear (normalmente con `loginctl lock-session`) |
| `qs ipc call caffeine toggle\|on\|off` | Cafeína: impide apagar la pantalla y suspender |
| `qs ipc call indicators volume\|brightness` | Mostrar el aviso de volumen / brillo |
| `qs ipc call indicators media` | Mostrar la alerta de lo que suena |
| `qs ipc call indicators music` | Abrir / cerrar el reproductor en la pestaña MPD (`SUPER + M`) |

## Scripts (`~/.local/bin`)

| Comando | Función |
| --- | --- |
| `theme` | Listar los temas (el activo con `*`) |
| `theme <tema> [wallpaper]` | Aplicar tema y wallpaper a todo (Hyprland, Quickshell, kitty, zsh, nvim, zathura, KDE, greeter) |
| `font` | Listar las fuentes instaladas |
| `font "<familia>"` | Aplicar la fuente a todo el escritorio |
| `captura region\|window\|output` | Captura de pantalla con notificación |
| `captura --satty-config` | Regenerar la config de satty con el tema |
| `kde-colors` | Regenerar los colores de las apps KDE/Qt (lo llama `theme`) |
| `gitSyncBranch [-r remoto]` | Traer las ramas del remoto (origin) y crear en local las que falten, con el mismo nombre y siguiéndolas |
| `gitSyncBranch -u` | Además avanzar (solo fast-forward) las ramas locales que vayan por detrás; las divergentes no se tocan |
| `gitSyncBranch -n` | En seco: mostrar qué haría |
| `p12-pfx <archivo.p12> <clave>` | Convertir un certificado `.p12` en `.pfx` con la misma clave (openssl; lee también los `.p12` antiguos con `-legacy`) |
| `ww update` | Traer el repositorio por fast-forward y ejecutar `system/actualizar.sh` (stow, `yay -Syu`, paquetes que falten, tema si cambió). Antes guarda una copia de lo no subido en `~/.local/state/ww/<fecha>/` y un snapshot de `/home` |
| `ww update -n` | En seco: solo `git fetch`; muestra qué llegaría, qué se copiaría y qué haría `actualizar.sh` |
| `greeter-sync` | Copiar tema, fuente y wallpaper a la pantalla de inicio (lo llaman `theme` y `font`) |

### Diario del calendario (`~/.config/quickshell/scripts/diario.py`)

Lo lanza el panel del calendario; cada orden imprime una línea JSON. `FECHA` es `AAAA-MM-DD`.

| Comando | Función |
| --- | --- |
| `/usr/bin/python3 ~/.config/quickshell/scripts/diario.py leer FECHA` | Tareas y notas del día |
| `… diario.py anadir-tarea FECHA RUTA TEXTO` | Añadir una tarea (crea la nota desde la plantilla si no existe) |
| `… diario.py anadir-nota FECHA RUTA TEXTO` | Añadir una nota |
| `… diario.py marcar FECHA VERSION LINEA RAW` | Marcar / desmarcar una tarea |
| `… diario.py editar FECHA SECCION VERSION LINEA RAW TEXTO` | Editar un elemento (`SECCION` = `tareas` o `notas`) |
| `… diario.py borrar FECHA SECCION VERSION LINEA RAW` | Borrar un elemento |
| `… diario.py enviar FECHA VERSION LINEA RAW DESTINO` | Enviar una tarea pendiente de un día pasado a hoy |

## Terminal (zsh)

| Comando | Función |
| --- | --- |
| `n` | Neovim |
| `lg` | lazygit |
| `claude` | Claude Code de node 24 en todas partes (script en `~/.local/bin`, también lo usa nvim), aunque el proyecto fije otra versión de node |
| `codex` | Abre Codex con Node 24 de mise y conserva la versión de Node del proyecto para sus comandos |
| `git flow init -d` | Preparar git-flow en el repo con los nombres por defecto (`main`/`develop`, `feature/`, `release/`, `hotfix/`) |
| `git flow feature start\|finish <nombre>` | Abrir una rama de funcionalidad desde `develop` / fusionarla en `develop` |
| `git flow release start\|finish <versión>` | Preparar una versión desde `develop` / fusionarla en `main` y `develop` con etiqueta |
| `git flow hotfix start\|finish <versión>` | Arreglo urgente desde `main` / fusionarlo en `main` y `develop` con etiqueta |
| `fcrepos` | Repositorios de la organización Full-colombia (hasta 200) |
| `fcclone <repo> [carpeta]` | Clonar `Full-colombia/<repo>` por SSH |
| `fcssh <repo>` | URL SSH de `Full-colombia/<repo>` (`git@github.com:…`) |
| `cat` | bat (con resaltado) |
| `ls` | lsd (con iconos y colores) |
| `z <nombre>` | Saltar a la carpeta más visitada que coincida (zoxide) |
| `zi` | Elegir carpeta con fzf |
| `extract <archivo>` / `x <archivo>` | Descomprimir cualquier formato (`-r` borra el original) |

## herdr (agentes en la terminal)

Prefijo `Ctrl + B`; estos atajos funcionan sin él.

| Atajo | Función |
| --- | --- |
| `Alt + 1…9` | Ir a la pestaña 1…9 (también `Ctrl + B` y `1…9`) |
| `Alt + ↑` / `Alt + ↓` | Espacio de trabajo anterior / siguiente |
| `Alt + H/S/N/T` | Foco al panel de la izquierda / derecha / arriba / abajo (también `Ctrl + B` y `h/l/k/j`) |

## Neovim

`<leader>` es `Espacio`. Pulsar `<leader>` y esperar muestra todos los atajos (which-key). Aquí están los propios y los más útiles de LazyVim.

### Ventanas y archivos

| Atajo | Función |
| --- | --- |
| `Ctrl + H / S / N / T` | Split de la izquierda / derecha / arriba / abajo (como Hyprland) |
| `Ctrl + S` (insertar) / `:w` | Guardar |
| `-` | Abrir el directorio del archivo en oil (editar el buffer y `:w` renombra, mueve o borra) |
| `g.` (en oil) | Mostrar / ocultar archivos ocultos |
| `<leader>e` | Explorador lateral |
| `<leader><leader>` / `<leader>ff` | Buscar archivo |
| `<leader>/` | Buscar texto en el proyecto |
| `<leader>,` | Buffers abiertos |
| `<leader>gg` | lazygit |
| `y` / `p` | Copiar / pegar con el portapapeles del sistema |

### Código

| Atajo | Función |
| --- | --- |
| `gd` / `gr` | Ir a la definición / referencias |
| `K` | Documentación |
| `<leader>ca` | Acciones de código |
| `<leader>cr` | Renombrar símbolo |
| `<leader>cf` | Formatear |
| `]d` / `[d` | Diagnóstico siguiente / anterior |

### Markdown y notas (vault de Obsidian: `$OBSIDIAN_VAULT`, `~/Documentos/notas` o el primero en `~/Documents`)

| Atajo | Función |
| --- | --- |
| `<leader>um` | Alternar el markdown renderizado |
| `]s` / `[s` | Siguiente / anterior falta de ortografía (español e inglés) |
| `z=` | Sugerencias para la palabra |
| `zg` / `zw` | Añadir la palabra al diccionario / marcarla como incorrecta |
| `<leader>us` | Alternar el corrector |
| `<leader>cp` | Vista previa en el navegador |
| `<leader>ip` | Pegar imagen del portapapeles (en el vault `![[...]]` en su carpeta de adjuntos; fuera, en `assets/` junto al archivo) |
| `<leader>oa` | Abrir la nota (o el enlace bajo el cursor) en la app de Obsidian y mostrar su workspace especial |
| `<leader>on` | Nueva nota |
| `<leader>oo` | Buscar nota |
| `<leader>os` | Buscar texto en las notas |
| `<leader>ot` / `<leader>oy` | Nota de hoy / de ayer (en `diario/`) |
| `<leader>ob` | Backlinks |
| `<leader>ol` | Enlaces de la nota |
| `<leader>og` | Etiquetas |
| `<leader>or` | Renombrar nota (actualiza los enlaces) |
| `<leader>oc` | Marcar / desmarcar casilla |
| `[[` | Autocompletar enlace a otra nota |
| `Enter` / `gf` | Seguir un enlace `[[...]]` |

Las imágenes y los bloques ` ```mermaid ` se dibujan dentro del buffer (kitty), con los colores del tema.

### Lenguajes

| Atajo / comando | Función |
| --- | --- |
| `<leader>cf` | Formatear (prettier en web y markdown, `dart format`, `rustfmt`…) |
| `<leader>uf` / `<leader>uF` | Activar o desactivar el formateo al guardar (global / buffer) |
| `:EslintFixAll` | Corregir todo lo que ESLint sabe arreglar |
| Abreviatura Emmet (`div.card>ul>li*3`) | Escribirla y aceptarla en el menú de completado |
| `<leader>cR` | Acciones de código de Rust (rustaceanvim) |
| `:RustLsp runnables` / `:RustLsp testables` | Ejecutar binarios / tests de Rust |
| `<leader>Fr` / `<leader>Fq` | Flutter: ejecutar / parar |
| `<leader>Fl` / `<leader>FR` | Flutter: hot reload / hot restart |
| `<leader>Fd` / `<leader>Fe` | Flutter: dispositivos / emuladores |
| `<leader>Fo` / `<leader>Fc` | Flutter: árbol de widgets / log |

### Claude Code (claudecode.nvim)

| Atajo / comando | Función |
| --- | --- |
| `<leader>ac` | Abrir o cerrar Claude Code en un panel lateral |
| `<leader>af` | Ir al panel de Claude Code |
| `<leader>ar` / `<leader>aC` | Abrir Claude Code retomando una sesión (`--resume`) / la última (`--continue`) |
| `<leader>ab` | Añadir el archivo actual al contexto |
| `<leader>as` | Enviar la selección (visual) o el archivo bajo el cursor (en oil) |
| `<leader>aa` / `:w` | Aceptar el diff propuesto |
| `<leader>ad` | Rechazar el diff propuesto |
| `/ide` (en Claude Code) | Conectar un Claude Code abierto en otra terminal con este nvim |
| `:ClaudeCodeStatus` | Estado de la conexión |

### Mantenimiento

| Comando | Función |
| --- | --- |
| `:Lazy` | Plugins (actualizar con `U`) |
| `:Mason` | Servidores de lenguaje y formateadores |
| `:checkhealth` | Diagnóstico |

## Sistema y dotfiles

| Comando | Función |
| --- | --- |
| `./install.sh` | Instalar todo en un Arch nuevo (paquetes, stow, servicios, snapshots, tema, greetd); re-ejecutable |
| `system/actualizar.sh [-n]` | Actualizar el sistema con lo que trae el repo (lo llama `ww update`; `-n` en seco) |
| `system/limine-snapshots.sh` | Preparar los snapshots en el menú de Limine (lo llama `install.sh`) |
| `snapper -c root list` | Ver los snapshots de `/` (snap-pac crea un `pre`/`post` en cada pacman o yay) |
| `snapper -c root status A..B` / `sudo snapper -c root undochange A..B` | Ver / deshacer los cambios entre dos snapshots |
| `sudo limine-snapper-restore` | Restaurar un snapshot entero (también tras arrancar desde él en Limine) |
| `cd ~/dotfiles && stow <paquete>` | Enlazar un paquete |
| `stow -R <paquete>` / `stow -D <paquete>` | Re-enlazar / quitar enlaces |
| `hyprctl reload` / `hyprctl configerrors` | Recargar Hyprland / ver errores |
| `qs` | Ejecutar Quickshell en una terminal (muestra errores, recarga al guardar) |
| `pacman -Qqen > packages.txt` / `pacman -Qqem > aur.txt` | Regenerar las listas de paquetes |
| `sudo pacman -S --needed - < packages.txt` / `yay -S --needed - < aur.txt` | Reinstalar paquetes |
| `mise use -g <herramienta>@<versión>` | Instalar una versión global con mise (queda en `mise/.config/mise/config.toml`) |
| `mise use <herramienta>@<versión>` | Fijar la versión en el proyecto actual (`mise.toml`) |
| `rustup update` / `rustup component add rust-analyzer` | Actualizar Rust / instalar su LSP |
| `flutter doctor` | Comprobar qué le falta a Flutter (Android SDK, Chrome…) |
| `systemctl --user enable --now bt-agent` | Agente de bluetooth (emparejar desde el panel) |
| `loginctl lock-session` | Bloquear la sesión |
