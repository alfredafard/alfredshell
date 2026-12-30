pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import "../../../../"
import "../../../../functions"
import "../../../../services"

Item {
    id: audioSubPageItem
    property string currentSubPage: ""
    signal backRequested()

    anchors.fill: parent
    visible: opacity > 0.01
    enabled: audioSubPageItem.currentSubPage === "audio"
    opacity: audioSubPageItem.currentSubPage === "audio" ? 1 : 0
    x: audioSubPageItem.currentSubPage === "audio" ? 0 : 32
    scale: audioSubPageItem.currentSubPage === "audio" ? 1.0 : 0.97
    Behavior on opacity { NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
    Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.animationCurves.emphasizedDecel } }
    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    property string audioTab: "output" // "output" or "input"
    property int pendingSinkId: -1
    property int pendingSourceId: -1

    readonly property int effectiveSinkId: pendingSinkId !== -1 ? pendingSinkId : (AudioService.audioSink ? AudioService.audioSink.id : -1)
    readonly property int effectiveSourceId: pendingSourceId !== -1 ? pendingSourceId : (AudioService.audioSource ? AudioService.audioSource.id : -1)

    readonly property int activeSinkIndex: {
        for (var i = 0; i < AudioService.sinks.length; i++) {
            if (AudioService.sinks[i].id === effectiveSinkId) return i
        }
        return -1
    }

    readonly property int activeSourceIndex: {
        for (var i = 0; i < AudioService.sources.length; i++) {
            if (AudioService.sources[i].id === effectiveSourceId) return i
        }
        return -1
    }

    function deviceIcon(name, isInput) {
        var lower = (name || "").toLowerCase()
        if (isInput) {
            if (lower.includes("headset") || lower.includes("headphone") || lower.includes("buds") || lower.includes("qcy")) return "\ue01f"
            return "\ue029"
        }
        if (lower.includes("headset") || lower.includes("headphone") || lower.includes("buds") || lower.includes("qcy") || lower.includes("airpod") || lower.includes("sony") || lower.includes("usb")) return "\ue01f"
        if (lower.includes("hdmi") || lower.includes("displayport") || lower.includes("monitor")) return "\ue333"
        return "\ue050"
    }

    Timer {
        id: pendingSinkReset
        interval: 1200
        repeat: false
        onTriggered: audioSubPageItem.pendingSinkId = -1
    }

    Timer {
        id: pendingSourceReset
        interval: 1200
        repeat: false
        onTriggered: audioSubPageItem.pendingSourceId = -1
    }

    Connections {
        target: AudioService
        function onAudioSinkChanged() {
            if (AudioService.audioSink && AudioService.audioSink.id === audioSubPageItem.pendingSinkId) {
                audioSubPageItem.pendingSinkId = -1
                pendingSinkReset.stop()
            }
        }
        function onAudioSourceChanged() {
            if (AudioService.audioSource && AudioService.audioSource.id === audioSubPageItem.pendingSourceId) {
                audioSubPageItem.pendingSourceId = -1
                pendingSourceReset.stop()
            }
        }
    }

    PwNodePeakMonitor {
        id: micPeakMonitor
        node: AudioService.audioSource
        enabled: audioSubPageItem.currentSubPage === "audio" && audioSubPageItem.audioTab === "input" && AudioService.hasMic
    }

    RowLayout {
        anchors.fill: parent
        spacing: 16

        // =====================================================
        // LEFT SIDE: Tab Bar (Output / Mic) & Audio Devices
        // =====================================================
        ColumnLayout {
            Layout.preferredWidth: 382
            Layout.fillWidth: false
            Layout.fillHeight: true
            spacing: 10

            // Top Header: Back Button & Sliding Pill Switcher
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: 18
                    color: backAudioMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.08)
                    scale: backAudioMouse.pressed ? 0.92 : 1.0
                    Behavior on color { ColorAnimation { duration: 130 } }
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    MaterialRipple { id: backAudioRipple }

                    Text {
                        anchors.centerIn: parent
                        text: "\ue5c4" // arrow_back
                        color: Theme.colFg
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSize + 4
                    }

                    MouseArea {
                        id: backAudioMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => {
                            backAudioRipple.trigger(m.x, m.y)
                            audioSubPageItem.backRequested()
                        }
                    }
                }

                // Segmented Tabs Pill with Smooth Sliding Rectangle
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: 18
                    color: Qt.rgba(1, 1, 1, 0.06)
                    clip: true

                    Item {
                        id: audioTabTrack
                        anchors.fill: parent
                        anchors.margins: 3
                        property bool initialized: false

                        onWidthChanged: {
                            if (!initialized && width > 0) {
                                initialized = true
                                tabPillSpring.snap(tabPillSpring.target)
                            }
                        }

                        Spring {
                            id: tabPillSpring
                            stiffness: 350
                            bloopZeta: 0.72
                            epsilon: 0.15
                            vEpsilon: 0.8
                            target: audioSubPageItem.audioTab === "output" ? 0 : Math.max(0, audioTabTrack.width - tabPillRect.width)
                        }

                        // Sliding Accent Pill Rectangle
                        Rectangle {
                            id: tabPillRect
                            z: 1
                            y: 0
                            x: tabPillSpring.value
                            width: Math.max(0, (audioTabTrack.width - 4) / 2)
                            height: audioTabTrack.height
                            radius: 15
                            color: Theme.colMain

                            readonly property real travelStretch: Math.min(0.08, Math.abs(tabPillSpring.velocity) * 0.000045)
                            transform: Scale {
                                origin.x: tabPillRect.width / 2
                                origin.y: tabPillRect.height / 2
                                xScale: 1.0 + tabPillRect.travelStretch
                                yScale: 1.0 - tabPillRect.travelStretch * 0.45
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            z: 2
                            spacing: 4

                            // Tab 1: Output
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 15
                                color: (audioSubPageItem.audioTab !== "output" && outTabMouse.containsMouse) ? Qt.rgba(1, 1, 1, 0.06) : "transparent"
                                Behavior on color { ColorAnimation { duration: 140 } }

                                MaterialRipple { id: outTabRipple }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        text: "\ue050" // volume_up
                                        color: audioSubPageItem.audioTab === "output" ? Theme.colOnMain : Theme.colMuted
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize
                                        Behavior on color { ColorAnimation { duration: 180 } }
                                    }
                                    Text {
                                        text: "Output"
                                        color: audioSubPageItem.audioTab === "output" ? Theme.colOnMain : Theme.colFg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 1
                                        font.bold: audioSubPageItem.audioTab === "output"
                                        Behavior on color { ColorAnimation { duration: 180 } }
                                    }
                                }

                                MouseArea {
                                    id: outTabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: (m) => {
                                        outTabRipple.trigger(m.x, m.y)
                                        audioSubPageItem.audioTab = "output"
                                    }
                                }
                            }

                            // Tab 2: Microphone
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 15
                                color: (audioSubPageItem.audioTab !== "input" && inTabMouse.containsMouse) ? Qt.rgba(1, 1, 1, 0.06) : "transparent"
                                Behavior on color { ColorAnimation { duration: 140 } }

                                MaterialRipple { id: inTabRipple }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        text: "\ue029" // mic
                                        color: audioSubPageItem.audioTab === "input" ? Theme.colOnMain : Theme.colMuted
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize
                                        Behavior on color { ColorAnimation { duration: 180 } }
                                    }
                                    Text {
                                        text: "Microphone"
                                        color: audioSubPageItem.audioTab === "input" ? Theme.colOnMain : Theme.colFg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 1
                                        font.bold: audioSubPageItem.audioTab === "input"
                                        Behavior on color { ColorAnimation { duration: 180 } }
                                    }
                                }

                                MouseArea {
                                    id: inTabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: (m) => {
                                        inTabRipple.trigger(m.x, m.y)
                                        audioSubPageItem.audioTab = "input"
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Smooth Cross-Fade Content Container (Output <-> Microphone, never clipped off left edge)
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // -------------------------------------------------
                // TAB 1: OUTPUT DEVICES (SPEAKERS / HEADSETS)
                // -------------------------------------------------
                ColumnLayout {
                    id: outputTabPanel
                    width: parent.width
                    height: parent.height
                    spacing: 8
                    z: audioSubPageItem.audioTab === "output" ? 2 : 1

                    visible: opacity > 0.01
                    enabled: audioSubPageItem.audioTab === "output"
                    opacity: audioSubPageItem.audioTab === "output" ? 1.0 : 0.0
                    y: audioSubPageItem.audioTab === "output" ? 0 : 8
                    scale: audioSubPageItem.audioTab === "output" ? 1.0 : 0.985

                    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.animationCurves.emphasizedDecel } }
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: "OUTPUT DEVICES"
                            color: Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 3
                            font.weight: Font.Bold
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            visible: AudioService.sinks.length > 0
                            text: `${AudioService.sinks.length} available`
                            color: Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 3
                        }
                    }

                    ListView {
                        id: outputDeviceList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: AudioService.sinks
                        visible: AudioService.sinks.length > 0

                        add: Transition {
                            ParallelAnimation {
                                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                                NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: 220; easing.type: Easing.OutCubic }
                            }
                        }
                        remove: Transition {
                            ParallelAnimation {
                                NumberAnimation { property: "opacity"; to: 0; duration: 150 }
                                NumberAnimation { property: "scale"; to: 0.94; duration: 150 }
                            }
                        }
                        displaced: Transition {
                            NumberAnimation { properties: "x,y"; duration: 220; easing.type: Easing.OutCubic }
                        }

                        // Sliding Active Device Background Pill
                        Rectangle {
                            id: outputActiveBg
                            z: -1
                            width: outputDeviceList.width
                            height: 48
                            radius: 14
                            y: sinkHighlightSpring.value - outputDeviceList.contentY
                            visible: audioSubPageItem.activeSinkIndex >= 0
                            opacity: audioSubPageItem.activeSinkIndex >= 0 ? 1 : 0
                            color: Theme.withOpacity(Theme.colMain, 0.20)

                            property bool highlightReady: false

                            Spring {
                                id: sinkHighlightSpring
                                stiffness: 380
                                bloopZeta: 0.76
                                epsilon: 0.2
                                vEpsilon: 1.0
                                target: Math.max(0, audioSubPageItem.activeSinkIndex) * 54
                            }

                            Connections {
                                target: audioSubPageItem
                                function onActiveSinkIndexChanged() {
                                    if (!outputActiveBg.highlightReady && audioSubPageItem.activeSinkIndex >= 0) {
                                        outputActiveBg.highlightReady = true
                                        sinkHighlightSpring.snap(audioSubPageItem.activeSinkIndex * 54)
                                    }
                                }
                            }

                            Component.onCompleted: {
                                if (audioSubPageItem.activeSinkIndex >= 0) {
                                    highlightReady = true
                                    sinkHighlightSpring.snap(audioSubPageItem.activeSinkIndex * 54)
                                }
                            }

                            Behavior on opacity { NumberAnimation { duration: 160 } }
                        }

                        delegate: Rectangle {
                            id: sinkDelegate
                            required property var modelData
                            required property int index
                            readonly property bool isActive: audioSubPageItem.effectiveSinkId === modelData.id

                            width: ListView.view ? ListView.view.width : 380
                            height: 48
                            radius: 14
                            color: isActive ? "transparent" : (sinkMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.045))
                            scale: sinkMouse.pressed ? 0.985 : 1.0
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                            MaterialRipple { id: sinkRipple; rippleColor: Theme.withOpacity(Theme.colMain, 0.25) }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 12
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: 30
                                    Layout.preferredHeight: 30
                                    radius: 10
                                    color: sinkDelegate.isActive ? Theme.withOpacity(Theme.colMain, 0.26) : Qt.rgba(1, 1, 1, 0.07)
                                    Behavior on color { ColorAnimation { duration: 180 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: audioSubPageItem.deviceIcon(sinkDelegate.modelData.name, false)
                                        color: sinkDelegate.isActive ? Theme.colMain : Theme.colMuted
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize + 2
                                        Behavior on color { ColorAnimation { duration: 180 } }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: sinkDelegate.modelData.name
                                        color: sinkDelegate.isActive ? Theme.colFg : Qt.rgba(Theme.colFg.r, Theme.colFg.g, Theme.colFg.b, 0.85)
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 1
                                        font.bold: sinkDelegate.isActive
                                        elide: Text.ElideRight
                                        Behavior on color { ColorAnimation { duration: 160 } }
                                    }

                                    Text {
                                        visible: sinkDelegate.isActive
                                        text: "Active output"
                                        color: Theme.colMain
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 4
                                        font.weight: Font.DemiBold
                                    }
                                }

                                Rectangle {
                                    Layout.preferredWidth: 22
                                    Layout.preferredHeight: 22
                                    radius: 11
                                    color: Theme.colMain
                                    scale: sinkDelegate.isActive ? 1.0 : 0.0
                                    opacity: sinkDelegate.isActive ? 1.0 : 0.0
                                    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                                    Behavior on opacity { NumberAnimation { duration: 160 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "\ue876" // check
                                        color: Theme.colOnMain
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize - 1
                                        font.bold: true
                                    }
                                }
                            }

                            MouseArea {
                                id: sinkMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: (m) => {
                                    sinkRipple.trigger(m.x, m.y)
                                    audioSubPageItem.pendingSinkId = sinkDelegate.modelData.id
                                    pendingSinkReset.restart()
                                    AudioService.setDefaultSink(sinkDelegate.modelData)
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: AudioService.sinks.length === 0

                        Text {
                            anchors.centerIn: parent
                            text: "No output devices found"
                            color: Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 1
                        }
                    }

                    // Compact Master Output Volume Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 84
                        radius: 16
                        color: Qt.rgba(1, 1, 1, 0.05)

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    Layout.preferredWidth: 26
                                    Layout.preferredHeight: 26
                                    radius: 13
                                    color: AudioService.muted ? Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.18) : Theme.withOpacity(Theme.colMain, 0.18)
                                    Behavior on color { ColorAnimation { duration: 140 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: AudioService.muted ? "\ue04f" : "\ue050"
                                        color: AudioService.muted ? Theme.colError : Theme.colMain
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: AudioService.toggleMute()
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: AudioService.sinkName || "Master Output"
                                    color: Theme.colFg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 2
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: `${AudioService.volumePercent}%`
                                    color: AudioService.muted ? Theme.colMuted : Theme.colMain
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 1
                                    font.weight: Font.Bold
                                }
                            }

                            MaterialSlider {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 26
                                value: AudioService.volumePercent
                                from: 0
                                to: 100
                                muted: AudioService.muted
                                activeColor: Theme.colMain
                                onMoved: (val) => AudioService.setVolume(val)
                                onIconClicked: AudioService.toggleMute()
                            }
                        }
                    }
                }

                // -------------------------------------------------
                // TAB 2: MICROPHONE DEVICES & LIVE VU METER
                // -------------------------------------------------
                ColumnLayout {
                    id: inputTabPanel
                    width: parent.width
                    height: parent.height
                    spacing: 8
                    z: audioSubPageItem.audioTab === "input" ? 2 : 1

                    visible: opacity > 0.01
                    enabled: audioSubPageItem.audioTab === "input"
                    opacity: audioSubPageItem.audioTab === "input" ? 1.0 : 0.0
                    y: audioSubPageItem.audioTab === "input" ? 0 : 8
                    scale: audioSubPageItem.audioTab === "input" ? 1.0 : 0.985

                    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.animationCurves.emphasizedDecel } }
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: "MICROPHONE DEVICES"
                            color: Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 3
                            font.weight: Font.Bold
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            visible: AudioService.sources.length > 0
                            text: `${AudioService.sources.length} available`
                            color: Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 3
                        }
                    }

                    ListView {
                        id: inputDeviceList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: AudioService.sources
                        visible: AudioService.sources.length > 0

                        add: Transition {
                            ParallelAnimation {
                                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                                NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: 220; easing.type: Easing.OutCubic }
                            }
                        }
                        remove: Transition {
                            ParallelAnimation {
                                NumberAnimation { property: "opacity"; to: 0; duration: 150 }
                                NumberAnimation { property: "scale"; to: 0.94; duration: 150 }
                            }
                        }
                        displaced: Transition {
                            NumberAnimation { properties: "x,y"; duration: 220; easing.type: Easing.OutCubic }
                        }

                        // Sliding Active Microphone Background Pill
                        Rectangle {
                            id: inputActiveBg
                            z: -1
                            width: inputDeviceList.width
                            height: 48
                            radius: 14
                            y: sourceHighlightSpring.value - inputDeviceList.contentY
                            visible: audioSubPageItem.activeSourceIndex >= 0
                            opacity: audioSubPageItem.activeSourceIndex >= 0 ? 1 : 0
                            color: Theme.withOpacity(Theme.colMain, 0.20)

                            property bool highlightReady: false

                            Spring {
                                id: sourceHighlightSpring
                                stiffness: 380
                                bloopZeta: 0.76
                                epsilon: 0.2
                                vEpsilon: 1.0
                                target: Math.max(0, audioSubPageItem.activeSourceIndex) * 54
                            }

                            Connections {
                                target: audioSubPageItem
                                function onActiveSourceIndexChanged() {
                                    if (!inputActiveBg.highlightReady && audioSubPageItem.activeSourceIndex >= 0) {
                                        inputActiveBg.highlightReady = true
                                        sourceHighlightSpring.snap(audioSubPageItem.activeSourceIndex * 54)
                                    }
                                }
                            }

                            Component.onCompleted: {
                                if (audioSubPageItem.activeSourceIndex >= 0) {
                                    highlightReady = true
                                    sourceHighlightSpring.snap(audioSubPageItem.activeSourceIndex * 54)
                                }
                            }

                            Behavior on opacity { NumberAnimation { duration: 160 } }
                        }

                        delegate: Rectangle {
                            id: srcDelegate
                            required property var modelData
                            required property int index
                            readonly property bool isActive: audioSubPageItem.effectiveSourceId === modelData.id

                            width: ListView.view ? ListView.view.width : 380
                            height: 48
                            radius: 14
                            color: isActive ? "transparent" : (srcMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.045))
                            scale: srcMouse.pressed ? 0.985 : 1.0
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                            MaterialRipple { id: srcRipple; rippleColor: Theme.withOpacity(Theme.colMain, 0.25) }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 12
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: 30
                                    Layout.preferredHeight: 30
                                    radius: 10
                                    color: srcDelegate.isActive ? Theme.withOpacity(Theme.colMain, 0.26) : Qt.rgba(1, 1, 1, 0.07)
                                    Behavior on color { ColorAnimation { duration: 180 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: audioSubPageItem.deviceIcon(srcDelegate.modelData.name, true)
                                        color: srcDelegate.isActive ? Theme.colMain : Theme.colMuted
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize + 2
                                        Behavior on color { ColorAnimation { duration: 180 } }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: srcDelegate.modelData.name
                                        color: srcDelegate.isActive ? Theme.colFg : Qt.rgba(Theme.colFg.r, Theme.colFg.g, Theme.colFg.b, 0.85)
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 1
                                        font.bold: srcDelegate.isActive
                                        elide: Text.ElideRight
                                        Behavior on color { ColorAnimation { duration: 160 } }
                                    }

                                    Text {
                                        visible: srcDelegate.isActive
                                        text: "Active input"
                                        color: Theme.colMain
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 4
                                        font.weight: Font.DemiBold
                                    }
                                }

                                Rectangle {
                                    Layout.preferredWidth: 22
                                    Layout.preferredHeight: 22
                                    radius: 11
                                    color: Theme.colMain
                                    scale: srcDelegate.isActive ? 1.0 : 0.0
                                    opacity: srcDelegate.isActive ? 1.0 : 0.0
                                    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                                    Behavior on opacity { NumberAnimation { duration: 160 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "\ue876" // check
                                        color: Theme.colOnMain
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize - 1
                                        font.bold: true
                                    }
                                }
                            }

                            MouseArea {
                                id: srcMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: (m) => {
                                    srcRipple.trigger(m.x, m.y)
                                    audioSubPageItem.pendingSourceId = srcDelegate.modelData.id
                                    pendingSourceReset.restart()
                                    AudioService.setDefaultSource(srcDelegate.modelData)
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: AudioService.sources.length === 0

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "\ue02b" // mic_off
                                color: Qt.rgba(1, 1, 1, 0.22)
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 28
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "No microphone connected"
                                color: Theme.colMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 1
                            }
                        }
                    }

                    // Card: Microphone Volume Slider + Live Voice VU Meter (Neutral when unplugged)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 136
                        radius: 16
                        color: Qt.rgba(1, 1, 1, 0.05)

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    Layout.preferredWidth: 26
                                    Layout.preferredHeight: 26
                                    radius: 13
                                    color: !AudioService.hasMic
                                         ? Qt.rgba(1, 1, 1, 0.07)
                                         : (AudioService.inputMuted ? Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.18) : Theme.withOpacity(Theme.colMain, 0.18))
                                    Behavior on color { ColorAnimation { duration: 140 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: (!AudioService.hasMic || AudioService.inputMuted) ? "\ue02b" : "\ue029"
                                        color: !AudioService.hasMic ? Theme.colMuted : (AudioService.inputMuted ? Theme.colError : Theme.colMain)
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: AudioService.hasMic
                                        cursorShape: AudioService.hasMic ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: AudioService.toggleInputMute()
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        text: "Microphone Volume"
                                        color: AudioService.hasMic ? Theme.colFg : Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 2
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: !AudioService.hasMic ? "No microphone connected" : (AudioService.inputMuted ? "Muted" : AudioService.sourceName)
                                        color: Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 4
                                        elide: Text.ElideRight
                                    }
                                }

                                Text {
                                    text: !AudioService.hasMic ? "--" : `${AudioService.inputVolumePercent}%`
                                    color: (!AudioService.hasMic || AudioService.inputMuted) ? Theme.colMuted : Theme.colMain
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 1
                                    font.weight: Font.Bold
                                }
                            }

                            MaterialSlider {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 26
                                enabled: AudioService.hasMic
                                value: AudioService.hasMic ? AudioService.inputVolumePercent : 0
                                from: 0
                                to: 100
                                muted: !AudioService.hasMic || AudioService.inputMuted
                                activeColor: AudioService.hasMic ? Theme.colMain : Theme.colMuted
                                onMoved: (val) => {
                                    if (AudioService.hasMic) AudioService.setInputVolume(val)
                                }
                                onIconClicked: {
                                    if (AudioService.hasMic) AudioService.toggleInputMute()
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Rectangle {
                                        width: 7
                                        height: 7
                                        radius: 3.5
                                        color: (!AudioService.hasMic || AudioService.inputMuted) ? Theme.colMuted : (micPeakMonitor.peak > 0.03 ? "#4caf50" : Qt.rgba(1, 1, 1, 0.2))
                                        Behavior on color { ColorAnimation { duration: 100 } }
                                    }

                                    Text {
                                        text: !AudioService.hasMic ? "No active input" : (AudioService.inputMuted ? "Microphone muted" : (micPeakMonitor.peak > 0.03 ? "Speaking / Audio active" : "Microphone active (silent)"))
                                        color: (!AudioService.hasMic || AudioService.inputMuted) ? Theme.colMuted : (micPeakMonitor.peak > 0.03 ? "#4caf50" : Theme.colMuted)
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                    }

                                    Item { Layout.fillWidth: true }

                                    Text {
                                        text: (!AudioService.hasMic || AudioService.inputMuted) ? "--" : `${Math.round(micPeakMonitor.peak * 100)}%`
                                        color: (AudioService.hasMic && !AudioService.inputMuted && micPeakMonitor.peak > 0.03) ? "#4caf50" : Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                        font.weight: Font.Bold
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 8
                                    radius: 4
                                    color: Qt.rgba(1, 1, 1, 0.10)
                                    clip: true

                                    Rectangle {
                                        id: vuFill
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        radius: 4
                                        width: (!AudioService.hasMic || AudioService.inputMuted) ? 0 : Math.max(0, Math.min(parent.width, parent.width * Math.min(1.0, micPeakMonitor.peak * 2.2)))
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: "#4caf50" }
                                            GradientStop { position: 0.7; color: "#8bc34a" }
                                            GradientStop { position: 1.0; color: "#ff9800" }
                                        }

                                        Behavior on width {
                                            NumberAnimation { duration: 60; easing.type: Easing.OutQuad }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // =====================================================
        // RIGHT SIDE: APPLICATION VOLUME MIXER
        // =====================================================
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 18
            color: Qt.rgba(1, 1, 1, 0.035)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                // Mixer Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "\ue429" // tune
                        color: Theme.colMain
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSize + 2
                    }

                    Text {
                        text: "APPLICATION VOLUME MIXER"
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 3
                        font.weight: Font.Bold
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        visible: AudioService.appStreamsModel.count > 0
                        implicitWidth: streamCountTxt.implicitWidth + 14
                        implicitHeight: 22
                        radius: 11
                        color: Theme.withOpacity(Theme.colMain, 0.16)

                        Text {
                            id: streamCountTxt
                            anchors.centerIn: parent
                            text: `${AudioService.appStreamsModel.count} active`
                            color: Theme.colMain
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 3
                            font.weight: Font.Bold
                        }
                    }
                }

                // Application Streams Volume Mixer List
                ListView {
                    id: appMixerList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: AudioService.appStreamsModel
                    visible: AudioService.appStreamsModel.count > 0

                    add: Transition {
                        ParallelAnimation {
                            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
                            NumberAnimation { property: "x"; from: 24; to: 0; duration: 240; easing.type: Easing.OutCubic }
                        }
                    }
                    remove: Transition {
                        ParallelAnimation {
                            NumberAnimation { property: "opacity"; to: 0; duration: 160 }
                            NumberAnimation { property: "x"; to: 24; duration: 160 }
                        }
                    }
                    displaced: Transition {
                        NumberAnimation { properties: "x,y"; duration: 220; easing.type: Easing.OutCubic }
                    }

                    delegate: Rectangle {
                        id: appDelegate
                        required property int streamId
                        required property string name
                        required property string mediaTitle
                        required property string iconName
                        required property int volumePercent
                        required property bool muted
                        required property int index

                        property int curVol: volumePercent
                        property bool isMuted: muted

                        onVolumePercentChanged: {
                            if (!appMaterialSlider.isPressed) curVol = volumePercent
                        }
                        onMutedChanged: {
                            if (!appMaterialSlider.isPressed) isMuted = muted
                        }

                        width: appMixerList.width
                        height: 68
                        radius: 14
                        color: (appRowHover.hovered || appMuteMouse.containsMouse) ? Qt.rgba(1, 1, 1, 0.075) : Qt.rgba(1, 1, 1, 0.05)
                        Behavior on color { ColorAnimation { duration: 140 } }

                        HoverHandler { id: appRowHover }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 12

                            // App Icon
                            Rectangle {
                                Layout.preferredWidth: 38
                                Layout.preferredHeight: 38
                                radius: 11
                                color: Qt.rgba(1, 1, 1, 0.08)

                                IconImage {
                                    id: appIconImg
                                    anchors.centerIn: parent
                                    width: 24
                                    height: 24
                                    visible: source !== "" && status === Image.Ready
                                    source: {
                                        DesktopEntries.applications.values
                                        var ic = (appDelegate.iconName || "").trim()
                                        if (ic.startsWith("/") || ic.startsWith("file://")) {
                                            return ic.startsWith("file://") ? ic : ("file://" + ic)
                                        }
                                        var entry = DesktopEntries.heuristicLookup(appDelegate.name)
                                            || (ic ? DesktopEntries.heuristicLookup(ic) : null)
                                            || (ic ? DesktopEntries.heuristicLookup(ic.replace(/-bin$/, "")) : null)
                                        if (entry && entry.icon) {
                                            var entryIcon = ("" + entry.icon).replace(/^image:\/\/icon\//, "").split("?")[0].trim()
                                            if (entryIcon) return Quickshell.iconPath(entryIcon, "audio-x-generic")
                                        }
                                        if (ic && !ic.endsWith("-bin")) {
                                            return Quickshell.iconPath(ic, "audio-x-generic")
                                        }
                                        var fallback = (appDelegate.name || "").toLowerCase().split(" ")[0]
                                        return fallback ? Quickshell.iconPath(fallback, "audio-x-generic") : ""
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: !appIconImg.visible
                                    text: "\ue030" // music_note
                                    color: Theme.colMain
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize + 4
                                }
                            }

                            // App Name + MaterialSlider + Percentage
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        text: appDelegate.name
                                        color: Theme.colFg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 1
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: appDelegate.mediaTitle !== "" && appDelegate.mediaTitle !== appDelegate.name
                                        text: "•"
                                        color: Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                    }

                                    Text {
                                        visible: appDelegate.mediaTitle !== "" && appDelegate.mediaTitle !== appDelegate.name
                                        text: appDelegate.mediaTitle
                                        color: Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                        horizontalAlignment: Text.AlignLeft
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                        visible: !(appDelegate.mediaTitle !== "" && appDelegate.mediaTitle !== appDelegate.name)
                                    }

                                    Text {
                                        text: appDelegate.isMuted ? "Muted" : `${appDelegate.curVol}%`
                                        color: appDelegate.isMuted ? Theme.colError : Theme.colMain
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 2
                                        font.weight: Font.Bold
                                    }
                                }

                                // Material Slider matching Master & Mic Sliders
                                MaterialSlider {
                                    id: appMaterialSlider
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 26
                                    value: appDelegate.curVol
                                    from: 0
                                    to: 100
                                    muted: appDelegate.isMuted
                                    activeColor: Theme.colMain
                                    onMoved: (val) => {
                                        var p = Math.round(val)
                                        appDelegate.curVol = p
                                        appDelegate.isMuted = (p <= 0)
                                        AudioService.setAppVolume(appDelegate.streamId, p)
                                    }
                                }
                            }

                            // Mute Button for this App
                            Rectangle {
                                Layout.preferredWidth: 34
                                Layout.preferredHeight: 34
                                radius: 17
                                color: appDelegate.isMuted
                                     ? Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.16)
                                     : (appMuteMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.05))
                                Behavior on color { ColorAnimation { duration: 120 } }

                                MaterialRipple { id: appMuteRipple }

                                Text {
                                    anchors.centerIn: parent
                                    text: appDelegate.isMuted ? "\ue04f" : "\ue050"
                                    color: appDelegate.isMuted ? Theme.colError : Theme.colFg
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize + 1
                                }

                                MouseArea {
                                    id: appMuteMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    hoverEnabled: true
                                    onClicked: (m) => {
                                        appMuteRipple.trigger(m.x, m.y)
                                        appDelegate.isMuted = !appDelegate.isMuted
                                        AudioService.toggleAppMute(appDelegate.streamId)
                                    }
                                }
                            }
                        }
                    }
                }

                // Empty State for App Streams
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: AudioService.appStreamsModel.count === 0

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 8

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            width: 52
                            height: 52
                            radius: 16
                            color: Qt.rgba(1, 1, 1, 0.04)

                            Text {
                                anchors.centerIn: parent
                                text: "\ue030" // music_note
                                color: Qt.rgba(1, 1, 1, 0.22)
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 28
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "No active application audio streams"
                            color: Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 1
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Play media in an app to control its volume here"
                            color: Qt.rgba(Theme.colMuted.r, Theme.colMuted.g, Theme.colMuted.b, 0.7)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 3
                        }
                    }
                }
            }
        }
    }
}
