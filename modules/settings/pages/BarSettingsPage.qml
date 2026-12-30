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

    BarLayoutEditor {}

    SettingSelect {
        title: "Bar Position"
        currentValue: String(ConfigService.get("barPosition", "top"))
        options: [
            { value: "top", label: "Top" },
            { value: "bottom", label: "Bottom" }
        ]
        onSelected: (v) => ConfigService.set("barPosition", v)
    }

    SettingSelect {
        title: "Bar Style"
        description: "Minimal attaches cleanly to the top edge; Islands separates each widget with no borders."
        currentValue: String(ConfigService.get("barStyle", "attached")) === "islands" ? "islands" : "attached"
        options: [
            { value: "attached", label: "Minimal (Default)" },
            { value: "islands", label: "Islands" }
        ]
        onSelected: (v) => {
            ConfigService.setMany({
                barStyle: v,
                barMarginH: v === "islands" ? 12 : 0,
                barMarginV: v === "islands" ? 8 : 0
            })
        }
    }

    SettingSlider {
        title: "Bar Height"
        value: ConfigService.barHeight
        from: 34; to: 76; stepSize: 1; suffix: "px"
        onEdited: (v) => ConfigService.set("barHeight", Math.round(v))
    }

    SettingSlider {
        visible: String(ConfigService.get("barStyle", "attached")) === "islands"
        title: "Horizontal Margin"
        value: Number(ConfigService.get("barMarginH", 12))
        from: 0; to: 40; stepSize: 1; suffix: "px"
        onEdited: (v) => ConfigService.set("barMarginH", Math.round(v))
    }

    SettingSlider {
        visible: String(ConfigService.get("barStyle", "attached")) === "islands"
        title: "Vertical Margin"
        value: Number(ConfigService.get("barMarginV", 8))
        from: 0; to: 24; stepSize: 1; suffix: "px"
        onEdited: (v) => ConfigService.set("barMarginV", Math.round(v))
    }

    SettingToggle {
        title: "Auto-Hide Bar"
        checked: Boolean(ConfigService.get("barAutoHide", false))
        onToggled: (v) => ConfigService.set("barAutoHide", v)
    }

    SettingToggle {
        visible: String(ConfigService.get("barStyle", "attached")) === "attached"
        title: "Bar Screen Corners"
        description: "Classic GNOME-style inverted corners at the left and right edges of the bar."
        checked: Boolean(ConfigService.get("barScreenCorners", false))
        onToggled: (v) => ConfigService.set("barScreenCorners", v)
    }

    SettingToggle {
        title: "Multi-Monitor Bar"
        checked: Boolean(ConfigService.get("multiMonitorBar", false))
        onToggled: (v) => ConfigService.set("multiMonitorBar", v)
    }

    Text {
        text: "Barmenu Tabs"
        color: Theme.colMain
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Bold
        Layout.topMargin: 6
    }

    Repeater {
        model: [
            { id: "dashboard", label: "Dashboard" },
            { id: "control", label: "Control Center" },
            { id: "media", label: "Media" },
            { id: "calendar", label: "Calendar" }
        ]
        delegate: SettingToggle {
            required property var modelData
            title: modelData.label
            checked: (ConfigService.get("barmenuDisabledTabs", []) || []).indexOf(modelData.id) === -1
            onToggled: (enabled) => {
                const cur = (ConfigService.get("barmenuDisabledTabs", []) || []).slice()
                const idx = cur.indexOf(modelData.id)
                if (!enabled && idx === -1) cur.push(modelData.id)
                else if (enabled && idx !== -1) cur.splice(idx, 1)
                ConfigService.set("barmenuDisabledTabs", cur)
            }
        }
    }
}
