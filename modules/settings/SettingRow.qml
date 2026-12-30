import QtQuick
import QtQuick.Layouts
import "../../"

Rectangle {
    id: root

    property string title: ""
    property string description: ""
    property string badge: ""
    property bool compact: false
    default property alias control: controlSlot.data

    Layout.fillWidth: true
    implicitHeight: Math.max(compact ? 46 : 56, rowLayout.implicitHeight + (compact ? 14 : 20))
    radius: Math.min(Theme.rounding, 16)
    color: Qt.rgba(Theme.colOnSurface.r, Theme.colOnSurface.g, Theme.colOnSurface.b, 0.045)
    border.width: 1
    border.color: Qt.rgba(Theme.colOnSurface.r, Theme.colOnSurface.g, Theme.colOnSurface.b, 0.06)

    RowLayout {
        id: rowLayout
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        anchors.topMargin: root.compact ? 7 : 10
        anchors.bottomMargin: root.compact ? 7 : 10
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: root.title
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Rectangle {
                    visible: root.badge !== ""
                    implicitWidth: badgeText.implicitWidth + 10
                    implicitHeight: 18
                    radius: 9
                    color: Theme.withOpacity(Theme.colMain, 0.16)

                    Text {
                        id: badgeText
                        anchors.centerIn: parent
                        text: root.badge
                        color: Theme.colMain
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.max(9, Theme.fontSize - 4)
                        font.weight: Font.DemiBold
                    }
                }
            }

            Text {
                visible: root.description !== ""
                Layout.fillWidth: true
                text: root.description
                color: Theme.colMuted
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(10, Theme.fontSize - 2)
                wrapMode: Text.Wrap
            }
        }

        RowLayout {
            id: controlSlot
            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
            Layout.fillWidth: false
            Layout.preferredWidth: implicitWidth
            spacing: 8
        }
    }
}
