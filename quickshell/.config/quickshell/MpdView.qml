import QtQuick

// Pestaña MPD del panel multimedia: un iPod Classic (pantalla y rueda) con dos opciones,
// Cover Flow y Listas de reproducción. Datos y acciones en Mpd.qml; esta vista solo guarda una
// pila de pantallas y traduce la rueda, el ratón y el teclado.
//
// Pantallas (tipo de cada entrada de la pila): menu, albums, tracks, playlists, playlist,
// playing, actions, addTo, name y confirm. Entrar apila; MENU desapila. La primera es siempre
// `menu`; al mostrarse, [menu, playing] si algo suena.
// Teclas (como el foco Dvorak de Hyprland): ↑/↓ o Ctrl+N/Ctrl+T mueven en listas; ←/→ o
// Ctrl+H/Ctrl+S: cover flow y reproduciendo, carátula o canción anterior/siguiente; en listas,
// atrás/entrar. Enter = centro, Esc = MENU, Espacio = pausa, A = acciones, P = reproduciendo.
// Rueda: arrastrar el anillo, rueda del ratón o dos dedos (en `playing` ajusta el volumen).
FocusScope {
    id: root

    // El panel está abierto y esta pestaña a la vista
    property bool active: false

    // Pila de pantallas: [{ type, uid, selected, openedAt, ... }]
    property var stack: [{ type: "menu", uid: 0, selected: 0, openedAt: 0 }]
    property int uidSeq: 0
    readonly property var cur: stack[stack.length - 1]
    readonly property string type: cur.type

    // Operación de Mpd iniciada por esta vista y entrada que la inició
    property int opId: -1
    property int opEntry: -1
    property string opKind: ""

    // Texto del campo de nombre
    property string nameText: ""

    implicitHeight: body.height

    // --- Pila ---
    function makeEntry(type, props) {
        return Object.assign({ type: type, uid: ++uidSeq, selected: 0, openedAt: Date.now() }, props || {})
    }

    function push(entry) {
        stack = stack.concat([entry])
        afterChange()
    }

    function pop() {
        if (stack.length <= 1) return false
        stack = stack.slice(0, -1)
        afterChange()
        return true
    }

    function replaceTop(props) {
        stack = stack.slice(0, -1).concat([Object.assign({}, cur, props)])
    }

    function popTo(type) {
        let n = stack.length
        while (n > 1 && stack[n - 1].type !== type) n--
        if (n === stack.length) return
        stack = stack.slice(0, n)
        afterChange()
    }

    function popCount(count) {
        stack = stack.slice(0, Math.max(1, stack.length - count))
        afterChange()
    }

    function fresh() { return Date.now() - cur.openedAt < 250 }

    // Nombre de la lista guardada que esta pantalla necesita abierta ("" ninguna)
    function listNameOf(entry) {
        return entry.type === "playlist" ? entry.name : (entry.listName ?? "")
    }

    // La lista abierta es la de la entrada más alta de la pila que use una: así `playing`
    // encima de `playlist` no la cierra
    function stackListName() {
        for (let i = stack.length - 1; i >= 0; i--) {
            const n = listNameOf(stack[i])
            if (n !== "") return n
        }
        return ""
    }

    function afterChange() {
        const want = stackListName()
        if (want === "") { if (Mpd.wantedName !== "") Mpd.closePlaylist() }
        else if (Mpd.wantedName !== want) Mpd.openPlaylist(want)

        list.selected = cur.selected
        if (cur.type === "name") {
            nameText = cur.text ?? ""
            nameField.text = nameText
            Qt.callLater(() => { if (root.type === "name") { nameField.forceActiveFocus(); nameField.cursorPosition = nameField.text.length } })
        } else {
            releaseNameField()
        }
        if (cur.type === "albums") Qt.callLater(() => flow.setKey(cur.albumKey))
        // Al volver a una entrada que depende de la lista: completar lo que faltaba y atender un
        // `gone` ocurrido mientras había otra pantalla encima
        completeActions()
        checkGone()
    }

    // `actions` de `playlists` abierta antes de que llegara la lectura: capturar el contenido
    // cuando la lista ya está lista (sin tocar las entradas que ya lo tienen)
    function completeActions() {
        const e = cur
        if (e.type === "actions" && e.source === "playlists" && e.expected === null
            && Mpd.playlist.name === e.listName && Mpd.playlist.state === "ready") {
            // Entrada nueva: QML no observa los campos de un objeto suelto
            replaceTop({ expected: Mpd.playlist.tracks.map(t => t.file) })
        }
    }

    // El campo de nombre solo puede tener el teclado en `name`: si conservara el foco oculto,
    // seguiría recibiendo las teclas aunque la pantalla fuera otra
    function releaseNameField() {
        nameField.focus = false
        root.forceActiveFocus()
    }

    // Al mostrarse: lo que suena, si hay algo; si no, el menú
    function reset() {
        opId = -1
        const s = [makeEntry("menu")]
        if (Mpd.active) s.push(makeEntry("playing"))
        stack = s
        afterChange()
        Mpd.attachViewer(root)
        root.forceActiveFocus()
    }

    // El aviso de Mpd se ve 3 s desde que se muestra; con el panel cerrado espera
    function syncNoticeTimer() {
        if (active && Mpd.notice.text !== "") noticeTimer.restart()
        else noticeTimer.stop()
    }

    onActiveChanged: {
        if (active) reset()
        else {
            Mpd.detachViewer(root)
            opId = -1
            stack = [makeEntry("menu")]
            releaseNameField()
        }
        syncNoticeTimer()
    }

    Component.onDestruction: Mpd.detachViewer(root)

    // --- Contenido de las listas ---
    function basename(file) { return file.split("/").pop() }

    function menuRows() {
        return [
            { text: "Cover Flow", icon: String.fromCodePoint(0xF0025), arrow: true },
            { text: "Listas de reproducción", icon: String.fromCodePoint(0xF0CB9), arrow: true }
        ]
    }

    function trackRows(tracks) {
        return tracks.map(t => ({
            text: t.title, detail: t.time ?? "",
            playing: Mpd.active && Mpd.current.file === t.file
        }))
    }

    function playlistRows() {
        return Mpd.playlist.tracks.map(t => ({
            text: t.missing ? basename(t.file) : t.title,
            detail: t.missing ? "falta" : (t.time ?? ""),
            dim: t.missing,
            playing: !t.missing && Mpd.active && Mpd.current.file === t.file
        }))
    }

    function computeRows() {
        const e = cur
        switch (e.type) {
        case "menu": return menuRows()
        case "tracks": return trackRows(e.album.tracks)
        case "playlists": return Mpd.playlists.map(n => ({ text: n, arrow: true, icon: String.fromCodePoint(0xF0CB9) }))
        case "playlist": return Mpd.playlist.name === e.name ? playlistRows() : []
        case "actions": return actionItems(e).map(a => ({ text: a.text, dim: !actionsReady(e) }))
        case "addTo": return [{ text: "Nueva lista…", icon: String.fromCodePoint(0xF0415) }]
            .concat(Mpd.playlists.map(n => ({ text: n, icon: String.fromCodePoint(0xF0CB9) })))
        case "confirm": return [{ text: "Cancelar" }, { text: "Borrar" }]
        }
        return []
    }

    readonly property var rows: computeRows()

    onRowsChanged: {
        // La selección sobrevive a la recarga del modelo: por nombre en `playlists`, por
        // posición acotada en el resto
        // Con la lista aún cargando (o cerrada) las filas están vacías: no es un modelo nuevo
        if (cur.type === "playlist" && !(Mpd.playlist.state === "ready" && Mpd.playlist.name === cur.name)) return
        const n = rows.length
        let i = cur.selected
        if (cur.type === "playlists" && cur.selName) {
            const k = Mpd.playlists.indexOf(cur.selName)
            if (k >= 0) i = k
        }
        // `addTo`: el destino es la lista elegida por nombre (la fila 0 es «Nueva lista…»); si
        // desapareció, vuelve a «Nueva lista…» y se avisa, nunca queda otra lista elegida
        if (cur.type === "addTo" && cur.selName) {
            const k = Mpd.playlists.indexOf(cur.selName)
            if (k >= 0) i = k + 1
            else {
                i = 0
                cur.selName = ""
                Mpd.setNotice("La lista ya no existe", true)
            }
        }
        i = Math.max(0, Math.min(Math.max(0, n - 1), i))
        cur.selected = i
        if (list.selected !== i) list.selected = i
        if (cur.type === "playlists") cur.selName = Mpd.playlists[i] ?? ""
        if (cur.type === "addTo") cur.selName = i > 0 ? (Mpd.playlists[i - 1] ?? "") : ""
    }

    // Mensaje que sustituye al contenido de la pantalla
    readonly property string unavailableText: "MPD NO DISPONIBLE\nsystemctl --user start mpd"

    readonly property string albumMessage: {
        if (!Mpd.available) return unavailableText
        if (Mpd.albums.length > 0) return ""
        if (Mpd.libraryState === "loading") return "Cargando la biblioteca…"
        if (Mpd.libraryState === "error") return "No se pudo leer la biblioteca"
        return "Sin música en ~/Música"
    }

    readonly property string emptyText: {
        switch (cur.type) {
        case "tracks": return "Álbum sin canciones"
        case "playlists":
            if (!Mpd.available) return unavailableText
            if (Mpd.playlistsState === "error") return "No se pudieron leer las listas"
            if (Mpd.playlistsState === "loading") return "Cargando…"
            return "Sin listas. Mantén pulsado el centro sobre un álbum o canción para crear una"
        case "playlist":
            if (Mpd.playlist.name !== cur.name) return "Cargando…"
            switch (Mpd.playlist.state) {
            case "loading": return "Cargando…"
            case "error": return "No se pudo leer la lista"
            case "gone": return "La lista ya no existe"
            }
            return "Lista vacía"
        }
        return ""
    }

    // --- Acciones ---
    function actionsReady(e) {
        return e.expected !== null && Mpd.playlist.name === e.listName && Mpd.playlist.state === "ready"
    }

    function actionItems(e) {
        if (e.source === "playlists") return [{ id: "rename", text: "Renombrar" }, { id: "delete", text: "Borrar" }]
        const items = [{ id: "removeTrack", text: "Quitar canción" }]
        if (e.albumPositions.length > 1) items.push({ id: "removeAlbum", text: "Quitar álbum (" + e.albumPositions.length + ")" })
        return items
    }

    // Guarda el contenido de la lista en cuanto llega, para las acciones de `playlists`
    Connections {
        target: Mpd
        function onPlaylistChanged() {
            root.fillExpected()
            root.completeActions()
            root.checkGone()
        }
        function onFinished(id, ok, code) { root.operationDone(id, ok, code) }
    }

    // La lista de esta pantalla ya no existe: volver a `playlists` (no si una operación nuestra
    // está en curso: renombrar o borrar provoca un `gone` transitorio)
    function checkGone() {
        if (!active || Mpd.busy || opId >= 0) return
        const pl = Mpd.playlist
        if (pl.state !== "gone") return
        if (listNameOf(cur) !== pl.name) return
        popTo("playlists")
        Mpd.closePlaylist()
    }

    function startOp(id, kind) {
        if (id < 0) return false
        opId = id
        opEntry = cur.uid
        opKind = kind
        return true
    }

    function operationDone(id, ok, code) {
        if (id !== opId) return
        const kind = opKind
        const entryUid = opEntry
        opId = -1
        if (code === 12 && active && cur.uid === entryUid) conflict(kind)
        if (ok && active && cur.uid === entryUid) {
            switch (kind) {
            case "play": if (type !== "playing") push(makeEntry("playing")); break
            case "add": pop(); break
            case "create": popCount(2); break          // nombre + addTo
            case "rename": finishListEdit(cur.text !== undefined ? nameText.trim() : ""); break
            case "delete": finishListEdit(""); break
            case "remove": pop(); break
            }
        }
        checkGone()
    }

    // La lista cambió por fuera desde que se leyó (código 12): el contenido esperado de la
    // entrada ya no vale. Se vuelve a la pantalla de la lista para elegir de nuevo sobre el
    // contenido actual; al renombrar se queda en el nombre, con el texto, hasta que llegue la
    // siguiente lectura
    function conflict(kind) {
        const name = listNameOf(cur)
        switch (kind) {
        case "delete": popTo("playlists"); break
        case "remove": pop(); if (name !== "") Mpd.refreshPlaylist(name); break
        case "rename":
            // También la entrada `actions` de debajo: sin contenido hasta la lectura nueva
            stack = stack.map(e => (e.listName === name && e.expected !== undefined && e.source !== "playlist")
                ? Object.assign({}, e, { expected: null }) : e)
            Mpd.refreshPlaylist(name)
            break
        }
    }

    // Rellena `expected` (null) de las entradas de la lista abierta cuando esta ya está leída.
    // Tras un conflicto la lista pasa antes por `loading` (Mpd.refreshPlaylist), así que lo que
    // llega es siempre la lectura nueva
    function fillExpected() {
        const pl = Mpd.playlist
        if (pl.state !== "ready") return
        if (!stack.some(e => e.listName === pl.name && e.expected === null)) return
        const files = pl.tracks.map(t => t.file)
        stack = stack.map(e => (e.listName === pl.name && e.expected === null)
            ? Object.assign({}, e, { expected: files }) : e)
    }

    // Tras renombrar o borrar: de vuelta en `playlists`, sin entradas con el nombre viejo
    function finishListEdit(newName) {
        popTo("playlists")
        Mpd.closePlaylist()
        const t = root.cur
        if (t.type === "playlists") {
            t.selName = newName
            const k = Mpd.playlists.indexOf(newName)
            if (k >= 0) { t.selected = k; list.selected = k }
        }
    }

    function playIndex(i) {
        if (type === "tracks") startOp(Mpd.playAlbum(cur.album, i), "play")
        else if (type === "playlist") {
            // Solo si la lista publicada es la de la pantalla (otra vista pudo abrir otra)
            if (Mpd.playlist.name !== cur.name || Mpd.playlist.state !== "ready") return
            startOp(Mpd.playPlaylist(i), "play")
        }
    }

    function currentAlbum() { return Mpd.albums[flow.currentIndex] ?? null }

    // Centro / Enter / clic en una fila
    function activate() {
        switch (type) {
        case "menu":
            if (list.selected === 0) {
                const i = Mpd.currentAlbum
                push(makeEntry("albums", { albumKey: (Mpd.albums[i] ?? Mpd.albums[0])?.key ?? "" }))
            } else push(makeEntry("playlists", { selName: "" }))
            break
        case "albums": {
            const a = currentAlbum()
            if (a) push(makeEntry("tracks", { album: a, selected: Math.max(0, a.tracks.findIndex(t => Mpd.active && t.file === Mpd.current.file)) }))
            break
        }
        case "tracks":
        case "playlist":
            playIndex(list.selected)
            break
        case "playlists": {
            const name = Mpd.playlists[list.selected]
            if (name !== undefined) push(makeEntry("playlist", { name: name }))
            break
        }
        case "actions": if (!fresh()) runAction(); break
        case "addTo": if (!fresh()) addToSelected(); break
        case "name": submitName(); break
        case "confirm":
            if (fresh()) break
            if (list.selected === 1) startOp(Mpd.removePlaylist(cur.listName, cur.expected), "delete")
            else pop()
            break
        }
    }

    // Mantener el centro / clic derecho / A
    function hold() {
        switch (type) {
        case "albums": {
            const a = currentAlbum()
            if (a) push(makeEntry("addTo", { files: a.tracks.map(t => t.file), label: a.album, selName: "" }))
            break
        }
        case "tracks": {
            const t = cur.album.tracks[list.selected]
            if (t) push(makeEntry("addTo", { files: [t.file], label: t.title, selName: "" }))
            break
        }
        case "playing":
            if (Mpd.active) push(makeEntry("addTo", { files: [Mpd.current.file], label: Mpd.current.title, selName: "" }))
            break
        case "playlists": {
            const name = Mpd.playlists[list.selected]
            if (name === undefined) break
            Mpd.openPlaylist(name)
            push(makeEntry("actions", { source: "playlists", listName: name, expected: null, albumPositions: [] }))
            break
        }
        case "playlist": {
            const tracks = Mpd.playlist.tracks
            const i = list.selected
            if (Mpd.playlist.name !== cur.name || Mpd.playlist.state !== "ready" || i >= tracks.length) break
            const key = tracks[i].missing ? null : Mpd.byFile[tracks[i].file]?.key
            const same = []
            if (key) tracks.forEach((t, k) => { if (!t.missing && Mpd.byFile[t.file]?.key === key) same.push(k + 1) })
            push(makeEntry("actions", {
                source: "playlist", listName: cur.name, expected: tracks.map(t => t.file),
                position: i + 1, albumPositions: same
            }))
            break
        }
        }
    }

    function runAction() {
        const e = cur
        if (!actionsReady(e)) {
            if (Mpd.playlist.name === e.listName && Mpd.playlist.state === "error") {
                Mpd.setNotice("No se pudo leer la lista", true)
                Mpd.openPlaylist(e.listName)
            } else Mpd.setNotice("La lista aún se está leyendo", true)
            return
        }
        const item = actionItems(e)[list.selected]
        if (!item) return
        switch (item.id) {
        case "rename": push(makeEntry("name", { mode: "rename", listName: e.listName, expected: e.expected, text: e.listName })); break
        case "delete": push(makeEntry("confirm", { listName: e.listName, expected: e.expected })); break
        case "removeTrack": startOp(Mpd.removeTracks(e.listName, [e.position], e.expected), "remove"); break
        case "removeAlbum": startOp(Mpd.removeTracks(e.listName, e.albumPositions, e.expected), "remove"); break
        }
    }

    function addToSelected() {
        const e = cur
        if (list.selected === 0) {
            push(makeEntry("name", { mode: "create", files: e.files, text: "" }))
            return
        }
        // Por nombre, no por posición: otro cliente puede haber creado o borrado listas
        const name = e.selName ?? ""
        if (name !== "" && Mpd.playlists.indexOf(name) >= 0) startOp(Mpd.addToPlaylist(name, e.files), "add")
    }

    function submitName() {
        if (type !== "name" || fresh()) return
        const e = cur
        if (e.mode === "rename" && e.expected === null) {
            // Sin contenido esperado tras un conflicto: avisar y, si la relectura falló, repetirla
            if (Mpd.playlist.name === e.listName && Mpd.playlist.state === "error") {
                Mpd.setNotice("No se pudo leer la lista", true)
                Mpd.openPlaylist(e.listName)
            } else Mpd.setNotice("La lista aún se está leyendo", true)
            return
        }
        if (e.mode === "create") startOp(Mpd.createPlaylist(nameText, e.files), "create")
        else startOp(Mpd.renamePlaylist(e.listName, nameText, e.expected), "rename")
    }

    function openPlaying() {
        if (Mpd.active && type !== "name" && type !== "playing") push(makeEntry("playing"))
    }

    // Rueda: mover la selección (en `playing`, el volumen)
    function move(delta) {
        switch (type) {
        case "albums": flow.step(delta); break
        case "playing": Levels.nudgeVolume(0.02 * delta); break
        case "name": break
        default: list.step(delta)
        }
    }

    function back() { pop() }

    // --- Teclado ---
    // Un solo manejador para el popup y para la cápsula (IndicatorBar), a la que le llegan las
    // teclas cuando el popup no las recibe
    Keys.onPressed: event => { event.accepted = handleKey(event) }

    function handleKey(event) {
        const ctrl = event.modifiers & Qt.ControlModifier
        const k = event.key
        const left = k === Qt.Key_Left || (ctrl && k === Qt.Key_H)     // Ctrl+H: izquierda
        const right = k === Qt.Key_Right || (ctrl && k === Qt.Key_S)   // Ctrl+S: derecha
        const up = k === Qt.Key_Up || (ctrl && k === Qt.Key_N)         // Ctrl+N: arriba
        const down = k === Qt.Key_Down || (ctrl && k === Qt.Key_T)     // Ctrl+T: abajo
        const enter = k === Qt.Key_Return || k === Qt.Key_Enter
        const repeat = event.isAutoRepeat === true

        if (type === "name") {
            // Camino de reserva si las teclas llegan a la cápsula y no al campo
            if (k === Qt.Key_Escape) { pop(); return true }
            // Con el foco en el campo, `onAccepted` ya lo guarda: un solo camino para Enter
            if (enter) { if (!repeat && !nameField.activeFocus) submitName(); return true }
            if (k === Qt.Key_Backspace) { nameField.text = nameField.text.slice(0, -1); return true }
            if (!ctrl && event.text.length === 1 && event.text >= " ") {
                nameField.text = nameField.text + event.text
                return true
            }
            return false
        }

        if (k === Qt.Key_Space) { if (!repeat) Mpd.toggle(); return true }
        if (k === Qt.Key_A) { if (!repeat) hold(); return true }
        if (k === Qt.Key_P) { if (!repeat) openPlaying(); return true }
        if (k === Qt.Key_Escape) return pop()

        if (type === "albums") {
            if (left) flow.step(-1)
            else if (right) flow.step(1)
            else if (enter || down) { if (!repeat) activate() }
            else return false
        } else if (type === "playing") {
            if (left) Mpd.prev()
            else if (right) Mpd.next()
            else if (up) pop()
            else return false
        } else {
            if (up) list.step(-1)
            else if (down) list.step(1)
            else if (left) pop()
            else if (right || enter) { if (!repeat) activate() }
            else return false
        }
        return true
    }

    // --- Dibujo ---
    readonly property string titleText: {
        switch (type) {
        case "menu": return "Música"
        case "albums": return "Cover Flow"
        case "tracks": return cur.album.album
        case "playlists": return "Listas"
        case "playlist": return cur.name
        case "playing": return "Reproduciendo"
        case "actions": return cur.listName
        case "addTo": return "Añadir a…"
        case "name": return cur.mode === "create" ? "Nueva lista" : "Renombrar"
        case "confirm": return "Confirmar"
        }
        return ""
    }

    Rectangle {
        id: body
        anchors.horizontalCenter: parent.horizontalCenter
        width: 288
        height: 12 + 200 + 14 + wheel.height + 16
        radius: 22
        color: Qt.tint(Theme.bg, Qt.alpha(Theme.text, 0.06))
        border.width: 1
        border.color: Theme.panelBorder

        // Rueda del ratón (una muesca = un paso) y dos dedos (40 px = un paso)
        WheelHandler {
            property real swipe: 0
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                // En `playing` la rueda hacia arriba sube el volumen; en las listas, hacia abajo avanza
                const sign = root.type === "playing" ? -1 : 1
                let d = event.pixelDelta.x !== 0 ? event.pixelDelta.x : event.pixelDelta.y
                if (event.inverted) d = -d
                if (d === 0) {
                    const a = event.angleDelta.x !== 0 ? event.angleDelta.x : event.angleDelta.y
                    if (a > 0) root.move(-sign)
                    else if (a < 0) root.move(sign)
                    return
                }
                swipe += d
                while (swipe >= 40) { root.move(-sign); swipe -= 40 }
                while (swipe <= -40) { root.move(sign); swipe += 40 }
            }
        }

        // Pantalla
        Rectangle {
            id: screen
            x: 12
            y: 12
            width: 264
            height: 200
            radius: 8
            color: Theme.bg
            border.width: 1
            border.color: Theme.panelBorder
            clip: true

            // Cabecera: título y símbolo de play/pausa (abre `playing`)
            Rectangle {
                id: header
                width: parent.width
                height: 22
                color: Theme.surface

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.right: statusIcon.left
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.titleText
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.bold: true
                    elide: Text.ElideRight
                }

                CenteredText {
                    id: statusIcon
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    visible: Mpd.active
                    text: String.fromCodePoint(Mpd.playing ? 0xF040A : 0xF03E4)   // nf-md-play / pause
                    color: statusArea.containsMouse ? Theme.highlight : root.type === "playing" ? Theme.aqua : Theme.text
                    font.family: Theme.font
                    font.pixelSize: 12
                }

                MouseArea {
                    id: statusArea
                    anchors.right: parent.right
                    width: 32
                    height: parent.height
                    enabled: Mpd.active
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openPlaying()
                }
            }

            Item {
                id: content
                y: 22
                width: parent.width
                height: 178

                CoverFlow {
                    id: flow
                    width: parent.width
                    visible: root.type === "albums" && root.albumMessage === ""
                    model: Mpd.albums
                    onActivated: root.activate()
                    onHeld: root.hold()
                    onCurrentKeyChanged: if (root.type === "albums") root.cur.albumKey = currentKey
                }

                IpodList {
                    id: list
                    anchors.fill: parent
                    visible: ["menu", "tracks", "playlists", "playlist", "actions", "addTo"].indexOf(root.type) >= 0
                             || (root.type === "confirm")
                    height: root.type === "confirm" ? 48 : parent.height
                    anchors.topMargin: root.type === "confirm" ? 90 : 0
                    model: root.rows
                    emptyText: root.emptyText
                    onActivated: root.activate()
                    onHeld: root.hold()
                    onSelectedChanged: {
                        if (root.cur.selected !== selected) root.cur.selected = selected
                        if (root.cur.type === "playlists") root.cur.selName = Mpd.playlists[selected] ?? ""
                        if (root.cur.type === "addTo") root.cur.selName = selected > 0 ? (Mpd.playlists[selected - 1] ?? "") : ""
                    }
                }

                // Mensaje que sustituye al cover flow
                Text {
                    anchors.centerIn: parent
                    width: parent.width - 24
                    visible: root.type === "albums" && root.albumMessage !== ""
                    text: root.albumMessage
                    color: Theme.muted
                    font.family: Theme.font
                    font.pixelSize: 10
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                // Reproduciendo
                Item {
                    anchors.fill: parent
                    visible: root.type === "playing"

                    // Clic derecho en la carátula o el texto: añadir a una lista (el izquierdo y
                    // la barra de tiempo no se tocan)
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: root.hold()
                    }

                    CoverArt {
                        id: playingCover
                        x: 12
                        y: 12
                        width: 96
                        height: 96
                        radius: 8
                        source: Mpd.currentCover
                    }

                    Column {
                        anchors.left: playingCover.right
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: playingCover.verticalCenter
                        spacing: 4

                        Text {
                            width: parent.width
                            text: Mpd.active ? Mpd.current.title : "Nada en reproducción"
                            color: Theme.text
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.bold: true
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: Mpd.current.artist
                            visible: text !== ""
                            color: Theme.aqua
                            font.family: Theme.font
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: Mpd.current.album
                            visible: text !== ""
                            color: Theme.muted
                            font.family: Theme.font
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }
                    }

                    TimeBar {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 12
                        y: 130
                        visible: Mpd.duration > 0
                        position: Mpd.elapsed
                        length: Mpd.duration
                        canSeek: true
                        onSeek: f => Mpd.seek(f)
                    }
                }

                // Nombre de la lista
                Item {
                    anchors.fill: parent
                    visible: root.type === "name"

                    Text {
                        x: 12
                        y: 16
                        text: "NOMBRE DE LA LISTA"
                        color: Theme.muted
                        font.family: Theme.font
                        font.pixelSize: 9
                        font.letterSpacing: 1
                    }

                    Rectangle {
                        x: 12
                        y: 36
                        width: parent.width - 24
                        height: 30
                        radius: 6
                        color: Theme.bg
                        border.width: 1
                        border.color: nameField.activeFocus ? Theme.accent : Theme.panelBorder

                        TextInput {
                            id: nameField
                            enabled: root.type === "name"
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            verticalAlignment: TextInput.AlignVCenter
                            maximumLength: 60
                            clip: true
                            color: Theme.text
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.bg
                            font.family: Theme.font
                            font.pixelSize: 12
                            onTextChanged: root.nameText = text
                            onAccepted: root.submitName()
                        }
                    }

                    Text {
                        x: 12
                        y: 78
                        width: parent.width - 24
                        text: "Enter guarda · Esc cancela"
                        color: Theme.muted
                        font.family: Theme.font
                        font.pixelSize: 10
                    }
                }

                // Pregunta de confirmación
                Text {
                    x: 12
                    y: 20
                    width: parent.width - 24
                    visible: root.type === "confirm"
                    text: "¿Borrar «" + (root.cur.listName ?? "") + "»?"
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.bold: true
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                }
            }

            // Aviso de Mpd (3 s desde que se ve)
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 26
                visible: root.active && Mpd.notice.text !== ""
                color: Mpd.notice.error ? Theme.error : Theme.success

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    verticalAlignment: Text.AlignVCenter
                    text: Mpd.notice.text
                    color: Theme.bg
                    font.family: Theme.font
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
            }

            // 3 s desde que se ve: corre solo con la vista activa y un aviso pendiente (se
            // gestiona con start/stop desde `syncNoticeTimer`, sin enlazar `running`)
            Timer {
                id: noticeTimer
                interval: 3000
                onTriggered: Mpd.clearNotice()
            }

            Connections {
                target: Mpd
                function onNoticeChanged() { root.syncNoticeTimer() }
            }
        }

        IpodWheel {
            id: wheel
            x: (parent.width - width) / 2
            y: 12 + 200 + 14
            width: 170
            height: 170

            onStep: delta => root.move(delta)
            onMenu: root.back()
            onPrevious: Mpd.prev()
            onNext: Mpd.next()
            onPlayPause: Mpd.toggle()
            onCenter: root.activate()
            onCenterHeld: root.hold()
        }
    }
}
