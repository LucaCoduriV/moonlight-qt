import QtQuick 2.15
import QtQuick.Controls 2.15

// The code to enter on the PC, over the whole screen until pairing ends
Popup {
    id: scene

    property string pcName
    property string pin

    parent: Overlay.overlay
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    padding: 0
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape

    // FIXME: We should interrupt pairing when this is closed

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200 }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 120 }
    }

    background: Image {
        source: "image://art/night"
    }

    contentItem: Item {
        Column {
            x: Theme.margin * Theme.u
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -20 * Theme.u
            width: parent.width - 2 * x
            spacing: 20 * Theme.u

            Words {
                width: parent.width
                text: qsTr("Pair with %1").arg(scene.pcName)
                size: 44
                font.weight: Font.Light
                elide: Text.ElideRight
            }

            Words {
                width: 560 * Theme.u
                text: qsTr("On the PC, open the Sunshine web page, go to PIN and enter this code.")
                size: 18
                lineHeight: 1.2
                color: Theme.textSoft
                wrapMode: Text.Wrap
            }

            Row {
                topPadding: 8 * Theme.u
                bottomPadding: 8 * Theme.u
                spacing: 12 * Theme.u

                Repeater {
                    model: scene.pin.split("")

                    Rectangle {
                        width: 85 * Theme.u
                        height: 110 * Theme.u
                        radius: 16 * Theme.u
                        color: Theme.surfaceStrong

                        Words {
                            anchors.centerIn: parent
                            text: modelData
                            size: 70
                        }
                    }
                }
            }

            Row {
                spacing: 12 * Theme.u

                Spinner {
                    size: 24
                }

                Words {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Waiting for the PC…")
                    size: 17
                }
            }
        }

        KeyHint {
            x: Theme.margin * Theme.u
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 28 * Theme.u
            key: "B"
            text: qsTr("Cancel")
            onClicked: scene.close()
        }
    }
}
