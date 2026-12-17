import QtQuick 2.15

// A screen that waits for something
Item {
    property alias text: label.text
    property alias busy: spinner.visible
    property alias hint: hintLabel.text

    Column {
        anchors.centerIn: parent
        width: parent.width - 2 * Theme.margin * Theme.u
        spacing: 26 * Theme.u

        Spinner {
            id: spinner
            size: 60
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Words {
            id: label
            width: parent.width
            size: 32
            font.weight: Font.Light
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
        }
    }

    Words {
        id: hintLabel
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 36 * Theme.u
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 2 * Theme.margin * Theme.u
        size: 17
        color: Theme.textSoft
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }
}
