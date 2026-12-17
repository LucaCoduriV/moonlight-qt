import QtQuick 2.15

// A button
Item {
    id: pill

    property alias icon: glyph.name
    property alias text: label.text
    readonly property color ink: activeFocus ? Theme.ink : Theme.text

    signal clicked()

    activeFocusOnTab: true
    implicitWidth: Math.max(42 * Theme.u, content.width + (text ? 34 : 22) * Theme.u)
    implicitHeight: 42 * Theme.u
    scale: activeFocus ? 1.05 : 1

    Behavior on scale {
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
    }

    Keys.onPressed: function(event) {
        if (Theme.isSelect(event)) {
            event.accepted = true
            clicked()
        }
    }

    Glow {
        visible: pill.activeFocus
        radius: 21
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: pill.activeFocus ? "white" : mouse.containsMouse ? Theme.surfaceHover : Theme.surfaceStrong
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 9 * Theme.u

        Glyph {
            id: glyph
            visible: name
            tint: pill.ink
            anchors.verticalCenter: parent.verticalCenter
        }

        Words {
            id: label
            visible: text
            color: pill.ink
            font.weight: Font.Medium
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: pill.clicked()
    }
}
