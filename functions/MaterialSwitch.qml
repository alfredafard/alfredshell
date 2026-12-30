import QtQuick
import "../"

Item {
    id: root

    property bool checked: false
    signal toggled()

    property string iconChecked: "\ue876"
    property string iconUnchecked: ""
    property string icon: ""
    property int iconSize: 12
    property color iconColorChecked: Theme.colMain
    property color iconColorUnchecked: Qt.rgba(1, 1, 1, 0.65)

    readonly property bool hasIcon: (root.icon !== "" || (root.checked ? root.iconChecked !== "" : root.iconUnchecked !== ""))
    readonly property string currentIcon: root.icon !== "" ? root.icon : (root.checked ? root.iconChecked : root.iconUnchecked)

    implicitWidth: 46
    implicitHeight: 26

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.colMain : Qt.rgba(1, 1, 1, 0.12)
        border.color: root.checked ? Theme.colMain : (mouseArea.containsMouse ? Qt.rgba(1, 1, 1, 0.35) : Qt.rgba(1, 1, 1, 0.22))
        border.width: root.checked ? 0 : 2

        Behavior on color {
            ColorAnimation { duration: 200; easing.type: Easing.OutCubic }
        }
        Behavior on border.color {
            ColorAnimation { duration: 200 }
        }

        // Thumb / Handle
        Rectangle {
            id: thumb
            readonly property real thumbSizeChecked: track.height - 6
            readonly property real thumbSizeUnchecked: root.hasIcon ? (track.height - 6) : (track.height - 12)

            width: root.checked ? thumbSizeChecked : thumbSizeUnchecked
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? (parent.width - width - 3) : 3

            color: root.checked ? (Theme.colOnMain || "#ffffff") : (mouseArea.containsMouse ? Theme.colFg : Theme.colMuted)

            Behavior on x {
                NumberAnimation {
                    duration: 320
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.7
                }
            }
            Behavior on width {
                NumberAnimation {
                    duration: 250
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.3
                }
            }
            Behavior on color {
                ColorAnimation { duration: 200 }
            }

            // Icon on thumb
            Text {
                id: thumbIcon
                anchors.centerIn: parent
                visible: (text !== "") && (opacity > 0)
                text: root.currentIcon
                font.family: Theme.iconFontFamily
                font.pixelSize: root.iconSize
                color: root.checked ? root.iconColorChecked : root.iconColorUnchecked
                opacity: (text !== "") ? 1.0 : 0.0
                scale: root.checked ? 1.0 : 0.85

                Behavior on opacity {
                    NumberAnimation { duration: 160 }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.6
                    }
                }
                Behavior on color {
                    ColorAnimation { duration: 180 }
                }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.toggled()
        }
    }
}
