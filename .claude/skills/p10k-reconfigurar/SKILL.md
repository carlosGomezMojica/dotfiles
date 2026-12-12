---
name: p10k-reconfigurar
description: Volver a ejecutar p10k configure sin romper los colores del tema en zsh (restaurar my_git_formatter con theme_color). Usar cuando se cambie el estilo del prompt de powerlevel10k o se regenere zsh/.p10k.zsh.
---

# Reconfigurar powerlevel10k

El estilo del prompt lo genera `p10k configure` en `zsh/.p10k.zsh`; los colores los pone
`zsh/.config/zsh/theme.zsh` desde la paleta activa. `p10k configure` reescribe el archivo
entero y pierde el único cambio manual.

1. Guardar la versión actual: `cp zsh/.p10k.zsh /tmp/p10k.prev` (o confiar en git).
2. Ejecutar `p10k configure` (interactivo: pedir al usuario que lo haga con
   `! p10k configure`). Debe escribir en `~/.p10k.zsh`, que es el symlink al repo; si lo ha
   sustituido por un archivo real, moverlo a `zsh/.p10k.zsh` y `stow -R -t ~ zsh`.
3. **Restaurar los colores de git** en `my_git_formatter` (solo existe en el estilo lean):
   los `local clean/modified/untracked/conflicted/meta="%F{76}"` (y 178, 39, 196, 244) pasan
   a leer el tema con el número original de respaldo:
   `"%F{${theme_color[success]:-76}}"`, `[warning]:-178`, `[info]:-39`, `[error]:-196` y
   `[muted]:-244`, con el comentario que lo explica. Copiar el bloque de la versión anterior
   (`git diff zsh/.p10k.zsh`).
4. No tocar los `POWERLEVEL9K_*_FOREGROUND/BACKGROUND` en `.p10k.zsh`: `theme.zsh` los
   sobrescribe y deduce lean/classic/rainbow de `POWERLEVEL9K_BACKGROUND`.
5. Probar con una terminal nueva y `theme <otro-tema>` (el hook `precmd` debe recolorear).
