import QtQuick 2.15

// The light around a focused item. Put it first, so it stays under the item.
Image {
    property real radius

    anchors.fill: parent
    anchors.margins: -32 * Theme.u
    asynchronous: true
    source: visible && parent.width > 0 ? "image://art/glow/" + Math.round(parent.width / Theme.u) + "/" +
                                          Math.round(parent.height / Theme.u) + "/" + radius : ""
}
