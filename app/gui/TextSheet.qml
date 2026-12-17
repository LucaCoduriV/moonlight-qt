import QtQuick 2.15
import QtQuick.Controls 2.15

/**
 * Asks for a line of text. It brings its own keyboard, since the system's one may be missing
 * or out of reach for a gamepad. A real keyboard works at any time.
 */
Sheet {
    id: sheet

    property string acceptText: qsTr("OK")
    property string placeholder
    property int maximumLength: 255
    property bool numeric: false
    property alias text: field.text
    property bool valid: text.trim().length > 0 || placeholder.length > 0

    // With the placeholder if nothing was typed
    signal accepted(string answer)

    function accept() {
        if (valid) {
            var answer = text.trim() || placeholder
            close()
            accepted(answer)
        }
    }

    width: Math.min(540 * Theme.u, parent ? parent.width - 32 * Theme.u : 0)
    closePolicy: Popup.CloseOnEscape
    actions: []
    onAboutToShow: {
        field.clear()
        keyboard.shift = false
        keyboard.row = 0
        keyboard.column = 0
    }
    onOpened: field.forceActiveFocus()

    Rectangle {
        width: parent.width
        height: 52 * Theme.u
        radius: 16 * Theme.u
        color: Theme.surface
        border.width: field.activeFocus ? 2.5 * Theme.u : 0
        border.color: "white"

        TextInput {
            id: field
            anchors.fill: parent
            anchors.leftMargin: 18 * Theme.u
            anchors.rightMargin: 18 * Theme.u
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.text
            selectionColor: "#5A6FB0"
            selectedTextColor: "white"
            font.pixelSize: Math.round(19 * Theme.u)
            clip: true
            selectByMouse: true
            maximumLength: sheet.maximumLength
            inputMethodHints: (sheet.numeric ? Qt.ImhDigitsOnly : Qt.ImhNoAutoUppercase) | Qt.ImhNoPredictiveText

            Keys.onReturnPressed: sheet.accept()
            Keys.onEnterPressed: sheet.accept()
            Keys.onDownPressed: keyboard.forceActiveFocus()

            Words {
                visible: !field.text
                anchors.verticalCenter: parent.verticalCenter
                text: sheet.placeholder
                size: 19
                color: Theme.off
            }
        }
    }

    Column {
        id: keyboard

        property bool shift: false
        property int row: 0
        property int column: 0
        readonly property var letters: sheet.numeric ? ["12345", "67890"]
                                                     : ["1234567890", "qwertyuiop", "asdfghjkl-", "zxcvbnm.:_"]

        // Rows of keys: what they type or run, and how many columns they take
        readonly property var layout: letters.map(function(keys) {
            return keys.split("").map(function(key) { return { key: key, span: 1 } })
        }).concat([
            sheet.numeric ? [{ icon: "erase", run: erase, span: 1 }] : [
                { icon: "shift", run: function() { shift = !shift }, span: 2 },
                { label: qsTr("Space"), run: function() { type(" ") }, span: 5 },
                { icon: "erase", run: erase, span: 3 }
            ],
            [
                { label: qsTr("Cancel"), run: function() { sheet.close() }, span: 1 },
                { label: sheet.acceptText, run: sheet.accept, span: 1, accepts: true }
            ]
        ])

        function type(typed) {
            field.insert(field.cursorPosition, typed)
        }

        function erase() {
            field.remove(Math.max(0, field.cursorPosition - 1), field.cursorPosition)
        }

        function press(key) {
            if (key.run) {
                key.run()
            }
            else {
                type(shift ? key.key.toUpperCase() : key.key)
                shift = false
            }
        }

        // Where the middle of a key is, from 0 to 1
        function middle(row, column) {
            var before = 0, total = 0
            layout[row].forEach(function(key, i) {
                total += key.span
                before += i < column ? key.span : i === column ? key.span / 2 : 0
            })
            return before / total
        }

        // Up and down go to the key that is nearest
        function goTo(newRow) {
            var place = middle(row, column), best = 0
            for (var i = 1; i < layout[newRow].length; i++) {
                if (Math.abs(middle(newRow, i) - place) < Math.abs(middle(newRow, best) - place) - 0.001) {
                    best = i
                }
            }
            row = newRow
            column = best
        }

        width: parent.width
        spacing: 6 * Theme.u

        Keys.onPressed: function(event) {
            event.accepted = true
            if (event.key === Qt.Key_Left) {
                column = (column + layout[row].length - 1) % layout[row].length
            }
            else if (event.key === Qt.Key_Right) {
                column = (column + 1) % layout[row].length
            }
            else if (event.key === Qt.Key_Down) {
                if (row < layout.length - 1) {
                    goTo(row + 1)
                }
            }
            else if (event.key === Qt.Key_Up) {
                if (row > 0) {
                    goTo(row - 1)
                }
                else {
                    field.forceActiveFocus()
                }
            }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (!event.isAutoRepeat) {
                    press(layout[row][column])
                }
            }
            else if (event.key === Qt.Key_Backspace) {
                erase()
            }
            else if (event.text.length === 1 && event.text >= " ") {
                // Somebody is typing on a real keyboard
                field.forceActiveFocus()
                type(event.text)
            }
            else {
                event.accepted = false
            }
        }

        Repeater {
            model: keyboard.layout

            Row {
                id: keyRow

                readonly property int rowIndex: index
                readonly property var keys: modelData
                readonly property int spans: keys.reduce(function(sum, key) { return sum + key.span }, 0)

                spacing: 6 * Theme.u

                Repeater {
                    model: keyRow.keys

                    Rectangle {
                        id: keyCap

                        readonly property bool current: mouse.pressed || (keyboard.activeFocus &&
                                                                          keyboard.row === keyRow.rowIndex && keyboard.column === index)
                        readonly property bool held: modelData.icon === "shift" && keyboard.shift

                        width: (keyboard.width - (keyRow.spans - 1) * keyRow.spacing) / keyRow.spans * modelData.span +
                               (modelData.span - 1) * keyRow.spacing
                        height: 40 * Theme.u
                        radius: 11 * Theme.u
                        opacity: modelData.accepts && !sheet.valid ? 0.45 : 1
                        color: current ? "white" : held ? Theme.off : modelData.run ? Theme.surfaceStrong : Theme.surface

                        Words {
                            visible: !modelData.icon
                            anchors.centerIn: parent
                            text: modelData.label || (keyboard.shift && modelData.key ? modelData.key.toUpperCase() : modelData.key) || ""
                            size: modelData.label ? 16 : 18
                            font.weight: modelData.label ? Font.Medium : Font.Normal
                            color: keyCap.current ? Theme.ink : Theme.text
                        }

                        Glyph {
                            visible: name
                            anchors.centerIn: parent
                            name: modelData.icon || ""
                            tint: keyCap.current ? Theme.ink : Theme.text
                        }

                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            onClicked: keyboard.press(modelData)
                        }
                    }
                }
            }
        }
    }
}
