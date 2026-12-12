import QtQuick

// Uso de IA en la barra expandida: robot + porcentaje de la sesión de Codex (verde) y de
// Claude (naranja). Abre AiPanel.
Row {
    id: root
    spacing: 6

    signal clicked()

    // Handlers (no ocupan sitio en el Row)
    TapHandler { onTapped: root.clicked() }
    HoverHandler { cursorShape: Qt.PointingHandCursor }

    CenteredText {
        text: String.fromCodePoint(0xF06A9)   // nf-md-robot
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: 16
    }

    // Mismo estilo y centrado que el porcentaje de la batería, en el color de cada uno
    Repeater {
        model: Ai.providers

        delegate: CenteredText {
            required property var modelData
            text: modelData.hasLimits ? Math.round(modelData.sessionPercent * 100) + "%" : "—"
            metricsText: "0123456789"
            color: modelData.tone
            font.pixelSize: 12
            font.bold: true
        }
    }
}
