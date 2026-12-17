import QtQuick 2.15
import QtQuick.Controls 2.15

import ComputerManager 1.0
import Session 1.0

Item {
    property string appName
    property var quitRunningAppFn
    property Session nextSession : null
    property string nextAppName : ""
    property string lightArt

    property string stageText : qsTr("Quitting %1...").arg(appName)

    function quitAppCompleted(error)
    {
        // If we're supposed to launch another game after this, do so now
        if (error === undefined && nextSession !== null) {
            var component = Qt.createComponent("StreamSegue.qml")
            var segue = component.createObject(stackView, {"appName": nextAppName, "session": nextSession, "lightArt": lightArt})
            stackView.replace(segue)
        }
        else {
            // Exit this view
            stackView.pop()

            // Display a failed dialog if we got an error. It belongs to
            // the window, because this view is about to be destroyed.
            if (error !== undefined) {
                console.error(error)
                streamSegueErrorDialog.text = error
                streamSegueErrorDialog.open()
            }
        }
    }

    StackView.onActivated: {
        // Connect the quit completion signal
        ComputerManager.quitAppCompleted.connect(quitAppCompleted)

        // Start the quit operation if requested
        if (quitRunningAppFn) {
            quitRunningAppFn()
        }
    }

    StackView.onDeactivating: {
        // Disconnect the signal
        ComputerManager.quitAppCompleted.disconnect(quitAppCompleted)
    }

    Scene {
        id: scene
        anchors.fill: parent
        text: stageText
    }
}
