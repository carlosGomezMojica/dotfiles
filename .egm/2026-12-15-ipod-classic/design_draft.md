# Diseño: vista iPod Classic en el reproductor MPD

Autor: carlosGomezMojica. Requisitos: `requisitos.md` (misma carpeta). Estado: **aprobado por el usuario el 2026-12-15**, con las correcciones de las dos rondas aplicadas.

## 1. Problema

La pestaña MPD del panel multimedia tiene un cover flow pequeño y no sabe nada de listas de reproducción: para crear una hay que usar `mpc` en la terminal. El usuario quiere un iPod Classic (pantalla y rueda) con dos opciones: Cover Flow y Listas.

## 2. Objetivos y límites

Objetivos:
- Cuerpo de iPod con pantalla y rueda que funciona con ratón, touchpad y teclado.
- Menú con Cover Flow y Listas de reproducción.
- Ver, reproducir, crear, renombrar y borrar listas; añadir y quitar canciones y álbumes.
- No perder la cola de reproducción si algo falla.
- Ningún fallo de escritura en silencio.

Fuera: más opciones de menú, reordenar, búsqueda, vista iPod para MPRIS o el bloqueo.

## 3. Estructura

```
IndicatorBar ── MediaPanel ── MediaCard ── MpdView (cuerpo, pila de pantallas, teclas)
                                             ├── pantalla: IpodList | CoverFlow | reproduciendo | nombre
                                             └── IpodWheel (solo emite señales)
MpdView ──lee y llama──> Mpd (singleton) ──> mpc ──> MPD
```

Todos en `quickshell/.config/quickshell/` salvo la documentación. Los marcados (nuevo) se crean; el resto se modifica.

| Archivo | Cambio |
|---|---|
| `Mpd.qml` | Listas: lectura, escritura, avisos, `stored_playlist`; sustitución segura de la cola |
| `scripts/mpd-listas.sh` (nuevo) | Sustituir la cola y escribir listas con `mpc`; lo llama `Mpd.qml`. Aparte para poder probarlo solo |
| `IpodWheel.qml` (nuevo) | Dibujo y gestos de la rueda. No conoce MPD |
| `CoverFlow.qml` (nuevo) | El `PathView` que hoy está dentro de `MpdView`, con tamaño configurable |
| `IpodList.qml` (nuevo) | Lista de filas con selección (menú, canciones, listas, acciones) |
| `MpdView.qml` | Se reescribe: cuerpo, pila de pantallas y `handleKey()`. Conserva el nombre, `active` y `handleKey()`, que usa `MediaCard` |
| `MediaCard.qml` | Ancho de 320 a 360 para las dos pestañas |
| `quickshell/CLAUDE.md`, `COMANDOS.md` | Documentación |

`PlayerControls`, `TimeBar`, `ReflectedCover`, `CoverArt`, `NowPlaying`, `MediaPanel` e `IndicatorBar` no cambian. `NowPlaying` usa `Mpd.active`, `current`, `currentCover`, `playing`, `prev`, `toggle` y `next`: conservan su significado.

Enlaces de la vista actual que se mantienen: `Mpd.watching` activo mientras la vista lo está (sin él el tiempo no avanza), a través de `Mpd.viewer` (§6) y, en `TimeBar`, `position` ← `Mpd.elapsed`, `length` ← `Mpd.duration`, `canSeek: true` (por defecto es `false`) y `onSeek` → `Mpd.seek`.

### Interfaces

- `CoverFlow`: propiedades `model` (álbumes), `coverSize`, `reflection`, `currentIndex`; función `step(delta)`; señales `activated(index)` (clic en la central) y `held(index)` (clic derecho en cualquiera, que antes la centra). Un clic en una lateral solo la centra.
- `IpodList`: propiedades `model` (`[{ text, detail, icon, dim, playing, arrow }]`), `selected`, `emptyText`; función `step(delta)` (sin dar la vuelta); señales `activated(index)` y `held(index)` (clic derecho). Un clic selecciona y activa.
- `IpodWheel`: señales en §5.
- Ninguno atiende la rueda del ratón ni el teclado: lo hace solo `MpdView`.

### Medidas

Tarjeta 360 → interior del bloque 288. Cuerpo 288; pantalla 264 × 200 (cabecera de 22); rueda de 170 de diámetro con centro de 62. Alto estimado de la tarjeta: 640 px, más el selector de salida desplegado. En el cover flow, de los 178 px bajo la cabecera: carátula de 100, reflejo de 30 y 4 de margen (134), 6 de separación y 38 para álbum y artista. La pantalla tiene alto fijo: cambiar de pantalla no redimensiona el popup.

### Colores

Solo tokens de `Theme`: cuerpo `bg` tintado con `text` al 6 % y borde `panelBorder`; pantalla `bg`; anillo `surface`; centro `bg`; símbolos `text`, `highlight` con el ratón encima; fila seleccionada fondo `accent` y texto `bg`; lo que suena `aqua`; errores `error`. Sin tokens nuevos.

## 4. Pantallas

`MpdView` guarda una pila de entradas `{ type, title, selected, … }`. Entrar apila; MENU desapila y recupera la selección anterior. La primera es siempre `menu` y no se desapila.

| Pantalla | Contenido | Centro | Mantener centro / clic derecho / `A` |
|---|---|---|---|
| `menu` | Cover Flow, Listas | Entra | — |
| `albums` | Cover flow, álbum y artista | Canciones del álbum | `addTo` con el álbum entero |
| `tracks` | Canciones del álbum | Reproduce desde ahí | `addTo` con la canción |
| `playlists` | Listas guardadas | Abre la lista | `actions`: Renombrar, Borrar |
| `playlist` | Canciones de la lista | Reproduce desde ahí | `actions`: Quitar canción, Quitar álbum (N) |
| `playing` | Carátula a la izquierda, título/artista/álbum a la derecha, `TimeBar` debajo | — | `addTo` con la canción actual |
| `actions` | Las acciones de arriba | Ejecuta | — |
| `addTo` | Nueva lista… y las existentes | Añade y vuelve | — |
| `name` | Campo de texto (crear o renombrar) | Guarda | — |
| `confirm` | ¿Borrar «X»? Cancelar (seleccionado) / Borrar | Ejecuta | — |

- Al mostrarse: `[menu, playing]` si `Mpd.active`; si no, `[menu]`.
- Cabecera: título de la pantalla y símbolo de play o pausa. Con `Mpd.active`, pulsar ese símbolo o la tecla `P` abre `playing` desde cualquier pantalla (salvo `name`), sin añadir una tercera opción al menú.
- Los objetivos de una acción (archivos, nombre de lista, posiciones y el contenido de la lista que se veía) se copian en la entrada al abrirla: un refresco posterior no cambia sobre qué se actúa. Para renombrar o borrar desde `playlists`, la lista se lee al abrir `actions`; hasta tenerla, las acciones no se pueden ejecutar.
- «Quitar álbum (N)» quita todas las canciones de la lista que la biblioteca asigna al mismo álbum (misma clave artista + álbum), también repetidas e intercaladas. Solo aparece si N > 1. Una canción que falta no tiene álbum conocido: solo se quita individualmente.
- `playing` se abre cuando la orden de reproducir termina bien, no al pulsar.
- Cada operación de `Mpd` devuelve un id y termina con `finished(id, ok)`. La vista solo cambia de pantalla si el id es el de la operación que inició, sigue activa y la entrada que la inició sigue arriba. En otro caso solo queda el aviso.
- Al ocultar la vista se descarta la pila y la lista abierta.
- Estados vacíos dentro de la pantalla: MPD no disponible (con `systemctl --user start mpd`), sin música, cargando, error de lectura, sin listas («Mantén pulsado el centro sobre un álbum o canción para crear una») y lista vacía.
- Una lista se crea al añadirle algo. No se crean listas vacías.

## 5. Entrada

### Rueda (`IpodWheel`)

Señales: `step(int delta)`, `menu()`, `previous()`, `next()`, `playPause()`, `center()`, `centerHeld()`.

- Anillo: un `MouseArea`. Al arrastrar se calcula el ángulo con `atan2` respecto al centro, se normaliza la diferencia a ±180° y se acumula; cada 20° emite `step(±1)` (horario = siguiente). En cuanto el puntero se aparta 8° del punto inicial el gesto deja de ser un clic, aunque después vuelva; si nunca se aparta, al soltar el cuadrante decide el botón. Dentro del radio del centro no se acumula, porque ahí el ángulo salta, y al volver al anillo la referencia se toma de nuevo.
- Centro: otro `MouseArea` con `pressAndHoldInterval: 500`; mantener emite `centerHeld` y no `center`.
- `WheelHandler` sobre todo el cuerpo: la misma acumulación que hoy (40 px del touchpad por paso; un paso por muesca).

`step` mueve la selección, sin dar la vuelta en las listas. En `playing` ajusta el volumen un 2 % con `Levels.nudgeVolume(0.02 * delta)`, como el iPod.

### Teclado (`handleKey`, único para el popup y la cápsula)

| Tecla | Acción |
|---|---|
| `↑`/`↓`, `Ctrl+N`/`Ctrl+T` | Mover en listas |
| `←`/`→`, `Ctrl+H`/`Ctrl+S` | Cover flow: carátula anterior/siguiente. `playing`: canción anterior/siguiente. Listas: atrás/entrar |
| `Enter` | Centro |
| `Esc` | MENU; en `menu` no hace nada, como hoy |
| `Espacio` | Pausa en todas las pantallas salvo `name` |
| `A` / `P` | Acciones / Reproduciendo |

En `name` el `TextInput` recibe el foco con `forceActiveFocus()` y las letras no se interpretan como atajos. Si las teclas llegan a la cápsula y no al popup, `handleKey` escribe `event.text` en el campo y atiende Retroceso, `Enter` y `Esc`. Límite de ese camino de reserva: no compone teclas muertas (tildes). Al salir de `name`, el foco vuelve a `MpdView`.

## 6. Datos (`Mpd.qml`)

### Lectura

- `playlists`: nombres de `mpc lsplaylists`, ordenados con `localeCompare`.
- `openPlaylist(name)` llena `playlist = { name, tracks: [{ title, artist, time, file, missing }] }` con `mpc -f … playlist -- <nombre>`.
- `missing`: el archivo no está en la biblioteca ni es una URL (`://`). Se muestra atenuado con el nombre del archivo y no se reproduce, pero se puede quitar.
- `idleloop` añade `stored_playlist`. Un `Timer` de 150 ms agrupa los avisos, que llegan repetidos, y relee los nombres y la lista abierta.
- Si la lista abierta ya no existe, la vista vuelve a `playlists`.
- Los nombres se cargan al conectar con MPD y al reconectar; la lista abierta se relee al reconectar. Que termine `idle` cuenta como desconexión aunque `available` no llegue a cambiar (un reinicio de menos de 5 s): al recuperar la escucha se releen biblioteca, nombres y lista abierta. `missing` se recalcula al publicar la biblioteca.
- `libraryState`: `loading`, `ready` o `error`. La biblioteca solo se publica si `mpc listall` termina bien; un fallo conserva la anterior. Sin una biblioteca `ready` nada se marca como ausente y no se reproduce ninguna lista.
- Cada lectura lleva el nombre pedido y una generación. Solo se publica la respuesta de la última petición; si llega una petición con otra en curso, se repite al terminar (mismo mecanismo que `Diary.readFinished`). `Mpd` es único y hay una vista por monitor: `Mpd.viewer` es la última vista activada, y solo ella puede cerrar la lista abierta o apagar `watching`. Así, ocultar A después de activar B no afecta a B.

### Reproducir

`playAlbum` y `playPlaylist` comparten `playFiles(files, index)`. La cola no se vacía hasta que lo nuevo está dentro y sonando:

1. Leer la cola actual (V canciones) con `%id%` y `%file%`.
2. Añadir los archivos al final, por la entrada estándar de `mpc add`.
3. Releer la cola: debe ser exactamente la vieja (mismos ids) seguida de los archivos pedidos. Si `add` falló, se admite un principio de ellos.
4. `mpc play V + índice + 1` (los índices de la vista empiezan en 0; los de `mpc`, en 1).
5. Si la cola entera sigue idéntica a la del paso 3, ids incluidos, borrar las posiciones 1..V (si V > 0).

- Si la comprobación del paso 3 no cuadra, otro cliente tocó la cola: no se reproduce ni se borra nada, y se avisa (pueden quedar canciones de más).
- Si fallan `add` o `play` y la cola sigue idéntica a la del paso 3, se borran las posteriores a V: queda como estaba. Si cambió, no se borra nada y se avisa.
- Si la del paso 5 no cuadra o el borrado falla, la música nueva ya suena y quedan canciones viejas delante: se avisa.

Probado en un MPD aislado con otro cliente interviniendo en cada paso: no se pierde ninguna canción. Corrige además `playAlbum`, que hoy vacía la cola antes de saber si puede añadir (`Mpd.qml:53-57`).

Límite aceptado: que MPD acepte `play` no garantiza que el archivo se decodifique. Si está corrupto, MPD pasa a la siguiente canción (probado), como hoy.

- Pasa por el mismo `Process` que las escrituras (§ siguiente): una cosa a la vez y con resultado.
- `playPlaylist` quita antes las canciones `missing` y recalcula el índice. Si no queda ninguna, o la elegida falta, no toca la cola y avisa.
- No se usa `mpc load`: omite los archivos que faltan, la posición se desplaza y sonaría otra canción (comprobado).
- Con el orden aleatorio activo, el paso 3 sigue empezando por la canción elegida.

### Escritura

Un solo `Process`; `busy` impide dos operaciones a la vez. El plazo (5 s, con `timeout`) va en cada orden `mpc` y no en el conjunto, para que la recuperación llegue a ejecutarse. Aparte, `Mpd.qml` tiene un plazo de seguridad de 30 s por si el script no arranca (`Process` puede no emitir `exited`): termina la operación una sola vez, avisa «No se sabe si se guardó» y libera `busy`. El resultado se lee cuando han llegado `exited` y el fin de `stdout`. Los archivos viajan por la entrada estándar y los nombres como argumentos, nunca dentro del texto del script, y siempre tras `--` (sin él, `-x` se lee como opción). `--` está probado en `addplaylist`, `playlist`, `renplaylist`, `delplaylist` y `rm`.

| Operación | Comando | Comprobación previa |
|---|---|---|
| Crear | `mpc addplaylist -- N` (archivos por stdin) | Que N no exista: `addplaylist` añadiría a la existente sin avisar |
| Añadir | `mpc addplaylist -- N` (archivos por stdin) | Que N exista: si no, se volvería a crear una lista borrada |
| Renombrar | `mpc renplaylist -- N M` | Contenido idéntico al que se veía. MPD rechaza un M repetido |
| Borrar | `mpc rm -- N` | Contenido idéntico al que se veía, y confirmación en pantalla |
| Quitar | `mpc delplaylist -- N pos…` | Contenido idéntico al que se veía |

- «Contenido idéntico»: se compara la lista de archivos actual con la copiada en la entrada. Si difiere, no se toca nada, se relee y se avisa. Cubre también una lista borrada y vuelta a crear mientras la confirmación estaba abierta, salvo que tenga el mismo nombre y las mismas canciones: entonces se considera la misma.
- `delplaylist` borra en el orden recibido y las posiciones se desplazan (comprobado: `1 2` quita la 1 y la 3). Se pasan de mayor a menor. Empiezan en 1 y no admite rangos.
- Entre la comprobación y la orden quedan unos milisegundos en los que otro cliente podría cambiar la lista. Se acepta: es un equipo de un solo usuario y `mpc` no ofrece una operación condicional.
- Nombre: se recortan espacios; se rechazan vacío, `/` y saltos de línea; máximo 60 caracteres.
- Se permiten canciones repetidas en una lista, como en MPD.

Resultado de añadir: si la orden falla, se compara la secuencia de archivos. Antes + pedidos: éxito; antes + un principio de los pedidos: «Solo se añadieron X de Y»; igual que antes: «No se añadió nada»; cualquier otra cosa o sin respuesta: «No se sabe si se guardó; revisa la lista». No se deshace ni se reintenta solo, para no duplicar.

Avisos: `Mpd.notice` guarda el último mensaje y si es un error. La vista activa lo muestra 3 s y después lo borra; si el panel está cerrado o en otra pestaña, espera. Un error pendiente no lo tapa un aviso de éxito posterior. Ante un error, `name` conserva lo escrito.

## 7. Entregas

La configuración está enlazada en vivo: los archivos nuevos van antes que quien los usa.

1. `scripts/mpd-listas.sh` y `Mpd.qml`: listas y `playFiles`. La vista actual sigue funcionando. Comprobación: todas las órdenes contra el MPD aislado.
2. `IpodWheel`, `CoverFlow`, `IpodList` (sin usar todavía). Comprobación: cargan sin avisos en una ventana de prueba.
3. `MpdView` y `MediaCard`: cuerpo, menú, cover flow, canciones, reproducción y listas de solo lectura. Comprobación: el tiempo avanza con la vista abierta y se deja de pedir al cerrarla.
4. Pantallas `actions`, `addTo`, `name` y `confirm`. Comprobación: foco y escritura por el camino real.
5. Documentación.

## 8. Validación

- Escrituras contra un MPD aislado (otro puerto, salida nula, carpetas temporales) con `MPD_HOST`/`MPD_PORT`, nunca contra las listas del usuario. Casos: nombres con espacios, ñ, comillas, `-x`, `/`, vacío y repetido; quitar tras un cambio externo; quitar un álbum con repetidas e intercaladas; borrar una lista recreada; canción desaparecida; lista sin canciones reproducibles (la cola no cambia); fallo al añadir a la cola (sigue sonando lo anterior); MPD caído durante una escritura.
- Interacción con escrituras: instancia aparte de Quickshell, con su propio IPC y el MPD aislado en el entorno; antes de escribir se comprueba que `mpc` responde desde ese puerto.
- Aspecto: esa misma instancia, con la tarjeta en una ventana y con captura en dos temas (uno claro y uno oscuro).
- En vivo: log de `qs` sin avisos nuevos; pestaña MPRIS y `SUPER + M` como antes. `NowPlaying` se prueba suelto, sin bloquear la sesión.
- Manual, por el usuario y en su MPD: giro de la rueda, pulsación larga, touchpad, y crear la lista «Árbol» abriendo el panel con `SUPER + M` y también con un clic: se guarda una sola vez y con la tilde.

## 9. Alternativas descartadas

- **Ventana propia centrada**: descartada por el usuario; prefiere el panel actual.
- **Solo la pantalla, sin rueda**: descartada por el usuario.
- **Script Python para las listas** (como `diario.py`): `mpc` ya cubre todas las órdenes; añadiría un protocolo propio sin necesidad.
- **Reproducir con `mpc load`**: ver §6.
- **Escribir los `.m3u` directamente**: MPD podría no avisar del cambio y habría que escapar rutas a mano.

## 10. Riesgos abiertos

- Que el popup reciba el teclado para escribir. Hay precedente en el calendario y la red; se comprueba en vivo en la entrega 4. Si las teclas llegan a la cápsula y no al popup, las tildes no funcionarían: se para y se decide con el usuario antes de darla por terminada.
- `MediaCard` más ancha cambia también la pestaña MPRIS: comprobar su aspecto.
