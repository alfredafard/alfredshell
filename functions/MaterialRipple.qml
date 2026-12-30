import QtQuick
import "../services"

Item {
    id: root
    anchors.fill: parent
    clip: true

    property color rippleColor: Qt.rgba(1, 1, 1, 0.16)
    property real radius: (parent && parent.radius !== undefined) ? parent.radius : 0

    function trigger(originX, originY) {
        if (!ConfigService.materialRippleEnabled || ModesService.effectiveReduceMotion) return
        var ox = (originX !== undefined && originX >= 0) ? originX : width / 2
        var oy = (originY !== undefined && originY >= 0) ? originY : height / 2

        wave.x = ox
        wave.y = 0
        wave.width = 0
        wave.height = root.height
        wave.opacity = 0.24

        anim.stop()
        anim.start()
    }

    Rectangle {
        id: wave
        height: root.height
        radius: root.radius
        color: root.rippleColor
        opacity: 0

        ParallelAnimation {
            id: anim

            NumberAnimation {
                target: wave
                property: "x"
                to: 0
                duration: 240
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: wave
                property: "width"
                to: root.width
                duration: 240
                easing.type: Easing.OutCubic
            }
            SequentialAnimation {
                PauseAnimation { duration: 60 }
                NumberAnimation {
                    target: wave
                    property: "opacity"
                    to: 0
                    duration: 200
                    easing.type: Easing.OutQuad
                }
            }
        }
    }
}
