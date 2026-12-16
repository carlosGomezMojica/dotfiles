pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Biblioteca y estado de MPD a través de mpc (pestaña MPD del panel multimedia).
// `mpc idleloop` avisa de los cambios; las carátulas salen de cover/folder/front.(jpg|png)
// en la carpeta del álbum o, si no hay, de la imagen incrustada (ffmpeg -> ~/.cache/mpd-covers).
// Las listas de reproducción se leen con mpc y se escriben (y la cola se sustituye) con
// scripts/mpd-listas.sh, una operación a la vez; el resultado llega en `finished` y `notice`.
Singleton {
    id: root

    readonly property string musicDir: Quickshell.env("HOME") + "/Música"

    // mpc responde (MPD en marcha)
    property bool available: false
    // [{ key, album, artist, dir, cover, tracks: [{ title, track, time, file }] }]
    property var albums: []
    property var covers: ({})
    // "loading" | "ready" | "error": la biblioteca solo se publica si mpc listall termina bien
    property string libraryState: "loading"
    // archivo -> { key, album, artist, title, time }: a qué álbum pertenece cada archivo
    property var byFile: ({})
    // Nombres de las listas guardadas (ordenados) y estado de su lectura
    property var playlists: []
    property string playlistsState: "loading"
    // Lista abierta: { name, state: "closed"|"loading"|"ready"|"error"|"gone",
    //                  tracks: [{ title, artist, time, file, missing }] }
    property var playlist: ({ name: "", state: "closed", tracks: [] })

    // "play" | "pause" | "stop"
    property string state: "stop"
    readonly property bool playing: state === "play"
    readonly property bool active: state !== "stop" && current.file !== ""
    property var current: ({ title: "", album: "", artist: "", file: "" })
    property real elapsed: 0
    property real duration: 0
    readonly property string currentCover: coverFor(current.file)
    // Índice en `albums` del álbum que suena (-1 si ninguno)
    readonly property int currentAlbum: albums.findIndex(a => a.dir === dirOf(current.file))

    // La vista lo activa mientras se ve, para refrescar el tiempo cada segundo
    property bool watching: false
    // Última vista activada (hay una por monitor): solo ella apaga `watching` y cierra la
    // lista abierta, para que ocultar la A después de activar la B no afecte a la B
    property var viewer: null

    // Operación de escritura en curso (una a la vez)
    property bool busy: false
    // Último aviso: { text, error }. Un error pendiente no lo tapa un aviso de éxito posterior
    property var notice: ({ text: "", error: false })
    // Script de escritura (configurable para probar un arranque fallido)
    property string script: Quickshell.shellDir + "/scripts/mpd-listas.sh"
    // Plazo de seguridad de cada operación (el script lleva el suyo de 5 s por orden de mpc)
    property int opTimeout: 30000

    // Termina una operación: id, si sirvió y el código de salida del script (12 = la lista cambió)
    signal finished(int id, bool ok, int code)

    function attachViewer(item) {
        viewer = item
        watching = true
    }

    function detachViewer(item) {
        if (viewer !== item) return
        viewer = null
        watching = false
        closePlaylist()
    }

    function dirOf(file) {
        const i = (file || "").lastIndexOf("/")
        return i < 0 ? "." : file.slice(0, i)
    }

    function coverFor(file) { return coverForDir(dirOf(file)) }

    function coverForDir(dir) {
        const c = covers[dir] ?? ""
        return c !== "" ? "file://" + c : ""
    }

    // "m:ss" o "h:mm:ss" -> segundos
    function seconds(t) {
        return (t || "").split(":").reduce((acc, p) => acc * 60 + (parseInt(p) || 0), 0)
    }

    // --- Acciones ---
    function playAlbum(album, index) {
        return playFiles(album.tracks.map(t => t.file), index)
    }

    // Reproduce la canción `index` (de la vista) de la lista abierta, sin las ausentes
    function playPlaylist(index) {
        if (libraryState !== "ready") { setNotice("La biblioteca aún no está lista", true); return -1 }
        const tracks = playlist.tracks
        if (index < 0 || index >= tracks.length || tracks[index].missing) {
            setNotice("Esa canción ya no está en la biblioteca", true)
            return -1
        }
        const files = []
        let at = 0
        for (let i = 0; i < tracks.length; i++) {
            if (tracks[i].missing) continue
            if (i === index) at = files.length
            files.push(tracks[i].file)
        }
        return playFiles(files, at)
    }

    // La cola no se vacía hasta que lo nuevo está dentro y sonando (lo hace el script)
    function playFiles(files, index) {
        if (files.length === 0 || index < 0 || index >= files.length) {
            setNotice("No hay nada que reproducir", true)
            return -1
        }
        return startOp(["reproducir", String(index)], files, { kind: "reproducir" })
    }

    function createPlaylist(name, files) {
        const n = cleanName(name)
        if (n === null) { setNotice("Nombre no válido (vacío, con «/» o de más de 60 caracteres)", true); return -1 }
        return startOp(["crear", n], files, { kind: "crear", name: n })
    }

    function addToPlaylist(name, files) {
        return startOp(["anadir", name], files, { kind: "anadir", name: name })
    }

    // `expected`: archivos de la lista tal como se veía; si cambió, no se toca nada
    function renamePlaylist(name, newName, expected) {
        const n = cleanName(newName)
        if (n === null) { setNotice("Nombre no válido (vacío, con «/» o de más de 60 caracteres)", true); return -1 }
        return startOp(["renombrar", name, n], expected, { kind: "renombrar", name: name, newName: n })
    }

    function removePlaylist(name, expected) {
        return startOp(["borrar", name], expected, { kind: "borrar", name: name })
    }

    // `positions` desde 1; el script las ordena de mayor a menor
    function removeTracks(name, positions, expected) {
        return startOp(["quitar", name].concat(positions.map(p => String(p))), expected, { kind: "quitar", name: name })
    }

    // Recorta espacios; null si está vacío, lleva «/» o salto de línea, o pasa de 60 caracteres
    function cleanName(name) {
        const n = (name || "").trim()
        if (n === "" || n.length > 60 || /[\/\r\n]/.test(n)) return null
        return n
    }

    function setNotice(text, error) {
        // Un error pendiente no lo tapa un aviso de éxito
        if (!error && notice.text !== "" && notice.error) return
        notice = { text: text, error: error }
    }

    function clearNotice() { notice = { text: "", error: false } }

    function toggle() { Quickshell.execDetached(["mpc", "-q", "toggle"]) }
    function next() { Quickshell.execDetached(["mpc", "-q", "next"]) }
    function prev() { Quickshell.execDetached(["mpc", "-q", "prev"]) }
    function seek(fraction) { Quickshell.execDetached(["mpc", "-q", "seek", Math.round(fraction * 100) + "%"]) }

    // --- Biblioteca ---
    function reloadLibrary() {
        // Con una lectura en curso, repetirla al terminar
        if (library.running) { libraryPending = true; return }
        launchLibrary()
    }

    property bool libraryPending: false

    function launchLibrary() {
        libraryPending = false
        library.exited = false
        library.streamDone = false
        if (albums.length === 0) libraryState = "loading"
        library.running = true
    }

    // Publica la biblioteca cuando han llegado `exited` y el fin del texto (son señales separadas)
    function libraryCheck() {
        if (!library.exited || !library.streamDone) return
        if (libraryPending) { launchLibrary(); return }
        if (library.code === 0) parseLibrary(library.collected)
        else libraryState = "error"   // conserva `albums`
    }

    Process {
        id: library
        property bool exited: false
        property bool streamDone: false
        property int code: 0
        property string collected: ""
        // albumartist, artist, album, track, title, time, file (separados por tabulador)
        command: ["mpc", "listall", "-f",
                  ["[%albumartist%]", "[%artist%]", "[%album%]", "[%track%]", "[%title%]", "[%time%]", "%file%"].join("\t")]
        stdout: StdioCollector {
            onStreamFinished: {
                library.collected = text
                library.streamDone = true
                root.libraryCheck()
            }
        }
        onExited: code => {
            library.code = code
            library.exited = true
            root.libraryCheck()
        }
    }

    function parseLibrary(text) {
        const groups = {}
        const index = {}
        for (const line of text.split("\n")) {
            const f = line.split("\t")
            if (f.length < 7 || f[6] === "") continue
            const file = f[6]
            const dir = dirOf(file)
            const artist = f[0] || f[1] || "Desconocido"
            const album = f[2] || dir.split("/").pop() || "Sin álbum"
            const key = artist + "\u0000" + album
            if (!groups[key]) groups[key] = { key: key, album: album, artist: artist, dir: dir, tracks: [] }
            const title = f[4] || file.split("/").pop().replace(/\.[^.]+$/, "")
            groups[key].tracks.push({
                title: title,
                track: parseInt(f[3]) || 0,
                time: f[5],
                file: file
            })
            index[file] = { key: key, album: album, artist: artist, title: title, time: f[5] }
        }
        const list = Object.values(groups)
        for (const a of list) a.tracks.sort((x, y) => x.track - y.track || x.file.localeCompare(y.file))
        list.sort((x, y) => x.artist.localeCompare(y.artist) || x.album.localeCompare(y.album))
        albums = list
        byFile = index
        libraryState = "ready"
        // `missing` depende de la biblioteca
        if (playlist.state === "ready") playlist = Object.assign({}, playlist, { tracks: markMissing(playlist.tracks) })
        if (list.length > 0) {
            coverScan.command = ["sh", "-c", coverScript, "sh", musicDir].concat(list.map(a => a.dir))
            coverScan.running = true
        }
    }

    // Carátula por carpeta: archivo de la carpeta o imagen incrustada (en caché)
    readonly property string coverScript: '
        m="$1"; shift; c="$HOME/.cache/mpd-covers"; mkdir -p "$c"
        for d in "$@"; do
            f=""
            for n in cover folder front Cover Folder Front; do
                for e in jpg jpeg png; do
                    [ -z "$f" ] && [ -f "$m/$d/$n.$e" ] && f="$m/$d/$n.$e"
                done
            done
            if [ -z "$f" ]; then
                o="$c/$(printf %s "$d" | md5sum | cut -c1-32).jpg"
                if [ ! -s "$o" ]; then
                    a=$(find "$m/$d" -maxdepth 1 -type f \\( -iname "*.mp3" -o -iname "*.flac" -o -iname "*.m4a" -o -iname "*.ogg" -o -iname "*.opus" \\) | sort | head -n 1)
                    [ -n "$a" ] && ffmpeg -nostdin -loglevel error -y -i "$a" -an -frames:v 1 "$o" 2>/dev/null
                fi
                [ -s "$o" ] && f="$o"
            fi
            printf "%s\\t%s\\n" "$d" "$f"
        done'

    Process {
        id: coverScan
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {}
                for (const line of text.split("\n")) {
                    const i = line.indexOf("\t")
                    if (i > 0) map[line.slice(0, i)] = line.slice(i + 1)
                }
                root.covers = map
                root.albums = root.albums.map(a => Object.assign({}, a, { cover: root.coverForDir(a.dir) }))
            }
        }
    }

    // --- Listas de reproducción ---
    // ¿El archivo no está en la biblioteca ni es una URL? Sin una biblioteca lista, nada falta
    function isMissing(file) {
        return libraryState === "ready" && !(file in byFile) && file.indexOf("://") < 0
    }

    function markMissing(tracks) {
        return tracks.map(t => Object.assign({}, t, { missing: isMissing(t.file) }))
    }

    // Los avisos de `stored_playlist` llegan repetidos: se agrupan
    Timer {
        id: storedTimer
        interval: 150
        onTriggered: root.reloadPlaylists()
    }

    // Relee nombres y la lista abierta
    function reloadPlaylists() {
        readNames()
        if (wantedName !== "") readPlaylist(wantedName)
    }

    // Nombres: una petición a la vez; si llega otra con una en curso, se repite al terminar
    property bool namesPending: false

    function readNames() {
        if (names.running) { namesPending = true; return }
        launchNames()
    }

    function launchNames() {
        namesPending = false
        names.exited = false
        names.streamDone = false
        names.running = true
    }

    function namesCheck() {
        if (!names.exited || !names.streamDone) return
        if (namesPending) { launchNames(); return }
        if (names.code !== 0) { playlistsState = "error"; return }
        const list = names.collected.split("\n").filter(n => n !== "")
        list.sort((a, b) => a.localeCompare(b))
        playlists = list
        playlistsState = "ready"
        // La lista abierta desapareció (borrada o renombrada por otro cliente)
        if (wantedName !== "" && list.indexOf(wantedName) < 0 && playlist.state !== "gone")
            playlist = { name: wantedName, state: "gone", tracks: [] }
    }

    Process {
        id: names
        property bool exited: false
        property bool streamDone: false
        property int code: 0
        property string collected: ""
        command: ["timeout", "5", "mpc", "lsplaylists"]
        stdout: StdioCollector {
            onStreamFinished: {
                names.collected = text
                names.streamDone = true
                root.namesCheck()
            }
        }
        onExited: code => {
            names.code = code
            names.exited = true
            root.namesCheck()
        }
    }

    // Lista abierta: cada lectura lleva el nombre pedido, y solo se publica si sigue siendo el
    // que se quiere (cerrar o abrir otra descarta lo que llega tarde)
    property string wantedName: ""
    property bool trackPending: false

    function openPlaylist(name) { readPlaylist(name) }

    // Vuelve a leer la lista abierta descartando lo que había: con `loading` nadie la republica
    // (parseLibrary) ni la toma por la lectura nueva hasta que esta llegue
    function refreshPlaylist(name) {
        playlist = { name: name, state: "loading", tracks: [] }
        readPlaylist(name)
    }

    function closePlaylist() {
        wantedName = ""
        trackPending = false
        playlist = { name: "", state: "closed", tracks: [] }
    }

    function readPlaylist(name) {
        wantedName = name
        if (playlist.name !== name) playlist = { name: name, state: "loading", tracks: [] }
        if (trackReader.running) { trackPending = true; return }
        launchTracks()
    }

    function launchTracks() {
        trackPending = false
        trackReader.exited = false
        trackReader.streamDone = false
        trackReader.asked = wantedName
        trackReader.command = ["timeout", "5", "mpc", "-f", "[%title%]\t[[%albumartist%]|[%artist%]]\t[%time%]\t%file%",
                               "playlist", "--", wantedName]
        trackReader.running = true
    }

    function tracksCheck() {
        if (!trackReader.exited || !trackReader.streamDone) return
        if (trackPending) { launchTracks(); return }
        // Cerrada o cambiada mientras se leía
        if (trackReader.asked !== wantedName || wantedName === "") return
        if (trackReader.code !== 0) {
            // Quizá ya no existe: releer los nombres lo decide ("gone")
            playlist = { name: wantedName, state: "error", tracks: [] }
            readNames()
            return
        }
        const tracks = []
        for (const line of trackReader.collected.split("\n")) {
            const f = line.split("\t")
            if (f.length < 4 || f[3] === "") continue
            tracks.push({
                title: f[0] || f[3].split("/").pop().replace(/\.[^.]+$/, ""),
                artist: f[1],
                time: f[2],
                file: f[3]
            })
        }
        playlist = { name: wantedName, state: "ready", tracks: markMissing(tracks) }
    }

    Process {
        id: trackReader
        property bool exited: false
        property bool streamDone: false
        property int code: 0
        property string collected: ""
        property string asked: ""
        stdout: StdioCollector {
            onStreamFinished: {
                trackReader.collected = text
                trackReader.streamDone = true
                root.tracksCheck()
            }
        }
        onExited: code => {
            trackReader.code = code
            trackReader.exited = true
            root.tracksCheck()
        }
    }

    // --- Escritura: una operación a la vez con scripts/mpd-listas.sh ---
    property int opSeq: 0
    property int opId: -1            // operación en curso (-1: ninguna)
    property var opInfo: ({})
    property string opInput: ""
    property var opArgs: []
    property bool opQueued: false    // lanzarla cuando muera el proceso anterior
    property bool opExited: false
    property bool opStreamDone: false
    property int opCode: 0
    property string opOutput: ""

    // Devuelve el id de la operación, o -1 si hay otra en curso (con aviso)
    function startOp(args, files, info) {
        if (busy) { setNotice("Hay otra operación en curso", true); return -1 }
        // Validar antes de tocar el estado: un argumento no válido no deja un `opId` colgado
        if (!Array.isArray(args) || !Array.isArray(files)) {
            setNotice("Datos no válidos", true)
            return -1
        }
        opSeq++
        opId = opSeq
        opInfo = info
        opInput = files.length > 0 ? files.join("\n") + "\n" : ""
        opArgs = args
        opExited = false
        opStreamDone = false
        opCode = 0
        opOutput = ""
        busy = true
        opLimit.interval = opTimeout
        opLimit.restart()
        // Un proceso anterior matado por el plazo aún puede estar muriendo
        if (writer.running) { opQueued = true; writer.running = false }
        else launchOp()
        return opId
    }

    function launchOp() {
        writer.command = [script].concat(opArgs)
        writer.stdinEnabled = true
        writer.running = true
    }

    function opCheck() {
        if (opId < 0 || !opExited || !opStreamDone) return
        endOp(opCode, opOutput.trim())
    }

    // Fin único de la operación: lo llama el resultado normal o el plazo de seguridad
    function endOp(code, output) {
        if (opId < 0) return
        const id = opId
        const info = opInfo
        opId = -1
        busy = false
        opLimit.stop()
        // El 16 deja sonando lo elegido: la operación sirvió, aunque quede el aviso de error
        const ok = code === 0 || code === 16
        const text = noticeFor(code, output, info)
        if (text !== "") setNotice(text, code !== 0)
        if (info.kind !== "reproducir") storedTimer.restart()
        finished(id, ok, code)
    }

    function noticeFor(code, output, info) {
        const n = "«" + (info.name ?? "") + "»"
        switch (code) {
        case 0:
            switch (info.kind) {
            case "crear": return "Lista " + n + " creada"
            case "anadir": return "Añadido a " + n
            case "renombrar": return "Lista renombrada a «" + info.newName + "»"
            case "borrar": return "Lista " + n + " borrada"
            case "quitar": return "Quitado de " + n
            }
            return ""
        case 2: return info.kind === "reproducir" ? "No hay nada que reproducir" : "Nombre o datos no válidos"
        case 3: return "MPD no responde"
        case 10: return "Ya existe una lista con ese nombre"
        case 11: return "La lista ya no existe"
        case 12: return "La lista cambió; vuelve a intentarlo"
        case 13: {
            const p = output.split(" ")
            return "Solo se añadieron " + p[0] + " de " + p[1]
        }
        case 14: return "No se añadió nada"
        case 15: return "No se sabe si se guardó; revisa la lista"
        case 16: return "Suena lo elegido, pero la cola anterior no se borró"
        case 17: return "No se pudo reproducir; la cola sigue como estaba"
        case 18: return "No se pudo reproducir ni deshacer: otro cliente cambió la cola"
        }
        return info.kind === "reproducir" ? "No se pudo confirmar la reproducción"
                                          : "No se sabe si se guardó; revisa la lista"
    }

    // Si el script no arranca, Process puede no emitir `exited`: este plazo libera `busy`
    Timer {
        id: opLimit
        onTriggered: {
            if (root.opId < 0) return
            root.opQueued = false
            writer.running = false
            root.endOp(-1, "")
        }
    }

    Process {
        id: writer
        stdinEnabled: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.opId < 0 || root.opQueued) return
                root.opOutput = text
                root.opStreamDone = true
                root.opCheck()
            }
        }
        onStarted: {
            write(root.opInput)
            // Cerrar la entrada: el script lee hasta el final
            stdinEnabled = false
        }
        onExited: code => {
            if (root.opQueued) {
                root.opQueued = false
                root.launchOp()
                return
            }
            if (root.opId < 0) return
            root.opCode = code
            root.opExited = true
            root.opCheck()
        }
    }

    // --- Estado ---
    // La escucha (idle) terminó: al volver a responder hay que releer lo que cambió mientras tanto
    property bool reconnected: false

    function refresh() { status.running = true }

    Process {
        id: status
        // Por sh: si mpc no está instalado falla sin avisos (y available queda en false)
        command: ["sh", "-c", 'mpc status "%state%\t%currenttime%\t%totaltime%" && mpc current -f "[%title%]\t[%album%]\t[[%albumartist%]|[%artist%]]\t%file%"']
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                const s = (lines[0] || "").split("\t")
                const c = (lines[1] || "").split("\t")
                root.state = s[0] === "playing" ? "play" : s[0] === "paused" ? "pause" : "stop"
                root.elapsed = root.seconds(s[1])
                root.duration = root.seconds(s[2])
                const file = c[3] || ""
                root.current = {
                    // Sin etiqueta de título: el nombre del archivo
                    title: c[0] || file.split("/").pop().replace(/\.[^.]+$/, ""),
                    album: c[1] || "",
                    artist: c[2] || "",
                    file: file
                }
            }
        }
        onExited: code => {
            const wasAvailable = root.available
            root.available = code === 0
            // Conexión nueva o recuperada (aunque `available` no llegara a cambiar: un reinicio
            // de menos de 5 s): releer biblioteca, nombres y la lista abierta
            if (root.available && (!wasAvailable || root.reconnected)) {
                root.reconnected = false
                root.reloadLibrary()
                root.reloadPlaylists()
            }
            // Escuchar a MPD solo cuando responde; si no, volver a probar más tarde
            if (root.available) { if (!idle.running) idle.running = true }
            else retry.restart()
        }
    }

    // Avisos de MPD: cada línea es un subsistema que cambió
    Process {
        id: idle
        command: ["mpc", "idleloop", "player", "playlist", "database", "stored_playlist"]
        stdout: SplitParser {
            onRead: line => {
                if (line === "database") root.reloadLibrary()
                if (line === "stored_playlist") storedTimer.restart()
                root.refresh()
            }
        }
        // MPD se paró o se reinició: volver a comprobar y, al recuperar la escucha, releer todo
        onExited: {
            root.reconnected = true
            retry.restart()
        }
    }

    Timer {
        id: retry
        interval: 5000
        onTriggered: root.refresh()
    }

    // El tiempo no se avisa: refrescar cada segundo mientras se ve y suena
    Timer {
        interval: 1000
        repeat: true
        running: root.watching && root.playing
        onTriggered: root.refresh()
    }

    Component.onCompleted: refresh()
}
