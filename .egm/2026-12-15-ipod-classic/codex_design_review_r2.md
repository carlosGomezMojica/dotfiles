# [❌ CAMBIOS REQUERIDOS]

Los cuatro revisores Goldfish terminaron su revisión independiente del [diseño de iPod Classic](/home/withclay/dotfiles/.egm/2026-12-15-ipod-classic/design_draft.md).

**Resultado consolidado: 2 bloqueantes, 8 importantes y 2 menores**, tras eliminar duplicados.

El principal riesgo está en la sustitución de la cola de MPD. El algoritmo propuesto puede reproducir una canción equivocada o eliminar canciones ajenas a la operación.

## 1. Hallazgos por revisor

Las referencias a `design_draft.md` corresponden a `.egm/2026-12-15-ipod-classic/design_draft.md`. Cada hallazgo compartido aparece una sola vez.

### Zoom Out — `zoom_out.md`

**1. 🔴 Bloqueante — Desfase en el índice de reproducción**

`design_draft.md:119–124,157` · `MpdView.qml:17,81` · `Mpd.qml:56–57`

La vista entrega índices desde cero. La fórmula propuesta `V + índice` apunta a la última canción anterior cuando se selecciona la primera nueva, o a la posición cero si la cola estaba vacía.

**Corrección:** especificar `V + índiceFiltrado + 1` para `mpc play`. Probar primera y última canción con cola vacía, ocupada y con archivos ausentes antes de la selección.

**2. 🟡 Importante — Estado de listas compartido entre monitores**

`design_draft.md:70,108–113` · `shell.qml:4,13` · `Diary.qml:154–165,186–203`

Una petición de la lista B puede invalidar la respuesta pendiente de A en otro monitor. Además, reiniciar la pila al mostrar la vista contradice recuperar su lista anterior.

**Corrección:** mantener generaciones y respuestas por nombre o solicitante, o garantizar explícitamente un único consumidor activo. Definir cuándo se descarta la lista abierta.

**3. 🟢 Menor — Nivel de detalle desigual**

`design_draft.md:84–85,158`

Se especifican detalles trigonométricos y propiedades internas mientras se aplazan interfaces necesarias para integrar componentes.

**Corrección:** conservar en el diseño los umbrales y comportamientos observables, cerrar las interfaces públicas y trasladar los detalles internos al checklist.

### Design Critic — `design_critic.md`

**4. 🔴 Bloqueante — Recuperación de la cola insegura ante concurrencia y vencimiento**

`design_draft.md:117–126,133`

Borrar por posiciones calculadas antes de añadir puede eliminar canciones introducidas por otro cliente. El plazo de diez segundos también puede terminar el proceso encargado de recuperar la cola.

`busy` únicamente coordina las operaciones de la propia interfaz.

**Corrección:** identificar los elementos de la operación mediante IDs de cola, verificar el estado antes de borrar y definir la recuperación tras interrupciones. Ante incertidumbre, conservar los elementos y avisar. Probar cambios externos y vencimientos en cada paso.

**5. 🟡 Importante — Reproducción efectiva sin confirmar**

`design_draft.md:15,117–124`

Que `mpc play` acepte la orden no garantiza que el archivo pueda decodificarse o que una URL sea accesible. La cola anterior podría eliminarse antes de detectar el fallo.

**Corrección:** definir qué estado de MPD confirma la reproducción de la pista seleccionada y cómo actuar si esa confirmación falla.

**6. 🟡 Importante — El recuento puede comunicar un éxito falso**

`design_draft.md:137–149`

Después de una escritura fallida, otro cliente podría añadir el mismo número de canciones que se esperaba guardar. Comparar únicamente cantidades produciría un resultado incorrecto.

**Corrección:** comparar la secuencia anterior y los archivos añadidos, respetando orden y duplicados. Comunicar resultado incierto ante cambios incompatibles.

**7. 🟢 Menor — Identidad de listas recreadas**

`design_draft.md:143`

Una lista eliminada y recreada con el mismo nombre y contenido resulta indistinguible mediante la comparación propuesta.

**Corrección:** documentar expresamente que se acepta la equivalencia por nombre y secuencia de archivos.

### Codebase Details — `codebase_details.md`

**8. 🟡 Importante — Regresión potencial en la barra de progreso**

`design_draft.md:43,159` · `MpdView.qml:439` · `TimeBar.qml:9,65`

El diseño conserva `position`, `length` y `onSeek`, pero omite `canSeek: true`. El componente desactiva por defecto la interacción con el ratón.

**Corrección:** conservar explícitamente `canSeek: true` y verificar que pulsar la barra cambia la posición de reproducción.

**9. 🟡 Importante — Una biblioteca pendiente o fallida puede marcar canciones como ausentes**

`design_draft.md:109,112,127` · `Mpd.qml:18,66–73,97,168`

La biblioteca comienza vacía y su lectura actual procesa la salida sin verificar el código de terminación. El nuevo filtrado podría excluir todas las canciones locales.

**Corrección:** distinguir carga, éxito y error. Publicar la biblioteca únicamente tras una lectura satisfactoria y bloquear el filtrado hasta disponer de datos válidos.

**10. 🟡 Importante — Contratos incompletos de los componentes nuevos**

`design_draft.md:158` · `MpdView.qml:181–196,279–281`

Quedan pendientes las interfaces de `CoverFlow` e `IpodList`. La vista actual ya procesa la rueda y distingue clics centrales y laterales.

**Corrección:** definir las propiedades, señales, índices seleccionados, tratamiento de clics y propietario de los eventos de rueda para evitar procesamiento duplicado.

### Implementation Readiness — `implementation_readiness.md`

**11. 🟡 Importante — Falta asociar resultados asíncronos con su vista de origen**

`design_draft.md:74,113,126,149–151,158–160`

El aviso global y `busy` no identifican la vista que inició una escritura o reproducción. Una respuesta tardía podría modificar una pantalla distinta de aquella que inició la acción.

**Corrección:** definir identificadores de petición, resultados y transiciones de pila ante éxito, éxito parcial, error, cierre del panel o cambio de monitor.

**12. 🟡 Importante — La validación puede alcanzar el MPD real**

`design_draft.md:101,165–168,180`

El plan exige escrituras exclusivamente contra un MPD aislado, pero también crear «Árbol» desde `SUPER + M`, cuyo acceso habitual apunta a la sesión activa.

**Corrección:** definir una sesión independiente con destino IPC y MPD de prueba, verificar ambos antes de escribir y restablecer la lista entre las dos pruebas de apertura.

## 2. Reglas del repositorio

| Regla | Resultado | Evidencia |
|---|---|---|
| Hyprland mediante API Lua `hl.*` | ✅ Conforme | No se proponen cambios en Hyprland. |
| Colores exclusivamente de la paleta | ✅ Conforme | `design_draft.md:49–51` y `Theme.qml:16–29`. Los tokens propuestos existen. |
| Convención Dvorak H/S/N/T | ✅ Conforme | `design_draft.md:94–95`, `COMANDOS.md:3,78–79`. |
| Colisiones de atajos | ✅ Sin colisiones detectadas | `keybinds.lua:27,39,79–80`, `COMANDOS.md:18,76–79`. Los nuevos atajos son locales al panel. |
| Scripts con ruta completa | ➖ No aplica | No se incorporan scripts invocados desde Hyprland. |
| Tokens nuevos en todas las paletas | ➖ No aplica | `design_draft.md:51` descarta tokens nuevos. |
| Documentación de comportamiento y atajos | ✅ Prevista | `design_draft.md:39,161` incluye `COMANDOS.md` y `quickshell/CLAUDE.md`. |
| Stow e `install.sh` | ➖ No aplica | Los componentes pertenecen al paquete `quickshell` existente. |

La conformidad corresponde al **diseño propuesto**. La actualización efectiva de la documentación queda pendiente de implementación.

## 3. Revisores ejecutados y archivos leídos

Los cuatro se ejecutaron como subagentes independientes con `fork_turns: "none"`.

### Lecturas comunes

Todos consultaron:

- `AGENTS.md`
- `CLAUDE.md`
- `quickshell/CLAUDE.md`
- `COMANDOS.md`
- `.egm/2026-12-15-ipod-classic/design_draft.md`
- `docs/codex.md` del plugin
- `skills/egm-review/SKILL.md`
- Las secciones compartidas de `resources/execution_instructions.md`

### Lecturas específicas

| Revisor | Persona y estándar EGM | Código adicional consultado |
|---|---|---|
| ✅ Zoom Out | `zoom_out.md` · `zoom-out-standard.md` | `Mpd.qml`, `MpdView.qml`, `Diary.qml`, `Levels.qml`, `MediaCard.qml`, `MediaPanel.qml`, `IndicatorBar.qml`, `ThemePicker.qml` |
| ✅ Design Critic | `design_critic.md` · `feature-spec-standard.md` | Especificación, líneas 1–152, y documentación común |
| ✅ Codebase Details | `codebase_details.md` · `implementation-readiness-standard.md` | `Mpd.qml`, `MpdView.qml`, `MediaCard.qml`, `MediaPanel.qml`, `IndicatorBar.qml`, `Diary.qml`, `shell.qml`, `NowPlaying.qml`, `TimeBar.qml`, `ReflectedCover.qml`, `Levels.qml`, `Theme.qml`, `mpd/.config/mpd/mpd.conf`, `install.sh` |
| ✅ Implementation Readiness | `implementation_readiness.md` · `implementation-readiness-standard.md` | `Mpd.qml`, `MpdView.qml`, `MediaCard.qml`, `IndicatorBar.qml` |

Los archivos QML indicados pertenecen a `quickshell/.config/quickshell/`. Las lecturas de código incluyen archivos completos o fragmentos pertinentes según el revisor.

Como orquestador contrasté además `requisitos.md`, `hypr/.config/hypr/keybinds.lua`, los atajos documentados, los tokens de `Theme.qml` y el flujo de entrada del panel.

**Revisores completados: 4/4.** Una sola pasada, sin modificar archivos, crear informes en disco, recargar programas ni ejecutar pruebas en vivo.

**Recomendación:** resolver los dos bloqueantes antes de implementar la entrega 1 y cerrar los contratos asíncronos antes de integrar la nueva interfaz.
