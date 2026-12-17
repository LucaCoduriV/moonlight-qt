import QtQuick 2.15
import QtQuick.Controls 2.15

import ComputerModel 1.0

import ComputerManager 1.0
import StreamingPreferences 1.0
import SystemProperties 1.0

FocusScope {
    id: page
    objectName: qsTr("Choose a PC")

    // Note: Any initialization done here that is critical for streaming must
    // also be done in CliStartStreamSegue.qml, since this code does not run
    // for command-line initiated streams.
    // The list starts over whenever a PC is added, removed or renamed.
    // The selection stays on the same PC.
    property string selectedPc

    function restoreSelection()
    {
        var index = Math.min(Math.max(pcGrid.currentIndex, 0), pcGrid.count - 1)
        for (var i = 0; i < pcGrid.count; i++) {
            var card = pcGrid.itemAtIndex(i)
            if (card && card.name === selectedPc) {
                index = i
            }
        }
        pcGrid.currentIndex = index
        window.refocus()
    }

    ComputerModel {
        id: computerModel
        onModelReset: Qt.callLater(page.restoreSelection)
    }

    Component.onCompleted: {
        computerModel.initialize(ComputerManager)
        computerModel.pairingCompleted.connect(pairingComplete)
        computerModel.connectionTestCompleted.connect(testConnectionDialog.connectionTestComplete)

        // The model doesn't announce the PCs it starts with
        pcGrid.model = computerModel
    }

    StackView.onActivated: {
        // Setup signals on CM
        ComputerManager.computerAddCompleted.connect(addComplete)
    }

    StackView.onDeactivating: {
        ComputerManager.computerAddCompleted.disconnect(addComplete)
    }

    onActiveFocusChanged: {
        if (activeFocus && !pcGrid.count) {
            topBar.focusFirst()
        }
    }

    function pairingComplete(error)
    {
        // Close the PIN dialog
        pairScene.close()

        // Display a failed dialog if we got an error
        if (error !== undefined) {
            errorDialog.text = error
            errorDialog.helpText = ""
            errorDialog.open()
        }
    }

    function addComplete(success, detectedPortBlocking)
    {
        if (!success) {
            errorDialog.text = qsTr("Unable to connect to the specified PC.")
            errorDialog.helpText = ""

            if (detectedPortBlocking) {
                errorDialog.text += "\n\n" + qsTr("This PC's Internet connection is blocking Moonlight. Streaming over the Internet may not work while connected to this network.")
            }
            else {
                errorDialog.helpText = qsTr("Click the Help button for possible solutions.")
            }

            errorDialog.open()
        }
    }

    function addPc()
    {
        addPcDialog.open()
    }

    function openLibrary(index, name, showHiddenGames)
    {
        var component = Qt.createComponent("AppView.qml")
        var appView = component.createObject(stackView, {
            "computerIndex": index,
            "objectName": name,
            "showHiddenGames": showHiddenGames
        })
        stackView.push(appView)
    }

    function openPc(index, pc)
    {
        if (!pc.online) {
            openOptions(index, pc)
        }
        else if (!pc.serverSupported) {
            errorDialog.text = qsTr("The version of GeForce Experience on %1 is not supported by this build of Moonlight. You must update Moonlight to stream from %1.").arg(pc.name)
            errorDialog.helpText = ""
            errorDialog.open()
        }
        else if (pc.paired) {
            openLibrary(index, pc.name, false)
        }
        else {
            var pin = computerModel.generatePinString()

            // Kick off pairing in the background
            computerModel.pairComputer(index, pin)

            pairScene.pcName = pc.name
            pairScene.pin = pin
            pairScene.open()
        }
    }

    function openOptions(index, pc)
    {
        selectedPc = pc.name
        var actions = []
        if (pc.online && pc.paired) {
            actions.push({
                text: qsTr("View All Apps"),
                detail: qsTr("Includes the games you have hidden"),
                run: function() { openLibrary(index, pc.name, true) }
            })
        }
        if (!pc.online && pc.wakeable) {
            actions.push({
                text: qsTr("Wake PC"),
                run: function() {
                    computerModel.wakeComputer(index)
                    window.notify(qsTr("Waking up %1. This can take a minute.").arg(pc.name))
                }
            })
        }
        actions.push({
            text: qsTr("Test Network"),
            run: function() {
                testConnectionDialog.start()
                computerModel.testConnectionForComputer(index)
            }
        })
        actions.push({
            text: qsTr("Rename PC"),
            run: function() {
                renamePcDialog.pcIndex = index
                renamePcDialog.placeholder = pc.name
                renamePcDialog.open()
            }
        })
        actions.push({
            text: qsTr("View Details"),
            run: function() {
                showPcDetailsDialog.message = pc.details
                showPcDetailsDialog.open()
            }
        })
        actions.push({
            text: qsTr("Delete PC"),
            run: function() { confirmDelete(index, pc.name) }
        })
        actions.push({ text: qsTr("Close") })

        optionsSheet.title = pc.name
        optionsSheet.message = pc.status
        optionsSheet.actions = actions
        optionsSheet.open()
    }

    function confirmDelete(index, name)
    {
        deletePcDialog.pcIndex = index
        deletePcDialog.pcName = name
        deletePcDialog.open()
    }

    TopBar {
        id: topBar

        heading: [
            Glyph {
                name: "logo"
                size: 30
            },
            Words {
                anchors.verticalCenter: parent.verticalCenter
                text: "Moonlit"
                size: 18
                font.weight: Font.Medium
            }
        ]

        Keys.onDownPressed: if (pcGrid.count) pcGrid.forceActiveFocus()

        Pill {
            icon: "add"
            text: qsTr("Add a PC")
            onClicked: page.addPc()
        }

        Pill {
            icon: "settings"
            text: qsTr("Settings")
            onClicked: window.openSettings()
        }

        Pill {
            visible: SystemProperties.hasBrowser
            icon: "help"
            text: qsTr("Help")
            onClicked: window.openHelp()
        }
    }

    Words {
        x: Theme.margin * Theme.u
        y: 100 * Theme.u
        text: qsTr("Choose a PC")
        size: 44
        font.weight: Font.Light
    }

    // No PCs yet
    Column {
        visible: !pcGrid.count
        x: Theme.margin * Theme.u
        y: 190 * Theme.u
        width: 600 * Theme.u
        spacing: 14 * Theme.u

        Row {
            spacing: 14 * Theme.u

            Spinner {
                visible: StreamingPreferences.enableMdns
                size: 26
            }

            Words {
                text: StreamingPreferences.enableMdns ? qsTr("Looking for PCs on your network…")
                                                      : qsTr("Automatic PC discovery is disabled. Add your PC manually.")
                size: 20
            }
        }

        Words {
            width: parent.width
            text: qsTr("Sunshine or GeForce Experience must be running on the PC. If it doesn't show up here, add it with its IP address.")
            size: 17
            lineHeight: 1.2
            color: Theme.textSoft
            wrapMode: Text.Wrap
        }
    }

    Item {
        anchors.fill: parent
        anchors.topMargin: 164 * Theme.u
        anchors.bottomMargin: 66 * Theme.u
        clip: true

        GridView {
            id: pcGrid

            readonly property int columns: Math.max(1, Math.floor(width / (300 * Theme.u)))

            x: 24 * Theme.u
            width: parent.width - 2 * x
            height: parent.height
            topMargin: 20 * Theme.u
            bottomMargin: 20 * Theme.u
            cellWidth: Math.floor(width / columns)
            cellHeight: 234 * Theme.u
            focus: true
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 150

            // The first PC takes the focus from the buttons
            property int lastCount: 0
            onCountChanged: {
                if (!lastCount && count) {
                    currentIndex = 0
                    forceFocus()
                }
                else if (lastCount && !count && page.activeFocus) {
                    topBar.focusFirst()
                }
                lastCount = count
            }

            function forceFocus() {
                if (page.activeFocus) {
                    forceActiveFocus()
                }
                else {
                    focus = true
                }
            }

            Keys.onUpPressed: {
                if (currentIndex < columns) {
                    topBar.focusFirst()
                }
                else {
                    moveCurrentIndexUp()
                }
            }

            delegate: Item {
                id: card

                readonly property string name: model.name

                readonly property bool current: GridView.isCurrentItem && pcGrid.activeFocus
                readonly property string status: model.statusUnknown ? qsTr("Checking…") :
                                                 !model.online ? qsTr("Offline") :
                                                 !model.paired ? qsTr("Not paired yet") :
                                                 model.busy ? qsTr("Online, game running") : qsTr("Online")

                // What the row looks like now, for actions that outlive this item
                function pc() {
                    return {
                        name: model.name, online: model.online, paired: model.paired, wakeable: model.wakeable,
                        serverSupported: model.serverSupported, details: model.details, status: status
                    }
                }

                width: pcGrid.cellWidth
                height: pcGrid.cellHeight
                z: current ? 1 : 0

                Keys.onPressed: function(event) {
                    if (Theme.isSelect(event)) {
                        event.accepted = true
                        page.openPc(index, pc())
                    }
                    else if (event.key === Qt.Key_Menu) {
                        event.accepted = true
                        page.openOptions(index, pc())
                    }
                    else if (event.key === Qt.Key_Delete) {
                        event.accepted = true
                        page.confirmDelete(index, model.name)
                    }
                }

                Item {
                    anchors.fill: parent
                    anchors.margins: 12 * Theme.u
                    scale: card.current ? 1.04 : 1

                    Behavior on scale {
                        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                    }

                    Glow {
                        visible: card.current
                        radius: 18
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: 18 * Theme.u
                        color: card.current ? "white" : mouse.containsMouse ? Theme.surfaceStrong : Theme.surface
                    }

                    Glyph {
                        x: 24 * Theme.u
                        y: 24 * Theme.u
                        name: "pc"
                        size: 60
                        tint: card.current ? Theme.ink : Theme.text
                    }

                    Column {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 24 * Theme.u
                        spacing: 5 * Theme.u

                        Words {
                            width: parent.width
                            text: model.name
                            size: 27
                            color: card.current ? Theme.ink : Theme.text
                            elide: Text.ElideRight
                        }

                        Row {
                            spacing: 8 * Theme.u

                            Dot {
                                anchors.verticalCenter: parent.verticalCenter
                                color: model.statusUnknown || !model.online ? Theme.off : model.paired ? Theme.ok : Theme.warn
                            }

                            Words {
                                text: card.status
                                color: card.current ? Theme.inkSoft : Theme.textSoft
                            }
                        }
                    }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton

                        function select() {
                            pcGrid.currentIndex = index
                            pcGrid.forceActiveFocus()
                        }

                        onClicked: function(event) {
                            select()
                            if (event.button === Qt.RightButton) {
                                page.openOptions(index, card.pc())
                            }
                            else {
                                page.openPc(index, card.pc())
                            }
                        }
                        onPressAndHold: {
                            select()
                            page.openOptions(index, card.pc())
                        }
                    }
                }
            }
        }
    }

    Row {
        visible: pcGrid.count
        x: Theme.margin * Theme.u
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 28 * Theme.u
        spacing: 24 * Theme.u

        KeyHint {
            key: "A"
            text: qsTr("Open")
            onClicked: if (pcGrid.currentItem) page.openPc(pcGrid.currentIndex, pcGrid.currentItem.pc())
        }

        KeyHint {
            key: "X"
            text: qsTr("Options")
            onClicked: if (pcGrid.currentItem) page.openOptions(pcGrid.currentIndex, pcGrid.currentItem.pc())
        }

        KeyHint {
            key: "Y"
            text: qsTr("Settings")
            onClicked: window.openSettings()
        }
    }

    ErrorSheet {
        id: errorDialog

        // Using Setup-Guide here instead of Troubleshooting because it's likely that users
        // will arrive here by forgetting to enable GameStream or not forwarding ports.
        helpUrl: "https://github.com/moonlight-stream/moonlight-docs/wiki/Setup-Guide"
    }

    Sheet {
        id: optionsSheet
        startAtTop: true
    }

    PairScene {
        id: pairScene
    }

    Sheet {
        id: deletePcDialog
        property int pcIndex : -1
        property string pcName : ""
        title: qsTr("Delete %1?").arg(pcName)
        message: qsTr("You can add it again later, but you will have to pair it again if it was removed on the PC too.")
        actions: [
            { text: qsTr("Delete"), run: function() { computerModel.deleteComputer(deletePcDialog.pcIndex) } },
            { text: qsTr("Cancel") }
        ]
    }

    Sheet {
        id: testConnectionDialog
        title: qsTr("Test Network")

        function start()
        {
            message = qsTr("Moonlight is testing your network connection to determine if any required ports are blocked.") + "\n\n" + qsTr("This may take a few seconds…")
            busy = true
            open()
        }

        function connectionTestComplete(result, blockedPorts)
        {
            if (result === -1) {
                message = qsTr("The network test could not be performed because none of Moonlight's connection testing servers were reachable from this PC. Check your Internet connection or try again later.")
            }
            else if (result === 0) {
                message = qsTr("This network does not appear to be blocking Moonlight. If you still have trouble connecting, check your PC's firewall settings.") + "\n\n" + qsTr("If you are trying to stream over the Internet, install the Moonlight Internet Hosting Tool on your gaming PC and run the included Internet Streaming Tester to check your gaming PC's Internet connection.")
            }
            else {
                message = qsTr("Your PC's current network connection seems to be blocking Moonlight. Streaming over the Internet may not work while connected to this network.") + "\n\n" + qsTr("The following network ports were blocked:") + "\n" + blockedPorts
            }

            busy = false
        }
    }

    TextSheet {
        id: renamePcDialog
        property int pcIndex : -1
        title: qsTr("Rename PC")
        acceptText: qsTr("Rename")
        onAccepted: function(answer) {
            if (answer !== placeholder) {
                page.selectedPc = answer
                computerModel.renameComputer(pcIndex, answer)
            }
        }
    }

    TextSheet {
        id: addPcDialog
        title: qsTr("Add a PC")
        message: qsTr("Enter the PC's IP address or name. Sunshine or GeForce Experience must be running on it.")
        acceptText: qsTr("Add")
        onAccepted: function(answer) {
            window.notify(qsTr("Connecting to %1…").arg(answer))
            ComputerManager.addNewHostManually(answer)
        }
    }

    Sheet {
        id: showPcDetailsDialog
        title: qsTr("Details")
    }
}
