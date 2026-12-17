import QtQuick 2.15
import QtQuick.Controls 2.15

import ComputerManager 1.0

Item {
    function onSearchingComputer() {
        scene.text = qsTr("Establishing connection to PC...")
    }

    function onSearchingApp() {
        scene.text = qsTr("Loading app list...")
    }

    function onSessionCreated(appName, session) {
        var component = Qt.createComponent("StreamSegue.qml")
        var segue = component.createObject(stackView, {
            "appName": appName,
            "session": session,
            "quitAfter": true
        })
        stackView.push(segue)
    }

    function onLaunchFailed(message) {
        errorDialog.text = message
        errorDialog.open()
        console.error(message)
    }

    function onAppQuitRequired(appName) {
        quitAppDialog.appName = appName
        quitAppDialog.open()
    }

    StackView.onActivated: {
        if (!launcher.isExecuted()) {
            launcher.searchingComputer.connect(onSearchingComputer)
            launcher.searchingApp.connect(onSearchingApp)
            launcher.sessionCreated.connect(onSessionCreated)
            launcher.failed.connect(onLaunchFailed)
            launcher.appQuitRequired.connect(onAppQuitRequired)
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
        id: quitAppDialog
        title: qsTr("Quit the running game?")
        message: qsTr("Are you sure you want to quit %1? Any unsaved progress will be lost.").arg(appName)
        property string appName : ""
        property bool confirmed : false
        actions: [
            { text: qsTr("Quit"), run: quitApp },
            { text: qsTr("Cancel") }
        ]

        function quitApp() {
            confirmed = true
            var component = Qt.createComponent("QuitSegue.qml")
            var params = {"appName": appName, "quitRunningAppFn": function() { launcher.quitRunningApp() }}
            stackView.push(component.createObject(stackView, params))
        }

        // However it was dismissed
        onClosed: if (!confirmed) Qt.quit()
    }
}
