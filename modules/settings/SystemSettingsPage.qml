pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../"
import "../../functions"
import "../../services"

ColumnLayout {
    id: root

    signal openWizardRequested()

    property bool sanitizeExport: true
    property string exportBuffer: ""
    property string newPresetName: ""
    property string copiedHint: ""

    spacing: 12

    Process {
        id: clipProc
    }

    function copyText(txt, label) {
        clipProc.running = false
        clipProc.command = ["wl-copy", txt]
        clipProc.running = true
        root.copiedHint = label || "Copied to clipboard!"
        hintClear.restart()
    }

    Timer {
        id: hintClear
        interval: 2200
        repeat: false
        onTriggered: root.copiedHint = ""
    }

    // Status Toast
    Rectangle {
        visible: root.copiedHint !== "" || ConfigService.lastSaveMessage !== ""
        Layout.fillWidth: true
        Layout.preferredHeight: 32
        radius: 10
        color: Theme.withOpacity(Theme.colMain, 0.16)

        Text {
            anchors.centerIn: parent
            text: root.copiedHint !== "" ? root.copiedHint : ConfigService.lastSaveMessage
            color: Theme.colMain
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }

    // Section 1: Quick Actions
    Text {
        text: "Shell & Setup"
        color: Theme.colMain
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Bold
    }

    Flow {
        Layout.fillWidth: true
        spacing: 8

        Repeater {
            model: [
                { id: "wizard", label: "Run Setup Wizard", icon: "\ue87a" },
                { id: "reload", label: "Reload Shell", icon: "\ue5d5" },
                { id: "undo", label: "Undo Last Change", icon: "\ue166" },
                { id: "backup", label: "Create Backup", icon: "\ue161" },
                { id: "reset", label: "Reset All Defaults", icon: "\ue8ba" }
            ]

            delegate: Rectangle {
                id: actBtn
                required property var modelData
                implicitWidth: actRow.implicitWidth + 24
                implicitHeight: 34
                radius: 12
                color: actBtn.modelData.id === "reset"
                     ? (actMouse.containsMouse ? Theme.withOpacity(Theme.colError, 0.3) : Theme.withOpacity(Theme.colError, 0.15))
                     : (actMouse.containsMouse ? Theme.colMain : Qt.rgba(1, 1, 1, 0.08))

                RowLayout {
                    id: actRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: actBtn.modelData.icon
                        color: actBtn.modelData.id === "reset" ? Theme.colError : (actMouse.containsMouse ? Theme.colOnMain : Theme.colMain)
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 15
                    }
                    Text {
                        text: actBtn.modelData.label
                        color: actBtn.modelData.id === "reset" ? Theme.colError : (actMouse.containsMouse ? Theme.colOnMain : Theme.colFg)
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    id: actMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const a = actBtn.modelData.id
                        if (a === "wizard") root.openWizardRequested()
                        else if (a === "reload") ConfigService.reloadShell()
                        else if (a === "undo") ConfigService.undoLastChange()
                        else if (a === "backup") { ConfigService.backupConfigNow(); root.copiedHint = "Backup created" ; hintClear.restart() }
                        else if (a === "reset") ConfigService.resetAll()
                    }
                }
            }
        }
    }

    // Section 2: Save / Export / Import
    Text {
        text: "Export / Import Config (GitHub Ready)"
        color: Theme.colMain
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Bold
        Layout.topMargin: 6
    }

    SettingToggle {
        title: "Sanitize on Export"
        description: "Strip personal city, wallpaper/screenshot paths, and custom widgets before sharing on GitHub."
        checked: root.sanitizeExport
        onToggled: (v) => root.sanitizeExport = v
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Rectangle {
            Layout.preferredHeight: 32
            Layout.preferredWidth: 160
            radius: 10
            color: expMouse.containsMouse ? Theme.colMain : Theme.withOpacity(Theme.colMain, 0.2)
            Text {
                anchors.centerIn: parent
                text: "Copy Export JSON"
                color: expMouse.containsMouse ? Theme.colOnMain : Theme.colMain
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            MouseArea {
                id: expMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const json = ConfigService.exportConfigJson(root.sanitizeExport)
                    root.exportBuffer = json
                    root.copyText(json, root.sanitizeExport ? "Sanitized config copied!" : "Full config copied!")
                }
            }
        }

        Rectangle {
            Layout.preferredHeight: 32
            Layout.preferredWidth: 140
            radius: 10
            color: impMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08)
            Text {
                anchors.centerIn: parent
                text: "Import from Box"
                color: Theme.colFg
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }
            MouseArea {
                id: impMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ConfigService.importConfigJson(importField.text)
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 110
        radius: 12
        color: Qt.rgba(1, 1, 1, 0.04)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.08)

        Flickable {
            anchors.fill: parent
            anchors.margins: 8
            contentWidth: width
            contentHeight: importField.contentHeight
            clip: true

            TextEdit {
                id: importField
                width: parent.width
                color: Theme.colFg
                font.family: "monospace"
                font.pixelSize: 11
                wrapMode: TextEdit.WrapAnywhere
                selectByMouse: true
                text: root.exportBuffer
            }
        }
    }

    // Backups
    Text {
        visible: ConfigService.backupFiles.length > 0
        text: "Recent Backups (auto-kept last 3)"
        color: Theme.colMain
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Bold
        Layout.topMargin: 6
    }

    Repeater {
        model: ConfigService.backupFiles
        delegate: SettingRow {
            required property string modelData
            compact: true
            title: modelData.split("/").pop()
            description: modelData

            Rectangle {
                implicitWidth: 74
                implicitHeight: 28
                radius: 9
                color: resMouse.containsMouse ? Theme.colMain : Theme.withOpacity(Theme.colMain, 0.18)
                Text {
                    anchors.centerIn: parent
                    text: "Restore"
                    color: resMouse.containsMouse ? Theme.colOnMain : Theme.colMain
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: resMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ConfigService.restoreBackup(modelData)
                }
            }
        }
    }

    // Section 3: Debug / Test Actions
    Text {
        text: "Debug & Live Tests"
        color: Theme.colMain
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Bold
        Layout.topMargin: 6
    }

    Flow {
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: [
                { label: "Audio", ok: AudioService.audioSink !== null, val: AudioService.volumePercent + "%" + (AudioService.muted ? " (muted)" : "") },
                { label: "Network", ok: NetworkService.isConnected, val: NetworkService.isConnected ? "Connected" : "Offline" },
                { label: "Bluetooth", ok: BluetoothService.enabled, val: BluetoothService.enabled ? (BluetoothService.hasConnectedDevice ? "Connected" : "On") : "Off" },
                { label: "MPRIS", ok: MprisService.hasMedia, val: MprisService.isPlaying ? "Playing" : (MprisService.hasMedia ? "Paused" : "Idle") },
                { label: "Weather", ok: !WeatherService.hasError, val: WeatherService.temp + WeatherService.tempUnitSymbol },
                { label: "Power", ok: true, val: (PowerService.isLaptop && PowerService.hardwareHasBattery) ? (PowerService.batteryPercent + "% (" + PowerService.powerProfile + ")") : "Desktop" }
            ]
            delegate: Rectangle {
                required property var modelData
                implicitWidth: stLbl.implicitWidth + 16
                implicitHeight: 24
                radius: 12
                color: modelData.ok ? Qt.rgba(Theme.colMain.r, Theme.colMain.g, Theme.colMain.b, 0.14) : Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.14)
                Text {
                    id: stLbl
                    anchors.centerIn: parent
                    text: modelData.label + ": " + modelData.val
                    color: modelData.ok ? Theme.colFg : Theme.colError
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }
            }
        }
    }

    Flow {
        Layout.fillWidth: true
        spacing: 8

        Repeater {
            model: (PowerService.isLaptop && PowerService.hardwareHasBattery) ? [
                { id: "notif", label: "Test Notification" },
                { id: "volosd", label: "Test Volume OSD" },
                { id: "micosd", label: "Test Mic OSD" },
                { id: "brightosd", label: "Test Brightness OSD" },
                { id: "weather", label: "Refresh Weather" },
                { id: "deps", label: "Re-scan Dependencies" }
            ] : [
                { id: "notif", label: "Test Notification" },
                { id: "volosd", label: "Test Volume OSD" },
                { id: "micosd", label: "Test Mic OSD" },
                { id: "weather", label: "Refresh Weather" },
                { id: "deps", label: "Re-scan Dependencies" }
            ]
            delegate: Rectangle {
                required property var modelData
                implicitWidth: tLbl.implicitWidth + 20
                implicitHeight: 30
                radius: 10
                color: tMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08)

                Text {
                    id: tLbl
                    anchors.centerIn: parent
                    text: modelData.label
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
                MouseArea {
                    id: tMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const id = modelData.id
                        if (id === "notif") Quickshell.execDetached(["notify-send", "-a", "QuickShell", "Test Notification", "Settings live test notification"])
                        else if (id === "volosd") ConfigService.testOsdRequested("volume")
                        else if (id === "micosd") ConfigService.testOsdRequested("mic")
                        else if (id === "brightosd") ConfigService.testOsdRequested("brightness")
                        else if (id === "weather") WeatherService.refresh()
                        else if (id === "deps") DependencyService.checkAll()
                    }
                }
            }
        }
    }

    // Section 4: IPC & Hyprland Keybinds Helper
    Text {
        text: "IPC Commands & Hyprland Lua Snippets"
        color: Theme.colMain
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Bold
        Layout.topMargin: 6
    }

    Repeater {
        model: [
            { label: "Toggle Settings", cmd: 'hl.bind("SUPER + I", hl.dsp.exec_cmd("qs ipc call settings toggle"))' },
            { label: "Toggle Scratchpad", cmd: 'hl.bind("SUPER + S", hl.dsp.workspace.toggle_special("magic"))' },
            { label: "Move to Scratchpad", cmd: 'hl.bind("SUPER + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))' },
            { label: "Toggle Caffeine", cmd: 'hl.bind("SUPER + ALT + C", hl.dsp.exec_cmd("qs ipc call caffeine toggle"))' },
            { label: "Launcher", cmd: 'hl.bind("SUPER + R", hl.dsp.exec_cmd("qs ipc call launcher toggle"))' }
        ]
        delegate: SettingRow {
            required property var modelData
            compact: true
            title: modelData.label
            description: modelData.cmd

            Rectangle {
                implicitWidth: 60
                implicitHeight: 26
                radius: 8
                color: cMouse.containsMouse ? Theme.colMain : Theme.withOpacity(Theme.colMain, 0.18)
                Text {
                    anchors.centerIn: parent
                    text: "Copy"
                    color: cMouse.containsMouse ? Theme.colOnMain : Theme.colMain
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: cMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.copyText(modelData.cmd, "Copied snippet for " + modelData.label)
                }
            }
        }
    }

    // Section 5: Dependency Health Check
    Text {
        text: "Dependencies (" + DependencyService.installedCount + " / " + DependencyService.totalCount + " installed)"
        color: Theme.colMain
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Bold
        Layout.topMargin: 6
    }

    Repeater {
        model: DependencyService.results
        delegate: SettingRow {
            required property var modelData
            compact: true
            title: (modelData.installed ? "✓ " : "✗ ") + modelData.label
            description: modelData.desc + (modelData.installed ? "" : "  •  Install: sudo pacman -S " + modelData.pkg)
            badge: modelData.installed ? "OK" : (modelData.required ? "REQ" : "OPT")
        }
    }
}
