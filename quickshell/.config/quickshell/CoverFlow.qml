import QtQuick

// Cover flow del iPod: álbumes en un PathView (como ThemePicker) con reflejo y, debajo,
// álbum y artista de la carátula central. No atiende la rueda ni el teclado: lo hace MpdView
// con `step()`. `model`: [{ album, artist, cover, tracks }] (los álbumes de Mpd.albums).
// Alto total: carátula + reflejo + 4 de margen + 6 de separación + 38 de texto (178 con 100/30).
Item {
    id: root

    property var model: []
    property int coverSize: 100
    property int reflection: 30
    property alias currentIndex: flow.currentIndex

    readonly property int infoHeight: 38

    signal activated(int index)   // clic en la carátula central
    signal held(int index)        // clic derecho en cualquiera (antes la centra)

    implicitHeight: flow.height + 6 + infoHeight

    // Álbum elegido por el usuario (su `key`): cuando el modelo se recarga (aviso de la base de
    // datos, fin del escaneo de carátulas) PathView vuelve al primero y aquí se recupera
    property string currentKey: ""

    function remember() { currentKey = model[flow.currentIndex]?.key ?? "" }

    function restore() {
        const i = model.findIndex(a => a.key === currentKey)
        if (i >= 0 && i !== flow.currentIndex) flow.currentIndex = i
    }

    function setKey(key) { currentKey = key; restore() }

    onModelChanged: Qt.callLater(restore)

    function step(delta) {
        for (let i = 0; i < Math.abs(delta); i++) {
            if (delta > 0) flow.incrementCurrentIndex()
            else flow.decrementCurrentIndex()
        }
        remember()
    }

    PathView {
        id: flow

        readonly property real cx: width / 2
        readonly property real cy: root.coverSize / 2 + 4
        readonly property real gap: root.coverSize * 0.62
        readonly property real shift: root.coverSize * 0.16
        // Número impar: tantas a la izquierda como a la derecha
        readonly property int slots: Math.max(1, Math.min(7, count % 2 ? count : count - 1))

        width: parent.width
        height: root.coverSize + root.reflection + 4
        clip: true
        model: root.model
        pathItemCount: slots
        preferredHighlightBegin: 0.5
        preferredHighlightEnd: 0.5
        highlightRangeMode: PathView.StrictlyEnforceRange
        highlightMoveDuration: 240
        snapMode: PathView.SnapOneItem
        interactive: false

        // Apiladas a los lados (giradas hacia el centro), la central de frente
        path: Path {
            startX: flow.cx - flow.gap - (flow.slots / 2 - 1) * flow.shift
            startY: flow.cy
            PathAttribute { name: "angle"; value: -60 }
            PathAttribute { name: "depth"; value: 0 }
            PathAttribute { name: "size"; value: 0.82 }

            PathLine { x: flow.cx - flow.gap; y: flow.cy }
            PathPercent { value: 0.5 - 1 / flow.slots }
            PathAttribute { name: "angle"; value: -60 }
            PathAttribute { name: "depth"; value: 50 }
            PathAttribute { name: "size"; value: 0.82 }

            PathLine { x: flow.cx; y: flow.cy }
            PathPercent { value: 0.5 }
            PathAttribute { name: "angle"; value: 0 }
            PathAttribute { name: "depth"; value: 100 }
            PathAttribute { name: "size"; value: 1 }

            PathLine { x: flow.cx + flow.gap; y: flow.cy }
            PathPercent { value: 0.5 + 1 / flow.slots }
            PathAttribute { name: "angle"; value: 60 }
            PathAttribute { name: "depth"; value: 50 }
            PathAttribute { name: "size"; value: 0.82 }

            PathLine { x: flow.cx + flow.gap + (flow.slots / 2 - 1) * flow.shift; y: flow.cy }
            PathAttribute { name: "angle"; value: 60 }
            PathAttribute { name: "depth"; value: 0 }
            PathAttribute { name: "size"; value: 0.82 }
        }

        delegate: Item {
            id: card
            required property var modelData
            required property int index

            width: root.coverSize
            height: root.coverSize
            z: PathView.depth ?? 0
            scale: PathView.size ?? 1
            // Giro y escala desde el borde inferior: todas apoyan en la misma línea
            transformOrigin: Item.Bottom

            transform: Rotation {
                origin.x: card.width / 2
                origin.y: card.height
                axis { x: 0; y: 1; z: 0 }
                angle: card.PathView.angle ?? 0
            }

            CoverArt {
                anchors.fill: parent
                radius: 6
                source: card.modelData.cover ?? ""
            }

            // Reflejo
            Item {
                y: card.height
                width: card.width
                height: root.reflection
                clip: true

                CoverArt {
                    width: card.width
                    height: card.height
                    radius: 6
                    source: card.modelData.cover ?? ""
                    transform: Scale { origin.y: card.height / 2; yScale: -1 }
                }

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.alpha(Theme.bg, 0.5) }
                        GradientStop { position: 0.8; color: Theme.bg }
                    }
                }
            }

            TapHandler {
                onTapped: {
                    if (card.PathView.isCurrentItem) root.activated(card.index)
                    else { flow.currentIndex = card.index; root.remember() }
                }
            }
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: {
                    flow.currentIndex = card.index
                    root.remember()
                    root.held(card.index)
                }
            }
        }
    }

    // Álbum y artista de la carátula central
    Column {
        anchors.top: flow.bottom
        anchors.topMargin: 6
        width: parent.width
        height: root.infoHeight
        spacing: 3

        readonly property var current: root.model[flow.currentIndex] ?? null

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: parent.current?.album ?? ""
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: 13
            font.bold: true
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: parent.current?.artist ?? ""
            color: Theme.muted
            font.family: Theme.font
            font.pixelSize: 10
            elide: Text.ElideRight
        }
    }
}
