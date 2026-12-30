import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Polkit
import "../../"
import "../../functions"

PopupWindow {
    id: root

    property var barWindow
    property var anchorItem

    readonly property bool active: polkitAgent.isActive
    property bool shown: false
    visible: shown

    readonly property real cornerRadius: Theme.panelrounding
    readonly property real cardWidth: 450
    readonly property real cardHeight: contentCol.implicitHeight + 36
    readonly property real startW: barWindow ? barWindow.centerNaturalWidth : 240
    readonly property real startH: barWindow ? barWindow.islandPillHeight : 34
    readonly property real startR: startH / 2
    readonly property real morphP: Math.max(0, islandMorph.value)
    readonly property real morphClamped: Math.min(1, morphP)
    readonly property real liveCardW: Theme.isBarIslands ? Math.max(startH, startW + (cardWidth - startW) * morphP) : cardWidth
    readonly property real liveCardH: Theme.isBarIslands ? Math.max(startH, startH + (cardHeight - startH) * morphP) : cardHeight
    readonly property real liveRadius: Theme.isBarIslands ? (startR + (Theme.panelrounding - startR) * Math.min(1, morphP * 1.45)) : Theme.panelrounding
    readonly property bool islandActive: root.shown && (root.active || morphP > 0.22)
    readonly property real islandTargetWidth: (root.shown && Theme.isBarIslands) ? (liveCardW + 24) : 0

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

    Spring {
        id: islandMorph
        open: root.active
        stiffness: 340
        bloopZeta: 0.66
        dampZeta: 0.90
        epsilon: 0.002
        vEpsilon: 0.01
        onSettled: {
            if (Theme.isBarIslands && !root.active && islandMorph.value < 0.05) root.shown = false
        }
    }

    PolkitAgent {
        id: polkitAgent
    }

    HyprlandFocusGrab {
        id: grab
        windows: [root.barWindow, root]
        active: root.active
        onCleared: {
            if (root.active && polkitAgent.flow) {
                polkitAgent.flow.cancelAuthenticationRequest()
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

    property bool isSubmitting: false

    Shortcut {
        sequence: "Return"
        enabled: root.active
        onActivated: root.submitPassword()
    }
    Shortcut {
        sequence: "Enter"
        enabled: root.active
        onActivated: root.submitPassword()
    }
    Shortcut {
        sequence: "Escape"
        enabled: root.active
        onActivated: {
            if (polkitAgent.flow) polkitAgent.flow.cancelAuthenticationRequest()
        }
    }

    function submitPassword() {
        if (root.isSubmitting) return
        if (polkitAgent.flow) {
            root.isSubmitting = true
            polkitAgent.flow.submit(passwordInput.text)
        }
    }

    Connections {
        target: polkitAgent.flow
        function onAuthenticationFailed() {
            root.isSubmitting = false
            passwordInput.text = ""
            passwordInput.forceActiveFocus()
        }
        function onAuthenticationSucceeded() {
            root.isSubmitting = false
        }
        function onAuthenticationRequestCancelled() {
            root.isSubmitting = false
        }
    }

    onActiveChanged: {
        root.isSubmitting = false
        if (root.active) {
            root.shown = true
            if (Theme.isBarIslands) {
                ySpring.park(0)
                islandMorph.snap(0.0)
                islandMorph.target = 1.0
            } else {
                ySpring.snap(-slide.height)
                ySpring.target = 0
                islandMorph.park(1.0)
            }
            passwordInput.text = ""
            Qt.callLater(() => {
                passwordInput.forceActiveFocus()
            })
        } else {
            if (Theme.isBarIslands) islandMorph.target = 0.0
            else ySpring.target = -slide.height
            passwordInput.text = ""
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

        Keys.onReturnPressed: event => {
            root.submitPassword()
            event.accepted = true
        }
        Keys.onEnterPressed: event => {
            root.submitPassword()
            event.accepted = true
        }
        Keys.onEscapePressed: event => {
            if (polkitAgent.flow) polkitAgent.flow.cancelAuthenticationRequest()
            event.accepted = true
        }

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

        ColumnLayout {
            id: contentCol
            anchors.horizontalCenter: parent.horizontalCenter
            y: 18
            width: root.cardWidth - 36
            opacity: Theme.isBarIslands ? Math.max(0.0, Math.min(1.0, (root.morphP - 0.14) / 0.36)) : 1.0
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    radius: 16
                    color: Qt.rgba(1, 1, 1, 0.08)

                    Text {
                        anchors.centerIn: parent
                        text: "\ue897"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSize + 2
                        color: Theme.colMain
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "Authentication Required"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.DemiBold
                    color: Theme.colFg
                }

                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 14
                    color: closeHover.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.10)
                    border.color: closeHover.containsMouse ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(1, 1, 1, 0.12)
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: "\ue5cd"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSize + 2
                        color: closeHover.containsMouse ? Theme.colFg : Theme.colMuted
                    }

                    MouseArea {
                        id: closeHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (polkitAgent.flow) polkitAgent.flow.cancelAuthenticationRequest()
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                radius: 12
                color: Qt.rgba(1, 1, 1, 0.05)
                border.color: (polkitAgent.flow && (polkitAgent.flow.supplementaryIsError || polkitAgent.flow.failed)) ? Theme.colError : (passwordInput.activeFocus ? Theme.colMain : Qt.rgba(1, 1, 1, 0.08))
                border.width: 1.5
                Behavior on border.color { ColorAnimation { duration: 120 } }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.IBeamCursor
                    onClicked: passwordInput.forceActiveFocus()
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 5

                    TextInput {
                        id: passwordInput
                        focus: true
                        selectByMouse: true
                        selectionColor: Theme.colMain
                        selectedTextColor: Theme.colOnMain
                        Layout.fillWidth: true
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        color: Theme.colFg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize + 5
                        clip: true

                        onAccepted: root.submitPassword()

                        Keys.onReturnPressed: event => {
                            root.submitPassword()
                            event.accepted = true
                        }
                        Keys.onEnterPressed: event => {
                            root.submitPassword()
                            event.accepted = true
                        }
                        Keys.onEscapePressed: event => {
                            if (polkitAgent.flow) {
                                polkitAgent.flow.cancelAuthenticationRequest()
                            }
                            event.accepted = true
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: {
                    if (polkitAgent.flow && (polkitAgent.flow.supplementaryIsError || polkitAgent.flow.failed)) {
                        return polkitAgent.flow.supplementaryMessage || "Authentication failed. Try again."
                    }
                    if (polkitAgent.flow) {
                        return polkitAgent.flow.message || polkitAgent.flow.actionId || "An application is requesting administrative rights"
                    }
                    return ""
                }
                color: (polkitAgent.flow && (polkitAgent.flow.supplementaryIsError || polkitAgent.flow.failed)) ? Theme.colError : Theme.colMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 2
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
        }
    }
}
