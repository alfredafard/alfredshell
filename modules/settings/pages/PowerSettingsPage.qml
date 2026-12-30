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

    SettingRow {
        title: "Battery Status"
        description: PowerService.hardwareHasBattery
            ? (PowerService.batteryPercent + "%  •  " + PowerService.timeRemainingText + "  •  Health: " + PowerService.batteryHealth + "%" + (PowerService.chargeThreshold > 0 ? ("  •  Limit: " + PowerService.chargeThreshold + "%") : ""))
            : "Simulated laptop mode."
        badge: PowerService.charging ? "AC" : "BAT"
    }

    SettingSlider {
        visible: PowerService.brightnessAvailable
        title: "Screen Brightness"
        value: PowerService.brightnessPercent
        from: 5; to: 100; stepSize: 5; suffix: "%"
        onEdited: (v) => PowerService.setBrightness(v)
    }

    SettingSelect {
        visible: PowerService.powerProfilesAvailable
        title: "Power Profile"
        currentValue: PowerService.powerProfile
        options: [
            { value: "power-saver", label: "Power Saver" },
            { value: "balanced", label: "Balanced" },
            { value: "performance", label: "Performance" }
        ]
        onSelected: (v) => PowerService.setPowerProfile(v)
    }

    SettingToggle {
        visible: PowerService.powerProfilesAvailable
        title: "Auto-switch Profile AC ↔ Battery"
        checked: Boolean(ConfigService.get("autoPowerProfileSwitch", false))
        onToggled: (v) => ConfigService.set("autoPowerProfileSwitch", v)
    }

    SettingSlider {
        title: "Low Battery Warning"
        value: Number(ConfigService.get("lowBatteryPercent", 20))
        from: 10; to: 40; stepSize: 5; suffix: "%"
        onEdited: (v) => ConfigService.set("lowBatteryPercent", Math.round(v))
    }

    SettingSlider {
        title: "Critical Battery Warning"
        value: Number(ConfigService.get("criticalBatteryPercent", 10))
        from: 5; to: 20; stepSize: 1; suffix: "%"
        onEdited: (v) => ConfigService.set("criticalBatteryPercent", Math.round(v))
    }

    SettingToggle {
        title: "Enable hypridle Timeout"
        checked: Boolean(ConfigService.get("idleEnabled", true))
        onToggled: (v) => ConfigService.set("idleEnabled", v)
    }

    SettingSlider {
        title: "AC Screen-Off Timeout"
        value: Number(ConfigService.get("idleTimeoutMinutes", 15))
        from: 0; to: 60; stepSize: 1; suffix: "m"
        onEdited: (v) => ConfigService.set("idleTimeoutMinutes", Math.round(v))
    }

    SettingSlider {
        title: "Battery Screen-Off Timeout"
        value: Number(ConfigService.get("idleBatteryTimeoutMinutes", 7))
        from: 0; to: 30; stepSize: 1; suffix: "m"
        onEdited: (v) => ConfigService.set("idleBatteryTimeoutMinutes", Math.round(v))
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Rectangle {
            Layout.preferredHeight: 34
            Layout.preferredWidth: 190
            radius: 10
            color: applyIdleMouse.containsMouse ? Theme.colMain : Theme.withOpacity(Theme.colMain, 0.2)
            Text {
                anchors.centerIn: parent
                text: "Write & Restart hypridle"
                color: applyIdleMouse.containsMouse ? Theme.colOnMain : Theme.colMain
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            MouseArea {
                id: applyIdleMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: PowerService.applyHypridleConfig(true)
            }
        }
        Text {
            Layout.fillWidth: true
            text: PowerService.lastIdleStatus
            color: Theme.colMuted
            font.family: Theme.fontFamily
            font.pixelSize: 11
        }
    }
}
