pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import "../../../"
import "../../../functions"
import "../../../services"
import "control"

Item {
    id: root

    property string currentSubPage: "" // "", "audio", "wifi", "bluetooth"
    property string wifiPasswordPromptSSID: ""

    property string pendingPowerAction: "" // "", "poweroff", "reboot", "suspend", "exit"
    property string pendingPowerTitle: ""
    property string pendingPowerDesc: ""
    property var pendingPowerCmd: []
    property string pendingPowerIcon: ""
    property color pendingPowerColor: Theme.colError

    property string userName: Quickshell.env("USER") || "User"
    property string hostName: ""
    property string uptimeText: "0m"

    function refreshUptime() {
        uptimeProc.running = false
        uptimeProc.running = true
    }

    Process {
        id: userInfoProc
        command: ["sh", "-c", "NAME=$(getent passwd \"$USER\" 2>/dev/null | cut -d: -f5 | cut -d, -f1); [ -n \"$NAME\" ] && echo \"$NAME\" || whoami; cat /etc/hostname 2>/dev/null || uname -n"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = (this.text || "").trim().split("\n")
                if (lines.length > 0 && lines[0]) root.userName = lines[0].trim()
                if (lines.length > 1 && lines[1]) root.hostName = lines[1].trim()
            }
        }
    }

    Process {
        id: uptimeProc
        command: ["awk", "{s=int($1); d=int(s/86400); h=int((s%86400)/3600); m=int((s%3600)/60); if (d>0) printf \"%dd %dh\", d, h; else if (h>0) printf \"%dh %dm\", h, m; else printf \"%dm\", m}", "/proc/uptime"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const t = (this.text || "").trim()
                if (t) root.uptimeText = t
            }
        }
    }

    Timer {
        interval: 30000
        running: Barmenu.isOpen
        repeat: true
        onTriggered: root.refreshUptime()
    }

    property real tabEnterProgress: 1.0

    function playTabEntrance() {
        refreshUptime()
        enterMotionAnim.restart()
    }

    function resetSubPageState() {
        root.pendingPowerAction = ""
        root.currentSubPage = ""
        wifiSubPageItem.clearPassword()
        audioSubPageItem.audioTab = "output"
    }

    Connections {
        target: Barmenu
        function onIsOpenChanged() {
            const isCtrl = (Barmenu.currentTab === "control" || Barmenu.currentTab === "network" || Barmenu.currentTab === "volume")
            if (!Barmenu.isOpen) {
                root.resetSubPageState()
            } else if (isCtrl) {
                root.playTabEntrance()
            }
        }
        function onCurrentTabChanged() {
            const isCtrl = (Barmenu.currentTab === "control" || Barmenu.currentTab === "network" || Barmenu.currentTab === "volume")
            if (Barmenu.isOpen && isCtrl) {
                root.playTabEntrance()
            } else if (!isCtrl) {
                root.resetSubPageState()
            }
        }
    }

    SequentialAnimation {
        id: enterMotionAnim
        PropertyAction { target: root; property: "tabEnterProgress"; value: 0.0 }
        NumberAnimation {
            target: root
            property: "tabEnterProgress"
            from: 0.0
            to: 1.0
            duration: 300
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.animationCurves.emphasizedDecel
        }
    }

    function runPowerAction(cmd) {
        Barmenu.close()
        Quickshell.execDetached(cmd)
    }

    onCurrentSubPageChanged: {
        root.pendingPowerAction = ""
        if (currentSubPage === "mic" || currentSubPage === "microphone" || currentSubPage === "audio_input") {
            currentSubPage = "audio"
            audioSubPageItem.audioTab = "input"
            AudioService.refreshAppStreams()
        } else if (currentSubPage === "audio") {
            AudioService.refreshAppStreams()
        } else if (currentSubPage === "wifi" || currentSubPage === "wifi_details") {
            if (currentSubPage === "wifi_details") currentSubPage = "wifi"
            NetworkService.rescanWifi()
            wifiSubPageItem.syncSelection()
        } else if (currentSubPage === "bluetooth") {
            BluetoothService.startDiscovery()
            btSubPageItem.syncSelection()
        } else if (currentSubPage === "") {
            BluetoothService.stopDiscovery()
            wifiSubPageItem.wifiPasswordPromptSSID = ""
        }
    }

    Item {
        anchors.fill: parent
        anchors.margins: 16
        clip: true

        // =============================================================
        // 1. MAIN VIEW (Quick Toggles + Sliders + Notifications)
        // =============================================================
        Item {
            id: mainViewItem
            anchors.fill: parent
            visible: opacity > 0.01
            enabled: root.currentSubPage === ""
            opacity: root.currentSubPage === "" ? 1 : 0
            x: root.currentSubPage === "" ? 0 : -32
            scale: root.currentSubPage === "" ? 1.0 : 0.97
            Behavior on opacity { NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
            Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.animationCurves.emphasizedDecel } }
            Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.fill: parent
                spacing: 16

                // =========================================================
                // LEFT SIDE: Controls & Quick Settings (Fixed Width)
                // =========================================================
                ColumnLayout {
                    Layout.preferredWidth: 320
                    Layout.fillWidth: false
                    Layout.fillHeight: true
                    spacing: 10

                    transform: Translate {
                        y: (1.0 - root.tabEnterProgress) * 14
                    }

                    // Top Sliders Row (Speaker Volume + Caffeine Toggle)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        MaterialSlider {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            value: AudioService.volumePercent
                            from: 0
                            to: 100
                            muted: AudioService.muted
                            icon: AudioService.muted ? "\ue04f" : (AudioService.volumePercent === 0 ? "\ue04e" : (AudioService.volumePercent < 50 ? "\ue04d" : "\ue050"))
                            onMoved: (val) => AudioService.setVolume(val)
                            onIconClicked: AudioService.toggleMute()
                        }

                        Rectangle {
                            id: caffeineBtn
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            radius: 16
                            color: CaffeineService.enabled
                                 ? Theme.colMain
                                 : (caffeineMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.08))
                            Behavior on color { ColorAnimation { duration: 140 } }

                            MaterialRipple { id: caffeineRipple }

                            Text {
                                anchors.centerIn: parent
                                text: "\uefef"
                                color: CaffeineService.enabled ? Theme.colOnMain : Theme.colMuted
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize + 2
                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            MouseArea {
                                id: caffeineMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: (m) => {
                                    caffeineRipple.trigger(m.x, m.y)
                                    CaffeineService.toggle()
                                }
                            }
                        }

                        Rectangle {
                            id: settingsBtn
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            radius: 16
                            color: ConfigService.settingsOpen
                                 ? Theme.colMain
                                 : (settingsMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.08))
                            Behavior on color { ColorAnimation { duration: 140 } }

                            MaterialRipple { id: settingsRipple }

                            Text {
                                anchors.centerIn: parent
                                text: "\ue8b8"
                                color: ConfigService.settingsOpen ? Theme.colOnMain : Theme.colMuted
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize + 2
                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            MouseArea {
                                id: settingsMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: (m) => {
                                    settingsRipple.trigger(m.x, m.y)
                                    ConfigService.settingsOpen = !ConfigService.settingsOpen
                                    Barmenu.close()
                                }
                            }
                        }
                    }

                    // Laptop-only Brightness Slider
                    MaterialSlider {
                        visible: PowerService.isLaptop && PowerService.brightnessAvailable
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        value: PowerService.brightnessPercent
                        from: 5
                        to: 100
                        icon: "\ue1ac"
                        onMoved: (val) => PowerService.setBrightness(val)
                    }

                    // Quick Settings Tiles Container OR Power Confirmation Box
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.pendingPowerAction !== "" ? (CalendarNotesService.todayNotes.length > 0 ? 210 : 194) : 194
                        clip: true
                        Behavior on Layout.preferredHeight { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                        // Quick Settings Tiles Column (3 Items Stacked Vertically)
                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 10
                            opacity: root.pendingPowerAction === "" ? 1.0 : 0.0
                            visible: opacity > 0.01
                            enabled: root.pendingPowerAction === ""
                            Behavior on opacity { NumberAnimation { duration: 160 } }

                            // 1. Wi-Fi Tile
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 58
                                radius: 16
                                color: wifiTileMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.05)
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: 140 } }

                                MaterialRipple { id: wifiTileRipple }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 12
                            spacing: 10

                            // Squircle Icon Chip
                            Rectangle {
                                Layout.preferredWidth: 40
                                Layout.preferredHeight: 40
                                radius: 14
                                color: NetworkService.isConnected ? Theme.colMain : Qt.rgba(1, 1, 1, 0.08)
                                Behavior on color { ColorAnimation { duration: 150 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: NetworkService.wifiEnabled ? "\ue1d8" : "\ue1da"
                                    color: NetworkService.isConnected ? Theme.colOnMain : Theme.colMuted
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize + 3
                                }

                                MaterialRipple { id: wifiChipRipple }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: (m) => {
                                        wifiChipRipple.trigger(m.x, m.y)
                                        NetworkService.toggleWifi()
                                    }
                                }
                            }

                            // Label (Opens subpage on click)
                            MouseArea {
                                id: wifiTileMouse
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                cursorShape: Qt.PointingHandCursor
                                hoverEnabled: true
                                onClicked: (m) => {
                                    wifiTileRipple.trigger(m.x, m.y)
                                    root.currentSubPage = "wifi"
                                }

                                ColumnLayout {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1

                                    Text {
                                        text: "Wi-Fi"
                                        color: Theme.colFg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 1
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        text: NetworkService.wifiEnabled
                                            ? (NetworkService.isConnecting
                                               ? ("Connecting to " + NetworkService.connectingSsid + "...")
                                               : (NetworkService.ssid || "Not connected"))
                                            : "Off"
                                        color: (NetworkService.wifiEnabled && NetworkService.isConnecting) ? Theme.colMain : Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            LoadingSpinner {
                                visible: NetworkService.wifiEnabled && NetworkService.isConnecting
                                running: visible
                                size: 16
                                strokeWidth: 2
                                color: Theme.colMain
                            }

                            // Subpage Chevron
                            Text {
                                text: "\ue5cc"
                                color: Theme.colMuted
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize + 2
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        wifiTileRipple.trigger(width / 2, height / 2)
                                        root.currentSubPage = "wifi"
                                    }
                                }
                            }
                        }
                    }

                    // 2. Bluetooth Tile
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 58
                        radius: 16
                        color: btTileMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.05)
                        border.width: 0
                        Behavior on color { ColorAnimation { duration: 140 } }

                        MaterialRipple { id: btTileRipple }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 12
                            spacing: 10

                            // Squircle Icon Chip
                            Rectangle {
                                Layout.preferredWidth: 40
                                Layout.preferredHeight: 40
                                radius: 14
                                color: BluetoothService.hasConnectedDevice ? Theme.colMain : Qt.rgba(1, 1, 1, 0.08)
                                Behavior on color { ColorAnimation { duration: 150 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: BluetoothService.enabled ? "\ue1a7" : "\ue1a9"
                                    color: BluetoothService.hasConnectedDevice ? Theme.colOnMain : Theme.colMuted
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize + 3
                                }

                                MaterialRipple { id: btChipRipple }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: (m) => {
                                        btChipRipple.trigger(m.x, m.y)
                                        BluetoothService.toggle()
                                    }
                                }
                            }

                            // Label
                            MouseArea {
                                id: btTileMouse
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                cursorShape: Qt.PointingHandCursor
                                hoverEnabled: true
                                onClicked: (m) => {
                                    btTileRipple.trigger(m.x, m.y)
                                    root.currentSubPage = "bluetooth"
                                }

                                ColumnLayout {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1

                                    Text {
                                        text: "Bluetooth"
                                        color: Theme.colFg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 1
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        text: BluetoothService.enabled ? (BluetoothService.connectedName || "No devices") : "Off"
                                        color: Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            // Subpage Chevron
                            Text {
                                text: "\ue5cc"
                                color: Theme.colMuted
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize + 2
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        btTileRipple.trigger(width / 2, height / 2)
                                        root.currentSubPage = "bluetooth"
                                    }
                                }
                            }
                        }
                    }

                    // 3. Audio Sink Tile
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 58
                        radius: 16
                        color: audioTileMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.05)
                        border.width: 0
                        Behavior on color { ColorAnimation { duration: 140 } }

                        MaterialRipple { id: audioTileRipple }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 12
                            spacing: 10

                            // Squircle Icon Chip
                            Rectangle {
                                Layout.preferredWidth: 40
                                Layout.preferredHeight: 40
                                radius: 14
                                color: !AudioService.muted ? Theme.colMain : Qt.rgba(1, 1, 1, 0.08)
                                Behavior on color { ColorAnimation { duration: 150 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: AudioService.muted ? "\ue04f" : "\ue050"
                                    color: !AudioService.muted ? Theme.colOnMain : Theme.colMuted
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize + 3
                                }

                                MaterialRipple { id: audioChipRipple }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: (m) => {
                                        audioChipRipple.trigger(m.x, m.y)
                                        AudioService.toggleMute()
                                    }
                                }
                            }

                            // Label
                            MouseArea {
                                id: audioTileMouse
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                cursorShape: Qt.PointingHandCursor
                                hoverEnabled: true
                                onClicked: (m) => {
                                    audioTileRipple.trigger(m.x, m.y)
                                    root.currentSubPage = "audio"
                                }

                                ColumnLayout {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1

                                    Text {
                                        text: "Audio Output"
                                        color: Theme.colFg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 1
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        text: AudioService.sinkName
                                        color: Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            // Subpage Chevron
                            Text {
                                text: "\ue5cc"
                                color: Theme.colMuted
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize + 2
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        audioTileRipple.trigger(width / 2, height / 2)
                                        root.currentSubPage = "audio"
                                    }
                                }
                            }
                        }
                    }
                }

                // 2. Power Action Confirmation Card
                Rectangle {
                    anchors.fill: parent
                    radius: 18
                    color: Qt.rgba(1, 1, 1, 0.06)
                    border.width: 0
                    opacity: root.pendingPowerAction !== "" ? 1.0 : 0.0
                    visible: opacity > 0.01
                    enabled: root.pendingPowerAction !== ""
                    Behavior on opacity { NumberAnimation { duration: 160 } }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 38
                                Layout.preferredHeight: 38
                                radius: 12
                                color: Qt.rgba(root.pendingPowerColor.r, root.pendingPowerColor.g, root.pendingPowerColor.b, 0.18)

                                Text {
                                    anchors.centerIn: parent
                                    text: root.pendingPowerIcon
                                    color: root.pendingPowerColor
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize + 6
                                }
                            }

                            ColumnLayout {
                                spacing: 1
                                Text {
                                    text: root.pendingPowerTitle
                                    color: Theme.colFg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize + 1
                                    font.weight: Font.Bold
                                }
                                Text {
                                    text: root.pendingPowerDesc
                                    color: Theme.colMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 3
                                }
                            }
                        }

                        // Notes Reminder OR "You are good to go :)"
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 4

                            // When there ARE notes:
                            ColumnLayout {
                                Layout.fillWidth: true
                                visible: CalendarNotesService.todayNotes.length > 0
                                spacing: 3

                                RowLayout {
                                    spacing: 5
                                    Text {
                                        text: "\ue89c" // sticky_note_2
                                        color: Theme.colMain
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                    }
                                    Text {
                                        text: "Today's Notes • " + CalendarNotesService.todayNotes.length
                                        color: Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                        font.weight: Font.DemiBold
                                    }
                                }

                                ListView {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Math.min(CalendarNotesService.todayNotes.length * 22, 66)
                                    clip: true
                                    spacing: 3
                                    model: CalendarNotesService.todayNotes

                                    delegate: Rectangle {
                                        required property var modelData
                                        required property int index
                                        width: ListView.view.width
                                        height: 20
                                        radius: 6
                                        color: Qt.rgba(1, 1, 1, 0.05)

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            spacing: 6

                                            Text {
                                                text: "•"
                                                color: Theme.colMain
                                                font.pixelSize: 11
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData
                                                color: Theme.colFg
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSize - 3
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }
                                }
                            }

                            // When there are NO notes:
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                visible: CalendarNotesService.todayNotes.length === 0
                                text: "You are good to go :)"
                                color: Theme.colFg
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 1
                                font.weight: Font.Medium
                            }
                        }

                        Item { Layout.fillHeight: true }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            // Cancel Button
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 40
                                radius: 12
                                color: cancelPowerMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: 140 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "Cancel"
                                    color: Theme.colFg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    id: cancelPowerMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    hoverEnabled: true
                                    onClicked: {
                                        root.pendingPowerAction = ""
                                    }
                                }
                            }

                            // Confirm Button
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 40
                                radius: 12
                                color: confirmPowerMouse.containsMouse ? root.pendingPowerColor : Qt.rgba(root.pendingPowerColor.r, root.pendingPowerColor.g, root.pendingPowerColor.b, 0.85)
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: 140 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "Confirm"
                                    color: Theme.colOnMain
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize
                                    font.weight: Font.Bold
                                }

                                MouseArea {
                                    id: confirmPowerMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    hoverEnabled: true
                                    onClicked: {
                                        var cmd = root.pendingPowerCmd
                                        root.pendingPowerAction = ""
                                        root.runPowerAction(cmd)
                                    }
                                }
                            }
                        }
                    }
                }
            }

                // =========================================================
                // UNIFIED BOTTOM MATERIAL CARD: USER PROFILE + SESSION ACTIONS
                // =========================================================
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 18
                    color: Qt.rgba(1, 1, 1, 0.05)
                    border.width: 0

                    ColumnLayout {
                        id: unifiedBottomCol
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        // User Profile Row (Large Avatar on Left, Uptime beside Avatar, Name & Host on Right)
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Item {
                                Layout.alignment: Qt.AlignVCenter
                                Layout.preferredWidth: 96
                                Layout.preferredHeight: 96

                                Canvas {
                                    id: userAvatarCanvas
                                    anchors.fill: parent
                                    renderTarget: Canvas.FramebufferObject
                                    property string faceUrl: "file://" + Quickshell.env("HOME") + "/.face-icon"
                                    property bool hasLoaded: false

                                    onFaceUrlChanged: {
                                        hasLoaded = (faceUrl !== "" && isImageLoaded(faceUrl))
                                        if (faceUrl !== "") loadImage(faceUrl)
                                        requestPaint()
                                    }

                                    onImageLoaded: {
                                        hasLoaded = true
                                        requestPaint()
                                    }

                                    Component.onCompleted: {
                                        if (faceUrl !== "") {
                                            hasLoaded = isImageLoaded(faceUrl)
                                            loadImage(faceUrl)
                                        }
                                        requestPaint()
                                    }

                                    onVisibleChanged: {
                                        if (visible && faceUrl !== "") {
                                            if (!isImageLoaded(faceUrl)) loadImage(faceUrl)
                                            requestPaint()
                                        }
                                    }

                                    Connections {
                                        target: Barmenu
                                        function onIsOpenChanged() {
                                            if (Barmenu.isOpen && userAvatarCanvas.visible) {
                                                if (userAvatarCanvas.faceUrl !== "" && !userAvatarCanvas.isImageLoaded(userAvatarCanvas.faceUrl)) {
                                                    userAvatarCanvas.loadImage(userAvatarCanvas.faceUrl)
                                                }
                                                userAvatarCanvas.requestPaint()
                                            }
                                        }
                                    }

                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)
                                        if (faceUrl === "" || !isImageLoaded(faceUrl)) return

                                        try {
                                            ctx.save()
                                            ctx.beginPath()
                                            ctx.arc(width / 2, height / 2, width / 2, 0, 2 * Math.PI)
                                            ctx.closePath()
                                            ctx.clip()
                                            ctx.drawImage(faceUrl, 0, 0, width, height)
                                            ctx.restore()
                                            hasLoaded = true
                                        } catch (e) {}
                                    }
                                }

                                // Material Accent Ring
                                Rectangle {
                                    anchors.fill: parent
                                    radius: width / 2
                                    color: "transparent"
                                    border.color: Theme.colMain
                                    border.width: 2.5
                                    antialiasing: true
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: !userAvatarCanvas.hasLoaded
                                    text: "\ue853" // account_circle
                                    color: Theme.colMain
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 44
                                }
                            }

                            // Simple Uptime Display directly beside Avatar (Small icon left of "Uptime")
                            ColumnLayout {
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 2

                                RowLayout {
                                    spacing: 4

                                    Text {
                                        Layout.alignment: Qt.AlignVCenter
                                        text: "\ue8b5" // schedule
                                        color: Theme.colMain
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize - 2
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignVCenter
                                        text: "Uptime"
                                        color: Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 2
                                        font.weight: Font.Normal
                                    }
                                }

                                Text {
                                    text: root.uptimeText
                                    color: Theme.colFg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize + 1
                                    font.weight: Font.DemiBold
                                }
                            }

                            Item { Layout.fillWidth: true }

                            // Username & Hostname aligned on the right
                            ColumnLayout {
                                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                                Layout.maximumWidth: 112
                                spacing: 2

                                Text {
                                    Layout.alignment: Qt.AlignRight
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignRight
                                    text: root.userName
                                    color: Theme.colFg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize + 3
                                    font.weight: Font.Bold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.alignment: Qt.AlignRight
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignRight
                                    visible: root.hostName !== ""
                                    text: "@" + root.hostName
                                    color: Theme.colMain
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 2
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        // Subtle divider inside unified Material box
                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: Qt.rgba(1, 1, 1, 0.07)
                        }

                        // Session Actions Row (Shutdown, Restart, Sleep, Logout)
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 48
                            spacing: 8

                            // 1. Shutdown Button
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 48
                                radius: 14
                                color: shutMouse.pressed ? Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.28)
                                     : shutMouse.containsMouse ? Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.16)
                                     : Qt.rgba(1, 1, 1, 0.06)
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: 140 } }

                                MaterialRipple { id: shutRipple; rippleColor: Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.3) }

                                Text {
                                    anchors.centerIn: parent
                                    text: "\ue8ac" // power_settings_new
                                    color: shutMouse.containsMouse ? Theme.colError : Theme.colFg
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize + 5
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }

                                MouseArea {
                                    id: shutMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: (m) => {
                                        shutRipple.trigger(m.x, m.y)
                                        root.pendingPowerAction = "poweroff"
                                        root.pendingPowerTitle = "Shut Down System"
                                        root.pendingPowerDesc = "Are you sure you want to shut down?"
                                        root.pendingPowerCmd = ["systemctl", "poweroff"]
                                        root.pendingPowerIcon = "\ue8ac"
                                        root.pendingPowerColor = Theme.colError
                                    }
                                }
                            }

                            // 2. Restart Button
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 48
                                radius: 14
                                color: rebMouse.pressed ? Qt.rgba(Theme.colMain.r, Theme.colMain.g, Theme.colMain.b, 0.25)
                                     : rebMouse.containsMouse ? Qt.rgba(Theme.colMain.r, Theme.colMain.g, Theme.colMain.b, 0.14)
                                     : Qt.rgba(1, 1, 1, 0.06)
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: 140 } }

                                MaterialRipple { id: rebRipple; rippleColor: Qt.rgba(Theme.colMain.r, Theme.colMain.g, Theme.colMain.b, 0.25) }

                                Text {
                                    anchors.centerIn: parent
                                    text: "\ue5d5" // restart_alt
                                    color: rebMouse.containsMouse ? Theme.colMain : Theme.colFg
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize + 5
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }

                                MouseArea {
                                    id: rebMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: (m) => {
                                        rebRipple.trigger(m.x, m.y)
                                        root.pendingPowerAction = "reboot"
                                        root.pendingPowerTitle = "Restart System"
                                        root.pendingPowerDesc = "Are you sure you want to restart?"
                                        root.pendingPowerCmd = ["systemctl", "reboot"]
                                        root.pendingPowerIcon = "\ue5d5"
                                        root.pendingPowerColor = Theme.colMain
                                    }
                                }
                            }

                            // 3. Suspend / Sleep Button
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 48
                                radius: 14
                                color: sleepMouse.pressed ? Qt.rgba(1, 1, 1, 0.16)
                                     : sleepMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.11)
                                     : Qt.rgba(1, 1, 1, 0.06)
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: 140 } }

                                MaterialRipple { id: sleepRipple }

                                Text {
                                    anchors.centerIn: parent
                                    text: "\ue51c" // bedtime / sleep
                                    color: sleepMouse.containsMouse ? Theme.colMain : Theme.colFg
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize + 4
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }

                                MouseArea {
                                    id: sleepMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: (m) => {
                                        sleepRipple.trigger(m.x, m.y)
                                        root.pendingPowerAction = "suspend"
                                        root.pendingPowerTitle = "Suspend / Sleep"
                                        root.pendingPowerDesc = "Put the system into sleep mode?"
                                        root.pendingPowerCmd = [
                                            "sh", "-c",
                                            "err=$(systemctl suspend 2>&1) || err2=$(busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager Suspend b false 2>&1) || notify-send -u critical 'Suspend Failed' \"${err:-$err2}\""
                                        ]
                                        root.pendingPowerIcon = "\ue51c"
                                        root.pendingPowerColor = Theme.colMain
                                    }
                                }
                            }

                            // 4. Logout Button
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 48
                                radius: 14
                                color: logMouse.pressed ? Qt.rgba(1, 1, 1, 0.16)
                                     : logMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.11)
                                     : Qt.rgba(1, 1, 1, 0.06)
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: 140 } }

                                MaterialRipple { id: logRipple }

                                Text {
                                    anchors.centerIn: parent
                                    text: "\ue9ba" // logout
                                    color: logMouse.containsMouse ? Theme.colMain : Theme.colFg
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize + 4
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }

                                MouseArea {
                                    id: logMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: (m) => {
                                        logRipple.trigger(m.x, m.y)
                                        root.pendingPowerAction = "exit"
                                        root.pendingPowerTitle = "Log Out"
                                        root.pendingPowerDesc = "Exit current session?"
                                        root.pendingPowerCmd = [
                                            "sh", "-c",
                                            "if command -v uwsm >/dev/null 2>&1 && uwsm check is-active >/dev/null 2>&1; then uwsm stop; elif command -v hyprshutdown >/dev/null 2>&1; then hyprshutdown; else hyprctl dispatch 'hl.dsp.exit()' 2>/dev/null || hyprctl dispatch exit; fi"
                                        ]
                                        root.pendingPowerIcon = "\ue9ba"
                                        root.pendingPowerColor = Theme.colError
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =========================================================
            // VERTICAL DIVIDER
            // =========================================================
            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                Layout.topMargin: 2
                Layout.bottomMargin: 2
                color: Qt.rgba(1, 1, 1, 0.08)
            }

            // =========================================================
            // RIGHT SIDE: NOTIFICATIONS CENTER (Expanded Width)
            // =========================================================
            NotificationsPanel {
                tabEnterProgress: root.tabEnterProgress
            }
        }

        AudioSubPage {
            id: audioSubPageItem
            currentSubPage: root.currentSubPage
            onBackRequested: root.currentSubPage = ""
        }

        WifiSubPage {
            id: wifiSubPageItem
            currentSubPage: root.currentSubPage
            onBackRequested: root.currentSubPage = ""
        }

        BluetoothSubPage {
            id: btSubPageItem
            currentSubPage: root.currentSubPage
            onBackRequested: root.currentSubPage = ""
        }
    }
}
}
