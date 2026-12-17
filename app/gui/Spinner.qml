import QtQuick 2.15

Glyph {
    name: "spinner"
    size: 44

    NumberAnimation on rotation {
        running: visible
        from: 0
        to: 360
        duration: 1400
        loops: Animation.Infinite
    }
}
