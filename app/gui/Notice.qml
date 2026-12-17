import QtQuick 2.15

// A message that goes away by itself
Rectangle {
    id: notice

    property bool shown: false

    function show(text, duration) {
        label.text = text
        timer.interval = duration
        timer.restart()
        shown = true
    }

    anchors.horizontalCenter: parent.horizontalCenter
    y: parent.height - height - (shown ? 28 : 12) * Theme.u
    width: label.width + 44 * Theme.u
    height: label.height + 26 * Theme.u
    radius: Math.min(height / 2, 24 * Theme.u)
    color: "#F2FFFFFF"
    opacity: shown ? 1 : 0
    visible: opacity > 0

    Behavior on opacity { NumberAnimation { duration: 160 } }
    Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    Timer {
        id: timer
        onTriggered: notice.shown = false
    }

    Words {
        id: label
        anchors.centerIn: parent
        width: Math.min(implicitWidth, 560 * Theme.u)
        color: Theme.ink
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }
}
