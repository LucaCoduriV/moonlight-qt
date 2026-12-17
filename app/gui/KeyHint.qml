import QtQuick 2.15

// A gamepad button and what it does, which also works when tapped
Item {
    id: hint

    property string key
    property string icon
    property alias text: label.text

    signal clicked()

    implicitWidth: content.width
    implicitHeight: 26 * Theme.u

    Row {
        id: content
        height: parent.height
        spacing: 8 * Theme.u

        Rectangle {
            width: height
            height: parent.height
            radius: height / 2
            color: mouse.containsMouse ? Theme.surfaceStrong : "transparent"
            border.width: 1.6 * Theme.u
            border.color: "white"

            Words {
                visible: !hint.icon
                anchors.centerIn: parent
                text: hint.key
                size: 14
                font.weight: Font.Medium
            }

            Glyph {
                visible: hint.icon
                anchors.centerIn: parent
                name: hint.icon
                size: 14
            }
        }

        Words {
            id: label
            size: 17
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -9 * Theme.u
        hoverEnabled: true
        onClicked: hint.clicked()
    }
}
