// qmllint disable missing-property
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

import "../../"
import "../../functions"
import "../../services"
import "./tabs"

PopupWindow {
    id: root

    property var barWindow
    property var anchorItem

    grabFocus: Barmenu.isOpen

    readonly property int cap: 10
    readonly property int reserve: 12
    readonly property int room: 50

    function _maxOf(key, fallback) {
        let m = fallback
        for (let i = 0; i < Barmenu.tabs.length; i++) {
            if (Barmenu.tabs[i][key] > m) m = Barmenu.tabs[i][key]
        }
        return m
    }

    readonly property int maxBodyW: _maxOf("w", Barmenu.minW)
    readonly property int maxBodyH: _maxOf("h", Barmenu.minH)

    readonly property var curTabData: {
        const d = Barmenu.tabData(Barmenu.currentTab)
        return {
            w: d.w,
            h: d.h
        }
    }

    Spring {
        id: wSpring
    }

    Spring {
        id: hSpring
    }

    color: "transparent"
    mask: Region { item: slide }
    readonly property real cornerRadius: Theme.panelrounding
    readonly property real startW: barWindow ? barWindow.centerNaturalWidth : 240
    readonly property real startH: barWindow ? barWindow.islandPillHeight : 34
    readonly property real startR: startH / 2
    readonly property real morphP: Math.max(0, islandMorph.value)
    readonly property real morphClamped: Math.min(1, morphP)
    readonly property real liveCardW: Theme.isBarIslands ? Math.max(startH, startW + (wSpring.value - startW) * morphP) : wSpring.value
    readonly property real liveCardH: Theme.isBarIslands ? Math.max(startH, startH + (hSpring.value - startH) * morphP) : hSpring.value
    readonly property real liveRadius: Theme.isBarIslands ? (startR + (Theme.panelrounding - startR) * Math.min(1, morphP * 1.45)) : Theme.panelrounding
    readonly property bool islandActive: root.shown && (Barmenu.isOpen || morphP > 0.22)
    readonly property real islandTargetWidth: (root.shown && Theme.isBarIslands) ? (liveCardW + 24) : 0
    readonly property int openY: Theme.isBarIslands ? 0 : -root.reserve
    implicitWidth: maxBodyW + (cornerRadius * 2) + 120
    implicitHeight: reserve + cap + maxBodyH + 100

    Spring {
        id: islandMorph
        open: Barmenu.isOpen
        stiffness: 340
        bloopZeta: 0.66
        dampZeta: 0.90
        epsilon: 0.002
        vEpsilon: 0.01
        onSettled: {
            if (Theme.isBarIslands && !Barmenu.isOpen && islandMorph.value < 0.05) {
                root.shown = false
                wSpring.snap(root.curTabData.w)
                hSpring.snap(root.curTabData.h)
                indSpring.snap(indSpring.target)
            }
        }
    }

    readonly property real bodyLeft: (root.width - wSpring.value) / 2
    readonly property real bodyRight: bodyLeft + wSpring.value

    property bool shown: false
    visible: shown
    Component.onCompleted: {
        const closedY = -root.cap - root.curTabData.h
        ySpring.target = closedY
        ySpring.snap(closedY)
        islandMorph.park(0)
        wSpring.target = root.curTabData.w
        wSpring.snap(root.curTabData.w)
        hSpring.target = root.curTabData.h
        hSpring.snap(root.curTabData.h)
        indSpring.snap(indSpring.target)
    }

    Shortcut {
        sequence: "Escape"
        enabled: Barmenu.isOpen
        onActivated: Barmenu.close()
    }

    IpcHandler {
        target: "barmenu"
        function open(): void { Barmenu.open("dashboard"); }
        function openTab(tab: string): void { Barmenu.open(tab); }
        function openSubPage(page: string): void {
            if (controlLoader.item) {
                controlLoader.item.currentSubPage = page;
            } else {
                root.pendingSubPage = page;
            }
        }
        function holdOpen(): void { closeDelayTimer.stop(); Barmenu.pointerInMenu = true; }
        function releaseHold(): void { Barmenu.pointerInMenu = false; }
        function close(): void { Barmenu.pointerInMenu = false; Barmenu.close(); }
        function toggle(): void { if (Barmenu.isOpen) Barmenu.close(); else Barmenu.open("dashboard"); }
    }

    property string pendingSubPage: ""

    anchor {
        window: root.barWindow
        item: root.anchorItem
        edges: Edges.Top
        gravity: Edges.Bottom
    }

    HyprlandFocusGrab {
        windows: [root.barWindow, root]
        active: Barmenu.isOpen
    }

    Timer {
        id: closeDelayTimer
        interval: 350
        repeat: false
        onTriggered: {
            if (!Barmenu.pointerInMenu && !Barmenu.pointerInHotspot && !Barmenu.pointerInBar && Barmenu.isOpen) {
                Barmenu.close()
            }
        }
    }

    HoverHandler {
        onHoveredChanged: {
            Barmenu.pointerInMenu = hovered
            if (hovered) {
                closeDelayTimer.stop()
            } else if (Barmenu.isOpen && !Barmenu.pointerInBar && !Barmenu.pointerInHotspot) {
                closeDelayTimer.restart()
            }
        }
    }

    property bool openState: Barmenu.isOpen
    onOpenStateChanged: {
        if (openState) {
            wSpring.target = root.curTabData.w
            hSpring.target = root.curTabData.h
            if (!root.shown) {
                root.shown = true
                wSpring.snap(root.curTabData.w)
                hSpring.snap(root.curTabData.h)
                if (Theme.isBarIslands) {
                    ySpring.park(0)
                    islandMorph.snap(0.0)
                } else {
                    const closedY = -root.cap - root.curTabData.h
                    ySpring.snap(closedY)
                    islandMorph.park(1.0)
                }
                indSpring.snap(indSpring.target)
            }
            if (Theme.isBarIslands) {
                ySpring.park(0)
                islandMorph.target = 1.0
            } else {
                ySpring.target = root.openY
                islandMorph.park(1.0)
            }
        } else {
            if (Theme.isBarIslands) {
                islandMorph.target = 0.0
            } else {
                const closedY = -root.cap - hSpring.value
                ySpring.target = closedY
            }
        }
    }

    function canonicalTab(name) {
        if (name === "dashboard" || name === "clock") return "dashboard"
        if (name === "control" || name === "network" || name === "volume") return "control"
        if (name === "media") return "media"
        if (name === "calendar") return "calendar"
        return "dashboard"
    }

    readonly property string activeCanonicalTab: canonicalTab(Barmenu.currentTab)
    readonly property int activeTabIdx: Math.max(0, Barmenu.tabIndex(activeCanonicalTab))

    property string curTab: Barmenu.currentTab
    onCurTabChanged: {
        wSpring.target = root.curTabData.w
        hSpring.target = root.curTabData.h
    }

    Spring {
        id: ySpring
        open: Barmenu.isOpen
        onSettled: {
            if (!Barmenu.isOpen) {
                root.shown = false
                wSpring.snap(root.curTabData.w)
                hSpring.snap(root.curTabData.h)
                indSpring.snap(indSpring.target)
            }
        }
    }

    readonly property real tabBarContentW: 720
    readonly property real tabSlotW: Barmenu.tabs.length > 0 ? (tabBarContentW / Barmenu.tabs.length) : 0
    readonly property real indTargetX: {
        const i = Math.max(0, Barmenu.tabIndex(root.activeCanonicalTab))
        return i * tabSlotW + (tabSlotW - 48) / 2
    }

    Spring {
        id: indSpring
        epsilon: 0.1
        vEpsilon: 2
        target: root.indTargetX
    }

    Item {
        id: slide
        width: parent.width
        height: root.cap + root.maxBodyH
        y: Theme.isBarIslands ? 0 : ySpring.value

        Item {
            id: body
            x: (parent.width - width) / 2
            width: root.liveCardW
            height: root.liveCardH
            y: Theme.isBarIslands ? 0 : root.cap
            clip: Theme.isBarIslands
            opacity: Theme.isBarIslands ? (Barmenu.isOpen ? 1.0 : Math.min(1.0, root.morphP / 0.25)) : 1.0

            Rectangle {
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

            // Fixed-size inner container keeps tabs & cards crisp (never squished or blurry) while the pill blooms around them
            Item {
                id: innerContent
                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                width: wSpring.value
                height: hSpring.value
                opacity: Theme.isBarIslands ? Math.max(0.0, Math.min(1.0, (root.morphP - 0.14) / 0.36)) : 1.0
                transform: Translate {
                    y: Theme.isBarIslands ? (1.0 - root.morphClamped) * -8 : 0
                }

            Item {
                id: tabBar
                anchors.left: parent.left
                anchors.right: parent.right
                y: 0
                height: Barmenu.tabBarHeight

                // Fixed-width centered container keeps tab labels & icons stationary while body width animates
                Item {
                    id: tabRowWrap
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: root.tabBarContentW
                    height: parent.height

                    Row {
                        anchors.fill: parent
                        Repeater {
                            id: tabRepeater
                            model: Barmenu.tabs

                            delegate: Item {
                                id: tabBtn
                                required property var modelData
                                required property int index
                                readonly property bool isActive: root.activeCanonicalTab === modelData.name

                                width: parent.width / Barmenu.tabs.length
                                height: parent.height

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 2

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: tabBtn.modelData.icon
                                        color: tabBtn.isActive ? Theme.colMain : (tabHover.containsMouse ? Theme.colFg : Theme.colMuted)
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize + 6
                                        Behavior on color { ColorAnimation { duration: 150 } }
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: tabBtn.modelData.label
                                        color: tabBtn.isActive ? Theme.colFg : (tabHover.containsMouse ? Theme.colFg : Theme.colMuted)
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                        font.weight: tabBtn.isActive ? Font.DemiBold : Font.Normal
                                        Behavior on color { ColorAnimation { duration: 150 } }
                                    }
                                }

                                MouseArea {
                                    id: tabHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Barmenu.open(tabBtn.modelData.name)
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: indicator
                        width: 48
                        height: 3
                        radius: 1.5
                        color: Theme.colMain
                        y: sepLine.y + (sepLine.height - height) / 2
                        x: indSpring.value

                        Component.onCompleted: indSpring.snap(indSpring.target)
                    }
                }

                // Line below tabs
                Rectangle {
                    id: sepLine
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 15
                    anchors.rightMargin: 15
                    height: 1
                    radius: 8
                    color: Qt.rgba(1, 1, 1, 0.15)
                }
            }

            Item {
                id: contentClip
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.top: tabBar.bottom
                clip: true

                Loader {
                    id: dashboardLoader
                    property bool hasLoaded: false
                    readonly property bool isActive: root.activeCanonicalTab === "dashboard"
                    readonly property real slideOffset: isActive ? 0 : (0 < root.activeTabIdx ? -28 : 28)
                    onIsActiveChanged: if (isActive && Barmenu.isOpen) hasLoaded = true
                    Connections {
                        target: Barmenu
                        function onIsOpenChanged() {
                            if (Barmenu.isOpen && dashboardLoader.isActive) dashboardLoader.hasLoaded = true
                        }
                    }
                    active: hasLoaded || (Barmenu.isOpen && isActive)
                    asynchronous: false
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 0
                    width: 780
                    height: 580 - Barmenu.tabBarHeight
                    visible: opacity > 0.01
                    enabled: isActive
                    z: isActive ? 2 : 1
                    opacity: isActive ? 1.0 : 0.0
                    scale: isActive ? 1.0 : 0.96
                    sourceComponent: DashboardTab {}
                    transform: Translate {
                        x: dashboardLoader.slideOffset
                        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.animationCurves.emphasizedDecel } }
                    }
                    Behavior on opacity { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 230; easing.type: Easing.OutCubic } }
                }

                Loader {
                    id: controlLoader
                    property bool hasLoaded: false
                    readonly property bool isActive: root.activeCanonicalTab === "control"
                    readonly property real slideOffset: isActive ? 0 : (1 < root.activeTabIdx ? -28 : 28)
                    onIsActiveChanged: if (isActive && Barmenu.isOpen) hasLoaded = true
                    Connections {
                        target: Barmenu
                        function onIsOpenChanged() {
                            if (Barmenu.isOpen && controlLoader.isActive) controlLoader.hasLoaded = true
                        }
                    }
                    active: hasLoaded || (Barmenu.isOpen && isActive) || root.pendingSubPage !== ""
                    asynchronous: false
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 0
                    width: 860
                    height: 540 - Barmenu.tabBarHeight
                    visible: opacity > 0.01
                    enabled: isActive
                    z: isActive ? 2 : 1
                    opacity: isActive ? 1.0 : 0.0
                    scale: isActive ? 1.0 : 0.96
                    sourceComponent: ControlCenterTab {}
                    onLoaded: {
                        if (root.pendingSubPage !== "") {
                            item.currentSubPage = root.pendingSubPage
                            root.pendingSubPage = ""
                        }
                    }
                    transform: Translate {
                        x: controlLoader.slideOffset
                        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.animationCurves.emphasizedDecel } }
                    }
                    Behavior on opacity { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 230; easing.type: Easing.OutCubic } }
                }

                Loader {
                    id: mediaLoader
                    property bool hasLoaded: false
                    readonly property bool isActive: root.activeCanonicalTab === "media"
                    readonly property real slideOffset: isActive ? 0 : (2 < root.activeTabIdx ? -28 : 28)
                    onIsActiveChanged: if (isActive && Barmenu.isOpen) hasLoaded = true
                    Connections {
                        target: Barmenu
                        function onIsOpenChanged() {
                            if (Barmenu.isOpen && mediaLoader.isActive) mediaLoader.hasLoaded = true
                        }
                    }
                    active: hasLoaded || (Barmenu.isOpen && isActive)
                    asynchronous: false
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 0
                    width: 760
                    height: 490 - Barmenu.tabBarHeight
                    visible: opacity > 0.01
                    enabled: isActive
                    z: isActive ? 2 : 1
                    opacity: isActive ? 1.0 : 0.0
                    scale: isActive ? 1.0 : 0.96
                    sourceComponent: MediaPlayerTab {}
                    transform: Translate {
                        x: mediaLoader.slideOffset
                        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.animationCurves.emphasizedDecel } }
                    }
                    Behavior on opacity { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 230; easing.type: Easing.OutCubic } }
                }

                Loader {
                    id: calendarLoader
                    property bool hasLoaded: false
                    readonly property bool isActive: root.activeCanonicalTab === "calendar"
                    readonly property real slideOffset: isActive ? 0 : (3 < root.activeTabIdx ? -28 : 28)
                    onIsActiveChanged: if (isActive && Barmenu.isOpen) hasLoaded = true
                    Connections {
                        target: Barmenu
                        function onIsOpenChanged() {
                            if (Barmenu.isOpen && calendarLoader.isActive) calendarLoader.hasLoaded = true
                        }
                    }
                    active: hasLoaded || (Barmenu.isOpen && isActive)
                    asynchronous: false
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 0
                    width: 860
                    height: 560 - Barmenu.tabBarHeight
                    visible: opacity > 0.01
                    enabled: isActive
                    z: isActive ? 2 : 1
                    opacity: isActive ? 1.0 : 0.0
                    scale: isActive ? 1.0 : 0.96
                    sourceComponent: CalendarTab {}
                    transform: Translate {
                        x: calendarLoader.slideOffset
                        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Animations.animationCurves.emphasizedDecel } }
                    }
                    Behavior on opacity { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 230; easing.type: Easing.OutCubic } }
                }
            }
            }
        }
    }

    InvertedCorner {
        id: leftCorner
        visible: Theme.isBarAttached
        corner: "topLeft"
        radius: root.cornerRadius
        color: Theme.colPanelBg
        x: root.bodyLeft - radius
        y: 0
        animated: true
        open: Barmenu.isOpen && Theme.isBarAttached
    }

    InvertedCorner {
        id: rightCorner
        visible: Theme.isBarAttached
        corner: "topRight"
        radius: root.cornerRadius
        color: Theme.colPanelBg
        x: root.bodyRight - overlap
        y: 0
        animated: true
        open: Barmenu.isOpen && Theme.isBarAttached
    }
}
