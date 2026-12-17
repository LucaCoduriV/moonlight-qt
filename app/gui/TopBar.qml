import QtQuick 2.15
import QtQuick.Window 2.15

// The PC or app name on the left, buttons on the right
Item {
    id: bar

    property bool canGoBack: false
    default property alias buttons: pills.data
    property alias heading: headingSlot.data
    signal back()

    function focusFirst() {
        step(null, 1)
    }

    function step(button, by) {
        for (var i = Array.from(pills.children).indexOf(button) + by; i >= 0 && i < pills.children.length; i += by) {
            if (pills.children[i].visible) {
                pills.children[i].forceActiveFocus()
                return
            }
        }
    }

    height: 90 * Theme.u
    width: parent.width

    Keys.onLeftPressed: step(Window.activeFocusItem, -1)
    Keys.onRightPressed: step(Window.activeFocusItem, 1)

    // For touch and mouse. A gamepad and a keyboard have B and Escape.
    Glyph {
        visible: bar.canGoBack
        x: 28 * Theme.u
        anchors.verticalCenter: parent.verticalCenter
        name: "back"
        size: 24
        opacity: backMouse.containsMouse ? 1 : 0.7

        MouseArea {
            id: backMouse
            anchors.fill: parent
            anchors.margins: -14 * Theme.u
            hoverEnabled: true
            onClicked: bar.back()
        }
    }

    Row {
        id: headingSlot
        anchors.left: parent.left
        anchors.leftMargin: (bar.canGoBack ? 64 : Theme.margin) * Theme.u
        anchors.right: pills.left
        anchors.rightMargin: 20 * Theme.u
        anchors.verticalCenter: parent.verticalCenter
        spacing: 11 * Theme.u
    }

    Row {
        id: pills
        anchors.right: parent.right
        anchors.rightMargin: Theme.margin * Theme.u
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10 * Theme.u
    }
}
