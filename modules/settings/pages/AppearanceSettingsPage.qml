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

    Text {
        text: "Theme Presets"
        color: Theme.colMain
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Bold
    }

    Flow {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: ["minimal", "islands"]
            delegate: Rectangle {
                required property string modelData
                readonly property var p: ConfigService.builtInPresets[modelData]
                implicitWidth: prCol.implicitWidth + 28
                implicitHeight: 52
                radius: 14
                color: prMouse.containsMouse ? Theme.withOpacity(Theme.colMain, 0.2) : Qt.rgba(1, 1, 1, 0.05)
                border.width: 1
                border.color: prMouse.containsMouse ? Theme.colMain : Qt.rgba(1, 1, 1, 0.08)
                ColumnLayout {
                    id: prCol
                    anchors.centerIn: parent
                    spacing: 1
                    Text {
                        text: p.label
                        color: Theme.colFg
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: p.desc
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }
                MouseArea {
                    id: prMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ConfigService.applyPreset(modelData)
                }
            }
        }
    }

    SettingSlider {
        title: "UI Scale"
        value: ConfigService.realScale
        from: 0.75; to: 1.4; stepSize: 0.05; decimals: 2; suffix: "x"
        onEdited: (v) => ConfigService.set("realScale", v)
    }

    SettingSelect {
        title: "Font Family"
        currentValue: ConfigService.fontFamily
        options: DependencyService.installedFonts.slice(0, 8).map(f => ({ value: f, label: f }))
        onSelected: (v) => ConfigService.set("fontFamily", v)
    }

    SettingSlider {
        title: "Base Font Size"
        value: ConfigService.fontSize
        from: 10; to: 20; stepSize: 1; suffix: "px"
        onEdited: (v) => ConfigService.set("fontSize", Math.round(v))
    }

    SettingSlider {
        title: "Rounding"
        value: ConfigService.rounding
        from: 0; to: 32; stepSize: 1; suffix: "px"
        onEdited: (v) => {
            const r = Math.round(v)
            ConfigService.setMany({ rounding: r, panelrounding: r })
        }
    }

    SettingSlider {
        title: "Background Opacity (Transparency)"
        description: "Lower values make the bar, islands and menus translucent."
        value: ConfigService.panelOpacity
        from: 0.45; to: 1.0; stepSize: 0.02; decimals: 2
        onEdited: (v) => ConfigService.set("panelOpacity", v)
    }

    SettingSelect {
        title: "Color Source"
        currentValue: ConfigService.colorSource
        options: [
            { value: "matugen", label: "Matugen" },
            { value: "manual", label: "Manual Accent" }
        ]
        onSelected: (v) => ConfigService.set("colorSource", v)
    }

    SettingText {
        visible: ConfigService.colorSource === "manual"
        title: "Manual Accent Color"
        text: ConfigService.manualAccent
        inputWidth: 140
        onCommitted: (v) => ConfigService.set("manualAccent", v || "#a1cafd")
    }

    Text {
        text: "Shell Blur (Hyprland)"
        color: Theme.colMain
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Bold
        Layout.topMargin: 8
    }

    SettingToggle {
        title: "Enable Shell Blur"
        description: "Applies translucency and Hyprland blur across bar, islands, menus, OSD, overview & launcher."
        checked: Boolean(ConfigService.get("shellBlurEnabled", false))
        onToggled: (v) => ConfigService.set("shellBlurEnabled", v)
    }

    SettingSelect {
        title: "Blur Variant"
        currentValue: String(ConfigService.get("shellBlurVariant", "frost"))
        options: [
            { value: "kawase", label: "Kawase" },
            { value: "frost", label: "Frost" },
            { value: "acrylic", label: "Acrylic" },
            { value: "haze", label: "Haze" }
        ]
        onSelected: (v) => ConfigService.set("shellBlurVariant", v)
    }

    SettingSlider {
        title: "Blur Size"
        value: Number(ConfigService.get("shellBlurSize", 7))
        from: 1; to: 20; stepSize: 1; suffix: "px"
        onEdited: (v) => ConfigService.set("shellBlurSize", Math.round(v))
    }

    SettingSlider {
        title: "Blur Passes"
        value: Number(ConfigService.get("shellBlurPasses", 4))
        from: 1; to: 6; stepSize: 1
        onEdited: (v) => ConfigService.set("shellBlurPasses", Math.round(v))
    }

    SettingSlider {
        title: "Blur Vibrancy"
        value: Number(ConfigService.get("shellBlurVibrancy", 0.22))
        from: 0.0; to: 1.0; stepSize: 0.02; decimals: 2
        onEdited: (v) => ConfigService.set("shellBlurVibrancy", v)
    }

    Flow {
        Layout.fillWidth: true
        spacing: 8

        Rectangle {
            implicitWidth: addBlurLbl.implicitWidth + 24
            implicitHeight: 34
            radius: 10
            color: addBlurMouse.containsMouse ? Theme.colMain : Theme.withOpacity(Theme.colMain, 0.2)
            Text {
                id: addBlurLbl
                anchors.centerIn: parent
                text: "Add / Update Blur in hyprland.lua"
                color: addBlurMouse.containsMouse ? Theme.colOnMain : Theme.colMain
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            MouseArea {
                id: addBlurMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: HyprSyncService.writeBlurToHyprlandLua()
            }
        }

        Rectangle {
            implicitWidth: rmBlurLbl.implicitWidth + 24
            implicitHeight: 34
            radius: 10
            color: rmBlurMouse.containsMouse ? Theme.withOpacity(Theme.colError, 0.25) : Qt.rgba(1, 1, 1, 0.07)
            Text {
                id: rmBlurLbl
                anchors.centerIn: parent
                text: "Remove from hyprland.lua"
                color: rmBlurMouse.containsMouse ? Theme.colError : Theme.colFg
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }
            MouseArea {
                id: rmBlurMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: HyprSyncService.removeBlurFromHyprlandLua()
            }
        }
    }

    Text {
        visible: HyprSyncService.lastBlurStatus !== ""
        text: HyprSyncService.lastBlurStatus
        color: Theme.colMuted
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }
}
