import QtQuick 2.15
import QtQuick.Window 2.15

// A game's box art, or its name when it has none
Item {
    id: cover

    property string name
    property url art
    property bool running
    property bool appCollectorGame
    property bool selected
    property real shade: 0

    // As wide as the biggest one gets, so every size of the cover shares one picture
    readonly property int pixels: Math.round(216 * Theme.u * Screen.devicePixelRatio)

    signal clicked()
    signal optionsRequested()

    Glow {
        visible: cover.selected
        radius: 11
    }

    Image {
        anchors.fill: parent
        visible: picture.status !== Image.Ready || picture.isMissing
        source: "image://art/blank"
        sourceSize.width: cover.pixels
    }

    Image {
        id: picture

        readonly property bool isMissing: implicitWidth <= 1

        anchors.fill: parent
        asynchronous: true
        mipmap: true
        sourceSize.width: cover.pixels

        // Nearly all of NVIDIA's official box art does not match the dimensions of placeholder
        // images, except for Overcooked. The officially supported games all have box art, so
        // theirs is always shown.
        source: "image://art/cover/" + (cover.appCollectorGame ? "1/" : "0/") + encodeURIComponent(cover.art)
    }

    Words {
        visible: picture.status === Image.Error || (picture.status === Image.Ready && picture.isMissing)
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 13 * Theme.u
        text: cover.name
        size: 18
        font.weight: Font.Medium
        wrapMode: Text.Wrap
        maximumLineCount: 4
        elide: Text.ElideRight
    }

    Rectangle {
        anchors.fill: parent
        radius: 11 * Theme.u
        color: "black"
        opacity: cover.shade
    }

    Rectangle {
        visible: cover.running
        x: 8 * Theme.u
        y: 8 * Theme.u
        width: tag.width + 20 * Theme.u
        height: 25 * Theme.u
        radius: height / 2
        color: "white"

        Words {
            id: tag
            anchors.centerIn: parent
            text: qsTr("Running")
            size: 14
            font.weight: Font.Medium
            color: Theme.ink
        }
    }

    Rectangle {
        visible: cover.selected
        anchors.fill: parent
        anchors.margins: -2.5 * Theme.u
        radius: 13 * Theme.u
        color: "transparent"
        border.width: 3 * Theme.u
        border.color: "white"
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) {
                cover.optionsRequested()
            }
            else {
                cover.clicked()
            }
        }
        onPressAndHold: cover.optionsRequested()
    }
}
