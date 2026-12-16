import Quickshell
import QtQuick

// Panel de calendario junto a la cápsula del reloj (al pulsarla). Se cierra al hacer clic fuera.
// `above`: se abre por encima de la cápsula, alineado a su derecha (ClockBar, abajo a la derecha).
PopupWindow {
    id: root

    required property Item anchorItem
    property bool open: false
    property real closedAt: 0
    property bool above: false
    // Posición de la tarjeta oculta: se desliza desde la cápsula
    readonly property real hiddenY: above ? 8 : -8

    // Pulsar el reloj con el panel abierto: el clic fuera ya lo cerró un instante
    // antes, así que no hay que reabrirlo
    function toggle() {
        if (!open && Date.now() - closedAt < 300) return
        open = !open
    }

    anchor.item: anchorItem
    anchor.rect.width: anchorItem.width
    anchor.rect.height: above ? 0 : anchorItem.height + 8
    anchor.edges: above ? Edges.Top | Edges.Right : Edges.Bottom | Edges.Left
    anchor.gravity: above ? Edges.Top | Edges.Left : Edges.Bottom | Edges.Right

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight + 8
    color: "transparent"
    grabFocus: true
    visible: open

    // Clic fuera: el compositor cierra el popup, sincronizamos el estado
    onVisibleChanged: {
        if (visible) {
            card.resetToday()
            card.opacity = 1
            card.y = 0
        } else {
            open = false
            closedAt = Date.now()
            card.opacity = 0
            card.y = root.hiddenY
        }
    }

    CalendarCard {
        id: card
        width: parent.width
        active: root.visible
        onCloseRequested: root.open = false
        opacity: 0
        y: root.hiddenY

        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on y       { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    }
}
