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

    Text { text: "Weather & Calendar"; color: Theme.colMain; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize; font.weight: Font.Bold }

    SettingText {
        title: "Weather City"
        text: ConfigService.weatherCity
        onCommitted: (v) => {
            ConfigService.set("weatherCity", v || "Tehran")
            WeatherService.refresh()
        }
    }

    SettingSelect {
        title: "Temperature Unit"
        currentValue: ConfigService.tempUnit
        options: [
            { value: "celsius", label: "Celsius (°C)" },
            { value: "fahrenheit", label: "Fahrenheit (°F)" }
        ]
        onSelected: (v) => {
            ConfigService.set("tempUnit", v)
            WeatherService.refresh()
        }
    }

    SettingSelect {
        title: "First Day of Week"
        currentValue: String(ConfigService.get("weekStartsOn", "sun"))
        options: [
            { value: "sun", label: "Sunday" },
            { value: "mon", label: "Monday" },
            { value: "sat", label: "Saturday" }
        ]
        onSelected: (v) => ConfigService.set("weekStartsOn", v)
    }

    SettingToggle {
        title: "Show Jalali Date"
        description: "Displays the Jalali date in small text underneath the calendar header."
        checked: Boolean(ConfigService.get("showJalaliDate", false))
        onToggled: (v) => ConfigService.set("showJalaliDate", v)
    }

    Text { text: "Wallpapers"; color: Theme.colMain; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize; font.weight: Font.Bold; Layout.topMargin: 6 }

    SettingText {
        title: "Wallpapers Directory"
        text: ConfigService.wallpaperDir
        onCommitted: (v) => ConfigService.set("wallpaperDir", v || "~/Wallpapers")
    }

    SettingSelect {
        title: "awww Transition"
        currentValue: String(ConfigService.get("awwwTransition", "grow"))
        options: [
            { value: "grow", label: "Grow" },
            { value: "fade", label: "Fade" },
            { value: "wipe", label: "Wipe" },
            { value: "wave", label: "Wave" },
            { value: "outer", label: "Outer" }
        ]
        onSelected: (v) => ConfigService.set("awwwTransition", v)
    }

    SettingToggle {
        title: "Auto-run Matugen on Wallpaper Change"
        checked: Boolean(ConfigService.get("autoMatugen", true))
        onToggled: (v) => ConfigService.set("autoMatugen", v)
    }

    Text { text: "Overview"; color: Theme.colMain; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize; font.weight: Font.Bold; Layout.topMargin: 6 }

    SettingSlider {
        title: "Overview Scale"
        value: Number(ConfigService.get("overviewScale", 0.16))
        from: 0.10; to: 0.28; stepSize: 0.01; decimals: 2
        onEdited: (v) => ConfigService.set("overviewScale", v)
    }
}
