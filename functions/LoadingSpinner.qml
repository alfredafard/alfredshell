import QtQuick
import "../"

Item {
    id: root

    property int size: 16
    property real strokeWidth: 2
    property color color: Theme.colMain
    property bool running: visible

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    onColorChanged: canvas.requestPaint()
    onSizeChanged: canvas.requestPaint()
    onStrokeWidthChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        renderTarget: Canvas.FramebufferObject

        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            var cx = width / 2
            var cy = height / 2
            var r = Math.max(1, Math.min(cx, cy) - root.strokeWidth / 2 - 0.5)

            ctx.lineWidth = root.strokeWidth
            ctx.lineCap = "round"

            // Subtle track ring
            ctx.beginPath()
            ctx.strokeStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, 0.2)
            ctx.arc(cx, cy, r, 0, Math.PI * 2, false)
            ctx.stroke()

            // Spinning arc
            ctx.beginPath()
            ctx.strokeStyle = root.color
            ctx.arc(cx, cy, r, -Math.PI / 2, Math.PI * 0.9, false)
            ctx.stroke()
        }

        RotationAnimation on rotation {
            from: 0
            to: 360
            duration: 850
            loops: Animation.Infinite
            running: root.running && root.visible
        }
    }
}
