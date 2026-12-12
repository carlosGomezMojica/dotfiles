import QtQuick

// Bloque de una herramienta en AiCard: cabecera con el plan, barra de la semana y tokens
// (sesión, hoy, semana) con el próximo reinicio semanal. `provider` es Ai.codex o Ai.claude.
Column {
    id: root

    required property var provider
    property string number: "02"
    readonly property color tone: provider.tone

    spacing: 10

    component Label: Text {
        color: Theme.muted
        font.family: Theme.font
        font.pixelSize: 9
        font.letterSpacing: 1
    }

    component Value: Text {
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: 15
    }

    // Cabecera
    Item {
        width: parent.width
        height: pill.height

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.number + "  " + root.provider.name
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: 11
            font.letterSpacing: 1.5
        }

        StatusPill {
            id: pill
            anchors.right: parent.right
            label: !root.provider.ready ? "CARGANDO…"
                 : !root.provider.live ? "SIN DATOS"
                 : (root.provider.plan || root.provider.name).toUpperCase()
            dotColor: root.provider.live ? root.tone : Theme.muted
            borderColor: root.provider.live ? root.tone : Theme.panelBorder
            textColor: root.provider.live ? root.tone : Theme.text
        }
    }

    // Semana: etiqueta, porcentaje y barra
    Item {
        width: parent.width
        height: weekLabel.height

        Label { id: weekLabel; text: "SEMANA" }
        Label {
            anchors.right: parent.right
            text: root.provider.hasLimits ? Math.round(root.provider.weeklyPercent * 100) + "% USADO" : "—"
            color: Theme.text
        }
    }

    Rectangle {
        width: parent.width
        height: 4
        radius: 2
        color: Theme.surface

        Rectangle {
            width: parent.width * root.provider.weeklyPercent
            height: parent.height
            radius: 2
            color: root.tone

            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        }
    }

    // Tokens y reinicio
    Row {
        id: stats
        width: parent.width
        topPadding: 4

        readonly property real cell: (width - 3) / 4

        Column {
            width: stats.cell
            spacing: 4
            Label { text: "SESIÓN" }
            Value { text: Ai.formatTokens(root.provider.sessionTokens) }
        }

        Rectangle { width: 1; height: 36; color: Theme.panelBorder }

        Column {
            width: stats.cell
            spacing: 4
            leftPadding: 10
            Label { text: "HOY" }
            Value { text: Ai.formatTokens(root.provider.todayTokens) }
        }

        Rectangle { width: 1; height: 36; color: Theme.panelBorder }

        Column {
            width: stats.cell
            spacing: 4
            leftPadding: 10
            Label { text: "SEMANA" }
            Value { text: Ai.formatTokens(root.provider.weeklyTokens) }
        }

        Rectangle { width: 1; height: 36; color: Theme.panelBorder }

        Column {
            width: stats.cell
            spacing: 4
            leftPadding: 10
            Label { text: "REINICIO" }
            Value { text: Ai.until(root.provider.weeklyReset) }
        }
    }

    Label {
        width: parent.width
        text: "REINICIO SEMANAL · " + Ai.formatReset(root.provider.weeklyReset).toUpperCase()
        font.pixelSize: 8
        elide: Text.ElideRight
    }

    // Aviso si los límites no son actuales (sin conexión, sesión caducada, sin registros…)
    Label {
        width: parent.width
        visible: root.provider.error !== ""
        text: root.provider.error
        color: root.tone
        wrapMode: Text.Wrap
        font.letterSpacing: 0
    }
}
