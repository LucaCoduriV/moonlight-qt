import QtQuick 2.15
import QtQuick.Controls 2.15

import ComputerManager 1.0
import Session 1.0

Item {
    function onSearchingComputer() {
        scene.text = qsTr("Establishing connection to PC...")
    }

    function onQuittingApp() {
        scene.text = qsTr("Quitting app...")
    }

    function onFailure(message) {
        errorDialog.text = message
        errorDialog.open()
    }

    StackView.onActivated: {
        if (!launcher.isExecuted()) {
            launcher.searchingComputer.connect(onSearchingComputer)
            launcher.quittingApp.connect(onQuittingApp)
            launcher.failed.connect(onFailure)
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
            Qt.quit()
        }
    }
}
