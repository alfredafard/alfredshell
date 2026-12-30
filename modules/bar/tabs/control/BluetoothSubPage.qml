pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import "../../../../"
import "../../../../functions"
import "../../../../services"

Item {
    id: btSubPageItem
    property string currentSubPage: ""
    signal backRequested()

    anchors.fill: parent
    visible: opacity > 0.01
    enabled: btSubPageItem.currentSubPage === "bluetooth"
    opacity: btSubPageItem.currentSubPage === "bluetooth" ? 1 : 0
    x: btSubPageItem.currentSubPage === "bluetooth" ? 0 : 32
    scale: btSubPageItem.currentSubPage === "bluetooth" ? 1.0 : 0.97
    Behavior on opacity { NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
    Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.animationCurves.emphasizedDecel } }
    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    property string selectedBtAddr: ""

    function btKey(dev) {
        if (!dev) return ""
        return dev.address || dev.deviceAddress || dev.name || dev.deviceName || ""
    }

    function btIcon(dev) {
        if (!dev) return "\ue1a7"
        var ic = (dev.icon || "").toLowerCase()
        var nm = (dev.name || dev.deviceName || "").toLowerCase()
        if (ic.includes("headset") || ic.includes("headphone") || nm.includes("headset") || nm.includes("buds") || nm.includes("qcy") || nm.includes("pod") || nm.includes("sony")) return "\ue01f"
        if (ic.includes("audio") || ic.includes("speaker")) return "\ue050"
        if (ic.includes("mouse")) return "\ue323"
        if (ic.includes("keyboard")) return "\ue312"
        if (ic.includes("gaming") || ic.includes("joystick") || nm.includes("controller")) return "\ue30f"
        if (ic.includes("phone")) return "\ue32c"
        return "\ue1a7"
    }

    function btBatteryPct(dev) {
        if (!dev || !dev.batteryAvailable) return -1
        var b = dev.battery
        if (b === undefined || b === null) return -1
        return b <= 1.0 ? Math.round(b * 100) : Math.round(b)
    }

    readonly property int selectedDevIndex: {
        var devs = BluetoothService.devices
        if (!devs || devs.length === 0) return -1
        for (var i = 0; i < devs.length; i++) {
            if (btKey(devs[i]) === selectedBtAddr) return i
        }
        return -1
    }

    readonly property var selectedDev: {
        var devs = BluetoothService.devices
        if (selectedDevIndex >= 0 && selectedDevIndex < devs.length) return devs[selectedDevIndex]
        return null
    }

    function syncSelection() {
        var devs = BluetoothService.devices
        if (!devs || devs.length === 0) {
            selectedBtAddr = ""
            return
        }
        for (var i = 0; i < devs.length; i++) {
            if (btKey(devs[i]) === selectedBtAddr) return
        }
        for (var j = 0; j < devs.length; j++) {
            if (devs[j].connected) {
                selectedBtAddr = btKey(devs[j])
                return
            }
        }
        selectedBtAddr = btKey(devs[0])
    }

    Connections {
        target: BluetoothService
        function onDevicesChanged() {
            btSubPageItem.syncSelection()
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 16

        // =====================================================
        // LEFT SIDE: Bluetooth Header & Devices List
        // =====================================================
        ColumnLayout {
            Layout.preferredWidth: 382
            Layout.fillWidth: false
            Layout.fillHeight: true
            spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: 18
                    color: backBtMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.08)
                    scale: backBtMouse.pressed ? 0.92 : 1.0
                    Behavior on color { ColorAnimation { duration: 130 } }
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    MaterialRipple { id: backBtRipple }

                    Text {
                        anchors.centerIn: parent
                        text: "\ue5c4"
                        color: Theme.colFg
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSize + 4
                    }

                    MouseArea {
                        id: backBtMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => {
                            backBtRipple.trigger(m.x, m.y)
                            btSubPageItem.backRequested()
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: "Bluetooth"
                        color: Theme.colFg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize + 1
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.fillWidth: true
                        text: !BluetoothService.enabled
                            ? "Turned off"
                            : (BluetoothService.hasConnectedDevice
                               ? "Connected to " + BluetoothService.connectedName
                               : (BluetoothService.isDiscovering ? "Scanning nearby..." : "Ready"))
                        color: BluetoothService.hasConnectedDevice ? Theme.colMain : Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 3
                        elide: Text.ElideRight
                    }
                }

                // Scan Toggle Button
                Rectangle {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34
                    radius: 17
                    visible: BluetoothService.enabled
                    color: btScanMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(1, 1, 1, 0.07)
                    Behavior on color { ColorAnimation { duration: 130 } }

                    MaterialRipple { id: btScanRipple }

                    Text {
                        anchors.centerIn: parent
                        text: "\ue5d5"
                        color: BluetoothService.isDiscovering ? Theme.colMain : Theme.colFg
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSize + 2
                        RotationAnimation on rotation {
                            id: btSpinAnim
                            running: false
                            from: 0
                            to: 360
                            duration: 550
                            easing.type: Easing.OutCubic
                        }
                    }

                    MouseArea {
                        id: btScanMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => {
                            btScanRipple.trigger(m.x, m.y)
                            btSpinAnim.restart()
                            BluetoothService.startDiscovery()
                        }
                    }
                }

                MaterialSwitch {
                    checked: BluetoothService.enabled
                    onToggled: BluetoothService.toggle()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: "DEVICES"
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 3
                    font.weight: Font.Bold
                }

                Item { Layout.fillWidth: true }

                Text {
                    visible: BluetoothService.devices.length > 0 && BluetoothService.enabled
                    text: `${BluetoothService.devices.length} found`
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 3
                }
            }

            // Devices List
            ListView {
                id: btDeviceListView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                model: BluetoothService.devices
                visible: BluetoothService.enabled && BluetoothService.devices.length > 0

                add: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                        NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: 220; easing.type: Easing.OutCubic }
                    }
                }
                remove: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; to: 0; duration: 150 }
                        NumberAnimation { property: "scale"; to: 0.94; duration: 150 }
                    }
                }
                displaced: Transition {
                    NumberAnimation { properties: "x,y"; duration: 220; easing.type: Easing.OutCubic }
                }

                // Sliding Active Selection Background Pill (Borderless)
                Rectangle {
                    id: btSelectedBg
                    z: -1
                    width: btDeviceListView.width
                    height: 50
                    radius: 14
                    y: btSelectSpring.value - btDeviceListView.contentY
                    visible: btSubPageItem.selectedDevIndex >= 0
                    opacity: btSubPageItem.selectedDevIndex >= 0 ? 1 : 0
                    color: Theme.withOpacity(Theme.colMain, 0.20)

                    property bool highlightReady: false

                    Spring {
                        id: btSelectSpring
                        stiffness: 380
                        bloopZeta: 0.76
                        epsilon: 0.2
                        vEpsilon: 1.0
                        target: Math.max(0, btSubPageItem.selectedDevIndex) * 56
                    }

                    Connections {
                        target: btSubPageItem
                        function onSelectedDevIndexChanged() {
                            if (!btSelectedBg.highlightReady && btSubPageItem.selectedDevIndex >= 0) {
                                btSelectedBg.highlightReady = true
                                btSelectSpring.snap(btSubPageItem.selectedDevIndex * 56)
                            }
                        }
                    }

                    Component.onCompleted: {
                        if (btSubPageItem.selectedDevIndex >= 0) {
                            highlightReady = true
                            btSelectSpring.snap(btSubPageItem.selectedDevIndex * 56)
                        }
                    }

                    Behavior on opacity { NumberAnimation { duration: 160 } }
                }

                delegate: Rectangle {
                    id: btRowDelegate
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: btSubPageItem.btKey(modelData) === btSubPageItem.selectedBtAddr
                    readonly property bool isConnected: Boolean(modelData.connected)
                    readonly property int batPct: btSubPageItem.btBatteryPct(modelData)

                    width: ListView.view ? ListView.view.width : 380
                    height: 50
                    radius: 14
                    color: isSelected ? "transparent" : (btRowMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.045))
                    scale: btRowMouse.pressed ? 0.985 : 1.0
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    MaterialRipple { id: btRowRipple; rippleColor: Theme.withOpacity(Theme.colMain, 0.25) }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 12
                        spacing: 10

                        Rectangle {
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            Layout.alignment: Qt.AlignVCenter
                            radius: 10
                            color: btRowDelegate.isConnected
                                 ? Theme.withOpacity(Theme.colMain, 0.26)
                                 : (btRowDelegate.isSelected ? Theme.withOpacity(Theme.colMain, 0.16) : Qt.rgba(1, 1, 1, 0.07))
                            Behavior on color { ColorAnimation { duration: 180 } }

                            Text {
                                anchors.centerIn: parent
                                text: btSubPageItem.btIcon(btRowDelegate.modelData)
                                color: (btRowDelegate.isConnected || btRowDelegate.isSelected) ? Theme.colMain : Theme.colMuted
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize + 2
                                Behavior on color { ColorAnimation { duration: 180 } }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: btRowDelegate.modelData.name || btRowDelegate.modelData.deviceName || "Unknown Device"
                                color: (btRowDelegate.isConnected || btRowDelegate.isSelected) ? Theme.colFg : Qt.rgba(Theme.colFg.r, Theme.colFg.g, Theme.colFg.b, 0.88)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 1
                                font.bold: btRowDelegate.isConnected || btRowDelegate.isSelected
                                elide: Text.ElideRight
                            }

                            Text {
                                text: {
                                    var base = btRowDelegate.isConnected ? "Connected" : (btRowDelegate.modelData.paired ? "Paired" : "Available")
                                    if (btRowDelegate.batPct >= 0) return `${base} • ${btRowDelegate.batPct}%`
                                    return base
                                }
                                color: btRowDelegate.isConnected ? Theme.colMain : Theme.colMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 4
                                font.weight: btRowDelegate.isConnected ? Font.DemiBold : Font.Normal
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 22
                            Layout.preferredHeight: 22
                            Layout.alignment: Qt.AlignVCenter
                            radius: 11
                            color: Theme.colMain
                            scale: btRowDelegate.isConnected ? 1.0 : 0.0
                            opacity: btRowDelegate.isConnected ? 1.0 : 0.0
                            Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                            Behavior on opacity { NumberAnimation { duration: 160 } }

                            Text {
                                anchors.centerIn: parent
                                text: "\ue876" // check
                                color: Theme.colOnMain
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize - 1
                                font.bold: true
                            }
                        }
                    }

                    MouseArea {
                        id: btRowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => {
                            btRowRipple.trigger(m.x, m.y)
                            btSubPageItem.selectedBtAddr = btSubPageItem.btKey(btRowDelegate.modelData)
                        }
                    }
                }
            }

            // Empty / Off State on Left
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !BluetoothService.enabled || BluetoothService.devices.length === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: BluetoothService.enabled ? "\ue1a7" : "\ue1a9"
                        color: Qt.rgba(1, 1, 1, 0.22)
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 32
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: !BluetoothService.enabled ? "Bluetooth is turned off" : (BluetoothService.isDiscovering ? "Searching for devices..." : "No devices found")
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                    }
                }
            }
        }

        // =====================================================
        // RIGHT SIDE: DEVICE DETAILS & OPTIONS (Borderless)
        // =====================================================
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 18
            color: Qt.rgba(1, 1, 1, 0.035)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                // Right Panel Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "\ue1a7" // bluetooth
                        color: Theme.colMain
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSize + 2
                    }

                    Text {
                        text: "DEVICE DETAILS & OPTIONS"
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 3
                        font.weight: Font.Bold
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        visible: btSubPageItem.selectedDev !== null
                        implicitWidth: btStatePillTxt.implicitWidth + 14
                        implicitHeight: 22
                        radius: 11
                        color: (btSubPageItem.selectedDev && btSubPageItem.selectedDev.connected)
                             ? Theme.withOpacity(Theme.colMain, 0.20)
                             : Qt.rgba(1, 1, 1, 0.07)

                        Text {
                            id: btStatePillTxt
                            anchors.centerIn: parent
                            text: {
                                if (!btSubPageItem.selectedDev) return ""
                                if (btSubPageItem.selectedDev.connected) return "Connected"
                                if (btSubPageItem.selectedDev.paired) return "Paired"
                                return "Available"
                            }
                            color: (btSubPageItem.selectedDev && btSubPageItem.selectedDev.connected) ? Theme.colMain : Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 3
                            font.weight: Font.Bold
                        }
                    }
                }

                // Details Content when Device Selected
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10
                    visible: BluetoothService.enabled && btSubPageItem.selectedDev !== null

                    // 1. Device Hero Card + Actions
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: btHeroCol.implicitHeight + 24
                        radius: 14
                        color: Qt.rgba(1, 1, 1, 0.055)

                        ColumnLayout {
                            id: btHeroCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins: 12
                            spacing: 12

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                Rectangle {
                                    Layout.preferredWidth: 42
                                    Layout.preferredHeight: 42
                                    radius: 13
                                    color: (btSubPageItem.selectedDev && btSubPageItem.selectedDev.connected)
                                         ? Theme.withOpacity(Theme.colMain, 0.22)
                                         : Qt.rgba(1, 1, 1, 0.08)

                                    Text {
                                        anchors.centerIn: parent
                                        text: btSubPageItem.btIcon(btSubPageItem.selectedDev)
                                        color: (btSubPageItem.selectedDev && btSubPageItem.selectedDev.connected) ? Theme.colMain : Theme.colFg
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize + 6
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        Layout.fillWidth: true
                                        text: btSubPageItem.selectedDev ? (btSubPageItem.selectedDev.name || btSubPageItem.selectedDev.deviceName || "Unknown Device") : ""
                                        color: Theme.colFg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize + 1
                                        font.weight: Font.Bold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: {
                                            if (!btSubPageItem.selectedDev) return ""
                                            if (btSubPageItem.selectedDev.connected) return "Connected"
                                            return btSubPageItem.selectedDev.paired ? "Paired device" : "Ready to pair"
                                        }
                                        color: (btSubPageItem.selectedDev && btSubPageItem.selectedDev.connected) ? Theme.colMain : Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                    }
                                }
                            }

                            // Battery bar (when available)
                            RowLayout {
                                visible: btSubPageItem.btBatteryPct(btSubPageItem.selectedDev) >= 0
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    text: "\ue1a4" // battery_full
                                    color: "#4caf50"
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 5
                                    radius: 2.5
                                    color: Qt.rgba(1, 1, 1, 0.10)
                                    clip: true

                                    Rectangle {
                                        height: parent.height
                                        radius: 2.5
                                        color: {
                                            var p = btSubPageItem.btBatteryPct(btSubPageItem.selectedDev)
                                            return p <= 20 ? Theme.colError : "#4caf50"
                                        }
                                        width: parent.width * (Math.max(0, btSubPageItem.btBatteryPct(btSubPageItem.selectedDev)) / 100)
                                        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                    }
                                }

                                Text {
                                    text: `${Math.max(0, btSubPageItem.btBatteryPct(btSubPageItem.selectedDev))}%`
                                    color: Theme.colFg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 3
                                    font.weight: Font.Bold
                                }
                            }

                            // Action Buttons Row (Connect/Disconnect/Pair + Remove)
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    radius: 17
                                    readonly property bool isConn: Boolean(btSubPageItem.selectedDev && btSubPageItem.selectedDev.connected)
                                    color: isConn
                                         ? (btPrimMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.08))
                                         : Theme.colMain
                                    scale: btPrimMouse.pressed ? 0.97 : 1.0
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                    Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                                    MaterialRipple { id: btPrimRipple }

                                    Text {
                                        anchors.centerIn: parent
                                        text: {
                                            if (!btSubPageItem.selectedDev) return "Connect"
                                            if (btSubPageItem.selectedDev.connected) return "Disconnect"
                                            return btSubPageItem.selectedDev.paired ? "Connect" : "Pair & Connect"
                                        }
                                        color: parent.isConn ? Theme.colFg : Theme.colOnMain
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 2
                                        font.weight: Font.Bold
                                    }

                                    MouseArea {
                                        id: btPrimMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: (m) => {
                                            btPrimRipple.trigger(m.x, m.y)
                                            if (btSubPageItem.selectedDev) {
                                                BluetoothService.connectDevice(btSubPageItem.selectedDev)
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    visible: btSubPageItem.selectedDev && Boolean(btSubPageItem.selectedDev.paired)
                                    Layout.preferredWidth: 100
                                    Layout.preferredHeight: 34
                                    radius: 17
                                    color: rmBtMouse.containsMouse
                                         ? Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.24)
                                         : Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.14)
                                    Behavior on color { ColorAnimation { duration: 130 } }

                                    MaterialRipple { id: rmBtRipple; rippleColor: Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.25) }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 5
                                        Text {
                                            text: "\ue872"
                                            color: Theme.colError
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: Theme.fontSize
                                        }
                                        Text {
                                            text: "Forget"
                                            color: Theme.colError
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSize - 2
                                            font.weight: Font.Bold
                                        }
                                    }

                                    MouseArea {
                                        id: rmBtMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: (m) => {
                                            rmBtRipple.trigger(m.x, m.y)
                                            if (btSubPageItem.selectedDev) {
                                                BluetoothService.removeDevice(btSubPageItem.selectedDev)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // 2. Device Specifications Grid (2-Column Borderless Tiles)
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        // Pairing Status
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 50
                            radius: 12
                            color: Qt.rgba(1, 1, 1, 0.05)

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 2
                                Text { text: "PAIRING"; color: Theme.colMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize - 4; font.weight: Font.Bold }
                                Text {
                                    Layout.fillWidth: true
                                    text: (btSubPageItem.selectedDev && btSubPageItem.selectedDev.paired) ? "Paired & Bonded" : "Not Paired"
                                    color: (btSubPageItem.selectedDev && btSubPageItem.selectedDev.paired) ? Theme.colFg : Theme.colMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 2
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        // Trust Status
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 50
                            radius: 12
                            color: Qt.rgba(1, 1, 1, 0.05)

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 2
                                Text { text: "TRUST STATUS"; color: Theme.colMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize - 4; font.weight: Font.Bold }
                                Text {
                                    Layout.fillWidth: true
                                    text: (btSubPageItem.selectedDev && btSubPageItem.selectedDev.trusted) ? "Trusted" : "Untrusted"
                                    color: (btSubPageItem.selectedDev && btSubPageItem.selectedDev.trusted) ? Theme.colMain : Theme.colMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 2
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    // 3. Trusted Device Option Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 52
                        radius: 14
                        color: Qt.rgba(1, 1, 1, 0.05)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                radius: 10
                                color: Theme.withOpacity(Theme.colMain, 0.16)

                                Text {
                                    anchors.centerIn: parent
                                    text: "\ue8e8" // verified_user
                                    color: Theme.colMain
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize + 1
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    text: "Trusted Device"
                                    color: Theme.colFg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 2
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    text: "Allow automatic reconnection"
                                    color: Theme.colMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 4
                                }
                            }

                            MaterialSwitch {
                                checked: Boolean(btSubPageItem.selectedDev && btSubPageItem.selectedDev.trusted)
                                onToggled: {
                                    if (btSubPageItem.selectedDev) {
                                        BluetoothService.toggleTrust(btSubPageItem.selectedDev)
                                    }
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }

                // Empty Right Panel Placeholder
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: !BluetoothService.enabled || btSubPageItem.selectedDev === null

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 8

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            width: 52
                            height: 52
                            radius: 16
                            color: Qt.rgba(1, 1, 1, 0.04)

                            Text {
                                anchors.centerIn: parent
                                text: BluetoothService.enabled ? "\ue1a7" : "\ue1a9"
                                color: Qt.rgba(1, 1, 1, 0.22)
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 28
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: BluetoothService.enabled ? "Select a Bluetooth device" : "Bluetooth is turned off"
                            color: Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 1
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: BluetoothService.enabled ? "Manage pairing, trust & connection options" : "Turn on Bluetooth to connect your devices"
                            color: Qt.rgba(Theme.colMuted.r, Theme.colMuted.g, Theme.colMuted.b, 0.7)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 3
                        }
                    }
                }
            }
        }
    }
}
