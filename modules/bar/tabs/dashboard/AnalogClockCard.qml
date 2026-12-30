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

    function repaintClock() {
        analogClock.requestPaint()
    }

    id: analogClockCard
    Layout.fillWidth: true
    Layout.preferredHeight: 260
    Layout.maximumHeight: 260
    Layout.minimumHeight: 260
    radius: 18
    color: analogMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.05)
    border.width: 0
    Behavior on color { ColorAnimation { duration: 140 } }
    transformOrigin: Item.Center
    scale: 0.96 + 0.04 * analogClockCard.bloopValue
    transform: Translate { y: (1.0 - analogClockCard.bloopValue) * 14 }

    MaterialRipple { id: analogRipple }

    // Centered Material You Scalloped Clock Dial
    Canvas {
        id: analogClock
        anchors.centerIn: parent
        width: 220
        height: 220

        onPaint: {
            if (width <= 20 || height <= 20) return
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            var cx = width / 2
            var cy = height / 2
            var rBase = (width / 2) - 10
            var amp = rBase * 0.065 // Smooth 12-lobed scallop wave

            // 1. Draw 12-lobed Scalloped Flower Dial
            ctx.beginPath()
            var steps = 180
            for (var i = 0; i <= steps; i++) {
                var rad = i * (2 * Math.PI / steps)
                var r = rBase + amp * Math.cos(12 * rad)
                var px = cx + r * Math.cos(rad)
                var py = cy + r * Math.sin(rad)
                if (i === 0) ctx.moveTo(px, py)
                else ctx.lineTo(px, py)
            }
            ctx.closePath()

            // Scallop background fill from wallpaper/theme palette
            ctx.fillStyle = Theme.withOpacity(Theme.colMain, 0.22)
            ctx.fill()

            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.08)
            ctx.lineWidth = 1.5
            ctx.stroke()

            // 2. Thick Capsule Hands & Second Indicator Dot
            var d = analogClockCard.tabRoot.now
            var hr = d.getHours() % 12 + d.getMinutes() / 60
            var min = d.getMinutes() + d.getSeconds() / 60
            var sec = d.getSeconds()

            var hrAngle = hr * (Math.PI / 6) - (Math.PI / 2)
            var minAngle = min * (Math.PI / 30) - (Math.PI / 2)
            var secAngle = sec * (Math.PI / 30) - (Math.PI / 2)

            var handThickness = Math.max(12, Math.round(rBase * 0.16))

            // Hour Hand (Thick Rounded Pill, ~0.40 radius)
            var hrLen = rBase * 0.40
            ctx.save()
            ctx.beginPath()
            ctx.moveTo(cx, cy)
            ctx.lineTo(cx + hrLen * Math.cos(hrAngle), cy + hrLen * Math.sin(hrAngle))
            ctx.strokeStyle = Theme.colMain
            ctx.lineWidth = handThickness
            ctx.lineCap = "round"
            ctx.stroke()
            ctx.restore()

            // Minute Hand (Thick Rounded Pill, ~0.62 radius, with subtle outline for clarity)
            var minLen = rBase * 0.62
            ctx.save()
            ctx.beginPath()
            ctx.moveTo(cx, cy)
            ctx.lineTo(cx + minLen * Math.cos(minAngle), cy + minLen * Math.sin(minAngle))
            ctx.strokeStyle = Theme.withOpacity(Theme.colBg, 0.5)
            ctx.lineWidth = handThickness + 2.5
            ctx.lineCap = "round"
            ctx.stroke()

            ctx.beginPath()
            ctx.moveTo(cx, cy)
            ctx.lineTo(cx + minLen * Math.cos(minAngle), cy + minLen * Math.sin(minAngle))
            ctx.strokeStyle = Theme.colMain
            ctx.lineWidth = handThickness
            ctx.lineCap = "round"
            ctx.stroke()
            ctx.restore()

            // Seamless Center Joint
            ctx.beginPath()
            ctx.arc(cx, cy, handThickness / 2, 0, 2 * Math.PI)
            ctx.fillStyle = Theme.colMain
            ctx.fill()

            // Second Indicator Dot orbiting dial
            var secOrbitR = rBase * 0.70
            var secDotX = cx + secOrbitR * Math.cos(secAngle)
            var secDotY = cy + secOrbitR * Math.sin(secAngle)
            var secDotRadius = Math.max(5, Math.round(rBase * 0.070))

            ctx.beginPath()
            ctx.arc(secDotX, secDotY, secDotRadius, 0, 2 * Math.PI)
            ctx.fillStyle = Theme.colMain
            ctx.fill()
        }
    }

    MouseArea {
        id: analogMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: (m) => {
            analogRipple.trigger(m.x, m.y)
            Barmenu.open("calendar")
        }
    }
}
