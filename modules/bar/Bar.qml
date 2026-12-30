pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import Quickshell.Wayland
import QtQuick.Layouts
import "../../"
import "Widgets"
import "../../functions"
import "../../services"
import "overview"

PanelWindow {
    id: panel
    WlrLayershell.namespace: "alfred_quickshell:bar"
    WlrLayershell.keyboardFocus: (polkitPopup.active || Barmenu.isOpen || (GlobalStates.overviewOpen && !GlobalStates.overviewOpenedByMouse))
        ? WlrKeyboardFocus.OnDemand
        : WlrKeyboardFocus.None

    readonly property string barPosition: String(ConfigService.get("barPosition", "top"))
    readonly property bool isBottom: barPosition === "bottom"
    readonly property string barStyle: String(ConfigService.get("barStyle", "attached")) === "islands" ? "islands" : "attached"
    readonly property int islandHMargin: Math.max(0, Number(ConfigService.get("barMarginH", 12)))
    readonly property int islandVMargin: Math.max(0, Number(ConfigService.get("barMarginV", 8)))
    readonly property bool autoHide: Boolean(ConfigService.get("barAutoHide", false))
    readonly property bool barScreenCorners: Boolean(ConfigService.get("barScreenCorners", false))
    readonly property var barLayout: {
        const raw = ConfigService.get("barLayout", { left: ["media"], center: ["workspaces"], right: ["appTray", "systemTray", "clock"] })
        return {
            left: (raw && Array.isArray(raw.left)) ? raw.left : ["media"],
            center: (raw && Array.isArray(raw.center)) ? raw.center : ["workspaces"],
            right: (raw && Array.isArray(raw.right)) ? raw.right : ["appTray", "systemTray", "clock"]
        }
    }
    readonly property var customWidgets: ConfigService.get("customWidgets", []) || []

    function findCustomWidget(wid) {
        for (let i = 0; i < panel.customWidgets.length; i++) {
            if (panel.customWidgets[i] && panel.customWidgets[i].id === wid) return panel.customWidgets[i]
        }
        return null
    }

    readonly property bool shouldShowBar: !panel.autoHide || barHover.hovered || Barmenu.isOpen || GlobalStates.overviewOpen || polkitPopup.active

    anchors {
        top: !panel.isBottom
        bottom: panel.isBottom
        left: true
        right: true
    }

    readonly property int islandPillHeight: Theme.islandHeight
    // Keep Wayland layer-shell margins FIXED at 0 so switching Minimal <-> Islands never unmaps or breaks the bar!
    implicitHeight: Theme.isBarIslands ? (panel.islandPillHeight + panel.islandVMargin) : Theme.barHeight
    exclusiveZone: panel.autoHide ? 0 : implicitHeight
    margins {
        top: 0
        bottom: 0
        left: 0
        right: 0
    }
    color: "transparent"

    // In Minimal mode without translucency, tuck popups 1px into the bar edge so rounding never leaves a 1px wallpaper seam.
    readonly property int attachedPopupTopMargin: Theme.blurActive ? panel.implicitHeight : Math.max(0, panel.implicitHeight - 1)

    Item {
        id: barmenuAnchor
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: (!panel.isBottom && Theme.isBarIslands) ? panel.islandVMargin : panel.attachedPopupTopMargin
        width: 1
        height: 1
    }

    HoverHandler {
        id: barHover
        onHoveredChanged: {
            Barmenu.pointerInBar = hovered
            if (hovered) {
                hotspotLeave.stop()
            } else if (Barmenu.isOpen && !Barmenu.pointerInHotspot && !Barmenu.pointerInMenu) {
                hotspotLeave.restart()
            }
        }
    }

    BarmenuPopup {
        id: barmenuPopup
        barWindow: panel
        anchorItem: barmenuAnchor
    }

    Item {
        id: overviewAnchor
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: (!panel.isBottom && Theme.isBarIslands) ? panel.islandVMargin : panel.attachedPopupTopMargin
        width: 1
        height: 1
    }

    Overview {
        id: overviewPopup
        barWindow: panel
        anchorItem: overviewAnchor
        hotspotWindow: overviewHotspot
    }

    Item {
        id: polkitAnchor
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: (!panel.isBottom && Theme.isBarIslands) ? panel.islandVMargin : panel.attachedPopupTopMargin
        width: 1
        height: 1
    }

    PolkitPopup {
        id: polkitPopup
        barWindow: panel
        anchorItem: polkitAnchor
    }

    Item {
        id: osdAnchor
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: (!panel.isBottom && Theme.isBarIslands) ? panel.islandVMargin : panel.attachedPopupTopMargin
        width: 1
        height: 1
    }
    OsdPopup {
        id: osdPopup
        barWindow: panel
        anchorItem: osdAnchor
    }

    Item {
        id: notifAnchor
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: (!panel.isBottom && Theme.isBarIslands && notificationPopup.isCenterDocked) ? panel.islandVMargin : panel.attachedPopupTopMargin
        width: 1
        height: 1
    }
    NotificationPopup {
        id: notificationPopup
        barWindow: panel
        anchorItem: notifAnchor
    }

    AppTrayMenuPopup {
        id: appTrayMenuPopup
        barWindow: panel
    }

    // Dynamic Widget Components
    Component { id: mediaComp; MediaPlayer {} }
    Component { id: workspacesComp; Workspaces {} }
    Component { id: appTrayComp; AppTray { trayMenuPopup: appTrayMenuPopup } }
    Component { id: systemTrayComp; SystemTray {} }
    Component { id: clockComp; Clock {} }
    Component {
        id: customComp
        CustomScriptWidget {}
    }

    function componentForWidget(wid) {
        if (wid === "media") return mediaComp
        if (wid === "workspaces") return workspacesComp
        if (wid === "appTray") return appTrayComp
        if (wid === "systemTray") return systemTrayComp
        if (wid === "clock") return clockComp
        if (panel.findCustomWidget(wid) !== null) return customComp
        return null
    }

    property real startupOffset: 0

    ParallelAnimation {
        id: startupAnim

        NumberAnimation {
            target: panel
            property: "startupOffset"
            from: panel.isBottom ? panel.implicitHeight : -panel.implicitHeight
            to: 0
            duration: ModesService.effectiveReduceMotion ? 0 : ConfigService.barStartupDuration
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: barContainer
            property: "opacity"
            from: 0
            to: 1
            duration: ModesService.effectiveReduceMotion ? 0 : 600
            easing.type: Easing.OutCubic
        }

        onRunningChanged: {
            if (!running) {
                panel.startupOffset = 0
                barContainer.opacity = 1
            }
        }
    }

    // Dynamic Island state: when any centered popup opens in Islands mode, Workspaces seamlessly morphs into it at y = islandVMargin
    readonly property real centerPopupIslandWidth: {
        return Math.max(
            barmenuPopup.islandTargetWidth,
            overviewPopup.islandTargetWidth,
            polkitPopup.islandTargetWidth,
            notificationPopup.islandTargetWidth,
            osdPopup.islandTargetWidth
        )
    }
    readonly property bool dynamicIslandExpanded: Theme.isBarIslands && (
        barmenuPopup.islandActive ||
        overviewPopup.islandActive ||
        polkitPopup.islandActive ||
        notificationPopup.islandActive ||
        osdPopup.islandActive
    )
    readonly property real centerNaturalWidth: Math.max(40, centerRow.implicitWidth + (Theme.isBarIslands ? 6 : 0))

    Component.onCompleted: {
        startupAnim.start()
    }

    Item {
        id: barContainer
        anchors.fill: parent
        opacity: 1

        transform: Translate {
            id: barTranslate
            y: panel.startupOffset + (panel.shouldShowBar ? 0 : (panel.isBottom ? (panel.implicitHeight - 4) : -(panel.implicitHeight - 4)))
            Behavior on y {
                enabled: !ModesService.effectiveReduceMotion && panel.startupOffset === 0
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.isBarIslands ? "transparent" : Theme.colPanelBg
        }

        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: panel.isBottom ? undefined : parent.top
            anchors.bottom: panel.isBottom ? parent.bottom : undefined
            anchors.topMargin: Theme.isBarIslands && !panel.isBottom ? panel.islandVMargin : 0
            anchors.bottomMargin: Theme.isBarIslands && panel.isBottom ? panel.islandVMargin : 0
            anchors.leftMargin: Theme.isBarIslands ? panel.islandHMargin : 12
            anchors.rightMargin: Theme.isBarIslands ? panel.islandHMargin : 12
            height: Theme.isBarIslands ? panel.islandPillHeight : panel.implicitHeight

            // LEFT ZONE (transparent container — each widget Capsule IS the borderless island)
            RowLayout {
                id: leftRow
                z: 0
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                opacity: (Theme.isBarIslands && panel.centerPopupIslandWidth > (parent.width - leftRow.implicitWidth * 2 - 48)) ? 0.0 : 1.0
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                Repeater {
                    model: panel.barLayout.left
                    delegate: Loader {
                        id: leftLoader
                        required property string modelData
                        Layout.alignment: Qt.AlignVCenter
                        sourceComponent: panel.componentForWidget(modelData)
                        onLoaded: {
                            if (item && item.hasOwnProperty("widgetConfig")) {
                                item.widgetConfig = panel.findCustomWidget(leftLoader.modelData) || ({})
                            }
                        }
                    }
                }
            }

            // Idle center Workspaces pill (swaps instantly with the morphing Dynamic Island capsule at the exact same rect & color)
            Rectangle {
                id: dynamicIslandBg
                visible: Theme.isBarIslands && !panel.dynamicIslandExpanded
                z: 1
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                width: panel.centerNaturalWidth
                height: panel.islandPillHeight
                radius: height / 2
                color: Theme.colPanelBg
            }

            // CENTER ZONE (Workspaces dots fade out immediately on open, return smoothly after collapse)
            RowLayout {
                id: centerRow
                z: 2
                visible: opacity > 0.01
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                opacity: panel.dynamicIslandExpanded ? 0.0 : 1.0
                scale: panel.dynamicIslandExpanded ? 0.90 : 1.0
                transformOrigin: Item.Center
                Behavior on opacity { NumberAnimation { duration: panel.dynamicIslandExpanded ? 40 : 160; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: panel.dynamicIslandExpanded ? 60 : 200; easing.type: Easing.OutCubic } }

                Repeater {
                    model: panel.barLayout.center
                    delegate: Loader {
                        id: centerLoader
                        required property string modelData
                        Layout.alignment: Qt.AlignVCenter
                        sourceComponent: panel.componentForWidget(modelData)
                        onLoaded: {
                            if (item && item.hasOwnProperty("widgetConfig")) {
                                item.widgetConfig = panel.findCustomWidget(centerLoader.modelData) || ({})
                            }
                        }
                    }
                }
            }

            // RIGHT ZONE (transparent container — each widget Capsule IS the borderless island)
            RowLayout {
                id: rightRow
                z: 0
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                opacity: (Theme.isBarIslands && panel.centerPopupIslandWidth > (parent.width - rightRow.implicitWidth * 2 - 48)) ? 0.0 : 1.0
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                Repeater {
                    model: panel.barLayout.right
                    delegate: Loader {
                        id: rightLoader
                        required property string modelData
                        Layout.alignment: Qt.AlignVCenter
                        sourceComponent: panel.componentForWidget(modelData)
                        onLoaded: {
                            if (item && item.hasOwnProperty("widgetConfig")) {
                                item.widgetConfig = panel.findCustomWidget(rightLoader.modelData) || ({})
                            }
                        }
                    }
                }
            }
        }
    }

    PanelWindow {
        id: hotspot
        visible: Boolean(ConfigService.get("barmenuHotspotEnabled", true))
        readonly property int hw: Number(ConfigService.get("barmenuHotspotWidth", 420))
        readonly property int sw: screen ? screen.width : 1920
        screen: panel.screen
        anchors {
            top: !panel.isBottom
            bottom: panel.isBottom
            left: true
            right: true
        }
        implicitHeight: 3
        exclusiveZone: -1
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "alfred_quickshell:hotspot"
        margins {
            left: Math.max(0, (sw - hw) / 2)
            right: Math.max(0, (sw - hw) / 2)
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onContainsMouseChanged: {
                Barmenu.pointerInHotspot = containsMouse
                if (containsMouse && !Barmenu.isOpen) {
                    Barmenu.open("dashboard")
                } else if (!containsMouse && !Barmenu.pointerInBar && !Barmenu.pointerInMenu) {
                    hotspotLeave.restart()
                }
            }
        }

        Timer {
            id: hotspotLeave
            interval: Number(ConfigService.get("hotspotLeaveDelayMs", 350))
            onTriggered: if (!Barmenu.pointerInMenu && !Barmenu.pointerInHotspot && !Barmenu.pointerInBar) Barmenu.close()
        }
    }

    PanelWindow {
        id: overviewHotspot
        visible: Boolean(ConfigService.get("overviewHotspotEnabled", true))
        readonly property int hw: Number(ConfigService.get("overviewHotspotWidth", 100))
        screen: panel.screen
        anchors {
            top: !panel.isBottom
            bottom: panel.isBottom
            left: true
        }
        implicitWidth: hw
        implicitHeight: 3
        exclusiveZone: -1
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "alfred_quickshell:overview_hotspot"

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onContainsMouseChanged: {
                GlobalStates.pointerInHotspot = containsMouse
                if (containsMouse) {
                    overviewHotspotLeave.stop()
                    if (!GlobalStates.overviewOpen) {
                        GlobalStates.overviewOpenedByMouse = true
                        GlobalStates.overviewOpen = true
                    }
                } else if (GlobalStates.overviewOpenedByMouse) {
                    overviewHotspotLeave.restart()
                }
            }
        }

        Timer {
            id: overviewHotspotLeave
            interval: 600
            onTriggered: {
                if (GlobalStates.overviewOpenedByMouse && !GlobalStates.pointerInOverview && !GlobalStates.pointerInHotspot) {
                    GlobalStates.overviewOpen = false
                }
            }
        }
    }

    // Classic GNOME-style outer screen inverted corners under (or above) the attached Minimal bar
    PanelWindow {
        id: leftScreenCornerWin
        visible: panel.barScreenCorners && Theme.isBarAttached && panel.shouldShowBar
        screen: panel.screen
        anchors {
            top: !panel.isBottom
            bottom: panel.isBottom
            left: true
        }
        implicitWidth: Theme.panelrounding
        implicitHeight: panel.implicitHeight + Theme.panelrounding
        exclusiveZone: -1
        color: "transparent"
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "alfred_quickshell:bar"

        InvertedCorner {
            corner: panel.isBottom ? "bottomRight" : "topRight"
            radius: Theme.panelrounding
            overlap: 0
            color: Theme.colPanelBg
            x: 0
            y: panel.isBottom ? 0 : panel.implicitHeight
        }
    }

    PanelWindow {
        id: rightScreenCornerWin
        visible: panel.barScreenCorners && Theme.isBarAttached && panel.shouldShowBar
        screen: panel.screen
        anchors {
            top: !panel.isBottom
            bottom: panel.isBottom
            right: true
        }
        implicitWidth: Theme.panelrounding
        implicitHeight: panel.implicitHeight + Theme.panelrounding
        exclusiveZone: -1
        color: "transparent"
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "alfred_quickshell:bar"

        InvertedCorner {
            corner: panel.isBottom ? "bottomLeft" : "topLeft"
            radius: Theme.panelrounding
            overlap: 0
            color: Theme.colPanelBg
            x: 0
            y: panel.isBottom ? 0 : panel.implicitHeight
        }
    }
}
