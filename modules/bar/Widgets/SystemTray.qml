pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower
import "../../../"
import "../../../functions"
import "../../../services"

Item {
    id: root

    implicitWidth: capsule.implicitWidth
    implicitHeight: capsule.implicitHeight

    readonly property int sysWidth: 20

    onKbLabelChanged: {
        if (root.kbLabel === "" || !kbCell.visible) {
            kbText.text = root.kbLabel
            return
        }
        kbSwap.restart()
    }

    property string keyboardLayout: ""
    property bool capsLock: false

    Process {
        id: kbProc
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text)
                    const kbs = data.keyboards ?? []
                    let kb = null
                    for (let i = 0; i < kbs.length; i++)
                        if (kbs[i].main === true) { kb = kbs[i]; break }
                    if (kb === null && kbs.length > 0) kb = kbs[0]
                    if (kb) {
                        root.keyboardLayout = kb.active_keymap ?? ""
                        root.capsLock = kb.capsLock === true
                    }
                } catch (e) {}
            }
        }
    }
    Process {
        id: capsProc
        command: ["sh", "-c", "grep -q '^1$' /sys/class/leds/*capslock*/brightness 2>/dev/null && echo 1 || echo 0"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.capsLock = (this.text || "").trim() === "1"
            }
        }
    }

    Component.onCompleted: {
        kbProc.running = true
        capsProc.running = true
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            if (!capsProc.running) capsProc.running = true
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") {
                const parts = event.parse(2)
                if (parts.length >= 2) root.keyboardLayout = parts[1]
                kbProc.running = true
            }
        }
    }

    readonly property string kbLabel: {
        if (keyboardLayout.length === 0) return ""
        const k = keyboardLayout.toLowerCase()
        if (k.indexOf("persian") >= 0 || k.indexOf("farsi") >= 0) return "FA"
        if (k.indexOf("english") >= 0) return "EN"
        return keyboardLayout.substring(0, 2).toUpperCase()
    }

    readonly property bool showWifi: Boolean(ConfigService.get("sysShowWifi", true))
    readonly property bool showBluetooth: Boolean(ConfigService.get("sysShowBluetooth", true))
    readonly property bool showVolume: Boolean(ConfigService.get("sysShowVolume", true))
    readonly property bool showKeyboard: Boolean(ConfigService.get("sysShowKeyboard", true))
    readonly property bool showBattery: Boolean(ConfigService.get("sysShowBattery", true))
    readonly property string batteryDisplayMode: String(ConfigService.get("batteryDisplayMode", "iconPercent"))
    readonly property bool smartHideBattery: Boolean((ConfigService.get("widgetSmartHide", {}) || {}).battery)
    readonly property bool smartHideKeyboard: Boolean((ConfigService.get("widgetSmartHide", {}) || {}).keyboard)

    property var battery: UPower.displayDevice ?? null
    readonly property bool hasBattery: (battery !== null && battery.isLaptopBattery === true)
    readonly property bool batteryCharging: (hasBattery && battery.state === UPowerDeviceState.Charging)
    readonly property int batteryPercent: (hasBattery ? Math.round(battery.percentage * 100) : 0)
    readonly property bool batteryVisible: hasBattery && showBattery && !(smartHideBattery && batteryPercent >= 98 && !PowerService.isOnBattery)

    readonly property string batteryIcon: {
        if (!hasBattery) return ""
        if (batteryCharging) return "\uf250"
        if (batteryPercent >= 95) return "\uf307"
        if (batteryPercent >= 80) return "\uf308"
        if (batteryPercent >= 65) return "\uf309"
        if (batteryPercent >= 50) return "\uf30a"
        if (batteryPercent >= 35) return "\uf30b"
        if (batteryPercent >= 20) return "\uf30c"
        return "\uf30d"
    }

    readonly property color batteryColor: {
        if (!hasBattery) return Theme.colFg
        if (batteryPercent <= 15 && !batteryCharging) return Theme.colError
        return Theme.colFg
    }

    Capsule {
        id: capsule
        scale: trayMouseArea.containsMouse ? 1.03 : 1.0
        hovered: trayMouseArea.containsMouse
        active: Barmenu.isOpen && Barmenu.currentTab === "control"
        Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 120 } }

        RowLayout {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Text {
                visible: root.showWifi
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: root.sysWidth - 2
                text: {
                    if (!NetworkService.activeConnection) return "\ue1da"
                    if (NetworkService.activeConnection.type === "wired") return "\ueb2f"
                    return "\ue1d8"
                }
                color: NetworkService.activeConnection ? Theme.colFg : Theme.colMuted
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSize + 3
            }

            Text {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: root.sysWidth - 6
                visible: root.showBluetooth && BluetoothService.enabled
                text: BluetoothService.hasConnectedDevice ? "\ue1a8" : "\ue1a7"
                color: Theme.colMuted
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSize + 3
            }

            Text {
                visible: root.showVolume
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: root.sysWidth
                text: AudioService.muted ? "\ue04f"
                     : (AudioService.volumePercent === 0 ? "\ue04e"
                     : (AudioService.volumePercent < 50 ? "\ue04d" : "\ue050"))
                color: AudioService.muted ? Theme.colMuted : Theme.colFg
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSize + 4
            }

            Item {
                id: kbCell
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: root.sysWidth
                Layout.preferredHeight: kbText.implicitHeight
                visible: root.showKeyboard && root.kbLabel !== "" && !(root.smartHideKeyboard && root.kbLabel === "EN")

                Text {
                    id: kbText
                    anchors.centerIn: parent
                    text: ""
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 2
                    font.bold: true
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: kbText.bottom
                    anchors.topMargin: 2
                    width: 12
                    height: 2
                    radius: 1
                    color: Theme.colFg
                    opacity: root.capsLock ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                }

                SequentialAnimation {
                    id: kbSwap
                    ParallelAnimation {
                        NumberAnimation { target: kbText; property: "opacity"; to: 0; duration: 110; easing.type: Easing.InQuad }
                        NumberAnimation { target: kbText; property: "scale"; to: 0.85; duration: 110; easing.type: Easing.InQuad }
                    }
                    ScriptAction {
                        script: {
                            kbText.text = root.kbLabel
                        }
                    }
                    ParallelAnimation {
                        NumberAnimation { target: kbText; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic }
                        NumberAnimation { target: kbText; property: "scale"; to: 1; duration: 220; easing.type: Easing.OutCubic }
                    }
                }
            }

            RowLayout {
                visible: root.batteryVisible
                spacing: 4

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: root.batteryIcon
                    color: root.batteryColor
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSize + 5
                }
                Text {
                    visible: root.batteryDisplayMode !== "icon"
                    Layout.alignment: Qt.AlignVCenter
                    text: root.batteryPercent + "%"
                    color: root.batteryColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 2
                    font.bold: true
                }
                Text {
                    visible: root.batteryDisplayMode === "full" && PowerService.timeRemainingText !== ""
                    Layout.alignment: Qt.AlignVCenter
                    text: "· " + PowerService.timeRemainingText
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 3
                }
            }
        }
    }

    MouseArea {
        id: trayMouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton

        onClicked: (mouse) => {
            capsule.triggerRipple(mouse.x, mouse.y)
            if (mouse.button === Qt.MiddleButton)
                AudioService.toggleMute()
            else
                Barmenu.toggle("control")
        }

        onWheel: (wheel) => {
            const step = Number(ConfigService.get("volumeStep", 5))
            if (wheel.angleDelta.y > 0)
                AudioService.setVolume(AudioService.volumePercent + step)
            else
                AudioService.setVolume(AudioService.volumePercent - step)
        }
    }
}
