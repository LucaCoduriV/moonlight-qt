import QtQuick 2.15

Text {
    property real size: 16

    color: Theme.text
    font.pixelSize: Math.round(size * Theme.u)
    textFormat: Text.PlainText
}
