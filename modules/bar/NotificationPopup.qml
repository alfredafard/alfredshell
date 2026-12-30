pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import "../../"
import "../../functions"
import "../../services"

PopupWindow {
    id: root

    property var barWindow
    property var anchorItem

    property bool active: false
    property bool shown: false
    visible: shown

    readonly property real cornerRadius: Theme.panelrounding
    readonly property real cardWidth: 520
    readonly property real itemHeight: 84

    readonly property real currentCardHeight: {
        const n = NotificationService.activeToastsCount
        if (n <= 0) return itemHeight
        return n * itemHeight + (n - 1) * 2
    }

    implicitWidth: barWindow ? barWindow.width : 1920
    implicitHeight: (itemHeight * 2 + 20) + 140

    readonly property string toastPos: String(ConfigService.get("toastPosition", "top-center"))
    readonly property bool isCenterDocked: toastPos === "top-center"
    readonly property bool isIslandReplace: Theme.isBarIslands && isCenterDocked
    readonly property real startW: barWindow ? barWindow.centerNaturalWidth : 240
    readonly property real startH: barWindow ? barWindow.islandPillHeight : 34
    readonly property real startR: startH / 2
    readonly property real morphP: Math.max(0, islandMorph.value)
    readonly property real morphClamped: Math.min(1, morphP)
    readonly property real liveCardW: isIslandReplace ? Math.max(startH, startW + (cardWidth - startW) * morphP) : cardWidth
    readonly property real liveCardH: isIslandReplace ? Math.max(startH, startH + (currentCardHeight - startH) * morphP) : currentCardHeight
    readonly property real liveRadius: isIslandReplace ? (startR + (cornerRadius - startR) * Math.min(1, morphP * 1.45)) : cornerRadius
    readonly property bool islandActive: isIslandReplace && root.shown && (root.active || morphP > 0.22)
    readonly property real islandTargetWidth: (root.shown && isIslandReplace) ? (liveCardW + 24) : 0
    readonly property real cardLeft: toastPos === "top-left" ? 12 : (toastPos === "top-right" ? (root.width - cardWidth - 12) : ((root.width - cardWidth) / 2))
    readonly property real cardRight: cardLeft + cardWidth

    anchor {
        window: root.barWindow
        item: root.anchorItem
        edges: Edges.Top
        gravity: Edges.Bottom
    }

    color: "transparent"
    mask: Region { item: backgroundCard }

    Spring {
        id: islandMorph
        open: root.active
        stiffness: 340
        bloopZeta: 0.66
        dampZeta: 0.90
        epsilon: 0.002
        vEpsilon: 0.01
        onSettled: {
            if (root.isIslandReplace && !root.active && islandMorph.value < 0.05) {
                root.shown = false
            }
        }
    }

    Spring {
        id: ySpring
        open: root.active
        epsilon: 0.1
        vEpsilon: 0.5
        onSettled: {
            if (!root.active) {
                root.shown = false
            }
        }
    }

    InvertedCorner {
        id: leftCorner
        visible: root.isCenterDocked && Theme.isBarAttached
        corner: "topLeft"
        radius: root.cornerRadius
        color: Theme.colPanelBg
        x: root.cardLeft - radius
        y: 0
        animated: true
        open: root.active && root.isCenterDocked && Theme.isBarAttached
    }

    InvertedCorner {
        id: rightCorner
        visible: root.isCenterDocked && Theme.isBarAttached
        corner: "topRight"
        radius: root.cornerRadius
        color: Theme.colPanelBg
        x: root.cardRight - rightCorner.overlap
        y: 0
        animated: true
        open: root.active && root.isCenterDocked && Theme.isBarAttached
    }

    Connections {
        target: NotificationService
        function onActiveToastsCountChanged() {
            if (NotificationService.activeToastsCount > 0 && !Barmenu.isOpen) {
                root.showPopup()
            } else {
                root.hidePopup()
            }
        }
    }

    Connections {
        target: Barmenu
        function onIsOpenChanged() {
            if (Barmenu.isOpen && root.active) {
                root.hidePopup()
            }
        }
    }

    function showPopup() {
        if (!root.shown) {
            root.shown = true
            root.active = true
            if (root.isIslandReplace) {
                ySpring.park(0)
                islandMorph.snap(0.0)
                islandMorph.target = 1.0
            } else {
                ySpring.snap(root.isCenterDocked ? -slide.height : -20)
                ySpring.target = root.isCenterDocked ? 0 : 10
                islandMorph.park(1.0)
            }
        } else {
            root.active = true
            if (root.isIslandReplace) islandMorph.target = 1.0
            else ySpring.target = root.isCenterDocked ? 0 : 10
        }
    }

    function hidePopup() {
        root.active = false
        if (root.isIslandReplace) islandMorph.target = 0.0
        else ySpring.target = root.isCenterDocked ? -slide.height : -20
    }

    Item {
        id: slide
        width: parent.width
        height: root.currentCardHeight
        y: root.isIslandReplace ? 0 : ySpring.value
        opacity: root.isIslandReplace
            ? (root.active ? 1.0 : Math.min(1.0, root.morphP / 0.25))
            : ((root.isCenterDocked && Theme.isBarAttached) ? 1.0 : (root.active ? 1.0 : 0.0))
        Behavior on opacity {
            enabled: !root.isIslandReplace && !(root.isCenterDocked && Theme.isBarAttached)
            NumberAnimation { duration: root.active ? 160 : 140; easing.type: Easing.OutCubic }
        }

        Behavior on height {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }

        // Background card (pill-to-card morph in Islands Dynamic Island mode; flush with InvertedCorners in Minimal)
        Rectangle {
            id: backgroundCard
            x: root.isIslandReplace ? (root.width - root.liveCardW) / 2 : root.cardLeft
            width: root.isIslandReplace ? root.liveCardW : root.cardWidth
            anchors.top: parent.top
            anchors.topMargin: (root.isCenterDocked && Theme.isBarAttached) ? -120 : 0
            height: (root.isIslandReplace ? root.liveCardH : slide.height) + ((root.isCenterDocked && Theme.isBarAttached) ? 120 : 0)
            radius: root.liveRadius
            topLeftRadius: (root.isCenterDocked && Theme.isBarAttached) ? 0 : root.liveRadius
            topRightRadius: (root.isCenterDocked && Theme.isBarAttached) ? 0 : root.liveRadius
            clip: root.isIslandReplace
            color: Theme.colPanelBg
            border.width: 0
        }

        // Clip toasts to the morphing pill bounds during Islands Dynamic Island animation
        Item {
            x: root.isIslandReplace ? (root.width - root.liveCardW) / 2 : root.cardLeft
            y: 0
            width: root.isIslandReplace ? root.liveCardW : root.cardWidth
            height: root.isIslandReplace ? root.liveCardH : root.currentCardHeight
            clip: root.isIslandReplace

            // ListView bound to ListModel so only newly arrived toasts animate in
            ListView {
                id: toastsList
                x: (parent.width - root.cardWidth) / 2
                y: 0
                width: root.cardWidth
                height: root.currentCardHeight
                opacity: root.isIslandReplace ? Math.max(0.0, Math.min(1.0, (root.morphP - 0.16) / 0.36)) : 1.0
                transform: Translate {
                    y: root.isIslandReplace ? (1.0 - root.morphClamped) * -6 : 0
                }
                interactive: false
                clip: true
                spacing: 2
                model: NotificationService.activeToastsModel

            add: Transition {
                NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
                NumberAnimation { property: "y"; from: -16; duration: 240; easing.type: Easing.OutCubic }
            }
            displaced: Transition {
                NumberAnimation { properties: "y"; duration: 200; easing.type: Easing.OutCubic }
            }

            delegate: Item {
                id: toastItem
                required property int index
                required property int notifId
                required property string appName
                required property string appIcon
                required property string summary
                required property string body
                required property string image
                required property string filePath
                required property bool hasTarget
                required property string time

                width: toastsList.width
                height: root.itemHeight

                readonly property string thumbSource: {
                    if (filePath !== "") return "file://" + filePath
                    if (image !== "") {
                        if (image.startsWith("image://") || image.startsWith("file://")) return image
                        if (image.startsWith("/")) return "file://" + image
                    }
                    if (appIcon.startsWith("file://")) return appIcon
                    if (appIcon.startsWith("/")) return "file://" + appIcon
                    return ""
                }

                // Subtle divider between multiple toasts
                Rectangle {
                    visible: toastItem.index > 0
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    height: 1
                    color: Qt.rgba(1, 1, 1, 0.08)
                }

                // Auto-dismiss timer per toast (pauses on hover, respects urgency timeouts; 0 = sticky)
                Timer {
                    id: autoDismissTimer
                    readonly property int cfgTimeout: {
                        const u = Number(toastItem.urgency ?? 1)
                        if (u === 0) return Number(ConfigService.get("toastTimeoutLow", 3500))
                        if (u === 2) return Number(ConfigService.get("toastTimeoutCritical", 0))
                        return Number(ConfigService.get("toastTimeoutNormal", 5000))
                    }
                    interval: Math.max(500, cfgTimeout)
                    running: cfgTimeout > 0 && !itemHoverArea.containsMouse
                    repeat: false
                    onTriggered: {
                        NotificationService.dismissToastById(toastItem.notifId)
                    }
                }

                MouseArea {
                    id: itemHoverArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: toastItem.hasTarget ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        NotificationService.openNotificationTarget({
                            notifId: toastItem.notifId,
                            filePath: toastItem.filePath
                        })
                        NotificationService.dismissToastById(toastItem.notifId)
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12

                    // Icon / Image Thumbnail
                    Item {
                        Layout.preferredWidth: 44
                        Layout.preferredHeight: 44
                        Layout.alignment: Qt.AlignVCenter

                        Rectangle {
                            anchors.fill: parent
                            radius: 12
                            color: Qt.rgba(1, 1, 1, 0.06)
                            clip: true

                            Image {
                                id: toastThumbImg
                                anchors.fill: parent
                                fillMode: Image.PreserveAspectCrop
                                sourceSize: Qt.size(88, 88)
                                visible: Boolean(ConfigService.get("toastShowImage", true)) && toastItem.thumbSource !== "" && status === Image.Ready
                                source: Boolean(ConfigService.get("toastShowImage", true)) ? toastItem.thumbSource : ""
                            }

                            IconImage {
                                id: toastIconImg
                                anchors.centerIn: parent
                                width: 24
                                height: 24
                                visible: !toastThumbImg.visible && toastItem.appIcon !== "" && toastItem.thumbSource === "" && status === Image.Ready
                                source: (toastItem.appIcon !== "" && toastItem.thumbSource === "")
                                      ? Quickshell.iconPath(toastItem.appIcon)
                                      : ""
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: !toastThumbImg.visible && !toastIconImg.visible
                                text: "\ue7f4" // notifications icon
                                color: Theme.colMain
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize + 6
                            }
                        }
                    }

                    // Middle Content (App, Summary, Body)
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: toastItem.appName
                            color: Theme.colMain
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 3
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: toastItem.summary
                            color: Theme.colFg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: toastItem.body
                            color: Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 2
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }

                    // Right Side: Material File Indicator Pill + Time Pill + Dismiss (X)
                    RowLayout {
                        Layout.alignment: Qt.AlignTop | Qt.AlignRight
                        spacing: 6

                        Rectangle {
                            visible: toastItem.hasTarget
                            Layout.preferredHeight: 22
                            Layout.preferredWidth: 22
                            radius: 11
                            color: itemHoverArea.containsMouse ? Theme.withOpacity(Theme.colMain, 0.28) : Theme.withOpacity(Theme.colMain, 0.16)
                            Behavior on color { ColorAnimation { duration: 130 } }

                            Text {
                                anchors.centerIn: parent
                                text: toastItem.filePath !== "" ? "\ue24d" : "\ue89e" // description / open_in_new
                                color: Theme.colMain
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 13
                            }
                        }

                        Rectangle {
                            Layout.preferredHeight: 22
                            Layout.preferredWidth: toastTimeLbl.implicitWidth + 12
                            radius: 11
                            color: Qt.rgba(1, 1, 1, 0.08)

                            Text {
                                id: toastTimeLbl
                                anchors.centerIn: parent
                                text: toastItem.time
                                color: Theme.colMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 5
                                font.weight: Font.Medium
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 24
                            Layout.preferredHeight: 24
                            radius: 12
                            color: dismissMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.06)
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: "\ue5cd" // close
                                color: dismissMouse.containsMouse ? Theme.colFg : Theme.colMuted
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize
                            }

                            MouseArea {
                                id: dismissMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    NotificationService.dismissToastById(toastItem.notifId)
                                }
                            }
                        }
                    }
                }
            }
        }
        }
    }
}
