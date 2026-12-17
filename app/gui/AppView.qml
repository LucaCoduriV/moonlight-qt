import QtQuick 2.15
import QtQuick.Controls 2.15

import AppModel 1.0
import LibraryModel 1.0
import ComputerManager 1.0

// A PC's games: a row with the selected one in front, and all of them in a grid below
FocusScope {
    id: page

    property int computerIndex
    property bool showHiddenGames
    property bool showGames
    property bool showAll: false

    readonly property Item selected: showAll ? grid.currentItem : row.currentItem
    readonly property string lightArt: selected ? selected.art : ""

    // The selection stays on a game while the games around it are sorted again
    property int selectedApp: 0
    property bool sorting: false

    function select(index)
    {
        if (!sorting && library.ready && index >= 0) {
            selectedApp = library.game(index).appid || 0
        }
    }

    function restoreSelection()
    {
        sorting = false
        var index = library.rowOfApp(selectedApp)
        if (index < 0) {
            index = Math.min(Math.max(row.currentIndex, 0), row.count - 1)
        }
        row.jumpTo(index)
        grid.currentIndex = index
        select(index)
    }

    function setShowAll(all)
    {
        if (showAll !== all && row.count) {
            (all ? grid : row).highlightMoveDuration = 0
            if (all) {
                grid.currentIndex = row.currentIndex
                grid.positionViewAtIndex(grid.currentIndex, GridView.Contain)
            }
            else {
                row.jumpTo(grid.currentIndex)
            }
            showAll = all
            grid.highlightMoveDuration = 200
            row.highlightMoveDuration = 240
        }
        (showAll ? grid : row).forceActiveFocus()
    }

    function computerLost()
    {
        // Go back to the PC view on PC loss
        window.notify(qsTr("%1 is no longer available").arg(objectName))
        stackView.pop()
    }

    AppModel {
        id: appModel
    }

    LibraryModel {
        id: library

        property bool ready: false

        onLayoutAboutToBeChanged: page.sorting = true
        onRowsAboutToBeInserted: page.sorting = true
        onRowsAboutToBeRemoved: page.sorting = true
        onLayoutChanged: Qt.callLater(page.restoreSelection)
        onRowsInserted: Qt.callLater(page.restoreSelection)
        onRowsRemoved: Qt.callLater(page.restoreSelection)
    }

    Component.onCompleted: {
        appModel.initialize(ComputerManager, computerIndex, showHiddenGames)
        library.open(appModel)
        library.ready = true
        row.jumpTo(0)
        select(0)
    }

    StackView.onActivated: {
        appModel.computerLost.connect(computerLost)

        if (!showGames && !showHiddenGames) {
            // Check if there's a direct launch app
            var directLaunchAppIndex = appModel.getDirectLaunchAppIndex();
            if (directLaunchAppIndex >= 0) {
                // Start the direct launch app if nothing else is running
                row.jumpTo(library.rowOfSource(directLaunchAppIndex))
                launchOrResume(row.currentIndex, false)

                // Set showGames so we will not loop when the stream ends
                showGames = true
            }
        }
    }

    StackView.onDeactivating: {
        appModel.computerLost.disconnect(computerLost)
    }

    function launchOrResume(index, quitExistingApp)
    {
        var game = library.game(index)
        if (game.appid === undefined) {
            return
        }

        var runningId = appModel.getRunningAppId()
        if (runningId !== 0 && runningId !== game.appid) {
            if (quitExistingApp) {
                quitAppDialog.appName = appModel.getRunningAppName()
                quitAppDialog.nextAppName = game.name
                quitAppDialog.nextAppId = game.appid
                quitAppDialog.open()
            }

            return
        }

        var component = Qt.createComponent("StreamSegue.qml")
        var segue = component.createObject(stackView, {
                                               "appName": game.name,
                                               "session": appModel.createSessionForApp(library.sourceRow(index)),
                                               "isResume": runningId === game.appid,
                                               "lightArt": "" + game.boxart
                                           })
        stackView.push(segue)
        library.played(game.appid)
    }

    function confirmQuit()
    {
        quitAppDialog.appName = appModel.getRunningAppName()
        quitAppDialog.nextAppId = 0
        quitAppDialog.open()
    }

    function openOptions(index)
    {
        var game = library.game(index)
        if (game.appid === undefined) {
            return
        }

        function change(apply) {
            return function() {
                var now = library.rowOfApp(game.appid)
                if (now >= 0) {
                    apply(library.sourceRow(now))
                }
            }
        }

        var actions = [{
            text: game.running ? qsTr("Resume") : qsTr("Play"),
            run: function() { launchOrResume(library.rowOfApp(game.appid), true) }
        }]
        if (game.running) {
            actions.push({ text: qsTr("Quit Game"), run: confirmQuit })
        }
        if (!game.hidden) {
            actions.push({
                text: game.directLaunch ? qsTr("Stop starting it automatically") : qsTr("Start it automatically"),
                detail: qsTr("Launch this app immediately when the host is selected, bypassing the app selection grid."),
                run: change(function(source) { appModel.setAppDirectLaunch(source, !game.directLaunch) })
            })
        }
        if (game.hidden || (!game.running && !game.directLaunch)) {
            actions.push({
                text: game.hidden ? qsTr("Show this game again") : qsTr("Hide Game"),
                detail: game.hidden ? "" : qsTr("To see hidden games, open the PC's options and choose %1.").arg(qsTr("View All Apps")),
                run: change(function(source) { appModel.setAppHidden(source, !game.hidden) })
            })
        }
        actions.push({ text: qsTr("Close") })

        optionsSheet.title = game.name
        optionsSheet.actions = actions
        optionsSheet.open()
    }

    // The row

    Item {
        id: rowPage
        anchors.fill: parent
        visible: opacity > 0
        opacity: page.showAll ? 0 : 1
        y: page.showAll ? -40 * Theme.u : 0

        Behavior on opacity { NumberAnimation { duration: 160 } }

        Words {
            visible: row.count
            x: Theme.margin * Theme.u
            y: 92 * Theme.u
            width: parent.width - 2 * x
            text: row.currentItem ? row.currentItem.name : ""
            size: 44
            font.weight: Font.Light
            elide: Text.ElideRight
        }

        Row {
            visible: row.count
            x: Theme.margin * Theme.u
            y: 164 * Theme.u
            spacing: 24 * Theme.u

            KeyHint {
                key: "A"
                text: row.currentItem && row.currentItem.running ? qsTr("Resume") : qsTr("Play")
                onClicked: page.launchOrResume(row.currentIndex, true)
            }

            KeyHint {
                key: "X"
                text: qsTr("Options")
                onClicked: page.openOptions(row.currentIndex)
            }

            KeyHint {
                icon: "down"
                text: qsTr("All games")
                onClicked: page.setShowAll(true)
            }
        }

        ListView {
            id: row

            readonly property real step: 180 * Theme.u
            readonly property real edge: Theme.margin * Theme.u

            function jumpTo(index) {
                highlightMoveDuration = 0
                currentIndex = index
                positionViewAtIndex(index, ListView.SnapPosition)
                highlightMoveDuration = 240
            }

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 36 * Theme.u
            height: 320 * Theme.u
            focus: true
            orientation: ListView.Horizontal
            snapMode: ListView.SnapToItem
            highlightRangeMode: ListView.StrictlyEnforceRange
            preferredHighlightBegin: edge
            preferredHighlightEnd: edge + step
            highlightMoveDuration: 240
            highlightMoveVelocity: -1
            cacheBuffer: 2 * step
            model: library

            onCurrentIndexChanged: if (!page.showAll) page.select(currentIndex)

            Keys.onUpPressed: topBar.focusFirst()
            Keys.onDownPressed: page.setShowAll(true)
            Keys.onPressed: function(event) {
                if (Theme.isSelect(event)) {
                    event.accepted = true
                    page.launchOrResume(currentIndex, true)
                }
                else if (event.key === Qt.Key_Menu) {
                    event.accepted = true
                    page.openOptions(currentIndex)
                }
                else if (event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                    event.accepted = true
                    currentIndex = event.key === Qt.Key_Home ? 0 : count - 1
                }
            }

            WheelHandler {
                property real turned: 0

                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                orientation: Qt.Vertical
                onWheel: function(event) {
                    turned += event.angleDelta.y
                    if (Math.abs(turned) >= 120) {
                        if (turned < 0) {
                            row.incrementCurrentIndex()
                        }
                        else {
                            row.decrementCurrentIndex()
                        }
                        turned = 0
                    }
                }
            }

            delegate: Item {
                id: place

                readonly property string name: model.name
                readonly property string art: model.boxart
                readonly property bool running: model.running

                // How many covers away from the front: the one there is bigger and moves the next ones over
                readonly property real away: (x - row.contentX - row.edge) / row.step

                width: row.step
                height: row.height
                opacity: !model.hidden ? 1 : ListView.isCurrentItem ? 0.7 : 0.4

                Cover {
                    x: 60 * Theme.u * Math.max(0, Math.min(1, place.away))
                    anchors.bottom: parent.bottom
                    width: 164 * Theme.u
                    height: width * 4 / 3
                    scale: 1 + 0.317 * Math.max(0, 1 - Math.abs(place.away))
                    transformOrigin: Item.BottomLeft
                    name: model.name
                    art: model.boxart
                    running: model.running
                    appCollectorGame: model.appCollectorGame
                    selected: place.ListView.isCurrentItem && row.activeFocus
                    shade: 0.24 * Math.min(1, Math.abs(place.away))

                    onClicked: {
                        row.forceActiveFocus()
                        if (place.ListView.isCurrentItem) {
                            page.launchOrResume(index, true)
                        }
                        else {
                            row.currentIndex = index
                        }
                    }
                    onOptionsRequested: {
                        row.forceActiveFocus()
                        row.currentIndex = index
                        page.openOptions(index)
                    }
                }
            }
        }
    }

    // All games

    GridView {
        id: grid

        readonly property int columns: Math.max(2, Math.floor((page.width - 41 * Theme.u) / (183 * Theme.u)))

        visible: opacity > 0
        enabled: page.showAll
        opacity: page.showAll ? 1 : 0
        x: Theme.margin * Theme.u
        width: columns * cellWidth + 1
        height: parent.height
        topMargin: 96 * Theme.u
        bottomMargin: 12 * Theme.u

        // The last cover ends at the margin, so its cell reaches beyond it
        cellWidth: (page.width - 2 * x - 153 * Theme.u) / (columns - 1)
        cellHeight: 236 * Theme.u
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 200
        highlightRangeMode: GridView.ApplyRange
        preferredHighlightBegin: 96 * Theme.u
        preferredHighlightEnd: height - 12 * Theme.u
        model: library

        Behavior on opacity { NumberAnimation { duration: 160 } }

        onCurrentIndexChanged: if (page.showAll) page.select(currentIndex)

        Keys.onPressed: function(event) {
            event.accepted = true
            if (Theme.isSelect(event)) {
                page.launchOrResume(currentIndex, true)
            }
            else if (event.key === Qt.Key_Menu) {
                page.openOptions(currentIndex)
            }
            else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back) {
                page.setShowAll(false)
            }
            else if (event.key === Qt.Key_Left) {
                currentIndex = Math.max(0, currentIndex - 1)
            }
            else if (event.key === Qt.Key_Right) {
                currentIndex = Math.min(count - 1, currentIndex + 1)
            }
            else if (event.key === Qt.Key_Up) {
                if (currentIndex < columns) {
                    page.setShowAll(false)
                }
                else {
                    currentIndex -= columns
                }
            }
            else if (event.key === Qt.Key_Down) {
                // The last row may be shorter
                if (Math.floor(currentIndex / columns) < Math.floor((count - 1) / columns)) {
                    currentIndex = Math.min(count - 1, currentIndex + columns)
                }
            }
            else {
                event.accepted = false
            }
        }

        delegate: Item {
            id: cell

            readonly property string art: model.boxart

            width: grid.cellWidth
            height: grid.cellHeight
            z: GridView.isCurrentItem ? 1 : 0
            opacity: !model.hidden ? 1 : GridView.isCurrentItem ? 0.7 : 0.4

            Cover {
                width: 153 * Theme.u
                height: width * 4 / 3
                scale: selected ? 1.06 : 1
                name: model.name
                art: model.boxart
                running: model.running
                appCollectorGame: model.appCollectorGame
                selected: cell.GridView.isCurrentItem && grid.activeFocus

                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                onClicked: {
                    grid.currentIndex = index
                    grid.forceActiveFocus()
                    page.launchOrResume(index, true)
                }
                onOptionsRequested: {
                    grid.currentIndex = index
                    grid.forceActiveFocus()
                    page.openOptions(index)
                }
            }
        }
    }

    TopBar {
        id: topBar
        canGoBack: true
        onBack: page.showAll ? page.setShowAll(false) : window.goBack()

        // Scrolls away with the grid
        y: page.showAll ? Math.min(0, -96 * Theme.u - grid.contentY + grid.originY) : 0

        heading: [
            Dot {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.ok
            },
            Words {
                width: Math.min(implicitWidth, parent.width - 30 * Theme.u)
                text: page.objectName
                size: 18
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
        ]

        Keys.onDownPressed: page.setShowAll(page.showAll)

        Pill {
            icon: "settings"
            text: qsTr("Settings")
            onClicked: window.openSettings()
        }
    }

    // No games. The list of a new PC takes a moment to arrive.

    Timer {
        id: loading
        interval: 4000
        running: true
    }

    Scene {
        anchors.fill: parent
        visible: !row.count
        busy: visible && loading.running
        text: loading.running ? qsTr("Loading games") : qsTr("No games here yet")
        hint: loading.running ? "" : qsTr("Add games in Sunshine on %1 and they will show up here.").arg(page.objectName)
    }

    Sheet {
        id: optionsSheet
        startAtTop: true
    }

    Sheet {
        id: quitAppDialog
        property string appName : ""
        property string nextAppName: ""
        property int nextAppId: 0

        title: qsTr("Quit the running game?")
        message: qsTr("Are you sure you want to quit %1? Any unsaved progress will be lost.").arg(appName)
        actions: [
            { text: nextAppId ? qsTr("Quit and play %1").arg(nextAppName) : qsTr("Quit"), run: quitApp },
            { text: qsTr("Cancel") }
        ]

        function quitApp() {
            var component = Qt.createComponent("QuitSegue.qml")
            var params = {"appName": appName, "quitRunningAppFn": function() { appModel.quitRunningApp() }, "lightArt": page.lightArt}
            var next = nextAppId ? library.rowOfApp(nextAppId) : -1
            if (next >= 0) {
                // Store the session and app name if we're going to stream after
                // successfully quitting the old app.
                params.nextAppName = nextAppName
                params.nextSession = appModel.createSessionForApp(library.sourceRow(next))
                library.played(nextAppId)
            }
            else {
                params.nextAppName = ""
                params.nextSession = null
            }

            stackView.push(component.createObject(stackView, params))
        }
    }
}
