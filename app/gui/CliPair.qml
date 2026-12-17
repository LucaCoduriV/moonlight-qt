import QtQuick 2.15
import QtQuick.Controls 2.15

import ComputerManager 1.0

Item {
    function onSearchingComputer() {
        scene.text = qsTr("Establishing connection to PC...")
    }

    function onPairing(pcName, pin) {
        scene.text = qsTr("Pairing... Please enter '%1' on %2.").arg(pin).arg(pcName)
    }

    function onFailed(message) {
        scene.visible = false
        errorDialog.text = message
        errorDialog.open()
    }

    function onSuccess(appName) {
        scene.visible = false
        pairCompleteDialog.open()
    }

    // Allow user to back out of pairing
    Keys.onEscapePressed: {
        Qt.quit()
    }
    Keys.onBackPressed: {
        Qt.quit()
    }
    Keys.onCancelPressed: {
        Qt.quit()
    }

    StackView.onActivated: {
        if (!launcher.isExecuted()) {
            launcher.searchingComputer.connect(onSearchingComputer)
            launcher.pairing.connect(onPairing)
            launcher.failed.connect(onFailed)
            launcher.success.connect(onSuccess)
            launcher.execute(ComputerManager)
        }
    }

    Scene {
        id: scene
        anchors.fill: parent
    }

    ErrorSheet {
        id: errorDialog

        onClosed: {
            Qt.quit();
        }
    }

    Sheet {
        id: pairCompleteDialog
        title: qsTr("Pairing completed successfully")
        onClosed: {
            Qt.quit()
        }
    }
}
