import QtQuick

// Uso de IA en la cápsula colapsada: dos barras continuas con el uso de la sesión,
// Codex (verde) arriba y Claude (naranja) abajo
Column {
    id: root
    spacing: 1

    Repeater {
        model: Ai.providers

        delegate: Rectangle {
            id: bar
            required property var modelData

            width: 28    // lo que ocupaban 5 segmentos de 4 px con 2 px entre ellos
            height: 4    // dos filas + 1 px = alto de la cápsula colapsada (9)
            radius: 0    // estilo cuadrado, como BatteryStrip
            color: Theme.surface

            Rectangle {
                width: parent.width * Math.min(1, bar.modelData.sessionPercent)
                height: parent.height
                color: bar.modelData.tone

                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            }
        }
    }
}
