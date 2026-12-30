pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../"
import "../../services"

Item {
    id: root

    implicitHeight: mainCol.implicitHeight
    Layout.fillWidth: true

    readonly property var builtInMeta: ({
        "media": { label: "Media", icon: "\ue405" },
        "workspaces": { label: "Workspaces", icon: "\ue871" },
        "appTray": { label: "App Tray", icon: "\ue5c3" },
        "systemTray": { label: "System Tray", icon: "\ue8b8" },
        "clock": { label: "Clock", icon: "\ue8b5" }
    })

    function metaFor(wid) {
        if (root.builtInMeta[wid]) return root.builtInMeta[wid]
        const customs = ConfigService.get("customWidgets", [])
        for (let i = 0; i < customs.length; i++) {
            if (customs[i].id === wid) {
                return { label: customs[i].label || wid, icon: customs[i].icon || "\ue86f" }
            }
        }
        return { label: wid, icon: "\ue86f" }
    }

    readonly property var currentLayout: {
        const raw = ConfigService.get("barLayout", { left: ["media"], center: ["workspaces"], right: ["appTray", "systemTray", "clock"] })
        return {
            left: Array.isArray(raw.left) ? raw.left.slice() : [],
            center: Array.isArray(raw.center) ? raw.center.slice() : [],
            right: Array.isArray(raw.right) ? raw.right.slice() : []
        }
    }

    readonly property var allKnownIds: {
        const list = ["media", "workspaces", "appTray", "systemTray", "clock"]
        const customs = ConfigService.get("customWidgets", [])
        for (let i = 0; i < customs.length; i++) {
            if (customs[i].id) list.push(customs[i].id)
        }
        return list
    }

    readonly property var hiddenIds: {
        const used = {}
        const l = root.currentLayout
        l.left.concat(l.center, l.right).forEach(id => { used[id] = true })
        return root.allKnownIds.filter(id => !used[id])
    }

    property string draggingWidgetId: ""
    property string draggingFromZone: ""

    function moveWidget(wid, toZone, toIndex) {
        const next = {
            left: root.currentLayout.left.filter(x => x !== wid),
            center: root.currentLayout.center.filter(x => x !== wid),
            right: root.currentLayout.right.filter(x => x !== wid)
        }
        if (toZone === "left" || toZone === "center" || toZone === "right") {
            const arr = next[toZone]
            const idx = (toIndex !== undefined && toIndex >= 0 && toIndex <= arr.length) ? toIndex : arr.length
            arr.splice(idx, 0, wid)
        }
        ConfigService.set("barLayout", next)
    }

    function nudgeWidget(wid, zone, delta) {
        const arr = root.currentLayout[zone]
        if (!arr) return
        const idx = arr.indexOf(wid)
        if (idx < 0) return
        const target = idx + delta
        if (target < 0 || target >= arr.length) return
        root.moveWidget(wid, zone, target)
    }

    function shiftZone(wid, zone, dir) {
        const order = ["left", "center", "right"]
        const i = order.indexOf(zone)
        if (i < 0) return
        const nextI = i + dir
        if (nextI < 0 || nextI >= order.length) return
        root.moveWidget(wid, order[nextI])
    }

    function addCustomWidget(label, cmd, iconChar, intervalSec) {
        const l = (label || "").trim()
        const c = (cmd || "").trim()
        if (!l || !c) return
        const cid = "custom_" + Date.now()
        const customs = (ConfigService.get("customWidgets", []) || []).slice()
        customs.push({
            id: cid,
            label: l,
            command: c,
            icon: (iconChar || "").trim() || "\ue86f",
            intervalSec: Math.max(1, Number(intervalSec) || 5)
        })
        ConfigService.set("customWidgets", customs)
        root.moveWidget(cid, "right")
    }

    function removeCustomWidget(wid) {
        root.moveWidget(wid, "hidden")
        const customs = (ConfigService.get("customWidgets", []) || []).filter(w => w.id !== wid)
        ConfigService.set("customWidgets", customs)
    }

    ColumnLayout {
        id: mainCol
        anchors.fill: parent
        spacing: 10

        Text {
            Layout.fillWidth: true
            text: "Drag & drop widgets between zones, or use the arrows on each pill."
            color: Theme.colMuted
            font.family: Theme.fontFamily
            font.pixelSize: Math.max(10, Theme.fontSize - 2)
        }

        // 3 Drop Zones (Left / Center / Right)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Repeater {
                model: [
                    { key: "left", title: "Left" },
                    { key: "center", title: "Center" },
                    { key: "right", title: "Right" }
                ]

                delegate: Rectangle {
                    id: zoneBox
                    required property var modelData
                    readonly property string zoneKey: modelData.key
                    readonly property var items: root.currentLayout[zoneKey] || []

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.max(140, zoneCol.implicitHeight + 20)
                    radius: Math.min(Theme.rounding, 16)
                    color: dropArea.containsDrag
                         ? Theme.withOpacity(Theme.colMain, 0.14)
                         : Qt.rgba(Theme.colOnSurface.r, Theme.colOnSurface.g, Theme.colOnSurface.b, 0.045)
                    border.width: dropArea.containsDrag ? 2 : 1
                    border.color: dropArea.containsDrag ? Theme.colMain : Qt.rgba(1, 1, 1, 0.08)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    DropArea {
                        id: dropArea
                        anchors.fill: parent
                        keys: ["bar-widget"]
                        onDropped: (drop) => {
                            if (root.draggingWidgetId !== "") {
                                root.moveWidget(root.draggingWidgetId, zoneBox.zoneKey)
                                root.draggingWidgetId = ""
                                root.draggingFromZone = ""
                                drop.accept()
                            }
                        }
                    }

                    ColumnLayout {
                        id: zoneCol
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 10
                        spacing: 6

                        Text {
                            text: zoneBox.modelData.title + " (" + zoneBox.items.length + ")"
                            color: Theme.colMain
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.max(10, Theme.fontSize - 2)
                            font.weight: Font.Bold
                        }

                        Repeater {
                            model: zoneBox.items

                            delegate: Item {
                                id: wSlot
                                required property string modelData
                                required property int index
                                readonly property var meta: root.metaFor(modelData)

                                Layout.fillWidth: true
                                Layout.preferredHeight: 36

                                Rectangle {
                                    id: pill
                                    width: parent.width
                                    height: parent.height
                                    radius: 10
                                    color: dragMouse.drag.active
                                         ? Theme.colMain
                                         : (dragMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.07))
                                    opacity: dragMouse.drag.active ? 0.92 : 1.0
                                    z: dragMouse.drag.active ? 50 : 1

                                    Drag.active: dragMouse.drag.active
                                    Drag.keys: ["bar-widget"]
                                    Drag.hotSpot.x: width / 2
                                    Drag.hotSpot.y: height / 2

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 4
                                        spacing: 4

                                        Text {
                                            text: "\ue945"
                                            color: dragMouse.drag.active ? Theme.colOnMain : Theme.colMuted
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 13
                                        }

                                        Text {
                                            text: wSlot.meta.icon
                                            color: dragMouse.drag.active ? Theme.colOnMain : Theme.colMain
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 14
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: wSlot.meta.label
                                            color: dragMouse.drag.active ? Theme.colOnMain : Theme.colFg
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Math.max(10, Theme.fontSize - 2)
                                            elide: Text.ElideRight
                                        }

                                        // Reorder within zone
                                        Text {
                                            visible: wSlot.index > 0
                                            text: "\ue5d8"
                                            color: Theme.colMuted
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 14
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.nudgeWidget(wSlot.modelData, zoneBox.zoneKey, -1)
                                            }
                                        }
                                        Text {
                                            visible: wSlot.index < zoneBox.items.length - 1
                                            text: "\ue5db"
                                            color: Theme.colMuted
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 14
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.nudgeWidget(wSlot.modelData, zoneBox.zoneKey, 1)
                                            }
                                        }
                                        // Hide button
                                        Text {
                                            text: "\ue5cd"
                                            color: Theme.colMuted
                                            font.family: Theme.iconFontFamily
                                            font.pixelSize: 13
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.moveWidget(wSlot.modelData, "hidden")
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: dragMouse
                                        anchors.fill: parent
                                        anchors.rightMargin: 46
                                        hoverEnabled: true
                                        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                        drag.target: pill
                                        onPressed: {
                                            root.draggingWidgetId = wSlot.modelData
                                            root.draggingFromZone = zoneBox.zoneKey
                                        }
                                        onReleased: {
                                            pill.Drag.drop()
                                            pill.x = 0
                                            pill.y = 0
                                            root.draggingWidgetId = ""
                                            root.draggingFromZone = ""
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Hidden / Available Widgets Pool
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: poolCol.implicitHeight + 16
            radius: Math.min(Theme.rounding, 14)
            color: poolDrop.containsDrag
                 ? Theme.withOpacity(Theme.colError, 0.14)
                 : Qt.rgba(Theme.colOnSurface.r, Theme.colOnSurface.g, Theme.colOnSurface.b, 0.03)
            border.width: 1
            border.color: poolDrop.containsDrag ? Theme.colError : Qt.rgba(1, 1, 1, 0.06)

            DropArea {
                id: poolDrop
                anchors.fill: parent
                keys: ["bar-widget"]
                onDropped: (drop) => {
                    if (root.draggingWidgetId !== "") {
                        root.moveWidget(root.draggingWidgetId, "hidden")
                        root.draggingWidgetId = ""
                        root.draggingFromZone = ""
                        drop.accept()
                    }
                }
            }

            ColumnLayout {
                id: poolCol
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                Text {
                    text: "Hidden / Available (click to add to bar)"
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.max(10, Theme.fontSize - 3)
                    font.weight: Font.DemiBold
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: root.hiddenIds

                        delegate: Rectangle {
                            id: hChip
                            required property string modelData
                            readonly property var meta: root.metaFor(modelData)

                            implicitWidth: hRow.implicitWidth + 16
                            implicitHeight: 28
                            radius: 14
                            color: hMouse.containsMouse ? Theme.withOpacity(Theme.colMain, 0.22) : Qt.rgba(1, 1, 1, 0.07)

                            RowLayout {
                                id: hRow
                                anchors.centerIn: parent
                                spacing: 5

                                Text {
                                    text: hChip.meta.icon
                                    color: Theme.colMain
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 13
                                }
                                Text {
                                    text: hChip.meta.label
                                    color: Theme.colFg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.max(10, Theme.fontSize - 2)
                                }
                                Text {
                                    visible: hChip.modelData.indexOf("custom_") === 0
                                    text: "\ue872"
                                    color: Theme.colError
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 12
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.removeCustomWidget(hChip.modelData)
                                    }
                                }
                            }

                            MouseArea {
                                id: hMouse
                                anchors.fill: parent
                                anchors.rightMargin: hChip.modelData.indexOf("custom_") === 0 ? 18 : 0
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.moveWidget(hChip.modelData, "right")
                            }
                        }
                    }

                    Text {
                        visible: root.hiddenIds.length === 0
                        text: "All widgets are active on the bar."
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.max(10, Theme.fontSize - 3)
                    }
                }
            }
        }

        // Custom Script Widget Creator
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: cwCol.implicitHeight + 18
            radius: Math.min(Theme.rounding, 14)
            color: Qt.rgba(Theme.colOnSurface.r, Theme.colOnSurface.g, Theme.colOnSurface.b, 0.04)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.06)

            ColumnLayout {
                id: cwCol
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                Text {
                    text: "Add Custom Script Widget"
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.max(11, Theme.fontSize - 1)
                    font.weight: Font.DemiBold
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.preferredWidth: 110
                        Layout.preferredHeight: 30
                        radius: 8
                        color: Qt.rgba(1, 1, 1, 0.06)
                        border.width: 1
                        border.color: cwLabel.activeFocus ? Theme.colMain : Qt.rgba(1, 1, 1, 0.1)
                        TextInput {
                            id: cwLabel
                            anchors.fill: parent
                            anchors.margins: 7
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.colFg
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            text: "CPU"
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        radius: 8
                        color: Qt.rgba(1, 1, 1, 0.06)
                        border.width: 1
                        border.color: cwCmd.activeFocus ? Theme.colMain : Qt.rgba(1, 1, 1, 0.1)
                        TextInput {
                            id: cwCmd
                            anchors.fill: parent
                            anchors.margins: 7
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.colFg
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            clip: true
                            text: "awk '/^cpu /{u=$2+$4;t=$2+$4+$5} END{printf \"%d%%\", u*100/t}' /proc/stat"
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 56
                        Layout.preferredHeight: 30
                        radius: 8
                        color: Qt.rgba(1, 1, 1, 0.06)
                        border.width: 1
                        border.color: cwInterval.activeFocus ? Theme.colMain : Qt.rgba(1, 1, 1, 0.1)
                        TextInput {
                            id: cwInterval
                            anchors.fill: parent
                            anchors.margins: 7
                            verticalAlignment: TextInput.AlignVCenter
                            horizontalAlignment: TextInput.AlignHCenter
                            color: Theme.colFg
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            text: "3"
                        }
                    }

                    Rectangle {
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: addCwText.implicitWidth + 20
                        radius: 8
                        color: addCwMouse.containsMouse ? Theme.colMain : Theme.withOpacity(Theme.colMain, 0.22)

                        Text {
                            id: addCwText
                            anchors.centerIn: parent
                            text: "Add"
                            color: addCwMouse.containsMouse ? Theme.colOnMain : Theme.colMain
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: addCwMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.addCustomWidget(cwLabel.text, cwCmd.text, "\ue86f", cwInterval.text)
                        }
                    }
                }
            }
        }
    }
}
