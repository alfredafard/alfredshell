pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import "../../../"
import "../../../functions"
import "../../../services"

Item {
    id: root

    readonly property var hiddenIds: ConfigService.get("appTrayHiddenIds", []) || []
    readonly property int trayIconSize: Number(ConfigService.get("appTrayIconSize", 16))
    readonly property int traySpacing: Number(ConfigService.get("appTraySpacing", 6))
    readonly property var items: {
        const all = SystemTray.items.values
        if (!root.hiddenIds || root.hiddenIds.length === 0) return all
        const out = []
        for (let i = 0; i < all.length; i++) {
            const id = String(all[i].id ?? "").toLowerCase()
            let skip = false
            for (let j = 0; j < root.hiddenIds.length; j++) {
                const h = String(root.hiddenIds[j] ?? "").trim().toLowerCase()
                if (h && id.indexOf(h) !== -1) { skip = true; break }
            }
            if (!skip) out.push(all[i])
        }
        return out
    }
    property var trayMenuPopup: null

    implicitWidth: visible ? capsule.implicitWidth : 0
    implicitHeight: capsule.implicitHeight

    visible: items.length > 0 && !ModesService.effectiveHideAppTray

    HoverHandler {
        id: capsuleHover
    }

    Capsule {
        id: capsule
        scale: capsuleHover.hovered ? 1.03 : 1.0
        hovered: capsuleHover.hovered

        RowLayout {
            id: trayRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.traySpacing

            Repeater {
                model: root.items

                delegate: Item {
                    id: trayItem
                    required property var modelData

                    Layout.preferredWidth: root.trayIconSize + 6
                    Layout.preferredHeight: root.trayIconSize + 6

                    property bool hovered: itemMouse.containsMouse

                    Rectangle {
                        anchors.fill: parent
                        radius: 7
                        color: (trayItem.hovered || (root.trayMenuPopup && root.trayMenuPopup.active && root.trayMenuPopup.targetItem === trayItem.modelData))
                             ? Qt.rgba(1, 1, 1, 0.12)
                             : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }

                    IconImage {
                        id: iconImg
                        anchors.centerIn: parent
                        width: root.trayIconSize
                        height: root.trayIconSize
                        source: {
                            const ic = String(trayItem.modelData.icon ?? "")
                            const id = String(trayItem.modelData.id ?? "")
                            const lower = (ic + " " + id).toLowerCase()
                            if (ic.indexOf("image://qspixmap") === 0 || ic.indexOf("-symbolic") !== -1) {
                                const entry = DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id)
                                if (entry && entry.icon) return Quickshell.iconPath(entry.icon)
                            }
                            if (lower.indexOf("telegram") !== -1 && (ic === "" || ic.indexOf("symbolic") !== -1 || ic.indexOf("panel") !== -1 || ic.indexOf("image://qspixmap") === 0)) {
                                return Quickshell.iconPath("org.telegram.desktop", ic !== "" ? ic : "application-x-executable")
                            }
                            return ic !== "" ? ic : "application-x-executable"
                        }
                        asynchronous: true

                        onStatusChanged: {
                            if (status === Image.Error && source !== "application-x-executable")
                                source = "application-x-executable"
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton

                        onEntered: {
                            if (root.trayMenuPopup) {
                                root.trayMenuPopup.openForItem(trayItem, itemMouse, trayItem.modelData)
                            }
                        }

                        onClicked: (mouse) => {
                            const item = trayItem.modelData
                            if (mouse.button === Qt.MiddleButton) {
                                item.secondaryActivate()
                            } else {
                                item.activate()
                            }
                        }
                    }
                }
            }
        }
    }
}
