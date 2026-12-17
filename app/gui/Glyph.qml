import QtQuick 2.15

// One of the icons in res/ui
Image {
    property string name
    property real size: 20
    property color tint: Theme.text

    width: size * Theme.u
    height: width
    sourceSize.width: Math.round(width)
    sourceSize.height: Math.round(width)
    source: name ? "image://art/icon/" + name + "/" + tint.toString().slice(-6) : ""
}
