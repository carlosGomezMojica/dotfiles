import QtQuick

// Tarjeta del panel de IA (estilo de BatteryCard): un anillo por herramienta con la sesión
// de 5 h (Codex en verde, Claude en naranja) y debajo un bloque con las mismas
// estadísticas para cada una (AiSection)
Rectangle {
    id: root

    readonly property int padding: 20

    implicitWidth: 340
    implicitHeight: column.implicitHeight + padding * 2
    radius: 16
    color: Theme.bg
    border.width: 1
    border.color: Theme.panelBorder

    Column {
        id: column
        x: root.padding
        y: root.padding
        width: root.width - root.padding * 2
        spacing: 18

        // Cabecera
        Item {
            width: parent.width
            height: pill.height

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "01  IA"
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: 11
                font.letterSpacing: 1.5
            }

            StatusPill {
                id: pill
                anchors.right: parent.right
                label: Ai.ready ? "SESIÓN · REINICIA" : "CARGANDO…"
                dotColor: Theme.muted
            }
        }

        // Los dos anillos lado a lado
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 20

            AiRing { provider: Ai.codex }
            AiRing { provider: Ai.claude }
        }

        AiSection { width: parent.width; provider: Ai.codex; number: "02" }

        Rectangle { width: parent.width; height: 1; color: Theme.panelBorder }

        AiSection { width: parent.width; provider: Ai.claude; number: "03" }
    }
}
