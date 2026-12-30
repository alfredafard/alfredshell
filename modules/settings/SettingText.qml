import QtQuick
import QtQuick.Layouts
import "../../"

SettingRow {
    id: root

    property string text: ""
    property int inputWidth: 210
    signal committed(string value)

    RowLayout {
        spacing: 6

        Rectangle {
            Layout.preferredWidth: root.inputWidth
            Layout.preferredHeight: 32
            radius: 10
            color: Qt.rgba(1, 1, 1, 0.06)
            border.width: 1
            border.color: field.activeFocus ? Theme.colMain : Qt.rgba(1, 1, 1, 0.10)

            TextInput {
                id: field
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                text: root.text
                color: Theme.colFg
                selectionColor: Theme.colMain
                selectedTextColor: Theme.colOnMain
                selectByMouse: true
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(11, Theme.fontSize - 1)
                clip: true
                onAccepted: root.committed(text.trim())
            }
        }

        Rectangle {
            Layout.preferredHeight: 32
            Layout.preferredWidth: applyLbl.implicitWidth + 18
            radius: 10
            color: applyMouse.containsMouse ? Theme.colMain : Theme.withOpacity(Theme.colMain, 0.2)
            Behavior on color { ColorAnimation { duration: 120 } }

            Text {
                id: applyLbl
                anchors.centerIn: parent
                text: "Save"
                color: applyMouse.containsMouse ? Theme.colOnMain : Theme.colMain
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(10, Theme.fontSize - 2)
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: applyMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.committed(field.text.trim())
            }
        }
    }
}
