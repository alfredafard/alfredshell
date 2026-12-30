pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../"
import "../../functions"
import "../../services"
import "pages"

FloatingWindow {
    id: root

    visible: ConfigService.settingsOpen
    title: "QuickShell Settings"
    implicitWidth: 920
    implicitHeight: 650
    minimumSize: Qt.size(720, 480)
    color: "transparent"

    // Dedicated full-bleed background rect avoids Wayland partial-damage gray bands when translucent
    Rectangle {
        anchors.fill: parent
        color: Theme.colPanelBg
    }

    property string currentSection: "appearance"
    signal openWizardRequested()

    function toggle() {
        ConfigService.settingsOpen = !ConfigService.settingsOpen
    }

    function openSection(sec) {
        for (let i = 0; i < root.sectionList.length; i++) {
            if (root.sectionList[i].id === sec) {
                root.currentSection = sec
                break
            }
        }
        ConfigService.settingsOpen = true
    }

    onVisibleChanged: {
        if (visible) {
            navSpring.snap(navSpring.target)
            DependencyService.checkAll()
            ConfigService.refreshBackups()
            if (PowerService.isLaptop) {
                PowerService.refreshPowerProfile()
                PowerService.refreshBrightness()
                PowerService.refreshChargeThreshold()
            }
        }
    }

    readonly property var sectionList: {
        const list = [
            { id: "appearance", icon: "\ue3ae", en: "Appearance & Blur", keys: ["realScale", "rounding", "panelrounding", "fontSize", "fontFamily", "panelOpacity", "colorSource", "manualAccent", "shellBlurEnabled", "shellBlurVariant", "shellBlurSize", "shellBlurPasses", "shellBlurVibrancy"] },
            { id: "bar", icon: "\ue871", en: "Bar & Layout", keys: ["barHeight", "barPosition", "barStyle", "barMarginH", "barMarginV", "barAutoHide", "multiMonitorBar", "barLayout", "customWidgets", "barmenuDisabledTabs"] }
        ]
        if (PowerService.isLaptop && PowerService.hardwareHasBattery) {
            list.push({ id: "power", icon: "\ue1a4", en: "Battery & Power", keys: ["lowBatteryPercent", "criticalBatteryPercent", "autoPowerProfileSwitch", "idleEnabled", "idleTimeoutMinutes", "idleBatteryTimeoutMinutes"] })
        }
        list.push(
            { id: "media", icon: "\ue405", en: "Media & Launcher", keys: ["volumeStep", "mediaWavyBar", "cavaEnabled", "cavaSensitivity", "launcherEnableWallpapers", "launcherEnableClipboard", "launcherEnableEmojis", "launcherEnableFiles", "launcherEnableWeb", "launcherEnableCalc", "cliphistMaxItems", "screenshotDir", "screenshotAnnotateTool"] },
            { id: "notifications", icon: "\ue7f4", en: "Notifications & OSD", keys: ["dndDefault", "toastPosition", "notifAppBlacklist", "osdEnabled", "osdVolumeEnabled", "osdMicEnabled", "osdBrightnessEnabled"] },
            { id: "workspace", icon: "\ue3f4", en: "Weather & Wallpapers", keys: ["weatherCity", "tempUnit", "weekStartsOn", "showJalaliDate", "wallpaperDir", "awwwTransition", "autoMatugen", "overviewScale"] },
            { id: "system", icon: "\ue8b8", en: "System & Debug", keys: [] }
        )
        return list
    }

    function activeSectionMeta() {
        for (let i = 0; i < root.sectionList.length; i++) {
            if (root.sectionList[i].id === root.currentSection) return root.sectionList[i]
        }
        return root.sectionList[0]
    }

    readonly property int activeSectionIdx: {
        for (let i = 0; i < root.sectionList.length; i++) {
            if (root.sectionList[i].id === root.currentSection) return i
        }
        return 0
    }

    onSectionListChanged: {
        let found = false
        for (let i = 0; i < root.sectionList.length; i++) {
            if (root.sectionList[i].id === root.currentSection) { found = true; break }
        }
        if (!found && root.sectionList.length > 0) root.currentSection = root.sectionList[0].id
    }

    Spring {
        id: navSpring
        epsilon: 0.1
        vEpsilon: 1.5
        target: root.activeSectionIdx * 39
    }

    Component.onCompleted: navSpring.snap(navSpring.target)

    function commaListToArray(str) {
        return (str || "").split(",").map(s => s.trim()).filter(Boolean)
    }

    function arrayToCommaList(arr) {
        return Array.isArray(arr) ? arr.join(", ") : ""
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.visible
        onActivated: ConfigService.settingsOpen = false
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // SIDEBAR
        Rectangle {
            Layout.preferredWidth: 236
            Layout.fillHeight: true
            color: Theme.colSurfacePanel

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        radius: Math.min(Theme.rounding, 12)
                        color: Theme.withOpacity(Theme.colMain, 0.18)

                        Text {
                            anchors.centerIn: parent
                            text: "\ue8b8"
                            color: Theme.colMain
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 19
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            text: "Settings"
                            color: Theme.colFg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize + 2
                            font.weight: Font.Bold
                        }
                        Text {
                            text: PowerService.isLaptop ? "Laptop Mode" : "Desktop Mode"
                            color: Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                        }
                    }
                }

                // Navigation with smooth sliding spring pill
                Flickable {
                    id: navFlick
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: width
                    contentHeight: navColumn.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Item {
                        width: navFlick.width
                        height: navColumn.implicitHeight

                        // Shared animated active indicator pill (slides smoothly like BarmenuPopup tab bar)
                        Rectangle {
                            id: navIndicator
                            x: 0
                            y: navSpring.value
                            width: parent.width
                            height: 36
                            radius: Math.min(Theme.rounding, 12)
                            color: Theme.withOpacity(Theme.colMain, 0.18)
                            z: 0
                        }

                        Column {
                            id: navColumn
                            width: parent.width
                            spacing: 3
                            z: 1

                            Repeater {
                                model: root.sectionList

                                delegate: Rectangle {
                                    id: navItem
                                    required property var modelData
                                    readonly property bool isActive: root.currentSection === modelData.id
                                    width: navColumn.width
                                    height: 36
                                    radius: Math.min(Theme.rounding, 12)
                                    color: (!isActive && navMouse.containsMouse)
                                         ? Qt.rgba(Theme.colOnSurface.r, Theme.colOnSurface.g, Theme.colOnSurface.b, 0.06)
                                         : "transparent"
                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    MaterialRipple { id: navRipple }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        spacing: 9

                                        Text {
                                            text: navItem.modelData.icon
                                            color: navItem.isActive ? Theme.colMain : Theme.colMuted
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 17
                                            Behavior on color { ColorAnimation { duration: 150 } }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: navItem.modelData.en
                                            color: navItem.isActive ? Theme.colMain : Theme.colFg
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 13
                                            font.weight: navItem.isActive ? Font.DemiBold : Font.Normal
                                            elide: Text.ElideRight
                                            Behavior on color { ColorAnimation { duration: 150 } }
                                        }
                                    }

                                    MouseArea {
                                        id: navMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: (m) => {
                                            navRipple.trigger(m.x, m.y)
                                            root.currentSection = navItem.modelData.id
                                            bodyFlick.contentY = 0
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Bottom Utility Bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        radius: 10
                        color: undoMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 4
                            Text {
                                text: "\ue166"
                                color: Theme.colFg
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 14
                            }
                            Text {
                                text: "Undo"
                                color: Theme.colFg
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }
                        }
                        MouseArea {
                            id: undoMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ConfigService.undoLastChange()
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        radius: 10
                        color: relMouse.containsMouse ? Theme.colMain : Theme.withOpacity(Theme.colMain, 0.18)
                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 4
                            Text {
                                text: "\ue5d5"
                                color: relMouse.containsMouse ? Theme.colOnMain : Theme.colMain
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 14
                            }
                            Text {
                                text: "Reload"
                                color: relMouse.containsMouse ? Theme.colOnMain : Theme.colMain
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                        }
                        MouseArea {
                            id: relMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ConfigService.reloadShell()
                        }
                    }
                }
            }
        }

        // Divider
        Rectangle {
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            color: Qt.rgba(Theme.colOnSurface.r, Theme.colOnSurface.g, Theme.colOnSurface.b, 0.07)
        }

        // MAIN CONTENT
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // Header Bar
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 58
                color: "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 24
                    anchors.rightMargin: 20
                    spacing: 12

                    Text {
                        Layout.fillWidth: true
                        text: root.activeSectionMeta().en
                        color: Theme.colFg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize + 5
                        font.weight: Font.Bold
                    }

                    Rectangle {
                        visible: root.activeSectionMeta().keys.length > 0
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: resetSecRow.implicitWidth + 20
                        radius: 10
                        color: resetSecMouse.containsMouse ? Theme.withOpacity(Theme.colError, 0.2) : Qt.rgba(1, 1, 1, 0.06)

                        RowLayout {
                            id: resetSecRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                text: "\ue8ba"
                                color: resetSecMouse.containsMouse ? Theme.colError : Theme.colMuted
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 15
                            }
                            Text {
                                text: "Reset Section"
                                color: resetSecMouse.containsMouse ? Theme.colError : Theme.colFg
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                        }

                        MouseArea {
                            id: resetSecMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ConfigService.resetSection(root.activeSectionMeta().keys)
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        radius: 16
                        color: closeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.06)
                        Text {
                            anchors.centerIn: parent
                            text: "\ue5cd"
                            color: Theme.colFg
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 17
                        }
                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ConfigService.settingsOpen = false
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Qt.rgba(Theme.colOnSurface.r, Theme.colOnSurface.g, Theme.colOnSurface.b, 0.06)
            }

            // Scrollable Body
            Flickable {
                id: bodyFlick
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: bodyCol.implicitHeight + 36
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: bodyCol
                    width: Math.min(bodyFlick.width - 44, 880)
                    x: Math.max(22, (bodyFlick.width - width) / 2)
                    y: 16
                    spacing: 10

                    AppearanceSettingsPage { visible: root.currentSection === "appearance" }
                    BarSettingsPage { visible: root.currentSection === "bar" }
                    PowerSettingsPage { visible: root.currentSection === "power" && PowerService.isLaptop && PowerService.hardwareHasBattery }
                    MediaLauncherSettingsPage { visible: root.currentSection === "media" }
                    NotificationsSettingsPage { visible: root.currentSection === "notifications" }
                    WorkspaceSettingsPage { visible: root.currentSection === "workspace" }

                    // 7. SYSTEM & DEBUG
                    SystemSettingsPage {
                        Layout.fillWidth: true
                        visible: root.currentSection === "system"
                        onOpenWizardRequested: root.openWizardRequested()
                    }
                }
            }
        }
    }
}
