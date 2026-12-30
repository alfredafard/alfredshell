pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import "../../../../"
import "../../../../functions"
import "../../../../services"

ColumnLayout {
    id: notifPanel
    property real tabEnterProgress: 1.0

    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: 10

    transform: Translate {
        y: (1.0 - notifPanel.tabEnterProgress) * 18
    }

        // Header (Locked height so "Notifications" label never shifts when cleared)
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 28
            Layout.minimumHeight: 28
            Layout.maximumHeight: 28
            spacing: 8

            Text {
                text: "Notifications"
                color: Theme.colFg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 1
                font.weight: Font.DemiBold
                Layout.alignment: Qt.AlignVCenter
            }

            Rectangle {
                visible: NotificationService.historyCount > 0
                implicitWidth: Math.max(22, notifCountText.implicitWidth + 10)
                implicitHeight: 20
                radius: 10
                color: Theme.withOpacity(Theme.colMain, 0.18)
                Layout.alignment: Qt.AlignVCenter

                Text {
                    id: notifCountText
                    anchors.centerIn: parent
                    text: `${NotificationService.historyCount}`
                    color: Theme.colMain
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 3
                    font.weight: Font.Bold
                }
            }

            Item { Layout.fillWidth: true }

            // Clear All button with smooth transition (always occupies row height)
            Rectangle {
                id: clearAllBtn
                Layout.preferredHeight: 26
                Layout.preferredWidth: 64
                Layout.alignment: Qt.AlignVCenter
                radius: 13
                color: clearMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07)
                opacity: NotificationService.historyCount > 0 ? 1 : 0
                scale: NotificationService.historyCount > 0 ? (clearMouse.pressed ? 0.94 : 1.0) : 0.85
                enabled: NotificationService.historyCount > 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 120 } }

                MaterialRipple { id: clearAllRipple }

                Text {
                    anchors.centerIn: parent
                    text: "Clear"
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 2
                }

                Timer {
                    id: clearAllDelayTimer
                    interval: 220
                    repeat: false
                    onTriggered: NotificationService.clearHistory()
                }

                MouseArea {
                    id: clearMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: clearAllBtn.enabled
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (m) => {
                        clearAllRipple.trigger(m.x, m.y)
                        // Stagger slide dismiss all visible cards
                        for (var i = 0; i < notifList.contentItem.children.length; i++) {
                            var c = notifList.contentItem.children[i]
                            if (c && c.isDismissing !== undefined) {
                                c.isDismissing = true
                            }
                        }
                        clearAllDelayTimer.start()
                    }
                }
            }
        }

        // Notification List / Empty State + Compact Floating DND Pill with Invisible Full-Width Mask
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                visible: NotificationService.historyCount === 0
                spacing: 8

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "\ue7f7" // notifications_none
                    color: Theme.colMuted
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 42
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "No notifications"
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 1
                }
            }

            // Notification History List bound to persistent ListModel
            ListView {
                id: notifList
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 44
                visible: NotificationService.historyCount > 0
                clip: true
                spacing: 8
                model: NotificationService.historyModel

                add: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
                        NumberAnimation { property: "y"; from: -18; duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.animationCurves.emphasizedDecel }
                        NumberAnimation { property: "scale"; from: 0.96; to: 1.0; duration: 260; easing.type: Easing.OutCubic }
                    }
                }
                displaced: Transition {
                    NumberAnimation { properties: "y"; duration: 220; easing.type: Easing.OutCubic }
                }

                delegate: Rectangle {
                    id: notifCard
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

                    property bool isDismissing: false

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

                    width: notifList.width
                    height: 66
                    radius: 15
                    color: (notifCardMouse.containsMouse && hasTarget) ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.05)
                    Behavior on color { ColorAnimation { duration: 140 } }

                    x: isDismissing ? (width + 40) : 0
                    opacity: isDismissing ? 0 : 1
                    Behavior on x {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutQuad
                        }
                    }
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.OutCubic
                        }
                    }

                    MouseArea {
                        id: notifCardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: notifCard.hasTarget ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (NotificationService.openNotificationTarget({
                                notifId: notifCard.notifId,
                                filePath: notifCard.filePath
                            })) {
                                Barmenu.close()
                            }
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 10

                        // App Icon or File Thumbnail (e.g. Screenshot)
                        Rectangle {
                            Layout.preferredWidth: 40
                            Layout.preferredHeight: 40
                            radius: 11
                            color: Qt.rgba(1, 1, 1, 0.08)
                            clip: true

                            Image {
                                id: notifThumbImg
                                anchors.fill: parent
                                fillMode: Image.PreserveAspectCrop
                                sourceSize: Qt.size(80, 80)
                                visible: notifCard.thumbSource !== "" && status === Image.Ready
                                source: notifCard.thumbSource
                            }

                            IconImage {
                                id: notifCardIcon
                                anchors.centerIn: parent
                                width: 22
                                height: 22
                                visible: !notifThumbImg.visible && notifCard.appIcon !== "" && notifCard.thumbSource === "" && status === Image.Ready
                                source: (notifCard.appIcon !== "" && notifCard.thumbSource === "") ? Quickshell.iconPath(notifCard.appIcon) : ""
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: !notifThumbImg.visible && !notifCardIcon.visible
                                text: "\ue7f4"
                                color: Theme.colMain
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize + 4
                            }
                        }

                        // Text details
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: notifCard.appName
                                color: Theme.colMain
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 3
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: notifCard.summary
                                color: Theme.colFg
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 1
                                font.weight: Font.Normal
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: notifCard.body
                                color: Theme.colMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 3
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        // Right Side: Material File/Open Pill + Time Pill + Dismiss Button
                        RowLayout {
                            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                            spacing: 6

                            Rectangle {
                                visible: notifCard.hasTarget
                                Layout.preferredHeight: 22
                                Layout.preferredWidth: 22
                                radius: 11
                                color: notifCardMouse.containsMouse ? Theme.withOpacity(Theme.colMain, 0.28) : Theme.withOpacity(Theme.colMain, 0.16)
                                Behavior on color { ColorAnimation { duration: 130 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: notifCard.filePath !== "" ? "\ue24d" : "\ue89e"
                                    color: Theme.colMain
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 13
                                }
                            }

                            Rectangle {
                                Layout.preferredHeight: 22
                                Layout.preferredWidth: cardTimeTxt.implicitWidth + 12
                                radius: 11
                                color: Qt.rgba(1, 1, 1, 0.08)

                                Text {
                                    id: cardTimeTxt
                                    anchors.centerIn: parent
                                    text: notifCard.time
                                    color: Theme.colMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 5
                                    font.weight: Font.Medium
                                }
                            }

                            // Delete button (Slide out on dismiss)
                            Rectangle {
                                Layout.preferredWidth: 26
                                Layout.preferredHeight: 26
                                radius: 13
                                color: itemDelMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.06)
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "\ue5cd"
                                    color: itemDelMouse.containsMouse ? Theme.colFg : Theme.colMuted
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize
                                }

                                Timer {
                                    id: singleDismissTimer
                                    interval: 210
                                    repeat: false
                                    onTriggered: NotificationService.dismissHistoryItem(notifCard.notifId)
                                }

                                MouseArea {
                                    id: itemDelMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        notifCard.isDismissing = true
                                        singleDismissTimer.start()
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Transparent bottom bar holding the DND switch (list clips cleanly above it)
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                z: 5
                height: 40
                color: "transparent"
                border.width: 0

                Rectangle {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    width: 58
                    height: 36
                    radius: 18
                    color: "transparent"
                    border.width: 0

                    MaterialSwitch {
                        anchors.centerIn: parent
                        implicitWidth: 46
                        implicitHeight: 26
                        checked: NotificationService.dndEnabled
                        iconChecked: "\ue7f7"
                        iconUnchecked: "\ue7f4"
                        iconSize: 13
                        iconColorChecked: Theme.colMain
                        iconColorUnchecked: Qt.rgba(1, 1, 1, 0.7)
                        onToggled: NotificationService.toggleDnd()
                    }
                }
            }
        }
    }
