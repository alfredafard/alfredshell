import QtQuick
import QtQuick.Layouts
import "../../"

SettingRow {
    id: root

    // options: [{ value: "...", label: "..." }, ...]
    property var options: []
    property string currentValue: ""
    signal selected(string value)

    Flow {
        spacing: 6
        Layout.maximumWidth: 460

        Repeater {
            model: root.options

            delegate: Rectangle {
                id: chip
                required property var modelData
                readonly property bool isActive: String(root.currentValue) === String(modelData.value)

                implicitWidth: chipText.implicitWidth + 20
                implicitHeight: 28
                radius: 14
                color: isActive
                     ? Theme.colMain
                     : (chipMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(1, 1, 1, 0.07))
                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    id: chipText
                    anchors.centerIn: parent
                    text: chip.modelData.label
                    color: chip.isActive ? Theme.colOnMain : Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.max(10, Theme.fontSize - 2)
                    font.weight: chip.isActive ? Font.DemiBold : Font.Normal
                }

                MouseArea {
                    id: chipMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(String(chip.modelData.value))
                }
            }
        }
    }
}
