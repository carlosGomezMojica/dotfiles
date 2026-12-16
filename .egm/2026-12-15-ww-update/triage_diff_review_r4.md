# Triaje de la revisión del diff, ronda 4

Origen: [codex_diff_review_r4.md](codex_diff_review_r4.md). 0 bloqueantes. Triaje aprobado por
el usuario el 2026-12-16; se cierra sin ronda 5.

| # | Decisión | Verificación y corrección |
|---|---|---|
| 1a | PROPOSE FIX | Reproducido: si el segundo `git status` falla sin salida y el árbol estaba limpio, la comparación pasa. Guardar la salida en una variable y parar si git falla. |
| 1b | CONTEST | Cierto que no se detecta otra edición de un archivo ya modificado, pero no se pierde: el merge no toca ese archivo (si el remoto lo cambia, `comprobar_choques` para). Solo la copia queda con la versión anterior. |
| 2 | PROPOSE FIX | Reproducido: `git cat-file -e` acepta directorios. Muy improbable y recuperable desde git. Exigir `git cat-file -t` = `blob` en la paleta y el wallpaper del remoto. |
| 3 | Corregido | Era del parche de revisión, no del código: regenerado sin las líneas de MPD de `2a5ce65`. |
