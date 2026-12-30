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

Item {
    id: coverContainer
    property alias coverDiskItem: coverDisk
    Layout.alignment: Qt.AlignHCenter
    Layout.preferredWidth: 176
    Layout.preferredHeight: 176
    Layout.minimumHeight: 176
    Layout.maximumHeight: 176
    implicitWidth: 176
    implicitHeight: 176
    Layout.fillHeight: false

    // Cava Equalizer Aura strictly around the outer perimeter
    Canvas {
        id: cavaCanvas
        anchors.fill: parent
        renderTarget: Canvas.FramebufferObject
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4

        Connections {
            target: CavaService
            function onValuesChanged() {
                if (Barmenu.isOpen && Barmenu.currentTab === "media") {
                    cavaCanvas.requestPaint()
                }
            }
        }

        Connections {
            target: MprisService
            function onIsPlayingChanged() {
                cavaCanvas.requestPaint()
            }
        }

        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)

            // Do not draw cava aura when paused
            if (!MprisService.isPlaying) return

            var cx = width / 2
            var cy = height / 2
            var r0 = 68 // Radius matching cover edge
            var vals = CavaService.values || []

            var pts = []
            var half = Math.max(1, Math.min(24, vals.length))
            var total = half * 2

            for (var i = 0; i < total; i++) {
                var valIdx = (i < half) ? i : (total - 1 - i)
                var rawAmp = (valIdx < vals.length) ? (vals[valIdx] / 100) : 0
                var amp = Math.max(0, Math.min(1, rawAmp))
                var r = r0 + (amp * 24)
                var angle = (i / total) * 2 * Math.PI - Math.PI / 2
                pts.push({ x: cx + r * Math.cos(angle), y: cy + r * Math.sin(angle) })
            }

            if (pts.length < 3) return

            // Outer wave path
            ctx.beginPath()
            var pLast = pts[pts.length - 1]
            var p0 = pts[0]
            ctx.moveTo((pLast.x + p0.x) / 2, (pLast.y + p0.y) / 2)

            for (var j = 0; j < pts.length; j++) {
                var cur = pts[j]
                var nxt = pts[(j + 1) % pts.length]
                ctx.quadraticCurveTo(cur.x, cur.y, (cur.x + nxt.x) / 2, (cur.y + nxt.y) / 2)
            }
            ctx.closePath()

            // Inner cutout circle (counter-clockwise) -> leaves center 100% empty!
            ctx.moveTo(cx + r0, cy)
            ctx.arc(cx, cy, r0, 0, 2 * Math.PI, true)
            ctx.closePath()

            // No gradient - flat solid accent fill
            var mainCol = Theme.colMain
            ctx.fillStyle = Qt.rgba(mainCol.r, mainCol.g, mainCol.b, 0.70)
            ctx.fill("evenodd")

            // Outer stroke (width: 3.0)
            ctx.beginPath()
            ctx.moveTo((pLast.x + p0.x) / 2, (pLast.y + p0.y) / 2)
            for (var k = 0; k < pts.length; k++) {
                var c = pts[k]
                var n = pts[(k + 1) % pts.length]
                ctx.quadraticCurveTo(c.x, c.y, (c.x + n.x) / 2, (c.y + n.y) / 2)
            }
            ctx.closePath()
            ctx.strokeStyle = Qt.rgba(mainCol.r, mainCol.g, mainCol.b, 0.95)
            ctx.lineWidth = 3.0
            ctx.stroke()
        }
    }

    // Circular Cover Art Image (Opaque center with PERSISTENT BORDER)
    Item {
        id: coverDisk
        anchors.centerIn: parent
        width: 136
        height: 136
        implicitWidth: 136
        implicitHeight: 136
        z: 2

        // Solid base background
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theme.colSurfaceContainerHigh || "#222"
            z: -1
        }

        // Fallback Music / Media Note
        Item {
            anchors.centerIn: parent
            visible: MprisService.artUrl === "" || !coverCanvas.hasLoadedImage
            z: 1
            width: 60
            height: 60

            Text {
                anchors.centerIn: parent
                text: (MprisService.identity && MprisService.identity.toLowerCase().indexOf("haruna") !== -1) ? "\ue04b" : "\ue405"
                color: Theme.colMain
                font.family: Theme.iconFontFamily
                font.pixelSize: 44
            }
        }

        // Helper Image to measure source dimensions for aspect crop
        Image {
            id: coverAspectImg
            source: MprisService.artUrl
            fillMode: Image.PreserveAspectCrop
            width: 0
            height: 0
            visible: false
            cache: true
            onStatusChanged: {
                if (status === Image.Ready) {
                    coverCanvas.requestPaint()
                } else if (status === Image.Error && source !== "") {
                    coverCanvas.hasLoadedImage = false
                    MprisService.invalidateArtUrl(source)
                    coverCanvas.requestPaint()
                }
            }
        }

        // Rock-solid circular cover art via Canvas:
        // Works perfectly with data: URLs, file: URLs, http: URLs,
        // and never vanishes on pause, close, or reopen!
        Canvas {
            id: coverCanvas
            anchors.fill: parent
            renderTarget: Canvas.FramebufferObject
            visible: MprisService.artUrl !== "" && hasLoadedImage
            z: 2
            property string artUrl: MprisService.artUrl
            property bool hasLoadedImage: false

            onArtUrlChanged: {
                hasLoadedImage = (artUrl !== "" && isImageLoaded(artUrl))
                if (artUrl !== "") {
                    loadImage(artUrl)
                }
                requestPaint()
            }

            onImageLoaded: {
                hasLoadedImage = true
                requestPaint()
            }

            Component.onCompleted: {
                if (artUrl !== "") {
                    hasLoadedImage = isImageLoaded(artUrl)
                    loadImage(artUrl)
                }
                requestPaint()
            }

            Connections {
                target: Barmenu
                function onIsOpenChanged() {
                    if (Barmenu.isOpen && coverCanvas.visible) {
                        if (coverCanvas.artUrl !== "" && !coverCanvas.isImageLoaded(coverCanvas.artUrl)) {
                            coverCanvas.loadImage(coverCanvas.artUrl)
                        }
                        coverCanvas.requestPaint()
                    }
                }
            }

            Connections {
                target: MprisService
                function onIsPlayingChanged() {
                    coverCanvas.requestPaint()
                }
            }

            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                if (artUrl === "" || !isImageLoaded(artUrl)) return
                hasLoadedImage = true

                var iw = coverAspectImg.sourceSize.width || width
                var ih = coverAspectImg.sourceSize.height || height
                var scale = Math.max(width / iw, height / ih)
                var sw = width / scale
                var sh = height / scale
                var sx = (iw - sw) / 2
                var sy = (ih - sh) / 2

                ctx.save()
                ctx.beginPath()
                ctx.arc(width / 2, height / 2, width / 2, 0, 2 * Math.PI)
                ctx.closePath()
                ctx.clip()
                ctx.drawImage(artUrl, sx, sy, sw, sh, 0, 0, width, height)
                ctx.restore()
            }
        }

        // Persistent Outer Border (crisp, hardware-antialiased, width: 3)
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.color: Theme.colMain
            border.width: 3
            antialiasing: true
        }
    }
}
