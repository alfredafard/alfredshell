pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../"
import "../../services"

FloatingWindow {
    id: root

    property bool active: false
    property int step: 0
    readonly property int totalSteps: 4

    visible: active
    title: "QuickShell First-Run Setup"
    implicitWidth: 660
    implicitHeight: 500
    minimumSize: Qt.size(520, 400)
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        color: Theme.colPanelBg
    }

    function openWizard() {
        root.step = 0
        DependencyService.checkAll()
        root.active = true
    }

    function finish() {
        ConfigService.set("setupCompleted", true)
        ConfigService.saveNow()
        root.active = false
    }

    // Centered responsive container so fullscreen/tiled windows never stretch controls apart
    ColumnLayout {
        id: wizardFrame
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 680)
        height: Math.max(320, Math.min(parent.height - 48, 680))
        spacing: 16

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 38
                Layout.preferredHeight: 38
                radius: 12
                color: Theme.withOpacity(Theme.colMain, 0.18)

                Text {
                    anchors.centerIn: parent
                    text: "\ue8b8"
                    color: Theme.colMain
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 20
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    text: "Welcome to QuickShell"
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 4
                    font.weight: Font.Bold
                }
                Text {
                    text: "Step " + (root.step + 1) + " of " + root.totalSteps
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 2
                }
            }
        }

        // Progress Bar
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 4
            radius: 2
            color: Qt.rgba(1, 1, 1, 0.1)

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                radius: 2
                width: parent.width * ((root.step + 1) / root.totalSteps)
                color: Theme.colMain
                Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
        }

        // Scrollable Step Body (packed tightly from top — never spreads out vertically)
        Flickable {
            id: stepFlick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: stepStack.implicitHeight + 8
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: stepStack
                width: stepFlick.width
                spacing: 10

                // Step 0: Device & Calendar
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.step === 0
                    spacing: 10

                    SettingSelect {
                        title: "Device Type"
                        description: "Laptop mode enables battery alerts, power profiles and AC/battery idle settings."
                        currentValue: String(ConfigService.get("laptopModeOverride", "auto"))
                        options: [
                            { value: "auto", label: "Auto (" + (PowerService.hardwareHasBattery ? "Laptop" : "Desktop") + ")" },
                            { value: "laptop", label: "Laptop" },
                            { value: "desktop", label: "Desktop" }
                        ]
                        onSelected: (v) => ConfigService.set("laptopModeOverride", v)
                    }

                    SettingToggle {
                        title: "Show Jalali Date"
                        description: "Displays the Jalali date in small text underneath the calendar header."
                        checked: Boolean(ConfigService.get("showJalaliDate", false))
                        onToggled: (v) => ConfigService.set("showJalaliDate", v)
                    }
                }

                // Step 1: Weather & Wallpapers
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.step === 1
                    spacing: 10

                    SettingText {
                        title: "Weather City"
                        description: "Used by Open-Meteo in the Calendar tab."
                        text: ConfigService.weatherCity
                        onCommitted: (v) => ConfigService.set("weatherCity", v || "Tehran")
                    }

                    SettingSelect {
                        title: "Temperature Unit"
                        currentValue: ConfigService.tempUnit
                        options: [
                            { value: "celsius", label: "Celsius (°C)" },
                            { value: "fahrenheit", label: "Fahrenheit (°F)" }
                        ]
                        onSelected: (v) => ConfigService.set("tempUnit", v)
                    }

                    SettingText {
                        title: "Wallpapers Directory"
                        description: "Folder scanned by the wallpaper picker (?w)."
                        text: ConfigService.wallpaperDir
                        onCommitted: (v) => ConfigService.set("wallpaperDir", v || "~/Wallpapers")
                    }
                }

                // Step 2: Style Preset
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.step === 2
                    spacing: 8

                    Text {
                        text: "Pick a starting preset (keeps original design by default):"
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                    }

                    Repeater {
                        model: ["minimal", "islands"]
                        delegate: Rectangle {
                            required property string modelData
                            readonly property var p: ConfigService.builtInPresets[modelData]
                            Layout.fillWidth: true
                            Layout.preferredHeight: 52
                            radius: 12
                            color: pMouse.containsMouse ? Theme.withOpacity(Theme.colMain, 0.16) : Qt.rgba(1, 1, 1, 0.05)
                            border.width: 1
                            border.color: pMouse.containsMouse ? Theme.colMain : Qt.rgba(1, 1, 1, 0.06)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: p.label
                                        color: Theme.colFg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        text: p.desc
                                        color: Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.max(10, Theme.fontSize - 3)
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            MouseArea {
                                id: pMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ConfigService.applyPreset(modelData)
                            }
                        }
                    }
                }

                // Step 3: Dependencies Health Check
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.step === 3
                    spacing: 10

                    Text {
                        text: "Installed optional tools: " + DependencyService.installedCount + " / " + DependencyService.totalCount
                        color: Theme.colFg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.DemiBold
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: DependencyService.results
                            delegate: Rectangle {
                                required property var modelData
                                implicitWidth: depLbl.implicitWidth + 18
                                implicitHeight: 28
                                radius: 14
                                color: modelData.installed
                                     ? Theme.withOpacity("#4caf50", 0.18)
                                     : Theme.withOpacity(Theme.colError, 0.16)

                                Text {
                                    id: depLbl
                                    anchors.centerIn: parent
                                    text: (modelData.installed ? "✓ " : "✗ ") + modelData.label
                                    color: modelData.installed ? "#81c784" : Theme.colError
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                }
                            }
                        }
                    }
                }
            }
        }

        // Subtle separator before footer
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Qt.rgba(Theme.colOnSurface.r, Theme.colOnSurface.g, Theme.colOnSurface.b, 0.08)
        }

        // Footer buttons
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.preferredHeight: 36
                Layout.preferredWidth: 88
                radius: 10
                color: Qt.rgba(1, 1, 1, 0.07)
                visible: root.step > 0

                Text {
                    anchors.centerIn: parent
                    text: "Back"
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.step--; stepFlick.contentY = 0 }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredHeight: 36
                Layout.preferredWidth: 88
                radius: 10
                color: Qt.rgba(1, 1, 1, 0.06)

                Text {
                    anchors.centerIn: parent
                    text: "Skip"
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.finish()
                }
            }

            Rectangle {
                Layout.preferredHeight: 36
                Layout.preferredWidth: 110
                radius: 10
                color: Theme.colMain

                Text {
                    anchors.centerIn: parent
                    text: root.step === root.totalSteps - 1 ? "Finish" : "Next"
                    color: Theme.colOnMain
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.step < root.totalSteps - 1) {
                            root.step++
                            stepFlick.contentY = 0
                        } else {
                            root.finish()
                        }
                    }
                }
            }
        }
    }
}
