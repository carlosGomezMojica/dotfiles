import Quickshell
import Quickshell.Io
import QtQuick
import QtTest

// Instancia de prueba aislada: MpdView en una ventana y atajos por IPC
ShellRoot {
    TestEvent { id: te }
    function find(o, pred) { if (!o) return null; if (pred(o)) return o; for (const c of (o.children ?? [])) { const r = find(c, pred); if (r) return r } return null }
    readonly property var wheelItem: find(view, o => o.stepAngle !== undefined)
    property var notices: []
    Connections { target: Mpd; function onNoticeChanged() { notices.push(Mpd.notice.text + (Mpd.notice.error ? " [E]" : "")) } }
    Item { id: va }
    Item { id: vb }
    Connections {
        target: Mpd
        function onFinished(id, ok, code) { console.log("FINISHED", id, ok, code) }
    }
    property var keymap: ({ up: Qt.Key_Up, down: Qt.Key_Down, left: Qt.Key_Left, right: Qt.Key_Right,
        enter: Qt.Key_Return, esc: Qt.Key_Escape, space: Qt.Key_Space, a: Qt.Key_A, p: Qt.Key_P,
        back: Qt.Key_Backspace })
    function fake(k, text) {
        return { key: k, modifiers: 0, text: text, isAutoRepeat: false }
    }
    IpcHandler {
        target: "t"
        function ev(expr: string): string {
            try { return JSON.stringify(eval(expr)) } catch (e) { return "ERROR " + e }
        }
        function rk(name: string): string { te.keyClick(keymap[name], 0, -1); return view.type }
        function rc(t: string): string { for (const c of t) te.keyClickChar(c, 0, -1); return view.nameText }
        function center(ms: int): string { const w = wheelItem; te.mousePress(w, 85, 85, Qt.LeftButton, 0, -1); if (ms > 0) te.mouseRelease(w, 85, 85, Qt.LeftButton, 0, ms); else te.mouseRelease(w, 85, 85, Qt.LeftButton, 0, -1); return view.type }
        function tap(x: int, y: int, b: int): string { te.mousePress(wheelItem, x, y, b, 0, -1); te.mouseRelease(wheelItem, x, y, b, 0, -1); return view.type }
        function turn(deg: int): string { const w = wheelItem, r = 58; const at = a => [85 + r * Math.sin(a * Math.PI / 180), 85 - r * Math.cos(a * Math.PI / 180)]; let q = at(0); te.mousePress(w, q[0], q[1], Qt.LeftButton, 0, -1); const st = deg > 0 ? 5 : -5; for (let a = st; Math.abs(a) <= Math.abs(deg); a += st) { q = at(a); te.mouseMove(w, q[0], q[1], -1, Qt.LeftButton, 0) } te.mouseRelease(w, q[0], q[1], Qt.LeftButton, 0, -1); return view.type + " sel=" + view.cur.selected }
        function wh(dy: int): string { te.mouseWheel(wheelItem, 85, 20, 0, 0, 0, dy, -1); return view.type + " sel=" + view.cur.selected }
        function rclick(x: int, y: int): string { te.mousePress(view, x, y, Qt.RightButton, 0, -1); te.mouseRelease(view, x, y, Qt.RightButton, 0, -1); return view.type }
        function lclick(x: int, y: int): string { te.mousePress(view, x, y, Qt.LeftButton, 0, -1); te.mouseRelease(view, x, y, Qt.LeftButton, 0, -1); return view.type }
        function aviso(texto: string, error: bool): string { Mpd.setNotice(texto, error); return Mpd.notice.text }
        // ¿Tiene el foco la ventana? (TestEvent manda las teclas a la ventana enfocada)
        function activa(): string { return "" + view.Window.active }
        function log(): string { const n = notices; notices = []; return JSON.stringify(n) }
        function key(name: string): string { return "" + view.handleKey(fake(keymap[name], "")) }
        function type(s: string): string { for (const c of s) view.handleKey(fake(Qt.Key_Z, c)); return view.nameText }
        function act(on: bool): string { view.active = on; return "" + view.active }
        function shot(path: string): string {
            scene.grabToImage(r => r.saveToFile(path))
            return "ok"
        }
        function stack(): string { return view.stack.map(e => e.type).join(">") + " sel=" + view.cur.selected }
    }
    FloatingWindow {
        id: win
        implicitWidth: 360
        implicitHeight: 460
        color: Theme.bg
        Rectangle {
            id: scene
            anchors.fill: parent
            color: Theme.bg
            MpdView {
                id: view
                x: 20; y: 10
                width: 320
            }
        }
    }
}
