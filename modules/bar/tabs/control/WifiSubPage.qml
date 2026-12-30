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
    id: wifiSubPageItem
    property string currentSubPage: ""
    property string wifiPasswordPromptSSID: ""
    signal backRequested()
    function clearPassword() {
        wifiPassInput.text = ""
        showPassCheck.checked = false
    }

    anchors.fill: parent
    visible: opacity > 0.01
    enabled: wifiSubPageItem.currentSubPage === "wifi"
    opacity: wifiSubPageItem.currentSubPage === "wifi" ? 1 : 0
    x: wifiSubPageItem.currentSubPage === "wifi" ? 0 : 32
    scale: wifiSubPageItem.currentSubPage === "wifi" ? 1.0 : 0.97
    Behavior on opacity { NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
    Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.animationCurves.emphasizedDecel } }
    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    property string selectedWifiSsid: ""

    readonly property int selectedNetIndex: {
        var nets = NetworkService.wifiNetworks
        if (!nets || nets.length === 0) return -1
        for (var i = 0; i < nets.length; i++) {
            if ((nets[i].name || "") === selectedWifiSsid) return i
        }
        return -1
    }

    readonly property var selectedNet: {
        var nets = NetworkService.wifiNetworks
        if (selectedNetIndex >= 0 && selectedNetIndex < nets.length) return nets[selectedNetIndex]
        return null
    }

    readonly property bool selectedIsConnecting: NetworkService.connectingSsid !== ""
        && selectedNet !== null
        && (selectedNet.name || "").trim() === NetworkService.connectingSsid

    function syncSelection() {
        var nets = NetworkService.wifiNetworks
        if (!nets || nets.length === 0) {
            selectedWifiSsid = ""
            return
        }
        for (var i = 0; i < nets.length; i++) {
            if ((nets[i].name || "") === selectedWifiSsid) return
        }
        for (var j = 0; j < nets.length; j++) {
            if (nets[j].connected) {
                selectedWifiSsid = nets[j].name || ""
                return
            }
        }
        selectedWifiSsid = nets[0].name || ""
    }

    onSelectedNetChanged: {
        if (selectedNet && selectedNet.name && (selectedNet.connected || NetworkService.isSaved(selectedNet.name))) {
            NetworkService.fetchDetails(selectedNet.name)
        } else {
            NetworkService.fetchDetails("")
        }
    }

    Connections {
        target: NetworkService
        function onWifiNetworksChanged() {
            wifiSubPageItem.syncSelection()
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 16

        // =====================================================
        // LEFT SIDE: Wi-Fi Controls & Network List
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
                    color: backWifiMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.08)
                    scale: backWifiMouse.pressed ? 0.92 : 1.0
                    Behavior on color { ColorAnimation { duration: 130 } }
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    MaterialRipple { id: backWifiRipple }

                    Text {
                        anchors.centerIn: parent
                        text: "\ue5c4"
                        color: Theme.colFg
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSize + 4
                    }

                    MouseArea {
                        id: backWifiMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => {
                            backWifiRipple.trigger(m.x, m.y)
                            wifiSubPageItem.backRequested()
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: "Wi-Fi Networks"
                        color: Theme.colFg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize + 1
                        font.weight: Font.DemiBold
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: NetworkService.wifiEnabled && NetworkService.isConnecting
                        spacing: 6

                        LoadingSpinner {
                            running: parent.visible
                            size: 12
                            strokeWidth: 1.8
                            color: Theme.colMain
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Connecting to " + NetworkService.connectingSsid + "..."
                            color: Theme.colMain
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 3
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                    }
                }

                // Rescan Icon Button
                Rectangle {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34
                    radius: 17
                    visible: NetworkService.wifiEnabled
                    color: rescanWifiMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(1, 1, 1, 0.07)
                    Behavior on color { ColorAnimation { duration: 130 } }

                    MaterialRipple { id: rescanWifiRipple }

                    Text {
                        id: rescanWifiIcon
                        anchors.centerIn: parent
                        text: "\ue5d5"
                        color: Theme.colFg
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSize + 2
                        RotationAnimation on rotation {
                            id: wifiSpinAnim
                            running: false
                            from: 0
                            to: 360
                            duration: 550
                            easing.type: Easing.OutCubic
                        }
                    }

                    MouseArea {
                        id: rescanWifiMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => {
                            rescanWifiRipple.trigger(m.x, m.y)
                            wifiSpinAnim.restart()
                            NetworkService.rescanWifi()
                        }
                    }
                }

                MaterialSwitch {
                    checked: NetworkService.wifiEnabled
                    onToggled: NetworkService.toggleWifi()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: "AVAILABLE NETWORKS"
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 3
                    font.weight: Font.Bold
                }

                Item { Layout.fillWidth: true }

                Text {
                    visible: NetworkService.wifiNetworks.length > 0 && NetworkService.wifiEnabled
                    text: `${NetworkService.wifiNetworks.length} found`
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 3
                }
            }

            // Networks List
            ListView {
                id: wifiListView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                model: NetworkService.wifiNetworks
                visible: NetworkService.wifiEnabled && NetworkService.wifiNetworks.length > 0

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
                    id: wifiSelectedBg
                    z: -1
                    width: wifiListView.width
                    height: 50
                    radius: 14
                    y: wifiSelectSpring.value - wifiListView.contentY
                    visible: wifiSubPageItem.selectedNetIndex >= 0
                    opacity: wifiSubPageItem.selectedNetIndex >= 0 ? 1 : 0
                    color: Theme.withOpacity(Theme.colMain, 0.20)

                    property bool highlightReady: false

                    Spring {
                        id: wifiSelectSpring
                        stiffness: 380
                        bloopZeta: 0.76
                        epsilon: 0.2
                        vEpsilon: 1.0
                        target: Math.max(0, wifiSubPageItem.selectedNetIndex) * 56
                    }

                    Connections {
                        target: wifiSubPageItem
                        function onSelectedNetIndexChanged() {
                            if (!wifiSelectedBg.highlightReady && wifiSubPageItem.selectedNetIndex >= 0) {
                                wifiSelectedBg.highlightReady = true
                                wifiSelectSpring.snap(wifiSubPageItem.selectedNetIndex * 56)
                            }
                        }
                    }

                    Component.onCompleted: {
                        if (wifiSubPageItem.selectedNetIndex >= 0) {
                            highlightReady = true
                            wifiSelectSpring.snap(wifiSubPageItem.selectedNetIndex * 56)
                        }
                    }

                    Behavior on opacity { NumberAnimation { duration: 160 } }
                }

                delegate: Rectangle {
                    id: wifiRowDelegate
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: (modelData.name || "") === wifiSubPageItem.selectedWifiSsid
                    readonly property bool isConnected: Boolean(modelData.connected)
                    readonly property bool isConnecting: NetworkService.connectingSsid !== "" && (modelData.name || "").trim() === NetworkService.connectingSsid
                    readonly property bool isSaved: NetworkService.isSaved(modelData.name)

                    width: ListView.view ? ListView.view.width : 380
                    height: 50
                    radius: 14
                    color: isSelected ? "transparent" : (wifiRowMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.045))
                    scale: wifiRowMouse.pressed ? 0.985 : 1.0
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    MaterialRipple { id: wifiRowRipple; rippleColor: Theme.withOpacity(Theme.colMain, 0.25) }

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
                            color: wifiRowDelegate.isConnected
                                 ? Theme.withOpacity(Theme.colMain, 0.26)
                                 : (wifiRowDelegate.isSelected ? Theme.withOpacity(Theme.colMain, 0.16) : Qt.rgba(1, 1, 1, 0.07))
                            Behavior on color { ColorAnimation { duration: 180 } }

                            Text {
                                anchors.centerIn: parent
                                text: "\ue1d8"
                                color: (wifiRowDelegate.isConnected || wifiRowDelegate.isSelected) ? Theme.colMain : Theme.colMuted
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
                                text: wifiRowDelegate.modelData.name || "Hidden Network"
                                color: (wifiRowDelegate.isConnected || wifiRowDelegate.isSelected) ? Theme.colFg : Qt.rgba(Theme.colFg.r, Theme.colFg.g, Theme.colFg.b, 0.88)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 1
                                font.bold: wifiRowDelegate.isConnected || wifiRowDelegate.isSelected
                                elide: Text.ElideRight
                            }

                            Text {
                                text: {
                                    if (wifiRowDelegate.isConnected) return "Connected"
                                    if (wifiRowDelegate.isSaved) return "Saved"
                                    return "Secured"
                                }
                                color: wifiRowDelegate.isConnected ? Theme.colMain : Theme.colMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 4
                                font.weight: wifiRowDelegate.isConnected ? Font.DemiBold : Font.Normal
                            }
                        }

                        // Fixed-width aligned right indicator slot (spinner, checkmark, or lock)
                        Item {
                            Layout.preferredWidth: 24
                            Layout.preferredHeight: 24
                            Layout.alignment: Qt.AlignVCenter

                            LoadingSpinner {
                                anchors.centerIn: parent
                                visible: wifiRowDelegate.isConnecting
                                running: wifiRowDelegate.isConnecting
                                size: 18
                                strokeWidth: 2
                                color: Theme.colMain
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: !wifiRowDelegate.isConnecting && !wifiRowDelegate.isConnected && !wifiRowDelegate.isSaved
                                text: "\ue897" // lock
                                color: Theme.colMuted
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize
                                opacity: 0.72
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: 22
                                height: 22
                                radius: 11
                                color: Theme.colMain
                                scale: (!wifiRowDelegate.isConnecting && wifiRowDelegate.isConnected) ? 1.0 : 0.0
                                opacity: (!wifiRowDelegate.isConnecting && wifiRowDelegate.isConnected) ? 1.0 : 0.0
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
                    }

                    MouseArea {
                        id: wifiRowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => {
                            wifiRowRipple.trigger(m.x, m.y)
                            var targetName = wifiRowDelegate.modelData.name || ""
                            if (wifiSubPageItem.selectedWifiSsid !== targetName) {
                                wifiPassInput.text = ""
                            }
                            wifiSubPageItem.selectedWifiSsid = targetName
                        }
                    }
                }
            }

            // Empty / Off State on Left
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !NetworkService.wifiEnabled || NetworkService.wifiNetworks.length === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: NetworkService.wifiEnabled ? "\ue1d8" : "\ue1da"
                        color: Qt.rgba(1, 1, 1, 0.22)
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 32
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: NetworkService.wifiEnabled ? "Scanning for networks..." : "Wi-Fi is turned off"
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                    }
                }
            }
        }

        // =====================================================
        // RIGHT SIDE: SELECTED NETWORK DETAILS & OPTIONS (Borderless)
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
                        text: "\ue1d8" // network_wifi
                        color: Theme.colMain
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSize + 2
                    }

                    Text {
                        text: "NETWORK DETAILS & OPTIONS"
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 3
                        font.weight: Font.Bold
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        visible: wifiSubPageItem.selectedNet !== null
                        implicitWidth: wifiStatePillTxt.implicitWidth + 14
                        implicitHeight: 22
                        radius: 11
                        color: (wifiSubPageItem.selectedNet && wifiSubPageItem.selectedNet.connected)
                             ? Theme.withOpacity(Theme.colMain, 0.20)
                             : Qt.rgba(1, 1, 1, 0.07)

                        Text {
                            id: wifiStatePillTxt
                            anchors.centerIn: parent
                            text: {
                                if (!wifiSubPageItem.selectedNet) return ""
                                if (wifiSubPageItem.selectedNet.connected) return "Connected"
                                if (NetworkService.isSaved(wifiSubPageItem.selectedNet.name)) return "Saved"
                                return "Not Saved"
                            }
                            color: (wifiSubPageItem.selectedNet && wifiSubPageItem.selectedNet.connected) ? Theme.colMain : Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 3
                            font.weight: Font.Bold
                        }
                    }
                }

                // Details Content when Network Selected
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10
                    visible: NetworkService.wifiEnabled && wifiSubPageItem.selectedNet !== null

                    // 1. Hero Network Card + Primary Actions
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: wifiHeroCol.implicitHeight + 24
                        radius: 14
                        color: Qt.rgba(1, 1, 1, 0.055)

                        ColumnLayout {
                            id: wifiHeroCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins: 12
                            spacing: 12

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: 38
                                    Layout.preferredHeight: 38
                                    radius: 12
                                    color: (wifiSubPageItem.selectedNet && wifiSubPageItem.selectedNet.connected)
                                         ? Theme.withOpacity(Theme.colMain, 0.22)
                                         : Qt.rgba(1, 1, 1, 0.08)

                                    Text {
                                        anchors.centerIn: parent
                                        text: "\ue1d8"
                                        color: (wifiSubPageItem.selectedNet && wifiSubPageItem.selectedNet.connected) ? Theme.colMain : Theme.colFg
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize + 4
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        Layout.fillWidth: true
                                        text: wifiSubPageItem.selectedNet ? (wifiSubPageItem.selectedNet.name || "Hidden Network") : ""
                                        color: Theme.colFg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize + 1
                                        font.weight: Font.Bold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: {
                                            if (!wifiSubPageItem.selectedNet) return ""
                                            if (wifiSubPageItem.selectedNet.connected) return "Connected to network"
                                            if (NetworkService.isSaved(wifiSubPageItem.selectedNet.name)) return "Saved network"
                                            return "Password required"
                                        }
                                        color: (wifiSubPageItem.selectedNet && wifiSubPageItem.selectedNet.connected) ? Theme.colMain : Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            // Action Buttons Row (Connect/Disconnect + Forget)
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    id: wifiPrimBtn
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    radius: 17
                                    readonly property bool isConn: Boolean(wifiSubPageItem.selectedNet && wifiSubPageItem.selectedNet.connected)
                                    readonly property bool isConnecting: wifiSubPageItem.selectedIsConnecting
                                    color: isConn
                                         ? (wifiPrimMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.08))
                                         : Theme.colMain
                                    opacity: isConnecting ? 0.85 : 1.0
                                    scale: (!isConnecting && wifiPrimMouse.pressed) ? 0.97 : 1.0
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                    Behavior on opacity { NumberAnimation { duration: 140 } }
                                    Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                                    MaterialRipple { id: wifiPrimRipple }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 6

                                        LoadingSpinner {
                                            visible: wifiPrimBtn.isConnecting
                                            running: visible
                                            size: 14
                                            strokeWidth: 2
                                            color: Theme.colOnMain
                                        }

                                        Text {
                                            text: wifiPrimBtn.isConn ? "Disconnect" : "Connect"
                                            color: wifiPrimBtn.isConn ? Theme.colFg : Theme.colOnMain
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSize - 2
                                            font.weight: Font.Bold
                                        }
                                    }

                                    MouseArea {
                                        id: wifiPrimMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: !wifiSubPageItem.selectedIsConnecting
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.BusyCursor
                                        onClicked: (m) => {
                                            wifiPrimRipple.trigger(m.x, m.y)
                                            var net = wifiSubPageItem.selectedNet
                                            if (!net) return
                                            if (net.connected) {
                                                NetworkService.connectNetwork(net)
                                            } else if (NetworkService.isSaved(net.name)) {
                                                NetworkService.connectSaved(net.name)
                                            } else if (wifiPassInput.text.length > 0) {
                                                NetworkService.connectWithPassword(net.name, wifiPassInput.text)
                                                wifiPassInput.text = ""
                                            } else {
                                                wifiPassInput.forceActiveFocus()
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    visible: wifiSubPageItem.selectedNet && (wifiSubPageItem.selectedNet.connected || NetworkService.isSaved(wifiSubPageItem.selectedNet.name))
                                    Layout.preferredWidth: 96
                                    Layout.preferredHeight: 34
                                    radius: 17
                                    color: forgetWifiMouse.containsMouse
                                         ? Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.24)
                                         : Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.14)
                                    Behavior on color { ColorAnimation { duration: 130 } }

                                    MaterialRipple { id: forgetWifiRipple; rippleColor: Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.25) }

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
                                        id: forgetWifiMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: (m) => {
                                            forgetWifiRipple.trigger(m.x, m.y)
                                            if (wifiSubPageItem.selectedNet && wifiSubPageItem.selectedNet.name) {
                                                NetworkService.forgetConnection(wifiSubPageItem.selectedNet.name)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // 2. Password Card (When selected network isn't saved)
                    Rectangle {
                        visible: wifiSubPageItem.selectedNet && !wifiSubPageItem.selectedNet.connected && !NetworkService.isSaved(wifiSubPageItem.selectedNet.name)
                        Layout.fillWidth: true
                        Layout.preferredHeight: 84
                        radius: 14
                        color: Qt.rgba(1, 1, 1, 0.055)

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 8

                            Text {
                                text: "PASSWORD REQUIRED"
                                color: Theme.colMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 3
                                font.weight: Font.Bold
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    radius: 10
                                    color: wifiPassInput.activeFocus ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.08)
                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    TextInput {
                                        id: wifiPassInput
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        verticalAlignment: TextInput.AlignVCenter
                                        echoMode: showPassCheck.checked ? TextInput.Normal : TextInput.Password
                                        color: Theme.colFg
                                        selectionColor: Theme.colMain
                                        selectedTextColor: Theme.colOnMain
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 1
                                        selectByMouse: true
                                        activeFocusOnPress: true

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: !wifiPassInput.text && !wifiPassInput.activeFocus
                                            text: "Enter Wi-Fi password..."
                                            color: Theme.colMuted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSize - 2
                                        }

                                        onAccepted: {
                                            if (wifiSubPageItem.selectedNet && wifiSubPageItem.selectedNet.name) {
                                                NetworkService.connectWithPassword(wifiSubPageItem.selectedNet.name, text)
                                                text = ""
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    id: showPassCheck
                                    Layout.preferredWidth: 34
                                    Layout.preferredHeight: 34
                                    radius: 10
                                    color: Qt.rgba(1, 1, 1, 0.08)
                                    property bool checked: false

                                    Text {
                                        anchors.centerIn: parent
                                        text: showPassCheck.checked ? "\ue8f4" : "\ue8f5"
                                        color: showPassCheck.checked ? Theme.colMain : Theme.colMuted
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize + 1
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: showPassCheck.checked = !showPassCheck.checked
                                    }
                                }
                            }
                        }
                    }

                    // 3. Auto-connect Switch Row
                    Rectangle {
                        visible: wifiSubPageItem.selectedNet && (wifiSubPageItem.selectedNet.connected || NetworkService.isSaved(wifiSubPageItem.selectedNet.name))
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        radius: 12
                        color: Qt.rgba(1, 1, 1, 0.05)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 10
                            spacing: 8

                            Text {
                                text: "\ue86a" // autorenew
                                color: Theme.colMain
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize + 1
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "Auto-connect to network"
                                color: Theme.colFg
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 2
                                font.weight: Font.DemiBold
                            }

                            MaterialSwitch {
                                checked: Boolean(NetworkService.selectedDetails.autoconnect)
                                onToggled: {
                                    if (wifiSubPageItem.selectedNet && wifiSubPageItem.selectedNet.name) {
                                        NetworkService.setAutoconnect(wifiSubPageItem.selectedNet.name, !NetworkService.selectedDetails.autoconnect)
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }
                }

                // Empty Right Panel Placeholder
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: !NetworkService.wifiEnabled || wifiSubPageItem.selectedNet === null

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
                                text: NetworkService.wifiEnabled ? "\ue1d8" : "\ue1da"
                                color: Qt.rgba(1, 1, 1, 0.22)
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 28
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: NetworkService.wifiEnabled ? "Select a Wi-Fi network" : "Wi-Fi is turned off"
                            color: Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 1
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: NetworkService.wifiEnabled ? "Connect, forget or manage auto-connect" : "Turn on Wi-Fi to browse nearby networks"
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
