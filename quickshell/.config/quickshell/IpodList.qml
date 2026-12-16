import QtQuick

// Lista de filas del iPod (menú, canciones, listas, acciones). Solo pinta y avisa:
// la rueda del ratón y el teclado los atiende MpdView, que mueve la selección con `step()`.
// `model`: [{ text, detail, icon, dim, playing, arrow }] (todos opcionales salvo `text`).
// `selected` es de la vista y se asigna sin enlazarlo: un clic también la cambia.
Item {
    id: root

    property var model: []
    property int selected: 0
    // Texto centrado cuando no hay filas
    property string emptyText: ""

    readonly property int rowHeight: 24
    readonly property int count: model.length

    signal activated(int index)
    signal held(int index)   // clic derecho

    // Mueve la selección sin dar la vuelta
    function step(delta) {
        if (count === 0) return
        selected = Math.max(0, Math.min(count - 1, selected + delta))
    }

    function show(index) { if (index >= 0 && index < count) list.positionViewAtIndex(index, ListView.Contain) }

    onSelectedChanged: show(selected)
    onModelChanged: Qt.callLater(() => root.show(root.selected))

    ListView {
        id: list
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: false
        model: root.model

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool current: index === root.selected
            readonly property color ink: current ? Theme.bg
                : modelData.playing ? Theme.aqua
                : modelData.dim ? Theme.muted
                : Theme.text

            width: list.width
            height: root.rowHeight
            color: current ? Theme.accent : "transparent"

            TapHandler {
                onTapped: { root.selected = row.index; root.activated(row.index) }
            }
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: { root.selected = row.index; root.held(row.index) }
            }

            CenteredText {
                id: icon
                x: 8
                visible: (row.modelData.icon ?? "") !== ""
                text: row.modelData.icon ?? ""
                color: row.ink
                font.family: Theme.font
                font.pixelSize: 12
            }

            CenteredText {
                id: arrow
                anchors.right: parent.right
                anchors.rightMargin: 8
                visible: row.modelData.arrow ?? false
                text: String.fromCodePoint(0xF0142)   // nf-md-chevron_right
                color: row.ink
                font.family: Theme.font
                font.pixelSize: 12
            }

            CenteredText {
                id: detail
                anchors.right: arrow.visible ? arrow.left : parent.right
                anchors.rightMargin: arrow.visible ? 4 : 8
                text: row.modelData.detail ?? ""
                color: row.ink
                opacity: row.current ? 1 : 0.7
                font.family: Theme.font
                font.pixelSize: 10
            }

            CenteredText {
                anchors.left: icon.visible ? icon.right : parent.left
                anchors.leftMargin: icon.visible ? 6 : 8
                anchors.right: detail.text !== "" ? detail.left : (arrow.visible ? arrow.left : parent.right)
                anchors.rightMargin: 8
                text: row.modelData.text
                color: row.ink
                font.family: Theme.font
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
    }

    Text {
        anchors.centerIn: parent
        width: parent.width - 24
        visible: root.count === 0 && root.emptyText !== ""
        text: root.emptyText
        color: Theme.muted
        font.family: Theme.font
        font.pixelSize: 10
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
    }
}
