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

    function commaListToArray(str) {
        return (str || "").split(",").map(s => s.trim()).filter(Boolean)
    }

    function arrayToCommaList(arr) {
        return Array.isArray(arr) ? arr.join(", ") : ""
    }

    SettingToggle { title: "Start with DND Enabled"; checked: Boolean(ConfigService.get("dndDefault", false)); onToggled: (v) => ConfigService.set("dndDefault", v) }

    SettingSelect {
        title: "Toast Position"
        currentValue: String(ConfigService.get("toastPosition", "top-center"))
        options: [
            { value: "top-left", label: "Top Left" },
            { value: "top-center", label: "Top Center" },
            { value: "top-right", label: "Top Right" }
        ]
        onSelected: (v) => ConfigService.set("toastPosition", v)
    }

    SettingText {
        title: "App Blacklist (comma-separated)"
        text: root.arrayToCommaList(ConfigService.get("notifAppBlacklist", []))
        onCommitted: (v) => ConfigService.set("notifAppBlacklist", root.commaListToArray(v))
    }

    Text { text: "OSD"; color: Theme.colMain; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize; font.weight: Font.Bold; Layout.topMargin: 6 }

    SettingToggle { title: "Enable OSD"; checked: Boolean(ConfigService.get("osdEnabled", true)); onToggled: (v) => ConfigService.set("osdEnabled", v) }
    SettingToggle { visible: Boolean(ConfigService.get("osdEnabled", true)); title: "Volume OSD"; checked: Boolean(ConfigService.get("osdVolumeEnabled", true)); onToggled: (v) => ConfigService.set("osdVolumeEnabled", v) }
    SettingToggle { visible: Boolean(ConfigService.get("osdEnabled", true)); title: "Microphone OSD"; checked: Boolean(ConfigService.get("osdMicEnabled", true)); onToggled: (v) => ConfigService.set("osdMicEnabled", v) }
    SettingToggle { visible: Boolean(ConfigService.get("osdEnabled", true)) && PowerService.isLaptop; title: "Brightness OSD"; checked: Boolean(ConfigService.get("osdBrightnessEnabled", true)); onToggled: (v) => ConfigService.set("osdBrightnessEnabled", v) }
}
