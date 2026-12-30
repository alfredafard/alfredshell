import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../functions"
import "../../../services"

Item {
    id: root

    readonly property bool isMediaActive: MprisService.hasMedia && MprisService.title !== "" && MprisService.title !== "Not Playing"
    readonly property bool isPlaying: MprisService.isPlaying
    readonly property bool smartHideMedia: Boolean((ConfigService.get("widgetSmartHide", {}) || {}).media)
    readonly property bool iconOnly: Boolean(ConfigService.get("mediaWidgetIconOnly", false))
    readonly property int maxTitleWidth: Number(ConfigService.get("mediaWidgetMaxWidth", 190))
    readonly property string scrollMode: String(ConfigService.get("mediaWidgetScrollMode", "track"))

    visible: !(smartHideMedia && !isPlaying)
    implicitWidth: visible ? capsule.implicitWidth : 0
    implicitHeight: capsule.implicitHeight

    readonly property string displayTitle: {
        if (!isMediaActive) return "Nothing playing"
        let t = String(MprisService.title || "").replace(/[\r\n]+/g, " ").replace(/\s{2,}/g, " ").trim()
        let a = String(MprisService.artist || "").replace(/[\r\n]+/g, " ").replace(/\s{2,}/g, " ").trim()
        if (a && a !== "Unknown Artist" && a !== "No media detected") {
            return `${t} • ${a}`
        }
        return t
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton
        onClicked: (mouse) => {
            capsule.triggerRipple(mouse.x, mouse.y)
            Barmenu.toggle("media")
        }

        onWheel: (wheel) => {
            if (root.scrollMode === "none") return
            if (root.scrollMode === "volume") {
                const step = Number(ConfigService.get("volumeStep", 5))
                AudioService.setVolume(AudioService.volumePercent + (wheel.angleDelta.y > 0 ? step : -step))
            } else {
                if (wheel.angleDelta.y > 0) {
                    MprisService.next()
                } else if (wheel.angleDelta.y < 0) {
                    MprisService.previous()
                }
            }
        }
    }

    Capsule {
        id: capsule
        scale: mouseArea.containsMouse ? 1.02 : 1.0
        hovered: mouseArea.containsMouse
        active: Barmenu.isOpen && Barmenu.currentTab === "media"

        RowLayout {
            spacing: 8
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                id: playPauseBtn
                Layout.preferredWidth: 26
                Layout.preferredHeight: 26
                radius: 13
                Layout.alignment: Qt.AlignVCenter
                z: 2
                color: iconMouse.pressed ? Qt.rgba(1, 1, 1, 0.16) : iconMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent"

                clip: true

                Behavior on color { ColorAnimation { duration: 140 } }
                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                scale: iconMouse.pressed ? 0.92 : iconMouse.containsMouse ? 1.05 : 1.0

                MaterialRipple {
                    id: iconRipple
                    radius: 13
                }

                Text {
                    anchors.centerIn: parent
                    text: {
                        if (!root.isMediaActive) return "\ue405"
                        return root.isPlaying ? "\ue034" : "\ue037"
                    }
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSize + 2
                    color: Theme.colFg
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                MouseArea {
                    id: iconMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: (mouse) => {
                        iconRipple.trigger(mouse.x, mouse.y)
                        if (root.isMediaActive) {
                            MprisService.playPause()
                        } else {
                            capsule.triggerRipple(root.width / 2, root.height / 2)
                            Barmenu.toggle("media")
                        }
                    }
                }
            }

            Text {
                id: titleText
                visible: !root.iconOnly
                Layout.maximumWidth: root.maxTitleWidth
                Layout.alignment: Qt.AlignVCenter
                text: root.displayTitle
                color: Theme.colMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + ModesService.effectiveFontBump
                elide: Text.ElideRight
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }
    }
}
