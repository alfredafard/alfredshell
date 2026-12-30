pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../"
import "../../../"
import "../../../functions"
import "../../../services"

ColumnLayout {
    id: root
    Layout.fillWidth: true
    spacing: 10

    Text { text: "Media & Audio"; color: Theme.colMain; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize; font.weight: Font.Bold }

    SettingSlider {
        title: "Volume Step"
        value: Number(ConfigService.get("volumeStep", 5))
        from: 1; to: 15; stepSize: 1; suffix: "%"
        onEdited: (v) => ConfigService.set("volumeStep", Math.round(v))
    }

    SettingToggle {
        title: "Wavy Media Progress Bar"
        checked: Boolean(ConfigService.get("mediaWavyBar", true))
        onToggled: (v) => ConfigService.set("mediaWavyBar", v)
    }

    SettingToggle {
        title: "Cava Visualizer"
        checked: Boolean(ConfigService.get("cavaEnabled", true))
        onToggled: (v) => ConfigService.set("cavaEnabled", v)
    }

    SettingSlider {
        visible: Boolean(ConfigService.get("cavaEnabled", true))
        title: "Cava Sensitivity"
        value: Number(ConfigService.get("cavaSensitivity", 100))
        from: 20; to: 250; stepSize: 10; suffix: "%"
        onEdited: (v) => ConfigService.set("cavaSensitivity", Math.round(v))
    }

    Text { text: "Launcher & Screenshots"; color: Theme.colMain; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize; font.weight: Font.Bold; Layout.topMargin: 6 }

    SettingToggle { title: "Wallpapers (?w)"; checked: Boolean(ConfigService.get("launcherEnableWallpapers", true)); onToggled: (v) => ConfigService.set("launcherEnableWallpapers", v) }
    SettingToggle { title: "Clipboard (?c)"; checked: Boolean(ConfigService.get("launcherEnableClipboard", true)); onToggled: (v) => ConfigService.set("launcherEnableClipboard", v) }
    SettingToggle { title: "Emojis (?e)"; checked: Boolean(ConfigService.get("launcherEnableEmojis", true)); onToggled: (v) => ConfigService.set("launcherEnableEmojis", v) }
    SettingToggle { title: "Files (!)"; checked: Boolean(ConfigService.get("launcherEnableFiles", true)); onToggled: (v) => ConfigService.set("launcherEnableFiles", v) }
    SettingToggle { title: "Web Search (@)"; checked: Boolean(ConfigService.get("launcherEnableWeb", true)); onToggled: (v) => ConfigService.set("launcherEnableWeb", v) }
    SettingToggle { title: "Calculator (=)"; checked: Boolean(ConfigService.get("launcherEnableCalc", true)); onToggled: (v) => ConfigService.set("launcherEnableCalc", v) }

    Text { text: "Clipboard"; color: Theme.colMain; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize; font.weight: Font.Bold; Layout.topMargin: 6 }

    SettingSlider {
        title: "Clipboard History Limit"
        value: Number(ConfigService.get("cliphistMaxItems", 50))
        from: 10; to: 200; stepSize: 10
        onEdited: (v) => ConfigService.set("cliphistMaxItems", Math.round(v))
    }

    SettingToggle {
        title: "Show Image Previews"
        checked: Boolean(ConfigService.get("cliphistShowImages", true))
        onToggled: (v) => ConfigService.set("cliphistShowImages", v)
    }

    SettingToggle {
        title: "Show Clear All Button"
        checked: Boolean(ConfigService.get("cliphistShowClearButton", true))
        onToggled: (v) => ConfigService.set("cliphistShowClearButton", v)
    }

    SettingToggle {
        title: "Show Delete Button per Item"
        checked: Boolean(ConfigService.get("cliphistShowDeleteButton", true))
        onToggled: (v) => ConfigService.set("cliphistShowDeleteButton", v)
    }

    SettingSlider {
        title: "Preview Text Lines"
        value: Number(ConfigService.get("cliphistMaxTextLines", 2))
        from: 1; to: 4; stepSize: 1
        onEdited: (v) => ConfigService.set("cliphistMaxTextLines", Math.round(v))
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        property bool justCleared: false
        Timer {
            id: clearHintTimer
            interval: 1800
            onTriggered: parent.justCleared = false
        }
        Rectangle {
            implicitWidth: clearClipLbl.implicitWidth + 24
            implicitHeight: 32
            radius: 10
            color: clearClipMouse.containsMouse ? Theme.withOpacity(Theme.colError, 0.25) : Qt.rgba(1, 1, 1, 0.07)
            Text {
                id: clearClipLbl
                anchors.centerIn: parent
                text: "Clear Clipboard History"
                color: clearClipMouse.containsMouse ? Theme.colError : Theme.colFg
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }
            MouseArea {
                id: clearClipMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    ClipboardService.clearAll()
                    parent.parent.justCleared = true
                    clearHintTimer.restart()
                }
            }
        }
        Text {
            visible: parent.justCleared
            text: "Cleared!"
            color: Theme.colMain
            font.family: Theme.fontFamily
            font.pixelSize: 11
        }
    }

    Text { text: "Screenshots"; color: Theme.colMain; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize; font.weight: Font.Bold; Layout.topMargin: 6 }

    SettingText {
        title: "Screenshot Directory"
        text: String(ConfigService.get("screenshotDir", "~/Pictures/Screenshots"))
        onCommitted: (v) => ConfigService.set("screenshotDir", v || "~/Pictures/Screenshots")
    }

    SettingSelect {
        title: "Annotation Tool"
        currentValue: String(ConfigService.get("screenshotAnnotateTool", "none"))
        options: [
            { value: "none", label: "None" },
            { value: "swappy", label: "Swappy" },
            { value: "satty", label: "Satty" }
        ]
        onSelected: (v) => ConfigService.set("screenshotAnnotateTool", v)
    }
}
