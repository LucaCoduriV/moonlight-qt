import QtQuick 2.15
import QtQuick.Controls 2.15

/**
 * A panel over the screen with a message and rows to pick from. Every row is an object:
 *   text, detail (a smaller second line), checked (shows a tick),
 *   run (what it does once the sheet is closed)
 * Items placed inside a Sheet stand between the message and the rows.
 */
Popup {
    id: sheet

    property string title
    property string message
    property bool busy: false
    property bool startAtTop: false
    property var actions: [{ text: qsTr("Close") }]
    default property alias extra: extraContent.data

    // Where the focus goes first: the ticked row, or the last one, which changes nothing.
    // Menus start at the top instead.
    function focusRows() {
        var row = startAtTop ? 0 : actions.length - 1
        for (var i = 0; i < actions.length; i++) {
            if (actions[i].checked) {
                row = i
                break
            }
        }
        rows.currentIndex = row
        rows.positionViewAtIndex(row, ListView.Center)
        rows.forceActiveFocus()
    }

    function pick(row) {
        var action = actions[row]
        close()
        if (action.run) {
            action.run()
        }
    }

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(480 * Theme.u, parent ? parent.width - 32 * Theme.u : 0)
    padding: 22 * Theme.u
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    onAboutToShow: scroll.contentY = 0
    onOpened: if (actions.length) focusRows()

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 140 }
        NumberAnimation { property: "scale"; from: 0.95; to: 1; duration: 160; easing.type: Easing.OutCubic }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 100 }
    }

    Overlay.modal: Rectangle {
        color: "#B8000000"
    }

    background: Rectangle {
        radius: 24 * Theme.u
        color: Theme.sheet
    }

    contentItem: Column {
        spacing: 14 * Theme.u

        Words {
            visible: text
            width: parent.width
            text: sheet.title
            size: 22
            font.weight: Font.Medium
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
        }

        Row {
            visible: sheet.message || sheet.busy
            width: parent.width
            spacing: 16 * Theme.u

            Spinner {
                id: spinner
                visible: sheet.busy
                size: 34
            }

            Flickable {
                id: scroll

                readonly property bool isLong: words.height > 290 * Theme.u

                width: parent.width - (spinner.visible ? spinner.width + parent.spacing : 0)
                height: Math.min(contentHeight, 290 * Theme.u)
                contentHeight: words.height
                clip: isLong
                boundsBehavior: Flickable.StopAtBounds

                function by(distance) {
                    scrolling.to = Math.max(0, Math.min(contentHeight - height, contentY + distance))
                    scrolling.restart()
                }

                NumberAnimation {
                    id: scrolling
                    target: scroll
                    property: "contentY"
                    duration: 120
                }

                ScrollBar.vertical: ScrollBar {
                    policy: scroll.isLong ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                }

                Words {
                    id: words
                    width: scroll.width - 12 * Theme.u
                    text: sheet.message
                    color: sheet.title ? Theme.textSoft : Theme.text
                    lineHeight: 1.15
                    wrapMode: Text.Wrap
                }
            }
        }

        Column {
            id: extraContent
            visible: children.length > 0
            width: parent.width
            spacing: 14 * Theme.u
        }

        ListView {
            id: rows
            visible: count > 0
            width: parent.width
            height: Math.min(contentHeight, 330 * Theme.u)
            clip: contentHeight > height
            spacing: 6 * Theme.u
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 100
            model: sheet.actions

            Keys.onPressed: function(event) {
                // Long messages scroll when there is no row left to go to
                if (event.key === Qt.Key_Up && currentIndex <= 0) {
                    event.accepted = true
                    if (scroll.contentY > 0) {
                        scroll.by(-60 * Theme.u)
                    }
                    else if (extraContent.visible) {
                        extraContent.children[0].forceActiveFocus()
                    }
                }
                else if (event.key === Qt.Key_Down && currentIndex === count - 1) {
                    event.accepted = true
                    scroll.by(60 * Theme.u)
                }
                else if (Theme.isSelect(event) && currentIndex >= 0) {
                    event.accepted = true
                    sheet.pick(currentIndex)
                }
            }

            delegate: Rectangle {
                id: action

                readonly property bool current: ListView.isCurrentItem && rows.activeFocus

                width: rows.width
                height: Math.max(48 * Theme.u, lines.height + 18 * Theme.u)
                radius: 14 * Theme.u
                color: current ? "white" : mouse.containsMouse ? Theme.rowHover : Theme.row

                Column {
                    id: lines
                    anchors.left: parent.left
                    anchors.right: tick.visible ? tick.left : parent.right
                    anchors.margins: 16 * Theme.u
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2 * Theme.u

                    Words {
                        width: parent.width
                        text: modelData.text
                        size: 17
                        color: action.current ? Theme.ink : Theme.text
                        wrapMode: Text.Wrap
                    }

                    Words {
                        visible: text
                        width: parent.width
                        text: modelData.detail || ""
                        size: 14
                        color: action.current ? Theme.inkSoft : Theme.textSoft
                        wrapMode: Text.Wrap
                    }
                }

                Glyph {
                    id: tick
                    visible: modelData.checked || false
                    anchors.right: parent.right
                    anchors.rightMargin: 16 * Theme.u
                    anchors.verticalCenter: parent.verticalCenter
                    name: "check"
                    tint: action.current ? Theme.ink : Theme.text
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: sheet.pick(index)
                }
            }
        }
    }
}
