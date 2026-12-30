import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../"
import "../../functions"
import "../../services"

PopupWindow {
    id: root

    property var barWindow
    property var anchorItem

    property bool active: false
    property bool shown: false
    property bool initialized: false
    property string layoutLabel: ""
    visible: shown

    readonly property real cornerRadius: Theme.panelrounding
    readonly property real cardWidth: Number(ConfigService.get("osdWidth", 430))
    readonly property real cardHeight: Number(ConfigService.get("osdHeight", 58))
    readonly property real startW: barWindow ? barWindow.centerNaturalWidth : 240
    readonly property real startH: barWindow ? barWindow.islandPillHeight : 34
    readonly property real startR: startH / 2
    readonly property real morphP: Math.max(0, islandMorph.value)
    readonly property real morphClamped: Math.min(1, morphP)
    readonly property real liveCardW: Theme.isBarIslands ? Math.max(startH, startW + (cardWidth - startW) * morphP) : cardWidth
    readonly property real liveCardH: Theme.isBarIslands ? Math.max(startH, startH + (cardHeight - startH) * morphP) : cardHeight
    readonly property real liveRadius: Theme.isBarIslands ? (startR + (Theme.panelrounding - startR) * Math.min(1, morphP * 1.45)) : Theme.panelrounding
    readonly property bool islandActive: root.shown && (root.active || morphP > 0.22)

    implicitWidth: cardWidth + (cornerRadius * 2) + 80
    implicitHeight: cardHeight + 60

    readonly property real cardLeft: (root.width - cardWidth) / 2
    readonly property real cardRight: cardLeft + cardWidth

    anchor {
        window: root.barWindow
        item: root.anchorItem
        edges: Edges.Top
        gravity: Edges.Bottom
    }

    color: "transparent"
    mask: Region { item: slide }

    property string osdMode: "volume" // "volume" | "mic"

    Spring {
        id: islandMorph
        open: root.active
        stiffness: 340
        bloopZeta: 0.66
        dampZeta: 0.90
        epsilon: 0.002
        vEpsilon: 0.01
        onSettled: {
            if (Theme.isBarIslands && !root.active && islandMorph.value < 0.05) {
                root.shown = false
            }
        }
    }

    Spring {
        id: ySpring
        open: root.active
        epsilon: 0.1
        vEpsilon: 0.5
        onSettled: {
            if (!root.active) {
                root.shown = false
            }
        }
    }

    readonly property int openY: 0
    readonly property real islandTargetWidth: (root.shown && Theme.isBarIslands) ? (liveCardW + 24) : 0

    Timer {
        id: autoHideTimer
        interval: Number(ConfigService.get("osdTimeoutMs", 1800))
        repeat: false
        onTriggered: {
            root.active = false
            if (Theme.isBarIslands) islandMorph.target = 0.0
            else ySpring.target = -slide.height
        }
    }

    Timer {
        id: initTimer
        interval: 800
        running: true
        repeat: false
        onTriggered: root.initialized = true
    }

    function triggerOsd(mode) {
        if (!root.initialized) return
        if (!Boolean(ConfigService.get("osdEnabled", true))) return
        const m = mode || "volume"
        if (m === "volume" && !Boolean(ConfigService.get("osdVolumeEnabled", true))) return
        if (m === "mic" && !Boolean(ConfigService.get("osdMicEnabled", true))) return
        if (m === "brightness" && !Boolean(ConfigService.get("osdBrightnessEnabled", true))) return
        if (m === "layout" && !Boolean(ConfigService.get("osdLayoutEnabled", true))) return
        if (Barmenu.isOpen) return
        root.osdMode = m
        if (!root.shown) {
            root.shown = true
            root.active = true
            if (Theme.isBarIslands) {
                ySpring.park(0)
                islandMorph.snap(0.0)
                islandMorph.target = 1.0
            } else {
                ySpring.snap(-slide.height)
                ySpring.target = root.openY
                islandMorph.park(1.0)
            }
        } else {
            root.active = true
            if (Theme.isBarIslands) islandMorph.target = 1.0
            else ySpring.target = root.openY
        }
        autoHideTimer.restart()
    }

    Connections {
        target: AudioService
        function onVolumePercentChanged() { root.triggerOsd("volume") }
        function onMutedChanged() { root.triggerOsd("volume") }
        function onInputMutedChanged() { root.triggerOsd("mic") }
    }

    Connections {
        target: PowerService
        function onBrightnessPercentChanged() {
            if (PowerService.isLaptop && PowerService.brightnessAvailable) {
                root.triggerOsd("brightness")
            }
        }
    }

    Connections {
        target: ConfigService
        function onTestOsdRequested(mode) {
            if (mode === "layout") root.layoutLabel = "Persian (FA)"
            const prevInit = root.initialized
            root.initialized = true
            root.triggerOsd(mode)
            root.initialized = prevInit
        }
    }

    InvertedCorner {
        id: leftCorner
        visible: Theme.isBarAttached
        corner: "topLeft"
        radius: root.cornerRadius
        color: Theme.colPanelBg
        x: root.cardLeft - radius
        y: 0
        animated: true
        open: root.active && Theme.isBarAttached
    }

    InvertedCorner {
        id: rightCorner
        visible: Theme.isBarAttached
        corner: "topRight"
        radius: root.cornerRadius
        color: Theme.colPanelBg
        x: root.cardRight - rightCorner.overlap
        y: 0
        animated: true
        open: root.active && Theme.isBarAttached
    }

    Item {
        id: slide
        x: (root.width - width) / 2
        width: root.liveCardW
        height: root.liveCardH
        y: Theme.isBarIslands ? 0 : ySpring.value
        clip: Theme.isBarIslands
        opacity: Theme.isBarIslands ? (root.active ? 1.0 : Math.min(1.0, root.morphP / 0.25)) : 1.0

        Rectangle {
            id: backgroundCard
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.top: parent.top
            anchors.topMargin: Theme.isBarIslands ? 0 : -120
            radius: root.liveRadius
            topLeftRadius: Theme.isBarIslands ? root.liveRadius : 0
            topRightRadius: Theme.isBarIslands ? root.liveRadius : 0
            color: Theme.colPanelBg
            border.width: 0
        }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: root.cardWidth
            height: root.cardHeight
            opacity: Theme.isBarIslands ? Math.max(0.0, Math.min(1.0, (root.morphP - 0.14) / 0.36)) : 1.0
            anchors.leftMargin: 0
            Item {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                anchors.topMargin: 10
                anchors.bottomMargin: 12

            RowLayout {
                anchors.fill: parent
                visible: root.osdMode === "layout"
                spacing: 10
                Text {
                    text: "\ue312"
                    color: Theme.colMain
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSize + 8
                }
                Text {
                    Layout.fillWidth: true
                    text: root.layoutLabel || "Keyboard Layout"
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 1
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
            }

            MaterialSlider {
                visible: root.osdMode !== "layout"
                anchors.fill: parent
                iconSize: Theme.fontSize + 6
                value: root.osdMode === "brightness" ? PowerService.brightnessPercent
                     : (root.osdMode === "mic" ? AudioService.inputVolumePercent : AudioService.volumePercent)
                from: root.osdMode === "brightness" ? 5 : 0
                to: 100
                muted: root.osdMode === "brightness" ? false
                     : (root.osdMode === "mic" ? AudioService.inputMuted : AudioService.muted)
                icon: root.osdMode === "brightness" ? "\ue1ac"
                     : (root.osdMode === "mic"
                     ? (AudioService.inputMuted ? "\ue02b" : "\ue029")
                     : (AudioService.muted ? "\ue04f"
                     : (AudioService.volumePercent === 0 ? "\ue04e"
                     : (AudioService.volumePercent < 50 ? "\ue04d" : "\ue050"))))
                showValue: true
                onMoved: (val) => {
                    if (root.osdMode === "brightness") PowerService.setBrightness(val)
                    else if (root.osdMode === "mic") AudioService.setInputVolume(val)
                    else AudioService.setVolume(val)
                }
                onIconClicked: {
                    if (root.osdMode === "mic") AudioService.toggleInputMute()
                    else if (root.osdMode === "volume") AudioService.toggleMute()
                }
            }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onWheel: (wheel) => {
                const step = Number(ConfigService.get("volumeStep", 5))
                if (root.osdMode === "brightness") {
                    PowerService.setBrightness(PowerService.brightnessPercent + (wheel.angleDelta.y > 0 ? 5 : -5))
                } else if (wheel.angleDelta.y > 0)
                    AudioService.setVolume(AudioService.volumePercent + step)
                else
                    AudioService.setVolume(AudioService.volumePercent - step)
            }
        }
    }
}
