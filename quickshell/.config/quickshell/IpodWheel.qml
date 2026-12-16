import QtQuick

// Rueda del iPod: solo dibuja y traduce gestos en señales; no conoce MPD.
//  - Anillo: al arrastrar emite `step(±1)` cada 20° (horario = siguiente). Un toque sin arrastrar
//    pulsa el botón del cuadrante: arriba MENU, izquierda anterior, derecha siguiente, abajo
//    reproducir/pausa. En cuanto el puntero se aparta 8° del punto inicial deja de ser un
//    toque, aunque después vuelva.
//  - Centro: `center()`; mantenido 500 ms, `centerHeld()` (y no `center()`).
Item {
    id: root

    signal step(int delta)
    signal menu()
    signal previous()
    signal next()
    signal playPause()
    signal center()
    signal centerHeld()

    readonly property real ringRadius: width / 2
    readonly property real centerRadius: 31
    // Grados de arrastre por paso y de tolerancia para considerarlo un toque
    readonly property real stepAngle: 20
    readonly property real tapTolerance: 8

    // Cuadrante bajo el puntero: 0 ninguno, 1 menú, 2 anterior, 3 siguiente, 4 reproducir
    property int hoverZone: 0

    implicitWidth: 170
    implicitHeight: 170

    // --- Gesto (funciones aparte para poder probarlas sin ratón) ---
    property real startAngle: 0
    property real lastAngle: 0
    property bool hasLast: false
    property real accumulated: 0
    property bool moved: false
    property real downX: 0
    property real downY: 0

    function distance(x, y) { return Math.hypot(x - width / 2, y - height / 2) }
    function angleOf(x, y) { return Math.atan2(y - height / 2, x - width / 2) * 180 / Math.PI }
    // Diferencia de ángulos normalizada a ±180°
    function delta(a, b) {
        let d = a - b
        while (d > 180) d -= 360
        while (d < -180) d += 360
        return d
    }

    // 1 arriba, 2 izquierda, 3 derecha, 4 abajo
    function zoneAt(x, y) {
        const dx = x - width / 2, dy = y - height / 2
        if (Math.abs(dy) > Math.abs(dx)) return dy < 0 ? 1 : 4
        return dx < 0 ? 2 : 3
    }

    function down(x, y) {
        downX = x
        downY = y
        startAngle = angleOf(x, y)
        lastAngle = startAngle
        hasLast = true
        accumulated = 0
        moved = false
    }

    function move(x, y) {
        // Dentro del centro el ángulo salta: no se acumula y la referencia se vuelve a tomar
        if (distance(x, y) < centerRadius) { hasLast = false; return }
        const a = angleOf(x, y)
        if (!hasLast) { lastAngle = a; hasLast = true; return }
        accumulated += delta(a, lastAngle)
        lastAngle = a
        if (Math.abs(delta(a, startAngle)) > tapTolerance) moved = true
        while (accumulated >= stepAngle) { accumulated -= stepAngle; step(1) }
        while (accumulated <= -stepAngle) { accumulated += stepAngle; step(-1) }
    }

    function up() {
        if (moved) return
        switch (zoneAt(downX, downY)) {
        case 1: menu(); break
        case 2: previous(); break
        case 3: next(); break
        case 4: playPause(); break
        }
    }

    // Anillo
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.surface
    }

    // Símbolos de los cuatro botones
    component Symbol: Item {
        id: symbol
        property string glyph
        property int zone
        property bool label: false
        readonly property bool hovered: root.hoverZone === zone

        width: 44
        height: 24

        CenteredText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: symbol.glyph
            metricsText: symbol.label ? "MENU" : text
            color: symbol.hovered ? Theme.highlight : Theme.text
            font.family: Theme.font
            font.pixelSize: symbol.label ? 10 : 16
            font.bold: symbol.label
            font.letterSpacing: symbol.label ? 1 : 0
        }
    }

    readonly property real symbolRadius: (ringRadius + centerRadius) / 2

    Symbol {
        zone: 1
        glyph: "MENU"
        label: true
        x: root.width / 2 - width / 2
        y: root.height / 2 - root.symbolRadius - height / 2
    }

    Symbol {
        zone: 2
        glyph: String.fromCodePoint(0xF04AE)   // nf-md-skip_previous
        x: root.width / 2 - root.symbolRadius - width / 2
        y: root.height / 2 - height / 2
    }

    Symbol {
        zone: 3
        glyph: String.fromCodePoint(0xF04AD)   // nf-md-skip_next
        x: root.width / 2 + root.symbolRadius - width / 2
        y: root.height / 2 - height / 2
    }

    Symbol {
        zone: 4
        glyph: String.fromCodePoint(0xF040E)   // nf-md-play_pause
        x: root.width / 2 - width / 2
        y: root.height / 2 + root.symbolRadius - height / 2
    }

    // Gestos del anillo (todo el círculo: el centro va encima y se queda con sus clics)
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        // Solo el círculo, no las esquinas del cuadrado
        containmentMask: QtObject {
            function contains(point: point): bool { return root.distance(point.x, point.y) <= root.ringRadius }
        }
        onPressed: mouse => root.down(mouse.x, mouse.y)
        onPositionChanged: mouse => {
            if (pressed) root.move(mouse.x, mouse.y)
            else root.hoverZone = root.distance(mouse.x, mouse.y) < root.centerRadius ? 0 : root.zoneAt(mouse.x, mouse.y)
        }
        onReleased: root.up()
        onExited: root.hoverZone = 0
    }

    // Centro
    Rectangle {
        id: centerButton
        anchors.centerIn: parent
        width: root.centerRadius * 2
        height: width
        radius: width / 2
        color: Theme.bg
        border.width: centerArea.containsMouse ? 1 : 0
        border.color: Theme.highlight

        MouseArea {
            id: centerArea
            property bool held: false

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton
            pressAndHoldInterval: 500
            containmentMask: QtObject {
                function contains(point: point): bool {
                    return Math.hypot(point.x - centerButton.width / 2, point.y - centerButton.height / 2) <= centerButton.width / 2
                }
            }
            onPressed: held = false
            onEntered: root.hoverZone = 0
            onPressAndHold: { held = true; root.centerHeld() }
            onClicked: if (!held) root.center()
            onExited: root.hoverZone = 0
        }
    }
}
