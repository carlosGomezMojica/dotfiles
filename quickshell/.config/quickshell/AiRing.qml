import QtQuick

// Anillo del panel de IA con el uso de la sesión de 5 h de una herramienta (Ai.codex o
// Ai.claude): porcentaje, cuenta atrás hasta el reinicio y nombre en su color
Item {
    id: ring
    required property var provider
    width: 130
    height: 130

    DotRing {
        anchors.fill: parent
        count: 40
        dotSize: 3.5
        level: ring.provider.sessionPercent
        onColor: ring.provider.tone
    }

    Column {
        anchors.centerIn: parent
        spacing: 2

        Row {
            anchors.horizontalCenter: parent.horizontalCenter

            Text {
                id: percent
                text: ring.provider.hasLimits ? Math.round(ring.provider.sessionPercent * 100) : "—"
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: 32
                font.weight: Font.Light
            }

            Text {
                anchors.baseline: percent.baseline
                visible: ring.provider.hasLimits
                text: "%"
                color: Theme.muted
                font.family: Theme.font
                font.pixelSize: 13
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Ai.until(ring.provider.sessionReset)
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: 11
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ring.provider.name
            color: ring.provider.tone
            font.family: Theme.font
            font.pixelSize: 9
            font.letterSpacing: 1
        }
    }
}
