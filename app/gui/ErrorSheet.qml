import QtQuick 2.15

import SystemProperties 1.0

// Says what went wrong, with a button to the matching help page when there is a browser
Sheet {
    property string text
    property string helpText
    property string helpTextSeparator: " "
    property string helpUrl: "https://github.com/moonlight-stream/moonlight-docs/wiki/Troubleshooting"

    title: qsTr("Something went wrong")
    message: text + (SystemProperties.hasBrowser && helpText ? helpTextSeparator + helpText : "")
    actions: SystemProperties.hasBrowser ? [
        { text: qsTr("Help"), run: function() { Qt.openUrlExternally(helpUrl) } },
        { text: qsTr("Close") }
    ] : [
        { text: qsTr("Close") }
    ]
}
