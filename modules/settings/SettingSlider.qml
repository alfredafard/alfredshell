import QtQuick
import QtQuick.Layouts
import "../../"
import "../../functions"

SettingRow {
    id: root

    property real value: 0
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property string suffix: ""
    property int decimals: 0
    property int sliderWidth: 180
    signal edited(real newValue)

    Item {
        readonly property int valueColWidth: 54
        implicitWidth: root.sliderWidth + valueColWidth + 10
        implicitHeight: 30
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight

        RowLayout {
            anchors.fill: parent
            spacing: 10

            Item {
                id: trackWrap
                Layout.preferredWidth: root.sliderWidth
                Layout.fillHeight: true

                readonly property real ratio: Math.max(0, Math.min(1, (root.value - root.from) / Math.max(0.0001, root.to - root.from)))

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 6
                    radius: 3
                    color: Qt.rgba(1, 1, 1, 0.14)

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width * trackWrap.ratio
                        radius: 3
                        color: Theme.colMain
                    }
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(trackWrap.width - width, trackWrap.width * trackWrap.ratio - width / 2))
                    width: 14
                    height: 14
                    radius: 7
                    color: Theme.colMain
                    border.width: 2
                    border.color: Theme.colBg
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor

                    function updateFromX(mx) {
                        const r = Math.max(0, Math.min(1, mx / Math.max(1, trackWrap.width)))
                        const raw = root.from + r * (root.to - root.from)
                        const stepped = Math.round(raw / root.stepSize) * root.stepSize
                        const fixed = Number(stepped.toFixed(root.decimals))
                        root.edited(Math.max(root.from, Math.min(root.to, fixed)))
                    }

                    onPressed: (m) => updateFromX(m.x)
                    onPositionChanged: (m) => { if (pressed) updateFromX(m.x) }
                }
            }

            Text {
                id: valText
                Layout.preferredWidth: 54
                horizontalAlignment: Text.AlignRight
                text: (root.decimals > 0 ? root.value.toFixed(root.decimals) : Math.round(root.value)) + root.suffix
                color: Theme.colMain
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(11, Theme.fontSize - 1)
                font.weight: Font.DemiBold
            }
        }
    }
}
