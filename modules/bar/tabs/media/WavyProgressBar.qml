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

ColumnLayout {

    Layout.fillWidth: true
    Layout.leftMargin: 52
    Layout.rightMargin: 52
    Layout.preferredHeight: 42
    Layout.minimumHeight: 42
    Layout.maximumHeight: 42
    Layout.fillHeight: false
    spacing: 3

    Item {
        id: waveTrack
        Layout.fillWidth: true
        Layout.preferredHeight: 20

        property real phase: 0
        property real waveAmp: MprisService.isPlaying ? 3.5 : 0.0
        Behavior on waveAmp { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        NumberAnimation on phase {
            from: 0
            to: 24
            duration: 1200
            loops: Animation.Infinite
            running: MprisService.isPlaying && Barmenu.isOpen && Barmenu.currentTab === "media"
        }

        onPhaseChanged: progressCanvas.requestPaint()
        onWaveAmpChanged: progressCanvas.requestPaint()

        Connections {
            target: MprisService
            function onProgressChanged() { progressCanvas.requestPaint() }
            function onIsPlayingChanged() { progressCanvas.requestPaint() }
            function onTrackSignatureChanged() { progressCanvas.requestPaint() }
        }

        Connections {
            target: Barmenu
            function onIsOpenChanged() {
                if (Barmenu.isOpen && Barmenu.currentTab === "media") {
                    progressCanvas.requestPaint()
                }
            }
            function onCurrentTabChanged() {
                if (Barmenu.isOpen && Barmenu.currentTab === "media") {
                    progressCanvas.requestPaint()
                }
            }
        }

        Connections {
            target: Theme
            function onColMainChanged() { progressCanvas.requestPaint() }
        }

        Canvas {
            id: progressCanvas
            anchors.fill: parent
            renderTarget: Canvas.Image
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onVisibleChanged: if (visible) requestPaint()

            onPaint: {
                if (width <= 8 || height <= 0) return
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)

                var y0 = height / 2
                var p = Math.max(0, Math.min(1, MprisService.progress))
                var xStart = 4
                var xEnd = width - 4
                var xp = xStart + (xEnd - xStart) * p
                var lambda = 24
                var A = waveTrack.waveAmp

                // 1. Unplayed straight track (rounded ends)
                ctx.beginPath()
                ctx.moveTo(xp, y0)
                ctx.lineTo(xEnd, y0)
                ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.16)
                ctx.lineWidth = 3
                ctx.lineCap = "round"
                ctx.stroke()

                // 2. Played wavy track (rounded ends)
                ctx.beginPath()
                ctx.moveTo(xStart, y0)
                if (xp > xStart + 2) {
                    if (A > 0.1) {
                        for (var x = xStart; x <= xp; x += 2) {
                            var taper = Math.min(1, (x - xStart) / 8) * Math.min(1, (xp - x) / 8)
                            var y = y0 + A * taper * Math.sin((x - xStart - waveTrack.phase) * (2 * Math.PI / lambda))
                            ctx.lineTo(x, y)
                        }
                    } else {
                        ctx.lineTo(xp, y0)
                    }
                    ctx.lineTo(xp, y0)
                    ctx.strokeStyle = Theme.colMain
                    ctx.lineWidth = 3
                    ctx.lineCap = "round"
                    ctx.stroke()
                }

                // 3. Vertical capsule thumb at xp
                ctx.beginPath()
                ctx.moveTo(xp, y0 - 6)
                ctx.lineTo(xp, y0 + 6)
                ctx.strokeStyle = Theme.colMain
                ctx.lineWidth = 4
                ctx.lineCap = "round"
                ctx.stroke()
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: (mouse) => {
                var ratio = Math.max(0, Math.min(1, (mouse.x - 4) / Math.max(1, width - 8)))
                MprisService.seekToProgress(ratio)
            }
            onPositionChanged: (mouse) => {
                if (pressed) {
                    var ratio = Math.max(0, Math.min(1, (mouse.x - 4) / Math.max(1, width - 8)))
                    MprisService.seekToProgress(ratio)
                }
            }
        }
    }

    // Time labels below the progress bar (aligned to ends)
    RowLayout {
        Layout.fillWidth: true

        Text {
            text: MprisService.formatTime(MprisService.position)
            color: Theme.colMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize - 3
        }

        Item { Layout.fillWidth: true }

        Text {
            text: MprisService.formatTime(MprisService.length)
            color: Theme.colMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize - 3
        }
    }
}
