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
    property real bloopValue: 1.0

    id: mediaCard
    Layout.fillWidth: true
    Layout.fillHeight: true
    radius: 18
    color: mediaMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.05)
    border.width: 0
    Behavior on color { ColorAnimation { duration: 140 } }
    transformOrigin: Item.Center
    scale: 0.955 + 0.045 * mediaCard.bloopValue
    transform: Translate { y: (1.0 - mediaCard.bloopValue) * 18 }

    MaterialRipple { id: mediaRipple }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        // Media Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "\ue030"
                color: Theme.colMain
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSize + 1
            }

            Text {
                text: MprisService.identity || "Media Player"
                color: Theme.colFg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Rectangle {
                visible: MprisService.isPlaying
                width: 8
                height: 8
                radius: 4
                color: Theme.colMain
            }
        }

        // Cover Art & Track Info
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // Circular Cover Disk
            Item {
                Layout.preferredWidth: 68
                Layout.preferredHeight: 68
                Layout.alignment: Qt.AlignVCenter

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Theme.colSurfaceContainerHigh || "#222"
                    z: -1
                }

                Text {
                    anchors.centerIn: parent
                    z: 2
                    visible: MprisService.artUrl === "" || !dashCoverCanvas.hasLoadedImage
                    text: "\ue405" // music_note
                    color: Theme.colMain
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 30
                }

                Image {
                    id: dashArtHelper
                    source: MprisService.artUrl
                    visible: false
                    onStatusChanged: {
                        if (status === Image.Ready) {
                            dashCoverCanvas.requestPaint()
                        } else if (status === Image.Error && source !== "") {
                            dashCoverCanvas.hasLoadedImage = false
                            MprisService.invalidateArtUrl(source)
                            dashCoverCanvas.requestPaint()
                        }
                    }
                }

                Canvas {
                    id: dashCoverCanvas
                    anchors.fill: parent
                    renderTarget: Canvas.FramebufferObject
                    visible: MprisService.artUrl !== "" && hasLoadedImage
                    property string artUrl: MprisService.artUrl
                    property bool hasLoadedImage: false

                    onArtUrlChanged: {
                        hasLoadedImage = (artUrl !== "" && isImageLoaded(artUrl))
                        if (artUrl !== "") loadImage(artUrl)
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

                    onVisibleChanged: {
                        if (visible && artUrl !== "") {
                            if (!isImageLoaded(artUrl)) loadImage(artUrl)
                            requestPaint()
                        }
                    }

                    Connections {
                        target: Barmenu
                        function onIsOpenChanged() {
                            if (Barmenu.isOpen && dashCoverCanvas.visible) {
                                if (dashCoverCanvas.artUrl !== "" && !dashCoverCanvas.isImageLoaded(dashCoverCanvas.artUrl)) {
                                    dashCoverCanvas.loadImage(dashCoverCanvas.artUrl)
                                }
                                dashCoverCanvas.requestPaint()
                            }
                        }
                        function onCurrentTabChanged() {
                            if (Barmenu.currentTab === "dashboard" && dashCoverCanvas.visible) {
                                if (dashCoverCanvas.artUrl !== "" && !dashCoverCanvas.isImageLoaded(dashCoverCanvas.artUrl)) {
                                    dashCoverCanvas.loadImage(dashCoverCanvas.artUrl)
                                }
                                dashCoverCanvas.requestPaint()
                            }
                        }
                    }

                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        if (artUrl === "" || !isImageLoaded(artUrl)) return

                        try {
                            ctx.save()
                            ctx.beginPath()
                            ctx.arc(width / 2, height / 2, width / 2, 0, 2 * Math.PI)
                            ctx.closePath()
                            ctx.clip()
                            ctx.drawImage(artUrl, 0, 0, width, height)
                            ctx.restore()
                            hasLoadedImage = true
                        } catch (e) {}
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.color: Theme.colMain
                    border.width: 2
                    antialiasing: true
                }
            }

            // Track Title & Artist
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 3

                Text {
                    Layout.fillWidth: true
                    text: MprisService.title || "No Media"
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 1
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: MprisService.artist || "Idle"
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 2
                    elide: Text.ElideRight
                }

                // Time Labels (Position & Duration)
                RowLayout {
                    Layout.fillWidth: true
                    visible: MprisService.hasMedia

                    Text {
                        text: MprisService.positionStr || "0:00"
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 4
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: MprisService.durationStr || "0:00"
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 4
                    }
                }
            }
        }

        // Animated Wavy Progress Bar with Vertical Capsule Thumb (matches media tab)
        Item {
            id: dashWaveTrack
            Layout.fillWidth: true
            Layout.preferredHeight: 18

            property real phase: 0
            property real waveAmp: MprisService.isPlaying ? 2.5 : 0.0
            Behavior on waveAmp { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

            NumberAnimation on phase {
                from: 0
                to: 20
                duration: 1200
                loops: Animation.Infinite
                running: MprisService.isPlaying && Barmenu.isOpen && (Barmenu.currentTab === "dashboard" || Barmenu.currentTab === "clock")
            }

            onPhaseChanged: dashProgressCanvas.requestPaint()
            onWaveAmpChanged: dashProgressCanvas.requestPaint()

            Connections {
                target: MprisService
                function onProgressChanged() { dashProgressCanvas.requestPaint() }
            }

            Canvas {
                id: dashProgressCanvas
                anchors.fill: parent
                renderTarget: Canvas.FramebufferObject

                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    var y0 = height / 2
                    var p = Math.max(0, Math.min(1, MprisService.progress))
                    var xStart = 3
                    var xEnd = width - 3
                    var xp = xStart + (xEnd - xStart) * p
                    var lambda = 20
                    var A = dashWaveTrack.waveAmp

                    // Unplayed track
                    ctx.beginPath()
                    ctx.moveTo(xp, y0)
                    ctx.lineTo(xEnd, y0)
                    ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.16)
                    ctx.lineWidth = 2.5
                    ctx.lineCap = "round"
                    ctx.stroke()

                    // Played wavy track
                    ctx.beginPath()
                    ctx.moveTo(xStart, y0)
                    if (xp > xStart + 2) {
                        if (A > 0.1) {
                            for (var x = xStart; x <= xp; x += 2) {
                                var taper = Math.min(1, (x - xStart) / 6) * Math.min(1, (xp - x) / 6)
                                var y = y0 + A * taper * Math.sin((x - xStart - dashWaveTrack.phase) * (2 * Math.PI / lambda))
                                ctx.lineTo(x, y)
                            }
                        } else {
                            ctx.lineTo(xp, y0)
                        }
                        ctx.lineTo(xp, y0)
                        ctx.strokeStyle = Theme.colMain
                        ctx.lineWidth = 2.5
                        ctx.lineCap = "round"
                        ctx.stroke()
                    }

                    // Vertical capsule thumb (matches MediaPlayerTab design!)
                    ctx.beginPath()
                    ctx.moveTo(xp, y0 - 5.5)
                    ctx.lineTo(xp, y0 + 5.5)
                    ctx.strokeStyle = Theme.colMain
                    ctx.lineWidth = 3.5
                    ctx.lineCap = "round"
                    ctx.stroke()
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                z: 2
                onClicked: (m) => {
                    var ratio = Math.max(0, Math.min(1, (m.x - 3) / Math.max(1, width - 6)))
                    MprisService.seekToProgress(ratio)
                }
            }
        }
    }

    // Click background to open Media tab
    MouseArea {
        id: mediaMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        z: -1
        onClicked: (m) => {
            mediaRipple.trigger(m.x, m.y)
            Barmenu.open("media")
        }
    }
}
