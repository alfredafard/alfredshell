import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../../../"
import "../../../services"

Item {
    id: wsContainer
    implicitWidth: capsule.width
    implicitHeight: capsule.height

    readonly property string wsStyle: String(ConfigService.get("wsStyle", "pill"))
    readonly property bool scrollInvert: Boolean(ConfigService.get("wsScrollInvert", false))
    readonly property bool showScratchpad: Boolean(ConfigService.get("wsShowScratchpad", true))
    readonly property string scratchpadName: String(ConfigService.get("scratchpadName", "magic") || "magic")
    readonly property var normalWorkspaces: [...Hyprland.workspaces.values].filter(w => w.id > 0).sort((a, b) => a.id - b.id)
    readonly property var scratchpadWs: {
        const vals = [...Hyprland.workspaces.values]
        const target = "special:" + wsContainer.scratchpadName
        for (let i = 0; i < vals.length; i++) {
            if (vals[i].name === target || (vals[i].id < 0 && vals[i].name.indexOf(wsContainer.scratchpadName) !== -1)) {
                return vals[i]
            }
        }
        return null
    }
    readonly property bool scratchpadHasWindows: scratchpadWs !== null && scratchpadWs.toplevels.values.length > 0
    property bool scratchpadOpen: false
    readonly property bool scratchpadActive: scratchpadOpen || (Hyprland.focusedWorkspace !== null && (Hyprland.focusedWorkspace.name === ("special:" + scratchpadName)))

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event && event.name === "activespecial") {
                const parts = event.parse(2)
                const wsName = parts.length > 0 ? String(parts[0] || "") : ""
                wsContainer.scratchpadOpen = (wsName === ("special:" + wsContainer.scratchpadName))
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => {
            const up = wsContainer.scrollInvert ? (wheel.angleDelta.y < 0) : (wheel.angleDelta.y > 0)
            if (up) {
                Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({workspace=\"e-1\"})"])
            } else {
                Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({workspace=\"e+1\"})"])
            }
        }
    }

    Rectangle {
        id: capsule
        width: wsRow.implicitWidth + 15
        height: Theme.isBarIslands ? Theme.islandHeight : 34
        radius: Theme.isBarIslands ? height / 2 : 20
        Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        // In Islands mode Bar.qml draws the single Dynamic Island pill behind Workspaces so it morphs seamlessly
        color: Theme.isBarIslands ? "transparent" : Theme.colHover
        border.width: 0
        border.color: "transparent"

        RowLayout {
            id: wsRow
            anchors.centerIn: parent
            spacing: 5

            Repeater {
                id: wsRepeater
                model: wsContainer.normalWorkspaces

                Rectangle {
                    id: wsItem
                    required property var modelData
                    property bool isActive: Hyprland.focusedWorkspace?.id === modelData.id
                    property bool hasWindows: modelData.toplevels.values.length > 0

                    implicitWidth: wsContainer.wsStyle === "numbers" ? 22 : (wsContainer.wsStyle === "dots" ? (isActive ? 14 : 10) : (isActive ? 35 : 17))
                    implicitHeight: wsContainer.wsStyle === "numbers" ? 22 : (wsContainer.wsStyle === "dots" ? (isActive ? 14 : 10) : 17)
                    radius: isActive ? height / 2 : width / 2

                    color: isActive ? Theme.colMain : hasWindows ? Theme.colOnPrimaryContainer : Theme.colMuted

                    scale: mouseArea.containsMouse ? 1.1 : 1.0

                    Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                    Behavior on implicitWidth { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 250 } }

                    Text {
                        visible: wsContainer.wsStyle === "numbers"
                        anchors.centerIn: parent
                        text: wsItem.modelData.id
                        color: wsItem.isActive ? Theme.colOnMain : Theme.colBg
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: true
                    }

                    DropArea {
                        id: dropArea
                        anchors.fill: parent
                        anchors.margins: -12
                        onEntered: Quickshell.execDetached([
                            "hyprctl", "dispatch",
                            "hl.dsp.focus({workspace=\"" + wsItem.modelData.id + "\"})"
                        ])
                    }
                    MouseArea {
                        id: mouseArea
                        anchors.fill: parent
                        anchors.margins: -5
                        hoverEnabled: true
                        onClicked: Quickshell.execDetached([
                            "hyprctl", "dispatch",
                            "hl.dsp.focus({workspace=\"" + wsItem.modelData.id + "\"})"
                        ])
                    }
                }
            }

            // Scratchpad (Special Workspace) — distinct colored dot when open or occupied
            Rectangle {
                id: scratchpadItem
                visible: wsContainer.showScratchpad && (wsContainer.scratchpadActive || wsContainer.scratchpadHasWindows)
                implicitWidth: wsContainer.wsStyle === "numbers" ? 22 : (wsContainer.wsStyle === "dots" ? (wsContainer.scratchpadActive ? 14 : 10) : (wsContainer.scratchpadActive ? 35 : 17))
                implicitHeight: wsContainer.wsStyle === "numbers" ? 22 : (wsContainer.wsStyle === "dots" ? (wsContainer.scratchpadActive ? 14 : 10) : 17)
                radius: wsContainer.scratchpadActive ? height / 2 : width / 2
                color: wsContainer.scratchpadActive ? Theme.colTertiary : Theme.withOpacity(Theme.colTertiary, 0.55)
                scale: spMouse.containsMouse ? 1.1 : 1.0

                Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                Behavior on implicitWidth { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 250 } }

                MouseArea {
                    id: spMouse
                    anchors.fill: parent
                    anchors.margins: -5
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached([
                        "hyprctl", "dispatch",
                        "hl.dsp.workspace.toggle_special(\"" + wsContainer.scratchpadName + "\")"
                    ])
                }
            }
        }
    }
}