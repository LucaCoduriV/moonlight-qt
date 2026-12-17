import QtQuick 2.15

// The room behind every screen: night, or lit by the box art of the selected game
Item {
    id: backdrop

    property string art
    property int front: 0

    function change() {
        var source = art ? "image://art/light/" + encodeURIComponent(art) : ""
        if (lights.itemAt(front).picture !== source) {
            front = 1 - front
            lights.itemAt(front).picture = source
        }
    }

    // Wait until the selection rests, so racing through the games costs nothing
    onArtChanged: settle.restart()

    Timer {
        id: settle
        interval: 140
        onTriggered: backdrop.change()
    }

    Image {
        anchors.fill: parent
        source: "image://art/night"
    }

    Repeater {
        id: lights
        model: 2

        Image {
            property string picture

            anchors.fill: parent
            asynchronous: true
            source: picture

            // Games without box art are a single transparent pixel
            opacity: backdrop.front === index && status === Image.Ready && implicitWidth > 1 ? 1 : 0
            visible: opacity > 0

            Behavior on opacity { NumberAnimation { duration: 420 } }
        }
    }
}
