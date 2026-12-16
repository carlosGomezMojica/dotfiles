import Quickshell
import Quickshell.Io
import QtQuick
import QtTest

// NowPlaying (la tarjeta del bloqueo) cargada suelta en una ventana: sin bloquear la sesión.
ShellRoot {
    TestEvent { id: te }
    function find(o, pred) { if (!o) return null; if (pred(o)) return o; for (const c of (o.children ?? [])) { const r = find(c, pred); if (r) return r } return null }
    IpcHandler {
        target: "t"
        function ev(expr: string): string {
            try { return JSON.stringify(eval(expr)) } catch (e) { return "ERROR " + e }
        }
        // Pulsa un botón de PlayerControls por su glifo (0xF04AE anterior, 0xF04AD siguiente)
        // o el redondo (play/pausa)
        function boton(que: string): string {
            let it
            if (que === "anterior") it = find(np, o => o.glyph === String.fromCodePoint(0xF04AE))
            else if (que === "siguiente") it = find(np, o => o.glyph === String.fromCodePoint(0xF04AD))
            else it = find(np, o => o.radius === 22 && o.width === 44)
            if (!it) return "no encontrado"
            te.mouseClick(it, it.width / 2, it.height / 2, Qt.LeftButton, 0, -1)
            return "ok"
        }
        function shot(path: string): string {
            scene.grabToImage(r => r.saveToFile(path))
            return "ok"
        }
    }
    FloatingWindow {
        implicitWidth: 380
        implicitHeight: 130
        color: Theme.bg
        Rectangle {
            id: scene
            anchors.fill: parent
            color: Theme.bg
            NowPlaying { id: np; x: 20; y: 20 }
        }
    }
}
