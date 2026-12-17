import QtQuick 2.15
import QtQuick.Controls 2.15

import StreamingPreferences 1.0
import ComputerManager 1.0
import SystemProperties 1.0

FocusScope {
    id: page
    objectName: qsTr("Settings")

    property int category: 0

    StackView.onDeactivating: {
        // Save the prefs so the Session can observe the changes
        StreamingPreferences.save()
    }

    Component.onDestruction: {
        // Also save preferences on destruction, since we won't get a
        // deactivating callback if the user just closes Moonlight
        StreamingPreferences.save()
    }

    function defaultBitrate()
    {
        return StreamingPreferences.getDefaultBitrate(StreamingPreferences.width, StreamingPreferences.height,
                                                      StreamingPreferences.fps, StreamingPreferences.enableYUV444)
    }

    function updateBitrate()
    {
        if (StreamingPreferences.autoAdjustBitrate) {
            StreamingPreferences.bitrateKbps = defaultBitrate()
        }
    }

    function megabits(kbps)
    {
        return qsTr("%1 Mbps").arg(kbps / 1000.0)
    }

    function setResolution(width, height)
    {
        // Only modify the bitrate if the values actually changed
        if (StreamingPreferences.width !== width || StreamingPreferences.height !== height) {
            StreamingPreferences.width = width
            StreamingPreferences.height = height
            updateBitrate()
        }
    }

    function setFps(fps)
    {
        if (StreamingPreferences.fps !== fps) {
            StreamingPreferences.fps = fps
            updateBitrate()
        }
    }

    // The usual resolutions and those of the attached displays, smallest first
    readonly property var resolutions: {
        var list = [
            { text: qsTr("720p"), width: 1280, height: 720 },
            { text: qsTr("1080p"), width: 1920, height: 1080 },
            { text: qsTr("1440p"), width: 2560, height: 1440 },
            { text: qsTr("4K"), width: 3840, height: 2160 }
        ]

        function add(name, rect) {
            var place = 0
            for (var i = 0; i < list.length; i++) {
                if (rect.width === list[i].width && rect.height === list[i].height) {
                    return
                }
                if (rect.width * rect.height > list[i].width * list[i].height) {
                    place = i + 1
                }
            }
            list.splice(place, 0, {
                text: name + " (" + rect.width + "x" + rect.height + ")", width: rect.width, height: rect.height
            })
        }

        // Refresh display data before using it to build the list
        SystemProperties.refreshDisplays()
        for (var display = 0; SystemProperties.getNativeResolution(display).width !== 0; display++) {
            add(qsTr("Native"), SystemProperties.getNativeResolution(display))
            add(qsTr("Native (Excluding Notch)"), SystemProperties.getSafeAreaResolution(display))
        }

        // Prune resolutions that are over the decoder's maximum
        var most = SystemProperties.maximumResolution.width * SystemProperties.maximumResolution.height
        return list.filter(function(size) { return most <= 0 || size.width * size.height <= most })
    }

    readonly property var frameRates: {
        var list = [30, 60]
        for (var display = 0; SystemProperties.getRefreshRate(display) !== 0; display++) {
            var rate = SystemProperties.getRefreshRate(display)
            if (list.indexOf(rate) < 0) {
                list.push(rate)
            }
        }
        return list.sort(function(a, b) { return a - b })
    }

    function resolutionChoices()
    {
        var found = false
        var choices = resolutions.map(function(size) {
            var current = size.width === StreamingPreferences.width && size.height === StreamingPreferences.height
            found = found || current
            return { text: size.text, checked: current, run: function() { setResolution(size.width, size.height) } }
        })
        choices.push({
            text: qsTr("Custom") + (found ? "" : " (" + StreamingPreferences.width + "x" + StreamingPreferences.height + ")"),
            checked: !found,
            run: function() { customWidth.open() }
        })
        return choices
    }

    function fpsChoices()
    {
        var found = frameRates.indexOf(StreamingPreferences.fps) >= 0
        var choices = frameRates.map(function(fps) {
            return { text: qsTr("%1 FPS").arg(fps), checked: StreamingPreferences.fps === fps, run: function() { setFps(fps) } }
        })
        choices.push({
            text: found ? qsTr("Custom") : qsTr("Custom (%1 FPS)").arg(StreamingPreferences.fps),
            checked: !found,
            run: function() { customFps.open() }
        })
        return choices
    }

    function windowModeChoices()
    {
        var modes = [
            [qsTr("Fullscreen"), StreamingPreferences.WM_FULLSCREEN],
            [qsTr("Borderless windowed"), StreamingPreferences.WM_FULLSCREEN_DESKTOP],
            [qsTr("Windowed"), StreamingPreferences.WM_WINDOWED]
        ]

        // The recommended option for this system comes first
        for (var i = 0; i < modes.length; i++) {
            if (modes[i][1] === StreamingPreferences.recommendedFullScreenMode) {
                var mode = modes.splice(i, 1)[0]
                mode[0] += " " + qsTr("(Recommended)")
                modes.unshift(mode)
                break
            }
        }
        return choicesOf("windowMode", modes)
    }

    function languageChoices()
    {
        return choicesOf("language", [
            [qsTr("Automatic"), StreamingPreferences.LANG_AUTO],
            ["Deutsch", StreamingPreferences.LANG_DE],
            ["English", StreamingPreferences.LANG_EN],
            ["Français", StreamingPreferences.LANG_FR],
            ["简体中文", StreamingPreferences.LANG_ZH_CN], // Simplified Chinese
            ["Norwegian Bokmål", StreamingPreferences.LANG_NB_NO],
            ["русский", StreamingPreferences.LANG_RU], // Russian
            ["Español", StreamingPreferences.LANG_ES],
            ["日本語", StreamingPreferences.LANG_JA], // Japanese
            ["Tiếng Việt", StreamingPreferences.LANG_VI], // Vietnamese
            ["ภาษาไทย", StreamingPreferences.LANG_TH], // Thai
            ["한국어", StreamingPreferences.LANG_KO], // Korean
            ["Magyar", StreamingPreferences.LANG_HU], // Hungarian
            ["Nederlands", StreamingPreferences.LANG_NL],
            ["Svenska", StreamingPreferences.LANG_SV],
            ["Türkçe", StreamingPreferences.LANG_TR],
            ["繁體中文", StreamingPreferences.LANG_ZH_TW], // Traditional Chinese
            ["Português", StreamingPreferences.LANG_PT],
            ["Português do Brasil", StreamingPreferences.LANG_PT_BR],
            ["Ελληνικά", StreamingPreferences.LANG_EL], // Greek
            ["Italiano", StreamingPreferences.LANG_IT],
            ["Język polski", StreamingPreferences.LANG_PL], // Polish
            ["Čeština", StreamingPreferences.LANG_CS], // Czech
            ["Български", StreamingPreferences.LANG_BG], // Bulgarian
            ["தமிழ்", StreamingPreferences.LANG_TA] // Tamil
        ], function(language) {
            // Retranslating is expensive, so only do it if the language actually changed
            if (StreamingPreferences.language !== language) {
                StreamingPreferences.language = language
                if (!StreamingPreferences.retranslate()) {
                    window.notify(qsTr("You must restart Moonlight for this change to take effect"), 5000)
                }
                else {
                    // Force the back operation to pop any AppView pages that exist.
                    // The AppView stops working after retranslate() for some reason.
                    window.clearOnBack = true
                }
            }
        })
    }

    // Options of a preference, from [text, value] pairs. The first one stands for unknown values.
    function choicesOf(preference, pairs, set)
    {
        var current = 0
        pairs.forEach(function(pair, i) {
            if (StreamingPreferences[preference] === pair[1]) {
                current = i
            }
        })
        return pairs.map(function(pair, i) {
            return {
                text: pair[0], checked: i === current,
                run: function() { set ? set(pair[1]) : StreamingPreferences[preference] = pair[1] }
            }
        })
    }

    function checkedText(choices)
    {
        return choices.filter(function(choice) { return choice.checked })[0].text
    }

    // The settings. A row is either
    //   a switch, with the preference it turns on, or get() and set(on)
    //   a choice, with choices()
    //   anything else that opens, with value() and open()
    // and it may have a summary, and enabled().
    readonly property var categories: [
        {
            title: qsTr("Video"),
            rows: [
                {
                    title: qsTr("Resolution"),
                    summary: qsTr("Setting values too high for your PC or network connection may cause lag, stuttering, or errors."),
                    choices: resolutionChoices
                },
                {
                    title: qsTr("Frame rate"),
                    choices: fpsChoices
                },
                {
                    title: qsTr("Video bitrate"),
                    summary: qsTr("Lower the bitrate on slower connections. Raise the bitrate to increase image quality."),
                    value: function() { return megabits(StreamingPreferences.bitrateKbps) },
                    open: function() { bitrateSheet.open() }
                },
                SystemProperties.hasDesktopEnvironment && {
                    title: qsTr("Display mode"),
                    summary: qsTr("Fullscreen generally provides the best performance, but borderless windowed may work better with features like macOS Spaces, Alt+Tab, screenshot tools, on-screen overlays, etc."),
                    enabled: function() { return !SystemProperties.rendererAlwaysFullScreen },
                    choices: windowModeChoices
                },
                {
                    title: qsTr("V-Sync"),
                    summary: qsTr("Disabling V-Sync allows sub-frame rendering latency, but it can display visible tearing"),
                    get: function() { return StreamingPreferences.enableVsync },
                    set: function(on) {
                        StreamingPreferences.enableVsync = on
                        if (!on) {
                            StreamingPreferences.framePacing = false
                        }
                    }
                },
                {
                    title: qsTr("Frame pacing"),
                    summary: qsTr("Frame pacing reduces micro-stutter by delaying frames that come in too early"),
                    enabled: function() { return StreamingPreferences.enableVsync },
                    preference: "framePacing"
                },
                {
                    title: qsTr("Enable HDR"),
                    summary: SystemProperties.supportsHdr ?
                                 qsTr("The stream will be HDR-capable, but some games may require an HDR monitor on your host PC to enable HDR mode.") :
                                 qsTr("HDR streaming is not supported on this PC."),
                    enabled: function() { return SystemProperties.supportsHdr },
                    preference: "enableHdr"
                }
            ]
        },
        {
            title: qsTr("Audio"),
            rows: [
                {
                    title: qsTr("Audio configuration"),
                    choices: function() {
                        return choicesOf("audioConfig", [
                            [qsTr("Stereo"), StreamingPreferences.AC_STEREO],
                            [qsTr("5.1 surround sound"), StreamingPreferences.AC_51_SURROUND],
                            [qsTr("7.1 surround sound"), StreamingPreferences.AC_71_SURROUND]
                        ])
                    }
                },
                {
                    title: qsTr("Mute host PC speakers while streaming"),
                    summary: qsTr("You must restart any game currently in progress for this setting to take effect"),
                    get: function() { return !StreamingPreferences.playAudioOnHost },
                    set: function(on) { StreamingPreferences.playAudioOnHost = !on }
                },
                SystemProperties.hasDesktopEnvironment && {
                    title: qsTr("Mute audio stream when Moonlight is not the active window"),
                    summary: qsTr("Mutes Moonlight's audio when you Alt+Tab out of the stream or click on a different window."),
                    preference: "muteOnFocusLoss"
                }
            ]
        },
        {
            title: qsTr("Gamepad"),
            rows: [
                {
                    title: qsTr("Swap A/B and X/Y gamepad buttons"),
                    summary: qsTr("This switches gamepads into a Nintendo-style button layout"),
                    preference: "swapFaceButtons"
                },
                {
                    title: qsTr("Enable mouse control with gamepads by holding the 'Start' button"),
                    preference: "gamepadMouse"
                },
                {
                    title: qsTr("Force gamepad #1 always connected"),
                    summary: qsTr("Forces a single gamepad to always stay connected to the host, even if no gamepads are actually connected to this PC.") + " " +
                             qsTr("Only enable this option when streaming a game that doesn't support gamepads being connected after startup."),
                    get: function() { return !StreamingPreferences.multiController },
                    set: function(on) { StreamingPreferences.multiController = !on }
                },
                SystemProperties.hasDesktopEnvironment && {
                    title: qsTr("Process gamepad input when Moonlight is in the background"),
                    summary: qsTr("Allows Moonlight to capture gamepad inputs even if it's not the current window in focus"),
                    preference: "backgroundGamepad"
                }
            ]
        },
        {
            title: qsTr("Mouse and touch"),
            rows: [
                {
                    title: qsTr("Use touchscreen as a virtual trackpad"),
                    summary: qsTr("When checked, the touchscreen acts like a trackpad. When unchecked, the touchscreen will directly control the mouse pointer."),
                    get: function() { return !StreamingPreferences.absoluteTouchMode },
                    set: function(on) { StreamingPreferences.absoluteTouchMode = !on }
                },
                {
                    title: qsTr("Optimize mouse for remote desktop instead of games"),
                    summary: qsTr("This enables seamless mouse control without capturing the client's mouse cursor. It is ideal for remote desktop usage but will not work in most games.") + " " +
                             qsTr("You can toggle this while streaming using Ctrl+Alt+Shift+M."),
                    preference: "absoluteMouseMode"
                },
                {
                    title: qsTr("Swap left and right mouse buttons"),
                    preference: "swapMouseButtons"
                },
                {
                    title: qsTr("Reverse mouse scrolling direction"),
                    preference: "reverseScrollDirection"
                },
                SystemProperties.hasDesktopEnvironment && {
                    title: qsTr("Capture system keyboard shortcuts"),
                    summary: qsTr("This enables the capture of system-wide keyboard shortcuts like Alt+Tab that would normally be handled by the client OS while streaming."),
                    choices: function() {
                        return choicesOf("captureSysKeysMode", [
                            [qsTr("Off"), StreamingPreferences.CSK_OFF],
                            [qsTr("in fullscreen"), StreamingPreferences.CSK_FULLSCREEN],
                            [qsTr("always"), StreamingPreferences.CSK_ALWAYS]
                        ])
                    }
                }
            ]
        },
        {
            title: qsTr("Host PC"),
            rows: [
                {
                    title: qsTr("Optimize game settings for streaming"),
                    preference: "gameOptimizations"
                },
                {
                    title: qsTr("Quit app on host PC after ending stream"),
                    summary: qsTr("This will close the app or game you are streaming when you end your stream. You will lose any unsaved progress!"),
                    preference: "quitAppAfter"
                }
            ]
        },
        {
            title: qsTr("Interface"),
            rows: [
                {
                    title: qsTr("Language"),
                    choices: languageChoices
                },
                SystemProperties.hasDesktopEnvironment && {
                    title: qsTr("GUI display mode"),
                    choices: function() {
                        return choicesOf("uiDisplayMode", [
                            [qsTr("Windowed"), StreamingPreferences.UI_WINDOWED],
                            [qsTr("Maximized"), StreamingPreferences.UI_MAXIMIZED],
                            [qsTr("Fullscreen"), StreamingPreferences.UI_FULLSCREEN]
                        ])
                    }
                },
                {
                    title: qsTr("Show connection quality warnings"),
                    preference: "connectionWarnings"
                },
                {
                    title: qsTr("Show configuration warnings"),
                    preference: "configurationWarnings"
                },
                {
                    title: qsTr("Keep the display awake while streaming"),
                    summary: qsTr("Prevents the screensaver from starting or the display from going to sleep while streaming."),
                    preference: "keepAwake"
                },
                SystemProperties.hasDiscordIntegration && {
                    title: qsTr("Discord Rich Presence integration"),
                    summary: qsTr("Updates your Discord status to display the name of the game you're streaming."),
                    preference: "richPresence"
                }
            ]
        },
        {
            title: qsTr("Advanced"),
            rows: [
                {
                    title: qsTr("Show performance stats while streaming"),
                    summary: qsTr("You can toggle it at any time while streaming using Ctrl+Alt+Shift+S or Select+L1+R1+X."),
                    preference: "showPerformanceOverlay"
                },
                {
                    title: qsTr("Video codec"),
                    choices: function() {
                        return choicesOf("videoCodecConfig", [
                            [qsTr("Automatic (Recommended)"), StreamingPreferences.VCC_AUTO],
                            [qsTr("H.264"), StreamingPreferences.VCC_FORCE_H264],
                            [qsTr("HEVC (H.265)"), StreamingPreferences.VCC_FORCE_HEVC],
                            [qsTr("AV1"), StreamingPreferences.VCC_FORCE_AV1]
                        ])
                    }
                },
                {
                    title: qsTr("Video decoder"),
                    choices: function() {
                        return choicesOf("videoDecoderSelection", [
                            [qsTr("Automatic (Recommended)"), StreamingPreferences.VDS_AUTO],
                            [qsTr("Force software decoding"), StreamingPreferences.VDS_FORCE_SOFTWARE],
                            [qsTr("Force hardware decoding"), StreamingPreferences.VDS_FORCE_HARDWARE]
                        ])
                    }
                },
                SystemProperties.isDarwin && {
                    title: qsTr("Renderer"),
                    choices: function() {
                        return choicesOf("rendererSelection", [
                            [qsTr("Automatic (Recommended)"), StreamingPreferences.RS_AUTO],
                            ["Vulkan", StreamingPreferences.RS_VULKAN],
                            ["Metal", StreamingPreferences.RS_METAL],
                            ["AVSampleBufferDisplayLayer", StreamingPreferences.RS_AVSBDL]
                        ])
                    }
                },
                {
                    title: qsTr("Enable YUV 4:4:4"),
                    summary: qsTr("Good for streaming desktop and text-heavy games, but not recommended for fast-paced games."),
                    get: function() { return StreamingPreferences.enableYUV444 },
                    set: function(on) {
                        StreamingPreferences.enableYUV444 = on
                        updateBitrate()
                    }
                },
                {
                    title: qsTr("Unlock bitrate limit (Experimental)"),
                    summary: qsTr("This unlocks extremely high video bitrates for use with Sunshine hosts. It should only be used when streaming over an Ethernet LAN connection."),
                    get: function() { return StreamingPreferences.unlockBitrate },
                    set: function(on) {
                        StreamingPreferences.unlockBitrate = on
                        StreamingPreferences.bitrateKbps = Math.min(StreamingPreferences.bitrateKbps, bitrateSheet.most)
                    }
                },
                {
                    title: qsTr("Automatically find PCs on the local network (Recommended)"),
                    get: function() { return StreamingPreferences.enableMdns },
                    set: function(on) {
                        StreamingPreferences.enableMdns = on

                        // Restart polling so the mDNS change takes effect
                        if (window.pollingActive) {
                            ComputerManager.stopPollingAsync()
                            ComputerManager.startPolling()
                        }
                    }
                },
                {
                    title: qsTr("Automatically detect blocked connections (Recommended)"),
                    preference: "detectNetworkBlocking"
                }
            ]
        }
    ]

    function isOn(setting)
    {
        return setting.get ? setting.get() : StreamingPreferences[setting.preference]
    }

    function activate(setting)
    {
        if (setting.enabled && !setting.enabled()) {
            return
        }
        if (setting.choices) {
            choiceSheet.title = setting.title
            choiceSheet.actions = setting.choices()
            choiceSheet.open()
        }
        else if (setting.open) {
            setting.open()
        }
        else if (setting.set) {
            setting.set(!isOn(setting))
        }
        else {
            StreamingPreferences[setting.preference] = !isOn(setting)
        }
    }

    Glyph {
        x: 28 * Theme.u
        y: 33 * Theme.u
        name: "back"
        size: 24
        opacity: backMouse.containsMouse ? 1 : 0.7

        MouseArea {
            id: backMouse
            anchors.fill: parent
            anchors.margins: -14 * Theme.u
            hoverEnabled: true
            onClicked: window.goBack()
        }
    }

    Words {
        x: 64 * Theme.u
        y: 27 * Theme.u
        text: qsTr("Settings")
        size: 28
        font.weight: Font.Light
    }

    ListView {
        id: categoryList
        x: Theme.margin * Theme.u
        y: 86 * Theme.u
        width: 215 * Theme.u
        height: Math.min(contentHeight, parent.height - y - 60 * Theme.u)
        spacing: 6 * Theme.u
        focus: true
        interactive: contentHeight > height
        keyNavigationEnabled: true
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0

        // Only the number, so that changing the language keeps the place
        model: page.categories.length

        onCurrentIndexChanged: page.category = currentIndex

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Right || Theme.isSelect(event)) {
                event.accepted = true
                settingList.forceActiveFocus()
            }
        }

        delegate: Rectangle {
            id: categoryRow

            readonly property bool chosen: index === page.category
            readonly property bool current: chosen && categoryList.activeFocus

            width: categoryList.width
            height: 42 * Theme.u
            radius: height / 2
            color: current ? "white" : chosen ? Theme.surfaceStrong : categoryMouse.containsMouse ? Theme.surface : "transparent"

            Words {
                x: 16 * Theme.u
                width: parent.width - 2 * x
                anchors.verticalCenter: parent.verticalCenter
                text: page.categories[index].title
                size: 17
                color: categoryRow.current ? Theme.ink : categoryRow.chosen ? Theme.text : Theme.textSoft
                elide: Text.ElideRight
            }

            MouseArea {
                id: categoryMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    categoryList.currentIndex = index
                    categoryList.forceActiveFocus()
                }
            }
        }
    }

    Words {
        x: 52 * Theme.u
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 26 * Theme.u
        text: qsTr("Version %1").arg(SystemProperties.versionString)
        size: 14
        color: Theme.off
    }

    ListView {
        id: settingList

        readonly property var settings: page.categories[page.category].rows.filter(Boolean)

        anchors.left: categoryList.right
        anchors.leftMargin: 28 * Theme.u
        anchors.right: parent.right
        anchors.rightMargin: Theme.margin * Theme.u
        height: parent.height
        topMargin: 28 * Theme.u
        bottomMargin: 28 * Theme.u
        spacing: 6 * Theme.u
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 120
        highlightMoveVelocity: -1
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: 60 * Theme.u
        preferredHighlightEnd: height - 60 * Theme.u

        // Only the number, so that changing the language keeps the place
        model: settings.length

        Connections {
            target: page
            function onCategoryChanged() {
                settingList.currentIndex = 0
                settingList.contentY = -settingList.topMargin
            }
        }

        Keys.onLeftPressed: categoryList.forceActiveFocus()
        Keys.onPressed: function(event) {
            if (Theme.isSelect(event) && currentItem) {
                event.accepted = true
                page.activate(settings[currentIndex])
            }
        }

        delegate: Rectangle {
            id: settingRow

            readonly property var setting: settingList.settings[index] || ({ title: "", value: function() { return "" } })
            readonly property bool current: ListView.isCurrentItem && settingList.activeFocus
            readonly property bool isSwitch: !setting.choices && !setting.open && !setting.value
            readonly property bool on: isSwitch && page.isOn(setting)

            width: settingList.width
            height: Math.max(58 * Theme.u, words.height + 24 * Theme.u)
            radius: 14 * Theme.u
            color: current ? "white" : settingMouse.containsMouse ? Theme.rowHover : Theme.row

            Item {
                anchors.fill: parent
                opacity: settingRow.setting.enabled && !settingRow.setting.enabled() ? 0.45 : 1

                Column {
                    id: words
                    anchors.left: parent.left
                    anchors.right: settingRow.isSwitch ? knob.left : valueText.left
                    anchors.leftMargin: 18 * Theme.u
                    anchors.rightMargin: 18 * Theme.u
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4 * Theme.u

                    Words {
                        width: parent.width
                        text: settingRow.setting.title
                        size: 17
                        color: settingRow.current ? Theme.ink : Theme.text
                        wrapMode: Text.Wrap
                    }

                    Words {
                        visible: text
                        width: parent.width
                        text: settingRow.setting.summary || ""
                        size: 14
                        lineHeight: 1.15
                        color: settingRow.current ? Theme.inkSoft : Theme.textSoft
                        wrapMode: Text.Wrap
                    }
                }

                Words {
                    id: valueText
                    visible: !settingRow.isSwitch
                    anchors.right: parent.right
                    anchors.rightMargin: 18 * Theme.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 230 * Theme.u)
                    text: settingRow.isSwitch ? "" :
                          settingRow.setting.choices ? page.checkedText(settingRow.setting.choices()) : settingRow.setting.value()
                    size: 17
                    font.weight: Font.Medium
                    color: settingRow.current ? Theme.ink : Theme.text
                    elide: Text.ElideRight
                }

                Rectangle {
                    id: knob
                    visible: settingRow.isSwitch
                    anchors.right: parent.right
                    anchors.rightMargin: 18 * Theme.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44 * Theme.u
                    height: 26 * Theme.u
                    radius: height / 2
                    color: !settingRow.on ? "#5A5F6C" : settingRow.current ? "#1F9D55" : Theme.ok

                    Rectangle {
                        x: (settingRow.on ? 21 : 3) * Theme.u
                        anchors.verticalCenter: parent.verticalCenter
                        width: 20 * Theme.u
                        height: width
                        radius: width / 2
                        color: settingRow.on && !settingRow.current ? Theme.ink : "white"

                        Behavior on x { NumberAnimation { duration: 120 } }
                    }
                }
            }

            MouseArea {
                id: settingMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    settingList.currentIndex = index
                    settingList.forceActiveFocus()
                    page.activate(settingRow.setting)
                }
            }
        }
    }

    Sheet {
        id: choiceSheet
    }

    Sheet {
        id: bitrateSheet

        readonly property int most: StreamingPreferences.unlockBitrate ? 500000 : 150000

        title: qsTr("Video bitrate")
        message: qsTr("Lower the bitrate on slower connections. Raise the bitrate to increase image quality.")
        onOpened: slider.forceActiveFocus()
        actions: [
            {
                text: qsTr("Use Default (%1 Mbps)").arg(page.defaultBitrate() / 1000.0),
                run: function() {
                    StreamingPreferences.bitrateKbps = page.defaultBitrate()
                    StreamingPreferences.autoAdjustBitrate = true
                }
            },
            { text: qsTr("Done") }
        ]

        Item {
            id: slider

            readonly property real part: (StreamingPreferences.bitrateKbps - 500) / (bitrateSheet.most - 500)

            function set(kbps) {
                StreamingPreferences.bitrateKbps = Math.max(500, Math.min(bitrateSheet.most, Math.round(kbps / 500) * 500))
                StreamingPreferences.autoAdjustBitrate = false
            }

            // Bigger steps for bigger values, since a gamepad's D-pad does not repeat
            function step(by) {
                var now = StreamingPreferences.bitrateKbps
                var size = now + by < 10000 ? 500 : now + by < 40000 ? 1000 : now + by < 150000 ? 5000 : 10000
                set(by > 0 ? (Math.floor(now / size) + 1) * size : (Math.ceil(now / size) - 1) * size)
            }

            width: parent.width
            height: 84 * Theme.u

            Keys.onLeftPressed: step(-1)
            Keys.onRightPressed: step(1)
            Keys.onReturnPressed: bitrateSheet.close()
            Keys.onEnterPressed: bitrateSheet.close()
            Keys.onDownPressed: bitrateSheet.focusRows()

            Words {
                anchors.horizontalCenter: parent.horizontalCenter
                text: page.megabits(StreamingPreferences.bitrateKbps)
                size: 30
                font.weight: Font.Light
            }

            Rectangle {
                id: track
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 12 * Theme.u
                anchors.rightMargin: 12 * Theme.u
                y: 60 * Theme.u
                height: 6 * Theme.u
                radius: height / 2
                color: Theme.surfaceStrong

                Rectangle {
                    width: parent.width * slider.part
                    height: parent.height
                    radius: height / 2
                    color: "white"
                }

                Rectangle {
                    x: parent.width * slider.part - width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: (slider.activeFocus ? 26 : 20) * Theme.u
                    height: width
                    radius: width / 2
                    color: "white"
                    border.width: slider.activeFocus ? 5 * Theme.u : 0
                    border.color: Theme.off
                }
            }

            MouseArea {
                anchors.fill: parent
                anchors.topMargin: 40 * Theme.u
                preventStealing: true

                function move(x) {
                    slider.forceActiveFocus()
                    slider.set(500 + Math.max(0, Math.min(1, (x - track.x) / track.width)) * (bitrateSheet.most - 500))
                }

                onPressed: function(mouse) { move(mouse.x) }
                onPositionChanged: function(mouse) { move(mouse.x) }
            }
        }
    }

    TextSheet {
        id: customWidth

        readonly property int number: parseInt(text || placeholder)

        title: qsTr("Custom resolution: width")
        message: qsTr("Resolutions that are not supported by your client or host PC may cause streaming errors.")
        placeholder: StreamingPreferences.width
        numeric: true
        maximumLength: 5
        valid: number >= 256 && number <= 8192
        acceptText: qsTr("Next")
        onAccepted: function(answer) {
            customHeight.chosenWidth = parseInt(answer)
            customHeight.open()
        }
    }

    TextSheet {
        id: customHeight

        property int chosenWidth
        readonly property int number: parseInt(text || placeholder)

        title: qsTr("Custom resolution: height")
        message: qsTr("The width is %1.").arg(chosenWidth)
        placeholder: StreamingPreferences.height
        numeric: true
        maximumLength: 5
        valid: number >= 256 && number <= 8192
        onAccepted: function(answer) { page.setResolution(chosenWidth, parseInt(answer)) }
    }

    TextSheet {
        id: customFps

        readonly property int number: parseInt(text || placeholder)

        title: qsTr("Enter a custom frame rate:")
        placeholder: StreamingPreferences.fps
        numeric: true
        maximumLength: 4
        valid: number >= 10 && number <= 9999
        onAccepted: function(answer) { page.setFps(parseInt(answer)) }
    }
}
