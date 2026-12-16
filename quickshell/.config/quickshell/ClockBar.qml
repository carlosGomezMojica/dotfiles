import Quickshell
import Quickshell.Wayland
import QtQuick

// Reloj pegado a la esquina inferior derecha, sin margen: espejo de PowerBar (solo redondeado
// arriba a la izquierda y del mismo alto). Colapsado: la hora. Al pasar el ratón añade la fecha;
// al pulsarlo abre el calendario (CalendarPanel) por encima.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    // PowerBar ya reserva el hueco de abajo en todo el borde: reservarlo aquí también lo sumaría
    anchors { bottom: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    // Teclado "a demanda": la cápsula lo recibe al pulsarla, y así llega al popup del calendario.
    // Fijo a propósito: cambiar el modo con el popup abierto reconfigura la capa y Hyprland
    // cierra el popup en el acto.
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    implicitWidth: expandedWidth
    implicitHeight: 29

    readonly property real expandedWidth: content.implicitWidth + 24

    // Solo el hotspot recibe el mouse; el resto deja pasar los clicks
    mask: Region { item: hotspot }

    readonly property bool expanded: hover.hovered || calendarPanel.open

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property string time: Qt.formatTime(clock.date, "HH:mm")

    // Zona de detección: estable, sin animaciones
    Item {
        id: hotspot
        width: bar.expanded ? bar.expandedWidth : pill.collapsedWidth
        height: bar.expanded ? parent.height : pill.collapsedHeight
        x: parent.width - width
        y: parent.height - height
        z: 1

        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: calendarPanel.toggle() }
    }

    Rectangle {
        id: pill
        readonly property bool expanded: bar.expanded
        readonly property real collapsedWidth: collapsedTime.implicitWidth + 20
        readonly property real collapsedHeight: 19

        // Un píxel fuera de la pantalla por la derecha y por abajo: el borde solo se ve
        // arriba y a la izquierda
        x: bar.width - width + 1
        y: bar.height - height + 1
        width: (expanded ? bar.expandedWidth : collapsedWidth) + 1
        height: (expanded ? 29 : collapsedHeight) + 1
        radius: 0
        topLeftRadius: height / 2
        color: Theme.bg
        border.width: 1
        border.color: calendarPanel.open ? Theme.accent : Theme.border

        Behavior on width  { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation { duration: 150 } }

        // Zona visible de la cápsula (la pill sobresale 1 px por la derecha y por abajo)
        Item {
            width: pill.width - 1
            height: pill.height - 1

            // Colapsada: solo la hora
            Item {
                anchors.fill: parent
                opacity: pill.expanded ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 150 } }

                CenteredText {
                    id: collapsedTime
                    anchors.horizontalCenter: parent.horizontalCenter
                    metricsText: "0123456789"
                    text: bar.time
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: 11
                }
            }

            // Expandida: fecha | hora
            Row {
                id: content
                anchors.centerIn: parent
                height: parent.height
                spacing: 8
                opacity: pill.expanded ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 150 } }

                CenteredText {
                    text: clock.date.toLocaleDateString(Qt.locale(), "ddd d MMM").replace(/\./g, "").toUpperCase()
                    color: Theme.muted
                    font.family: Theme.font
                    font.pixelSize: 9
                    font.letterSpacing: 0.85
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 12
                    color: Theme.border
                }

                CenteredText {
                    metricsText: "0123456789"
                    text: bar.time
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: 11
                }
            }
        }
    }

    CalendarPanel {
        id: calendarPanel
        anchorItem: pill
        above: true
    }
}
