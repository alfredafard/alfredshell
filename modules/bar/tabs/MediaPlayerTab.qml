pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import "../../../"
import "../../../functions"
import "../../../services"
import "media"

Item {
    id: root

    property string activePlayerIdentity: MprisService.identity
    property bool readyForSwitchAnim: false
    property real tabEnterProgress: 1.0

    Connections {
        target: Barmenu
        function onIsOpenChanged() {
            if (Barmenu.isOpen && Barmenu.currentTab === "media") {
                mediaEnterAnim.restart()
            }
        }
        function onCurrentTabChanged() {
            if (Barmenu.isOpen && Barmenu.currentTab === "media") {
                mediaEnterAnim.restart()
            }
        }
    }

    SequentialAnimation {
        id: mediaEnterAnim
        PropertyAction { target: root; property: "tabEnterProgress"; value: 0.0 }
        NumberAnimation {
            target: root
            property: "tabEnterProgress"
            from: 0.0
            to: 1.0
            duration: 300
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.animationCurves.emphasizedDecel
        }
    }

    Component.onCompleted: {
        activePlayerIdentity = MprisService.identity
        Qt.callLater(() => {
            readyForSwitchAnim = true
        })
    }

    Connections {
        target: MprisService
        function onIdentityChanged() {
            if (root.readyForSwitchAnim && MprisService.identity !== "" && root.activePlayerIdentity !== "" && root.activePlayerIdentity !== MprisService.identity) {
                root.activePlayerIdentity = MprisService.identity
                playerSwitchAnim.restart()
            } else {
                root.activePlayerIdentity = MprisService.identity
            }
        }
        function onTrackSignatureChanged() {
            if (root.readyForSwitchAnim) {
                trackSwitchAnim.restart()
            }
        }
    }

    Rectangle {
        id: bgCard
        anchors.fill: parent
        anchors.margins: 12
        anchors.topMargin: 6
        radius: 16
        color: Theme.withOpacity(Theme.colPanelBase, 0.85)
        clip: true
        z: -1
        visible: MprisService.hasMedia

        Item {
            id: bgMask
            anchors.fill: parent
            layer.enabled: true
            visible: false
            Rectangle {
                anchors.fill: parent
                radius: 16
                color: "white"
            }
        }

        Item {
            id: bgArtContainer
            anchors.fill: parent
            layer.enabled: true
            visible: false

            property int activeBgSlot: 1
            property string currentArtUrl: ""

            function updateBgArt(newUrl) {
                if (newUrl === currentArtUrl) return
                currentArtUrl = newUrl

                if (newUrl === "") {
                    bgFadeOutAnim.restart()
                    return
                }

                if (activeBgSlot === 1) {
                    bgArt2.source = newUrl
                    activeBgSlot = 2
                    bgCrossfadeAnim2.restart()
                } else {
                    bgArt1.source = newUrl
                    activeBgSlot = 1
                    bgCrossfadeAnim1.restart()
                }
            }

            Component.onCompleted: {
                if (MprisService.artUrl !== "") {
                    currentArtUrl = MprisService.artUrl
                    bgArt1.source = MprisService.artUrl
                    bgEffect1.opacity = 0.70
                    activeBgSlot = 1
                }
            }

            Connections {
                target: MprisService
                function onArtUrlChanged() {
                    bgArtContainer.updateBgArt(MprisService.artUrl)
                }
            }

            ParallelAnimation {
                id: bgCrossfadeAnim2
                NumberAnimation { target: bgEffect2; property: "opacity"; from: 0.0; to: 0.70; duration: 380; easing.type: Easing.OutCubic }
                NumberAnimation { target: bgEffect1; property: "opacity"; to: 0.0; duration: 380; easing.type: Easing.OutCubic }
            }

            ParallelAnimation {
                id: bgCrossfadeAnim1
                NumberAnimation { target: bgEffect1; property: "opacity"; from: 0.0; to: 0.70; duration: 380; easing.type: Easing.OutCubic }
                NumberAnimation { target: bgEffect2; property: "opacity"; to: 0.0; duration: 380; easing.type: Easing.OutCubic }
            }

            ParallelAnimation {
                id: bgFadeOutAnim
                NumberAnimation { target: bgEffect1; property: "opacity"; to: 0.0; duration: 280; easing.type: Easing.OutCubic }
                NumberAnimation { target: bgEffect2; property: "opacity"; to: 0.0; duration: 280; easing.type: Easing.OutCubic }
            }

            // Slot 1
            Image {
                id: bgArt1
                anchors.fill: parent
                source: ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(256, 256)
                asynchronous: true
                visible: false
                cache: true
                onStatusChanged: {
                    if (status === Image.Error && source !== "") {
                        MprisService.invalidateArtUrl(source)
                        if (bgArtContainer.activeBgSlot === 1) {
                            bgFadeOutAnim.restart()
                        }
                    }
                }
            }

            MultiEffect {
                id: bgEffect1
                anchors.fill: parent
                source: bgArt1
                autoPaddingEnabled: false
                blurEnabled: !ModesService.effectiveDisableBlur && Number(ConfigService.get("mediaBlurMax", 32)) > 0
                blur: 0.85
                blurMax: Number(ConfigService.get("mediaBlurMax", 32))
                saturation: 0.35
                brightness: -0.22
                opacity: 0.0
            }

            // Slot 2
            Image {
                id: bgArt2
                anchors.fill: parent
                source: ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(256, 256)
                asynchronous: true
                visible: false
                cache: true
                onStatusChanged: {
                    if (status === Image.Error && source !== "") {
                        MprisService.invalidateArtUrl(source)
                        if (bgArtContainer.activeBgSlot === 2) {
                            bgFadeOutAnim.restart()
                        }
                    }
                }
            }

            MultiEffect {
                id: bgEffect2
                anchors.fill: parent
                source: bgArt2
                autoPaddingEnabled: false
                blurEnabled: !ModesService.effectiveDisableBlur && Number(ConfigService.get("mediaBlurMax", 32)) > 0
                blur: 0.85
                blurMax: Number(ConfigService.get("mediaBlurMax", 32))
                saturation: 0.35
                brightness: -0.22
                opacity: 0.0
            }
        }

        // True GPU-accelerated rounded alpha mask (works seamlessly with Minimal, Islands & Blur)
        MultiEffect {
            anchors.fill: parent
            source: bgArtContainer
            autoPaddingEnabled: false
            maskEnabled: true
            maskSource: bgMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        anchors.topMargin: 10
        anchors.bottomMargin: 28
        spacing: 6

        // 1. Top Row: Player Selection Pills (CENTERED)
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            Layout.bottomMargin: 2
            visible: MprisService.players && MprisService.players.length > 0

            Item { Layout.fillWidth: true }

            RowLayout {
                spacing: 8

                Repeater {
                    model: MprisService.players

                    delegate: Rectangle {
                        required property var modelData
                        required property int index

                        readonly property bool isSelected: MprisService.activePlayer && MprisService.activePlayer.identity === modelData.identity

                        Layout.preferredHeight: 30
                        Layout.preferredWidth: Math.max(90, pillText.implicitWidth + 26)
                        radius: 15
                        color: isSelected ? Theme.colMain : (pillMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07))
                        Behavior on color { ColorAnimation { duration: 120 } }

                        MaterialRipple { id: pillRipple }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6

                            Rectangle {
                                visible: modelData.isPlaying
                                width: 6
                                height: 6
                                radius: 3
                                color: isSelected ? Theme.colOnMain : Theme.colMain
                            }

                            Text {
                                id: pillText
                                text: modelData.identity || `Player ${index + 1}`
                                color: isSelected ? Theme.colOnMain : Theme.colFg
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 2
                                font.weight: isSelected ? Font.DemiBold : Font.Normal
                            }
                        }

                        MouseArea {
                            id: pillMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (m) => {
                                pillRipple.trigger(m.x, m.y)
                                if (!isSelected) {
                                    playerSwitchAnim.restart()
                                }
                                MprisService.selectPlayer(index)
                            }
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        // 2. Empty state when no media is present
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !MprisService.hasMedia
            transform: Translate { y: (1.0 - root.tabEnterProgress) * 14 }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 10

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "\ue030" // play_circle
                    color: Theme.colMuted
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 52
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "No active media players"
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }
            }
        }

        // 3. Main Player View (Active Media)
        ColumnLayout {
            id: playerContent
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: MprisService.hasMedia
            spacing: 6
            transform: Translate { y: (1.0 - root.tabEnterProgress) * 16 }

            ParallelAnimation {
                id: playerSwitchAnim
                NumberAnimation { target: playerContent; property: "opacity"; from: 0.75; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
            }

            ParallelAnimation {
                id: trackSwitchAnim
                NumberAnimation { target: artworkAura.coverDiskItem; property: "opacity"; from: 0.70; to: 1.0; duration: 240; easing.type: Easing.OutCubic }
            }

            Item {
                Layout.fillHeight: true
                Layout.preferredHeight: 8
            }

            // 3.1. Circular Album Artwork with Cava Radial Aura (OUTER ONLY)
            MediaArtworkAura { id: artworkAura }

            // 3.2. Track Title & Artist (Centered, Locked Height, Smooth Crossfade)
            Item {
                id: trackInfoCol
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                Layout.minimumHeight: 48
                Layout.maximumHeight: 48
                Layout.fillHeight: false
                Layout.alignment: Qt.AlignHCenter
                clip: true

                function cleanText(s, fallback) {
                    const v = String(s || "").replace(/[\r\n]+/g, " ").replace(/\s{2,}/g, " ").trim()
                    return v !== "" ? v : fallback
                }

                property int activeSlot: 1
                property string slot1Title: cleanText(MprisService.title, "Unknown Title")
                property string slot1Artist: cleanText(MprisService.artist, "Unknown Artist")
                property string slot2Title: ""
                property string slot2Artist: ""

                function updateTrackText() {
                    var newTitle = cleanText(MprisService.title, "Unknown Title")
                    var newArtist = cleanText(MprisService.artist, "Unknown Artist")

                    if (activeSlot === 1) {
                        if (slot1Title === newTitle && slot1Artist === newArtist) return
                        slot2Title = newTitle
                        slot2Artist = newArtist
                        activeSlot = 2
                        textCrossfadeAnim2.restart()
                    } else {
                        if (slot2Title === newTitle && slot2Artist === newArtist) return
                        slot1Title = newTitle
                        slot1Artist = newArtist
                        activeSlot = 1
                        textCrossfadeAnim1.restart()
                    }
                }

                Component.onCompleted: {
                    slot1Title = cleanText(MprisService.title, "Unknown Title")
                    slot1Artist = cleanText(MprisService.artist, "Unknown Artist")
                }

                Connections {
                    target: MprisService
                    function onTitleChanged() { trackInfoCol.updateTrackText() }
                    function onArtistChanged() { trackInfoCol.updateTrackText() }
                    function onIdentityChanged() { trackInfoCol.updateTrackText() }
                    function onTrackSignatureChanged() { trackInfoCol.updateTrackText() }
                }

                ParallelAnimation {
                    id: textCrossfadeAnim2
                    NumberAnimation { target: textSlot2; property: "opacity"; from: 0.0; to: 1.0; duration: 250; easing.type: Easing.OutCubic }
                    NumberAnimation { target: textSlot1; property: "opacity"; from: 1.0; to: 0.0; duration: 250; easing.type: Easing.OutCubic }
                }

                ParallelAnimation {
                    id: textCrossfadeAnim1
                    NumberAnimation { target: textSlot1; property: "opacity"; from: 0.0; to: 1.0; duration: 250; easing.type: Easing.OutCubic }
                    NumberAnimation { target: textSlot2; property: "opacity"; from: 1.0; to: 0.0; duration: 250; easing.type: Easing.OutCubic }
                }

                // Slot 1
                ColumnLayout {
                    id: textSlot1
                    anchors.fill: parent
                    opacity: 1.0
                    spacing: 2

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillWidth: true
                        Layout.maximumWidth: 580
                        text: trackInfoCol.slot1Title
                        color: Theme.colFg
                        font.family: Theme.fontFamily
                        font.pixelSize: 17
                        font.weight: Font.Bold
                        maximumLineCount: 1
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillWidth: true
                        Layout.maximumWidth: 580
                        text: trackInfoCol.slot1Artist
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                        maximumLineCount: 1
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                // Slot 2
                ColumnLayout {
                    id: textSlot2
                    anchors.fill: parent
                    opacity: 0.0
                    spacing: 2

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillWidth: true
                        Layout.maximumWidth: 580
                        text: trackInfoCol.slot2Title
                        color: Theme.colFg
                        font.family: Theme.fontFamily
                        font.pixelSize: 17
                        font.weight: Font.Bold
                        maximumLineCount: 1
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillWidth: true
                        Layout.maximumWidth: 580
                        text: trackInfoCol.slot2Artist
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                        maximumLineCount: 1
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }

            // 3.3. Compact Wavy Progress Bar (Android-style Sine Wave, rounded ends, Locked Height)
            WavyProgressBar {}

            // 3.4. Controls Row (Centered: Previous, Play/Pause Circle, Next, Locked Height)
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredHeight: 56
                Layout.minimumHeight: 56
                Layout.maximumHeight: 56
                Layout.fillHeight: false
                Layout.topMargin: 0
                Layout.bottomMargin: 6
                spacing: 26

                // Previous Track Button
                Rectangle {
                    width: 42
                    height: 42
                    radius: 21
                    color: prevMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
                    scale: prevMouse.pressed ? 0.92 : (prevMouse.containsMouse ? 1.06 : 1.0)
                    Behavior on scale { NumberAnimation { duration: 120 } }

                    MaterialRipple { id: prevRipple }

                    Text {
                        anchors.centerIn: parent
                        text: "\ue045" // skip_previous
                        color: MprisService.canGoPrevious ? Theme.colFg : Theme.colMuted
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 26
                    }

                    MouseArea {
                        id: prevMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => {
                            prevRipple.trigger(m.x, m.y)
                            MprisService.previous()
                        }
                    }
                }

                // Play / Pause Main Circular Button
                Rectangle {
                    width: 56
                    height: 56
                    radius: 28
                    color: Theme.colMain
                    scale: playMouse.pressed ? 0.92 : (playMouse.containsMouse ? 1.05 : 1.0)
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                    MaterialRipple {
                        id: playRipple
                        rippleColor: Qt.rgba(0, 0, 0, 0.25)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: MprisService.isPlaying ? "\ue034" : "\ue037"
                        color: Theme.colOnMain
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 28
                    }

                    MouseArea {
                        id: playMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => {
                            playRipple.trigger(m.x, m.y)
                            MprisService.playPause()
                        }
                    }
                }

                // Next Track Button
                Rectangle {
                    width: 42
                    height: 42
                    radius: 21
                    color: nextMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
                    scale: nextMouse.pressed ? 0.92 : (nextMouse.containsMouse ? 1.06 : 1.0)
                    Behavior on scale { NumberAnimation { duration: 120 } }

                    MaterialRipple { id: nextRipple }

                    Text {
                        anchors.centerIn: parent
                        text: "\ue044" // skip_next
                        color: MprisService.canGoNext ? Theme.colFg : Theme.colMuted
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 26
                    }

                    MouseArea {
                        id: nextMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => {
                            nextRipple.trigger(m.x, m.y)
                            MprisService.next()
                        }
                    }
                }
            }

            Item {
                Layout.fillHeight: true
                Layout.preferredHeight: 22
            }
        }
    }
}
