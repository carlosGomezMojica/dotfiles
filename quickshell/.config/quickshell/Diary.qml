import Quickshell
import Quickshell.Io
import QtQuick

// Tareas y notas de un día de la nota diaria del vault (scripts/diario.py). No pinta nada:
// lanza las órdenes con Process y publica la instantánea (`snapshot`) que pinta DayNotes.
// La nota en disco es la única fuente de verdad: cada orden relee y el script rechaza con
// `conflict` si la nota cambió desde que se mostró.
Item {
    id: root

    // Entrada
    property string date: ""            // día seleccionado (AAAA-MM-DD)
    property string today: ""           // hoy (AAAA-MM-DD): destino de `enviar`
    property bool active: false         // panel visible
    property bool holdUpdates: false    // hay una edición en línea abierta
    // Comando base (para probar fallos en una instancia aislada); las órdenes se añaden detrás
    property var command: ["/usr/bin/python3", Quickshell.shellDir + "/scripts/diario.py"]

    // Salida
    property var snapshot: ({})         // {date, path, version, exists, tasks, notes}
    property var pendingSnapshot: null  // instantánea retenida mientras hay una edición abierta
    property bool ready: false          // hay una instantánea válida del día seleccionado
    property bool busy: false           // hay una escritura en curso
    property string error: ""
    property string errorDate: ""       // día al que pertenece el error
    readonly property bool canAct: ready && !busy && snapshot.date !== undefined && snapshot.date === date

    // Se emite al terminar cualquier escritura (ok = la nota cambió como se pidió)
    signal writeDone(bool ok)

    // Un resultado solo se publica si su generación es la vigente: cambia al cambiar de día,
    // al abrir y al cerrar el panel, y al terminar una escritura
    property int generation: 0
    property bool pending: false        // lectura pedida con otra en curso: se relanza al acabar
    property int readGeneration: 0
    property string readDate: ""
    property int pendingGeneration: -1
    property string writeDate: ""
    property bool errorFromRead: false

    // Ejecuta una orden y avisa UNA vez con `finished(texto, fallo)`: el proceso termina cuando
    // han llegado `exited` y `streamFinished` (son señales separadas), o por el plazo de 10 s
    // (cubre también un arranque fallido que no emite `exited`). fallo = "" si salió con 0.
    component Runner: Process {
        id: run

        property var base: []
        property bool inFlight: false
        property bool exited: false
        property bool streamDone: false
        property int code: 0
        property var queued: null       // orden en espera de que muera un proceso anterior
        signal finished(string text, string failure)

        property var limit: Timer {
            interval: 10000
            onTriggered: {
                if (!run.inFlight) return
                run.inFlight = false
                run.queued = null
                run.running = false
                run.finished("", "tiempo agotado")
            }
        }

        function launch(args) {
            exited = false
            streamDone = false
            command = base.concat(args)
            running = true
        }

        function begin(args) {
            inFlight = true
            limit.restart()
            // Un proceso anterior matado por el plazo aún puede estar muriendo
            if (running) {
                queued = args
                running = false
                return
            }
            launch(args)
        }

        function check() {
            if (!inFlight || !exited || !streamDone) return
            inFlight = false
            limit.stop()
            finished(col.text, code === 0 ? "" : "salió con código " + code)
        }

        stdout: StdioCollector {
            id: col
            onStreamFinished: {
                if (!run.inFlight || run.queued) return
                run.streamDone = true
                run.check()
            }
        }

        onExited: (exitCode, exitStatus) => {
            if (queued) {
                const args = queued
                queued = null
                launch(args)
                return
            }
            if (!inFlight) return
            exited = true
            code = exitCode
            check()
        }
    }

    Runner {
        id: reader
        base: root.command
        onFinished: (text, failure) => root.readFinished(text, failure)
    }

    Runner {
        id: writer
        base: root.command
        onFinished: (text, failure) => root.writeFinished(text, failure)
    }

    function parseJson(text, failure) {
        if (failure !== "") return null
        try {
            const value = JSON.parse(text.trim())
            return value !== null && typeof value === "object" ? value : null
        } catch (e) {
            return null
        }
    }

    function clearError() {
        error = ""
        errorDate = ""
        errorFromRead = false
        errorTimer.stop()
    }

    // Vacía la vista (cambio de día, abrir o cerrar): nada de lo anterior se publica
    function resetView() {
        generation++
        snapshot = ({})
        pendingSnapshot = null
        ready = false
        clearError()
    }

    function startRead() {
        readGeneration = generation
        readDate = date
        reader.begin(["leer", date])
    }

    // Relee el día seleccionado. Con una lectura en curso se marca un único `pending`; con una
    // escritura en curso no hace falta: al acabar siempre se relee.
    function refresh() {
        if (!active || date === "" || busy) return
        if (reader.inFlight) pending = true
        else startRead()
    }

    function failRead(message) {
        error = message
        errorDate = readDate
        errorFromRead = true
        ready = false
        pendingSnapshot = null
    }

    function publish(snap) {
        // Misma versión: no se reasigna, para no recrear las listas en cada sondeo
        if (!ready || snapshot.version !== snap.version || snapshot.path !== snap.path
                || snapshot.date !== snap.date)
            snapshot = snap
        ready = true
        pendingSnapshot = null
        if (errorFromRead) clearError()
    }

    function readFinished(text, failure) {
        if (active && readGeneration === generation && readDate === date) {
            const snap = parseJson(text, failure)
            if (snap === null)
                failRead(failure === "tiempo agotado" ? "tiempo agotado al leer la nota" : "no se pudo leer la nota")
            else if (!snap.ok)
                failRead(snap.error || "no se pudo leer la nota")
            else if (snap.date === readDate) {
                if (holdUpdates) {
                    pendingSnapshot = snap
                    pendingGeneration = generation
                } else publish(snap)
            }
        }
        if (pending) {
            pending = false
            if (active && !busy) startRead()
        }
    }

    // Una sola escritura a la vez, sin cola. Las de fila usan la fecha y la versión de la
    // instantánea mostrada, nunca el día seleccionado.
    function write(args) {
        if (!canAct) return false
        clearError()
        writeDate = snapshot.date
        busy = true
        writer.begin(args)
        return true
    }

    function writeFinished(text, failure) {
        busy = false
        // Ninguna lectura anterior a la escritura se publica; y hasta releer no se puede actuar
        generation++
        pendingSnapshot = null
        ready = false
        const res = parseJson(text, failure)
        const ok = res !== null && res.ok === true
        if (!ok) {
            error = res !== null && res.error ? res.error
                : failure === "tiempo agotado" ? "tiempo agotado al guardar" : "no se pudo guardar"
            errorDate = writeDate
            errorFromRead = false
            errorTimer.restart()
        }
        writeDone(ok)
        refresh()
    }

    // Funciones para la vista; devuelven true si la orden se aceptó
    function addTask(text) {
        return canAct && write(["anadir-tarea", snapshot.date, snapshot.path, text])
    }

    function addNote(text) {
        return canAct && write(["anadir-nota", snapshot.date, snapshot.path, text])
    }

    function toggle(row) {
        return canAct && row.state !== ">"
            && write(["marcar", snapshot.date, snapshot.version, String(row.line), row.raw])
    }

    function edit(section, row, text) {
        return canAct
            && write(["editar", snapshot.date, section, snapshot.version, String(row.line), row.raw, text])
    }

    function remove(section, row) {
        return canAct
            && write(["borrar", snapshot.date, section, snapshot.version, String(row.line), row.raw])
    }

    function send(row) {
        return canAct && row.state === " " && today !== ""
            && write(["enviar", snapshot.date, snapshot.version, String(row.line), row.raw, today])
    }

    onDateChanged: {
        resetView()
        refresh()
    }

    onActiveChanged: {
        resetView()
        pending = false
        refresh()
    }

    // Al acabar la edición se publica lo retenido, si sigue siendo de este día y generación
    onHoldUpdatesChanged: {
        if (holdUpdates || pendingSnapshot === null) return
        const snap = pendingSnapshot
        pendingSnapshot = null
        if (active && pendingGeneration === generation && snap.date === date) publish(snap)
    }

    // Cambios externos (Obsidian, nvim) en la nota que se está mostrando
    FileView {
        path: root.active && root.ready && root.snapshot.exists ? root.snapshot.path : ""
        watchChanges: true
        onFileChanged: root.refresh()
    }

    // Sondeo: cubre la creación, el borrado y el reemplazo de la nota, que FileView no ve
    Timer {
        interval: 5000
        repeat: true
        running: root.active
        onTriggered: root.refresh()
    }

    // Los errores de escritura se borran solos
    Timer {
        id: errorTimer
        interval: 4000
        onTriggered: if (!root.errorFromRead) root.clearError()
    }
}
