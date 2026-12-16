import QtQuick

// Columna "04 DÍA" del calendario: tareas y notas del día seleccionado (nota diaria del vault).
// Hoy y días futuros se editan; los pasados son de solo lectura y permiten enviar a hoy las
// tareas pendientes. Los datos y las órdenes están en Diary.
Item {
    id: root

    property string selected: ""        // AAAA-MM-DD
    property string today: ""           // AAAA-MM-DD
    property bool active: false
    property alias diary: diary

    // El panel se cierra con Escape en un campo de alta vacío
    signal closeRequested()

    readonly property bool editable: selected !== "" && selected >= today
    readonly property bool past: selected !== "" && selected < today

    // Edición en línea: "<sección>:<línea>" de la fila abierta
    property string editKey: ""
    property var addingField: null

    implicitWidth: 260

    readonly property var dayNames: ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
    readonly property var monthNames: ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio",
        "agosto", "septiembre", "octubre", "noviembre", "diciembre"]

    // "Domingo 20 de diciembre"
    readonly property string longDate: {
        const p = selected.split("-")
        if (p.length !== 3) return ""
        const d = new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2]))
        const s = dayNames[d.getDay()] + " " + d.getDate() + " de " + monthNames[d.getMonth()]
        return s.charAt(0).toUpperCase() + s.slice(1)
    }

    function icon(code) { return String.fromCodePoint(code) }

    function startEdit(section, row) {
        if (!editable || !diary.canAct) return
        editKey = section + ":" + row.line
    }

    function cancelEdit() { editKey = "" }

    function commitEdit(section, row, text) {
        diary.edit(section, row, text)
        editKey = ""
    }

    function submitAdd(block) {
        const text = block.input.text.trim()
        if (text === "" || !diary.canAct) return
        if (block.isTask ? diary.addTask(text) : diary.addNote(text)) addingField = block.input
    }

    // Cambiar de día o cerrar el panel descarta la edición y los textos de los campos de alta
    function discardDrafts() {
        editKey = ""
        addingField = null
        tasks.input.text = ""
        notes.input.text = ""
    }

    onSelectedChanged: discardDrafts()
    onActiveChanged: discardDrafts()

    Diary {
        id: diary
        date: root.selected
        today: root.today
        active: root.active
        holdUpdates: root.editKey !== ""
        onWriteDone: ok => {
            // El texto del alta solo se borra si se guardó; si falló se conserva
            if (ok && root.addingField) root.addingField.text = ""
            root.addingField = null
        }
    }

    component Label: Text {
        color: Theme.muted
        font.family: Theme.font
        font.pixelSize: 9
        font.letterSpacing: 1
    }

    component Heading: Text {
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: 11
        font.letterSpacing: 1.5
    }

    // Icono Nerd Font clicable (atenuado si no se puede actuar)
    component IconButton: Item {
        id: btn
        property int glyph: 0
        property color tint: Theme.muted
        signal clicked()

        width: 20
        height: 24
        opacity: enabled ? 1 : 0.4

        CenteredText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: String.fromCodePoint(btn.glyph)
            color: area.containsMouse && btn.enabled ? Theme.accent : btn.tint
            font.family: Theme.font
            font.pixelSize: 14
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: btn.clicked()
        }
    }

    // Un bloque (TAREAS o NOTAS): título, lista con scroll y campo de alta fijo debajo
    component Block: Item {
        id: block

        required property var host
        property string section: "tareas"
        property string title: ""
        property var rows: []
        property string placeholder: ""
        property string emptyText: ""
        property alias input: field
        readonly property bool isTask: section === "tareas"
        readonly property real fixedHeight: blockTitle.height + 6
            + (addBox.visible ? addBox.height + 4 : 0)
        readonly property real desiredHeight: fixedHeight + Math.max(24, list.contentHeight)

        Label {
            id: blockTitle
            text: block.title
        }

        ListView {
            id: list
            anchors.top: blockTitle.bottom
            anchors.topMargin: 6
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: addBox.visible ? addBox.top : parent.bottom
            anchors.bottomMargin: addBox.visible ? 4 : 0
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: block.rows

            Text {
                visible: list.count === 0 && block.emptyText !== ""
                text: block.emptyText
                color: Theme.muted
                font.family: Theme.font
                font.pixelSize: 11
            }

            delegate: Item {
                id: row

                required property var modelData

                readonly property bool done: block.isTask && modelData.state === "x"
                readonly property bool moved: block.isTask && modelData.state === ">"
                readonly property bool editing: block.host.editKey === block.section + ":" + modelData.line
                readonly property bool canEdit: block.host.editable
                readonly property bool canSend: block.host.past && block.isTask && modelData.state === " "
                readonly property bool acting: block.host.diary.canAct
                readonly property real actionsWidth: canEdit ? 44 : canSend ? 22 : 0
                readonly property real extraWidth: modelData.extra > 0 ? 26 : 0

                width: ListView.view.width
                height: editing ? 24 : Math.max(24, label.implicitHeight + 6)

                HoverHandler { id: hover }

                // Casilla (tareas) o viñeta (notas)
                Item {
                    id: mark
                    width: 18
                    height: 24

                    CenteredText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: !block.isTask ? "•"
                            : row.moved ? block.host.icon(0xF0A73)
                            : row.done ? block.host.icon(0xF0132) : block.host.icon(0xF0131)
                        color: row.done ? Theme.success : row.moved || !block.isTask ? Theme.muted : Theme.text
                        font.family: Theme.font
                        font.pixelSize: 14
                        opacity: row.acting || !block.isTask ? 1 : 0.5
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: block.isTask && row.canEdit && !row.moved
                        cursorShape: row.acting ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: block.host.diary.toggle(row.modelData)
                    }
                }

                Text {
                    id: label
                    visible: !row.editing
                    x: 22
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, row.width - 22 - row.actionsWidth - row.extraWidth)
                    text: row.modelData.text
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: row.done || row.moved ? Theme.muted : Theme.text
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.strikeout: row.done || row.moved
                }

                // Líneas sangradas que borraría `borrar`
                Text {
                    visible: !row.editing && row.modelData.extra > 0
                    x: label.x + label.width + 4
                    anchors.verticalCenter: mark.verticalCenter
                    text: "+" + row.modelData.extra
                    color: Theme.muted
                    font.family: Theme.font
                    font.pixelSize: 9
                }

                Row {
                    visible: hover.hovered && !row.editing
                    anchors.right: parent.right
                    anchors.top: parent.top

                    IconButton {
                        visible: row.canEdit
                        glyph: 0xF03EB
                        enabled: row.acting
                        // Diferido: cambiar editKey oculta esta fila en pleno clic (bucle de enlace en visible)
                        onClicked: Qt.callLater(block.host.startEdit, block.section, row.modelData)
                    }

                    IconButton {
                        visible: row.canEdit
                        glyph: 0xF0156
                        enabled: row.acting
                        onClicked: block.host.diary.remove(block.section, row.modelData)
                    }

                    IconButton {
                        visible: row.canSend
                        glyph: 0xF048A
                        tint: Theme.accent
                        enabled: row.acting
                        onClicked: block.host.diary.send(row.modelData)
                    }
                }

                // Edición en línea: Enter guarda, Escape cancela
                Rectangle {
                    visible: row.editing
                    x: 22
                    width: parent.width - 22
                    height: 22
                    anchors.verticalCenter: parent.verticalCenter
                    radius: 6
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.accent

                    TextInput {
                        id: edit
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text
                        selectionColor: Qt.alpha(Theme.accent, 0.35)
                        font.family: Theme.font
                        font.pixelSize: 12
                        clip: true

                        cursorDelegate: Rectangle { width: 2; color: Theme.accent }

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Escape) block.host.cancelEdit()
                            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                block.host.commitEdit(block.section, row.modelData, text)
                            else return
                            event.accepted = true
                        }
                    }
                }

                onEditingChanged: {
                    if (!editing) return
                    edit.text = modelData.text
                    Qt.callLater(() => {
                        edit.forceActiveFocus()
                        edit.cursorPosition = edit.text.length
                    })
                }
            }
        }

        // Campo de alta (solo hoy y días futuros)
        Rectangle {
            id: addBox
            visible: block.host.editable
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 28
            radius: 8
            color: "transparent"
            border.width: 1
            border.color: field.activeFocus ? Theme.accent : Theme.panelBorder
            opacity: block.host.diary.canAct ? 1 : 0.5

            Text {
                visible: field.text === ""
                anchors.verticalCenter: parent.verticalCenter
                x: 10
                text: block.placeholder
                color: Theme.muted
                font.family: Theme.font
                font.pixelSize: 11
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.IBeamCursor
                onClicked: field.forceActiveFocus()
            }

            // No se desactiva con `ready` falso (perdería el foco tras cada alta): Enter se ignora
            TextInput {
                id: field
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.text
                selectionColor: Qt.alpha(Theme.accent, 0.35)
                font.family: Theme.font
                font.pixelSize: 12
                clip: true

                cursorDelegate: Rectangle { width: 2; color: Theme.accent }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        if (text !== "") text = ""
                        else block.host.closeRequested()
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                        block.host.submitAdd(block)
                    else return
                    event.accepted = true
                }
            }
        }
    }

    // Cabecera (como "01  HOY"): título con la píldora de solo lectura a la derecha y debajo la fecha larga
    Column {
        id: header
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 8

        Item {
            width: parent.width
            height: 22   // alto de StatusPill

            Heading {
                anchors.verticalCenter: parent.verticalCenter
                text: "04  DÍA"
            }

            StatusPill {
                visible: root.past
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                label: "SOLO LECTURA"
                dotColor: Theme.muted
                textColor: Theme.muted
            }
        }

        Label {
            text: root.longDate.toUpperCase()
        }
    }

    // Pie de error: una línea, fija
    Text {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 14
        text: diary.errorDate === root.selected ? diary.error : ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Theme.error
        font.family: Theme.font
        font.pixelSize: 10
    }

    // Cada lista conserva al menos una fila y cede el espacio que la otra necesita.
    readonly property real bodyHeight: Math.max(0, height - header.height - footer.height - 36)
    readonly property real tasksHeight: {
        const preferred = Math.max(tasks.fixedHeight + 24,
            Math.min(bodyHeight * 0.6, bodyHeight - notes.fixedHeight - 24))
        const available = bodyHeight - notes.desiredHeight
        if (tasks.desiredHeight < preferred && available < preferred)
            return Math.max(tasks.desiredHeight, available)
        if (tasks.desiredHeight > preferred && available > preferred)
            return Math.min(tasks.desiredHeight, available)
        return preferred
    }

    Block {
        id: tasks
        host: root
        section: "tareas"
        title: "TAREAS"
        placeholder: "Nueva tarea…"
        rows: diary.snapshot.tasks || []
        emptyText: diary.ready ? (diary.snapshot.exists ? "Sin tareas" : "Sin nota para este día") : ""
        anchors.top: header.bottom
        anchors.topMargin: 14
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.tasksHeight
    }

    Block {
        id: notes
        host: root
        section: "notas"
        title: "NOTAS"
        placeholder: "Nueva nota…"
        rows: diary.snapshot.notes || []
        emptyText: diary.ready && diary.snapshot.exists ? "Sin notas" : ""
        anchors.top: tasks.bottom
        anchors.topMargin: 14
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.bodyHeight - tasks.height
    }
}
