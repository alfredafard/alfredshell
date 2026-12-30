import QtQuick
import QtQuick.Layouts
import "../"

Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property bool muted: false

    property string icon: ""
    property int iconSize: Theme.fontSize + 4
    property bool showValue: false
    property color activeColor: Theme.colMain
    property color trackColor: Qt.rgba(1, 1, 1, 0.14)
    property color thumbColor: "white"

    signal moved(real value)
    signal iconClicked()

    readonly property alias isPressed: sliderMouse.pressed

    implicitWidth: 200
    implicitHeight: 32

    readonly property real ratio: {
        if (root.muted) return 0
        const span = Math.max(0.001, root.to - root.from)
        return Math.max(0, Math.min(1, (root.value - root.from) / span))
    }

    RowLayout {
        anchors.fill: parent
        spacing: 10

        Rectangle {
            visible: root.icon !== ""
            Layout.preferredWidth: parent.height
            Layout.preferredHeight: parent.height
            radius: height / 2
            color: iconMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.08)
            Behavior on color { ColorAnimation { duration: 120 } }

            Text {
                anchors.centerIn: parent
                text: root.icon
                color: root.muted ? Theme.colMuted : (iconMouse.containsMouse ? Theme.colFg : root.activeColor)
                font.family: Theme.iconFontFamily
                font.pixelSize: root.iconSize
            }

            MaterialRipple {
                id: iconRipple
            }

            MouseArea {
                id: iconMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: (m) => {
                    iconRipple.trigger(m.x, m.y)
                    root.iconClicked()
                }
            }
        }

        Item {
            id: trackItem
            Layout.fillWidth: true
            Layout.fillHeight: true

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 16
                radius: 8
                color: root.trackColor
                clip: true

                Rectangle {
                    id: fillBar
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Math.max(0, Math.min(parent.width, parent.width * root.ratio))
                    topLeftRadius: 8
                    bottomLeftRadius:8
                    color: root.muted ? Theme.colMuted : root.activeColor

                    Behavior on width {
                        enabled: !sliderMouse.pressed
                        NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                    }
                }
            }

            Rectangle {
                id: thumbLine
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(trackItem.width - width, (trackItem.width * root.ratio) - width / 2))
                width: 4
                height: 26
                radius: 2
                color: root.muted ? Theme.colMuted : root.thumbColor
                visible: !root.muted || root.ratio > 0

                Behavior on x {
                    enabled: !sliderMouse.pressed
                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                }
            }

            MouseArea {
                id: sliderMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                hoverEnabled: true

                function apply(mx) {
                    const r = Math.max(0, Math.min(1, mx / trackItem.width))
                    const val = root.from + r * (root.to - root.from)
                    root.moved(Math.round(val / root.stepSize) * root.stepSize)
                }

                onClicked: (m) => apply(m.x)
                onPositionChanged: (m) => {
                    if (pressed) apply(m.x)
                }
                onWheel: (wheel) => {
                    const delta = (wheel.angleDelta.y > 0 ? 1 : -1) * 5
                    const newVal = Math.max(root.from, Math.min(root.to, root.value + delta))
                    root.moved(newVal)
                }
            }
        }

        Rectangle {
            visible: root.showValue
            Layout.preferredWidth: 50
            Layout.preferredHeight: parent.height
            radius: height / 2
            color: Qt.rgba(1, 1, 1, 0.08)

            Text {
                anchors.centerIn: parent
                text: root.muted ? "Mute" : `${Math.round(root.value)}%`
                color: root.muted ? Theme.colMuted : Theme.colFg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 2
                font.weight: Font.DemiBold
            }
        }
    }
}
