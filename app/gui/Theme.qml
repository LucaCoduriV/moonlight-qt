pragma Singleton
import QtQuick 2.15

// Sizes are written for a 960x600 screen and multiplied by u
QtObject {
    property real u: 1

    readonly property color ink: "#0B0C10"
    readonly property color inkSoft: "#4B4F5A"
    readonly property color text: "#FFFFFF"
    readonly property color textSoft: "#C6C9D1"
    readonly property color surface: "#14FFFFFF"
    readonly property color surfaceStrong: "#24FFFFFF"
    readonly property color surfaceHover: "#38FFFFFF"
    readonly property color row: "#0FFFFFFF"
    readonly property color rowHover: "#1FFFFFFF"
    readonly property color sheet: "#1A1D26"
    readonly property color ok: "#7EE2A0"
    readonly property color warn: "#FFC869"
    readonly property color off: "#8A8F9A"

    readonly property int margin: 36

    function isSelect(event) {
        return !event.isAutoRepeat &&
                (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
    }
}
