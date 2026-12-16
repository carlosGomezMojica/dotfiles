# Revisión Goldfish del diseño, ronda 3 (Codex, egm-review)

## Veredicto

**[❌ CAMBIOS REQUERIDOS]**

Los cuatro revisores Goldfish completaron una pasada en contextos limpios. Hay dos bloqueantes: una edición pendiente puede habilitar escrituras en el día equivocado y el plan deja sin resolver cómo recibir teclado si falla la prueba del popup. La revisión fue estática y de solo lectura. El foco queda pendiente de validación en una sesión gráfica.

## Hallazgos

### Implementation Readiness

1. **Bloqueante · Una instantánea pendiente puede reactivar el día anterior.** Si el sondeo guarda una instantánea de A durante una edición, el cambio a B puede cancelar la edición y publicar la instantánea de A con `ready = true`. El alta usaría `snapshot.date` y escribiría en A bajo la cabecera de B. Invalidar las instantáneas pendientes al cambiar de día o cerrar el panel. Verificar día, generación y apertura tanto al publicar como al aceptar acciones. Probar cambio de día y reapertura con una respuesta pendiente. [design_draft.md:95](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:95) · [design_draft.md:118](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:118)

2. **Importante · La comprobación del vault de pruebas puede aceptar un directorio hermano.** Un prefijo textual como `$SCRATCH/vault` también coincide con `vault-otro`. Validar la pertenencia mediante los componentes de la ruta canónica y, en `enviar`, comprobar tanto el origen como el destino. [design_draft.md:164](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:164)

### Codebase Details

3. **Bloqueante · El plan de foco carece de una contingencia para añadir y editar.** `ClockBar` carece del foco de capa que el repositorio documenta como necesario para el popup multimedia. Adelantar la prueba mínima de foco y, si falla, probar `OnDemand` fijo en la capa padre siguiendo `IndicatorBar`. Fijar en el diseño el alcance de esa contingencia y verificar escritura, Enter, Escape y cierre por clic fuera. [design_draft.md:139](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:139) · [design_draft.md:157](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:157) · [IndicatorBar.qml:27](/home/withclay/dotfiles/quickshell/.config/quickshell/IndicatorBar.qml:27)

4. **Importante · El observador apunta a una propiedad sin declarar.** El contrato publica `snapshot.path`, pero `FileView` apunta a `diary.path`. Enlazarlo a la ruta de la instantánea, usar una ruta vacía cuando el panel esté cerrado o la instantánea falte y conservar el sondeo para detectar creaciones. [design_draft.md:93](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:93) · [design_draft.md:99](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:99)

5. **Importante · La resolución del vault deja dos condiciones de despliegue abiertas.** `packages.txt` omite `xdg-user-dirs`, que proporciona `xdg-user-dir`. Declarar la dependencia o especificar el respaldo a `~/Documents` ante ausencia, fallo o directorio inválido. Verificar además que Quickshell y nvim reciben el mismo `OBSIDIAN_VAULT` en sus entornos efectivos. El arranque de Quickshell desde Hyprland impide dar esa paridad por garantizada con `environment.d`. [design_draft.md:53](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:53) · [design_draft.md:58](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:58) · [hyprland.lua:51](/home/withclay/dotfiles/hypr/.config/hypr/hyprland.lua:51)

6. **Importante · Diseño y requisitos describen políticas de conflicto distintas.** Los requisitos conservan la localización por texto y el diseño rechaza cualquier versión distinta. Registrar la política acordada en ambos documentos y alinear T7 con ella. [requisitos.md:43](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/requisitos.md:43) · [design_draft.md:76](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:76)

7. **Menor · Pulsar el título del mes puede descartar un borrador.** El título ya llama a `resetMonth()`. Si esa función también selecciona hoy, el clic puede cambiar de día y descartar la edición. Separar ambas acciones o documentar y probar el efecto previsto. [design_draft.md:105](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:105) · [CalendarCard.qml:171](/home/withclay/dotfiles/quickshell/.config/quickshell/CalendarCard.qml:171)

### Design Critic

8. **Importante · Un alta puede escribir en una ruta distinta de la mostrada.** `anadir-*` recibe solo la fecha y vuelve a resolverla. Si cambia la carpeta o el formato del diario, puede escribir en otra nota. Pasar y verificar la identidad de la ruta incluso cuando la nota esté ausente, permitiendo a la vez incorporar cambios recientes al contenido de esa misma nota. Probar un cambio de configuración entre lectura y alta. [design_draft.md:67](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:67) · [design_draft.md:75](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:75)

9. **Importante · Una configuración inválida puede desviar escrituras al diario de respaldo.** Reservar los valores por defecto para la ausencia de `daily-notes.json` y rechazar mutaciones cuando el archivo exista pero sea ilegible o inválido. Precisar también que la ruta de plantilla admite el sufijo `.md`, como `vault.lua`. [design_draft.md:55](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:55) · [vault.lua:75](/home/withclay/dotfiles/nvim/.config/nvim/lua/config/vault.lua:75)

10. **Importante · Los límites de Markdown pueden afectar contenido ajeno a la fila visible.** El borrado elimina sublistas ocultas, pero puede dejar huérfana una continuación sangrada tras una línea en blanco. El patrón de secciones también omite un encabezado vacío `##`. Definir qué bloque se edita, mostrar el alcance si el borrado incluye contenido oculto y probar ambos límites. Ajustar además el objetivo de conservación para reflejar la carrera con editores externos que el diseño acepta tras la última relectura. [design_draft.md:23](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:23) · [design_draft.md:77](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:77) · [design_draft.md:84](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:84)

11. **Importante · Los argumentos del proceso exponen texto del diario.** `RAW` y `TEXTO` quedan disponibles donde se pueda consultar la línea de comandos del proceso. Pasar el contenido por entrada estándar y reservar los argumentos para la orden y la fecha. [design_draft.md:69](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:69) · [design_draft.md:94](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:94)

12. **Importante · Una lectura fallida puede dejar controles activos sobre datos obsoletos.** Conservar la última vista con un estado de error visible y desactivar las mutaciones hasta publicar una lectura válida. [design_draft.md:96](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:96) · [design_draft.md:98](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:98)

### Zoom Out

13. **Importante · La regla de formato admite fechas que terminan en el mismo archivo.** `YYYY/MM/../DD` cumple la regla y pierde el mes al normalizar la ruta. El diseño también deja abierta la interpretación de `HH` y `mm` para una entrada que solo contiene fecha. Acotar los nombres a formatos planos con tokens de fecha, definir cómo se manejan los enlaces que producen alias y añadir estos casos a T17. [design_draft.md:56](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:56) · [design_draft.md:60](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:60)

14. **Importante · `enviar` no distingue una copia previa de una tarea independiente con el mismo texto.** Puede marcar el origen como movido sin añadir una tarea. También puede duplicar una copia parcial que el usuario haya marcado `[x]` antes de reintentar. Definir cómo se reconoce la procedencia de una copia o pedir que se resuelva la coincidencia antes de marcar el origen. Probar ambos casos en T13. [design_draft.md:88](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:88) · [design_draft.md:183](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:183)

15. **Importante · El sondeo puede invalidar repetidamente lecturas del día correcto.** Si cada aviso incrementa `generation` durante una lectura, un resultado lento puede quedar invalidado en cada intento. Usar la generación para invalidar por cambio de día o de apertura y combinar los avisos del día vigente en un solo refresco pendiente. [design_draft.md:95](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:95)

16. **Menor · El diagrama contradice el contrato QML.** Mostrar `Diary` como `Item` con una sola escritura en curso y fijar en el plan cómo se reutilizan `Label` y `Heading`. [design_draft.md:43](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:43) · [design_draft.md:119](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:119)

## Reglas del repositorio

El alcance usa tokens existentes de `Theme.*` y conserva los atajos Dvorak `H/S/N/T`. No propone sintaxis ni llamadas nuevas de Hyprland, atajos globales, scripts lanzados desde Hyprland, colores hex fijos, tokens nuevos ni paquetes Stow nuevos. `diario.py` se invoca por ruta completa desde QML dentro del paquete `quickshell` existente. El plan incluye actualizar `COMANDOS.md` y `quickshell/CLAUDE.md` para documentar el comportamiento nuevo. [design_draft.md:30](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:30) · [design_draft.md:94](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:94) · [design_draft.md:152](/home/withclay/dotfiles/.egm/2026-12-12-calendario-diario/design_draft.md:152) · [install.sh:64](/home/withclay/dotfiles/install.sh:64)

## Revisores y lecturas

Los cuatro consultaron `docs/codex.md`, `skills/egm-review/SKILL.md` y `resources/execution_instructions.md` del plugin. En el repositorio, todos consultaron `AGENTS.md`, `CLAUDE.md`, `COMANDOS.md`, `quickshell/CLAUDE.md`, `nvim/CLAUDE.md`, `vault.lua`, `packages.txt`, `design_draft.md` y `requisitos.md`. También consultaron `Ai.qml`, `CalendarCard.qml`, `CalendarPanel.qml`, `ClockBar.qml`, `IndicatorBar.qml`, `NetworkBar.qml`, `NetworkCard.qml`, `NetworkPanel.qml` y `Theme.qml` bajo `quickshell/.config/quickshell/`.

- **Zoom Out** leyó `agents/zoom_out.md`, `zoom-out-standard.md`, `README.md` y `StatusPill.qml`.
- **Design Critic** leyó `agents/design_critic.md`, `feature-spec-standard.md`, `hypr/CLAUDE.md`, `hyprland.lua`, `shell.qml`, `aur.txt` e `install.sh`.
- **Codebase Details** leyó `agents/codebase_details.md`, `implementation-readiness-standard.md`, `hypr/CLAUDE.md`, `theme/CLAUDE.md`, `hyprland.lua`, `keybinds.lua`, `theme.lua`, `MediaPanel.qml`, `StatusPill.qml`, las cuatro paletas JSON, `install.sh` y `.claude/skills/validar-cambios/SKILL.md`.
- **Implementation Readiness** leyó `agents/implementation_readiness.md`, `implementation-readiness-standard.md`, `hyprland.lua`, `StatusPill.qml`, `install.sh` y `.claude/skills/validar-cambios/SKILL.md`. Usó «Plan técnico» del diseño como apoyo al no encontrar un plan separado.
