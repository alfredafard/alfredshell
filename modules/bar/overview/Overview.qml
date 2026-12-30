pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "."
import "../../../"
import "../../../functions"

PopupWindow {
    id: root

    property var barWindow
    property var anchorItem
    property var hotspotWindow: null

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(barWindow?.screen)

    anchor {
        window: root.barWindow
        item: root.anchorItem
        edges: Edges.Top
        gravity: Edges.Bottom
    }

    color: "transparent"

    Spring {
        id: islandMorph
        open: GlobalStates.overviewOpen
        stiffness: 310
        bloopZeta: 0.74
        dampZeta: 0.94
        epsilon: 0.002
        vEpsilon: 0.01
        onSettled: {
            if (Theme.isBarIslands && !GlobalStates.overviewOpen && islandMorph.value < 0.05) {
                root.shown = false;
                GlobalStates.overviewShown = false;
            }
        }
    }

    property bool shown: false
    visible: shown

    readonly property real cornerRadius: Theme.panelrounding
    readonly property real cardWidth: overviewLoader.item ? (overviewLoader.item.implicitWidth + 16) : 600
    readonly property real cardHeight: overviewLoader.item ? (overviewLoader.item.implicitHeight + 16) : 300
    readonly property real startW: barWindow ? barWindow.centerNaturalWidth : 240
    readonly property real startH: barWindow ? barWindow.islandPillHeight : 34
    readonly property real startR: startH / 2
    readonly property real morphP: Math.max(0, islandMorph.value)
    readonly property real morphClamped: Math.min(1, morphP)
    readonly property real liveCardW: Theme.isBarIslands ? Math.max(startH, startW + (cardWidth - startW) * morphP) : cardWidth
    readonly property real liveCardH: Theme.isBarIslands ? Math.max(startH, startH + (cardHeight - startH) * morphP) : cardHeight
    readonly property real liveRadius: Theme.isBarIslands ? (startR + (Theme.panelrounding - startR) * Math.min(1, morphP * 1.45)) : Theme.panelrounding
    readonly property bool islandActive: root.shown && (GlobalStates.overviewOpen || morphP > 0.22)
    readonly property real islandTargetWidth: (root.shown && Theme.isBarIslands) ? (liveCardW + 24) : 0

    implicitWidth: cardWidth + (cornerRadius * 2) + 120
    implicitHeight: cardHeight + 100

    readonly property real cardLeft: (root.width - cardWidth) / 2
    readonly property real cardRight: cardLeft + cardWidth

    HyprlandFocusGrab {
        id: grab
        windows: hotspotWindow ? [root.barWindow, root, hotspotWindow] : [root.barWindow, root]
        active: GlobalStates.overviewOpen && !GlobalStates.overviewOpenedByMouse
        onCleared: {
            if (GlobalStates.overviewOpen && !GlobalStates.overviewOpenedByMouse) {
                GlobalStates.overviewOpen = false;
            }
        }
    }

    Timer {
        id: closeDelayTimer
        interval: 250
        repeat: false
        onTriggered: {
            if (GlobalStates.overviewOpenedByMouse && !GlobalStates.pointerInOverview && !GlobalStates.pointerInHotspot && GlobalStates.overviewOpen) {
                GlobalStates.overviewOpen = false;
            }
        }
    }

    HoverHandler {
        onHoveredChanged: {
            GlobalStates.pointerInOverview = hovered;
            if (hovered) {
                closeDelayTimer.stop();
            } else if (GlobalStates.overviewOpen && GlobalStates.overviewOpenedByMouse) {
                closeDelayTimer.restart();
            }
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: GlobalStates.overviewOpen
        context: Qt.ApplicationShortcut
        onActivated: GlobalStates.overviewOpen = false
    }



    Spring {
        id: ySpring
        open: GlobalStates.overviewOpen
        epsilon: 0.1
        vEpsilon: 0.5
        onSettled: {
            if (!GlobalStates.overviewOpen) {
                root.shown = false;
                GlobalStates.overviewShown = false;
            }
        }
    }

    Connections {
        target: GlobalStates
        function onOverviewOpenChanged() {
            if (GlobalStates.overviewOpen) {
                HyprlandData.updateAll();
                overviewLoader.hasLoaded = true;
                root.shown = true;
                GlobalStates.overviewShown = true;
                if (Theme.isBarIslands) {
                    ySpring.park(0);
                    islandMorph.snap(0.0);
                    islandMorph.target = 1.0;
                } else {
                    ySpring.snap(-slide.height);
                    ySpring.target = 0;
                    islandMorph.park(1.0);
                }
                if (!GlobalStates.overviewOpenedByMouse) {
                    Qt.callLater(() => {
                        if (overviewLoader.item) overviewLoader.item.forceActiveFocus();
                    });
                }
            } else {
                if (Theme.isBarIslands) islandMorph.target = 0.0;
                else ySpring.target = -slide.height;
                GlobalStates.overviewOpenedByMouse = false;
                GlobalStates.pointerInOverview = false;
                closeDelayTimer.stop();
            }
        }
    }

    Item {
        id: slide
        x: (root.width - width) / 2
        width: root.liveCardW
        height: root.liveCardH
        y: Theme.isBarIslands ? 0 : ySpring.value
        clip: Theme.isBarIslands
        opacity: Theme.isBarIslands ? (GlobalStates.overviewOpen ? 1.0 : Math.min(1.0, root.morphP / 0.25)) : 1.0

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

        Loader {
            id: overviewLoader
            property bool hasLoaded: false
            anchors.centerIn: parent
            opacity: Theme.isBarIslands ? Math.max(0.0, Math.min(1.0, (root.morphP - 0.14) / 0.36)) : 1.0
            active: hasLoaded
            sourceComponent: OverviewWidget {
                panelWindow: root.barWindow
                visible: true
            }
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
        open: GlobalStates.overviewOpen && Theme.isBarAttached
    }

    InvertedCorner {
        id: rightCorner
        visible: Theme.isBarAttached
        corner: "topRight"
        radius: root.cornerRadius
        color: Theme.colPanelBg
        x: root.cardRight - overlap
        y: 0
        animated: true
        open: GlobalStates.overviewOpen && Theme.isBarAttached
    }

    IpcHandler {
        target: "overview"

        function toggle() {
            if (GlobalStates.overviewOpen) {
                GlobalStates.overviewOpen = false;
            } else {
                GlobalStates.overviewOpenedByMouse = false;
                GlobalStates.overviewOpen = true;
            }
        }
        function close() {
            GlobalStates.overviewOpen = false;
        }
        function open() {
            GlobalStates.overviewOpenedByMouse = false;
            GlobalStates.overviewOpen = true;
        }
    }
}
