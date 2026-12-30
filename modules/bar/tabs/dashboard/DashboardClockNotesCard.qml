pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../../../../"
import "../../../../functions"
import "../../../../services"
import "../../../../functions/Jalali.js" as Jalali

Rectangle {
    required property var tabRoot
    property real bloopValue: 1.0

    id: digitalClockCard
    Layout.fillWidth: true
    Layout.preferredHeight: 235
    radius: 18
    color: digitalMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.05)
    border.width: 0
    Behavior on color { ColorAnimation { duration: 140 } }
    transformOrigin: Item.Center
    scale: 0.96 + 0.04 * digitalClockCard.bloopValue
    transform: Translate { y: (1.0 - digitalClockCard.bloopValue) * 14 }

    MaterialRipple { id: digitalRipple }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 18

        // Left Side: Big Prominent Digital Clock & Date & Greeting
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 4

            // Clock Header (matches Media, Weather, and Notes widgets)
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: "\ue8b5" // schedule / clock
                    color: Theme.colMain
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSize + 2
                }

                Text {
                    text: "Clock"
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.DemiBold
                }
            }

            Item { Layout.preferredHeight: 10 }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: digitalClockCard.tabRoot.currentTime
                color: Theme.colFg
                font.family: Theme.fontFamily
                font.pixelSize: 52
                font.weight: Font.Bold
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: digitalClockCard.tabRoot.currentDate
                color: Theme.colMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.weight: Font.Normal
            }

            Item { Layout.preferredHeight: 6 }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: digitalClockCard.tabRoot.getGreeting()
                color: Theme.colMain
                font.family: Theme.fontFamily
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }

            Item { Layout.fillHeight: true }
        }

        // Vertical Divider
        Rectangle {
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            Layout.topMargin: 4
            Layout.bottomMargin: 4
            color: Qt.rgba(1, 1, 1, 0.08)
        }

        // Right Side: Today's Notes
        ColumnLayout {
            visible: Boolean(ConfigService.get("showNotesOnDashboard", true))
            Layout.preferredWidth: 210
            Layout.fillHeight: true
            spacing: 8

            // Notes Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: "\ue896" // event_note
                    color: Theme.colMain
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSize + 2
                }

                Text {
                    text: "Today's Notes"
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.DemiBold
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    width: 22
                    height: 22
                    radius: 11
                    color: Theme.withOpacity(Theme.colMain, 0.2)
                    Text {
                        anchors.centerIn: parent
                        text: CalendarNotesService.todayNotes.length
                        color: Theme.colMain
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 3
                        font.weight: Font.Bold
                    }
                }
            }

            // Notes List (Left-aligned for both English and Persian)
            ListView {
                id: dashNotesList
                visible: digitalClockCard.tabRoot.hasTodayNotes
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 5
                model: CalendarNotesService.todayNotes

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: dashNotesList.width
                    height: Math.max(26, dashNoteRow.implicitHeight + 8)
                    radius: 6
                    color: Qt.rgba(1, 1, 1, 0.04)

                    RowLayout {
                        id: dashNoteRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 6

                        Rectangle {
                            Layout.alignment: Qt.AlignTop
                            Layout.topMargin: 6
                            width: 5
                            height: 5
                            radius: 2.5
                            color: Theme.colMain
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData
                            color: Theme.colFg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 2
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            lineHeight: 1.2
                            horizontalAlignment: Text.AlignLeft
                        }
                    }
                }
            }

            // Empty State when no notes today (Centered & lowered)
            Item {
                visible: !digitalClockCard.tabRoot.hasTodayNotes
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "\ue873" // note
                        color: Qt.rgba(1, 1, 1, 0.18)
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 34
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No notes for today"
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 2
                    }
                }
            }
        }
    }

    MouseArea {
        id: digitalMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: (m) => {
            digitalRipple.trigger(m.x, m.y)
            Barmenu.open("calendar")
        }
    }
}
