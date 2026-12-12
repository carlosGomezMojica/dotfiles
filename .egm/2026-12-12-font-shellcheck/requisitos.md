# Requisitos — avisos de shellcheck en `font`

## Qué se quiere

Que `shellcheck theme/.local/bin/font` termine sin avisos (código de salida 0), sin cambiar el
comportamiento del script.

## Situación actual

- `shellcheck` 0.11.0 da un único aviso: `theme/.local/bin/font:49:8: note: Expressions don't
  expand in single quotes, use double quotes for that. [SC2016]`.
- [`font:49`](../../theme/.local/bin/font#L49) escribe `~/.config/kitty/current-font.conf`
  con `printf` y comillas simples, porque el comentario contiene comillas invertidas literales
  (`` `font` ``). No se espera ninguna expansión: el aviso es un falso positivo.
- [`font:37`](../../theme/.local/bin/font#L37) ya escribe el mismo comentario para fontconfig
  con comillas dobles y las comillas invertidas escapadas.

## Comportamiento esperado

- `current-font.conf` sigue conteniendo exactamente
  `# Generado por `font`: no editar` y `font_family <familia>`, byte a byte.
- Sin cambios en la salida de `font` sin argumentos (formato `* <familia>` / `  <familia>`,
  que parsea [`Launcher.qml:41`](../../quickshell/.config/quickshell/Launcher.qml#L41) y
  [`:43`](../../quickshell/.config/quickshell/Launcher.qml#L43)), en los códigos de salida
  (de los que depende [`install.sh:106`](../../install.sh#L106)) ni en los demás archivos que
  genera.

## Decisión del usuario

Opción A: pasar la línea 49 a comillas dobles con las comillas invertidas escapadas, como en la
línea 37. Descartada la opción B (`# shellcheck disable=SC2016`).

## Paquetes y archivos afectados

- `theme/.local/bin/font` (paquete `theme`; enlazado en `~/.local/bin/font`).

## Fuera de alcance

- [`font:23`](../../theme/.local/bin/font#L23): `families | grep -qxF` con `pipefail` podría dar
  un falso "no está instalada" si `grep -q` cerrara la tubería antes de que `sort` terminara de
  escribir (salida de más de ~64 KB). Hoy la lista ocupa 4 948 bytes, así que no ocurre. No se
  toca en esta tarea.
