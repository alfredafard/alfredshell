pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../../"
import "../../functions"

PopupWindow {
    id: root

    property var barWindow
    property var targetItem: null
    property var targetAnchorItem: null
    property var targetHoverMouse: null

    property bool active: false
    property bool shown: false
    property var menuStack: []

    readonly property bool pointerInsideAny: menuHover.hovered || (targetHoverMouse !== null && targetHoverMouse.containsMouse)

    onPointerInsideAnyChanged: {
        if (pointerInsideAny) {
            closeDelayTimer.stop()
        } else if (root.active) {
            closeDelayTimer.restart()
        }
    }

    readonly property var currentMenuHandle: {
        if (menuStack.length > 0) return menuStack[menuStack.length - 1]
        return targetItem ? targetItem.menu : null
    }
    readonly property bool inSubMenu: menuStack.length > 0
    readonly property string headerTitle: {
        if (inSubMenu) {
            const top = menuStack[menuStack.length - 1]
            return (top && top.text) ? top.text : "Submenu"
        }
        if (!targetItem) return ""
        return (targetItem.tooltipTitle || targetItem.title || targetItem.id || "App").trim()
    }

    visible: shown
    grabFocus: false
    color: "transparent"
    mask: Region { item: slide }

    readonly property real cornerRadius: Theme.panelrounding
    readonly property real cardWidth: 244
    readonly property real contentHeight: menuContentCol.implicitHeight + 16
    readonly property real maxCardHeight: 380
    readonly property real cardHeight: Math.min(maxCardHeight, Math.max(56, contentHeight))

    implicitWidth: barWindow ? barWindow.width : 1920
    implicitHeight: maxCardHeight + 48

    readonly property real cardLeft: xSpring.value - cardWidth / 2
    readonly property real cardRight: cardLeft + cardWidth

    Spring {
        id: xSpring
        open: true
        stiffness: 320
        bloopZeta: 0.78
        epsilon: 0.2
        vEpsilon: 1.0
    }

    function updateAnchorFromItem(item, snapPos) {
        if (!barWindow || !barWindow.contentItem || !item) return
        const pt = item.mapToItem(barWindow.contentItem, item.width / 2, item.height)
        const minX = root.cardWidth / 2 + root.cornerRadius + 4
        const maxX = Math.max(minX, root.width - root.cardWidth / 2 - root.cornerRadius - 4)
        const cx = Math.max(minX, Math.min(maxX, pt.x))
        xSpring.target = cx
        if (snapPos) {
            xSpring.snap(cx)
        }
    }

    anchor {
        window: root.barWindow
        rect: Qt.rect(0, 0, root.implicitWidth, barWindow ? barWindow.height : 0)
        edges: Edges.Bottom
        gravity: Edges.Bottom
    }

    QsMenuOpener {
        id: menuOpener
        menu: root.currentMenuHandle
    }

    Timer {
        id: closeDelayTimer
        interval: 280
        repeat: false
        onTriggered: {
            if (!root.pointerInsideAny) {
                root.closeMenu()
            }
        }
    }

    function openForItem(anchorItm, hoverMouse, trayData) {
        if (!trayData) return
        closeDelayTimer.stop()

        const sameItem = (root.targetItem === trayData)
        root.targetAnchorItem = anchorItm
        root.targetHoverMouse = hoverMouse
        root.targetItem = trayData
        if (!sameItem) {
            root.menuStack = []
        }

        if (!root.shown) {
            updateAnchorFromItem(anchorItm, true)
            root.shown = true
            root.active = true
            ySpring.snap(Theme.isBarIslands ? -18 : -slide.height)
            ySpring.target = Theme.isBarIslands ? 10 : 0
        } else {
            updateAnchorFromItem(anchorItm, false)
            root.active = true
            ySpring.target = Theme.isBarIslands ? 10 : 0
        }
    }

    function closeMenu() {
        closeDelayTimer.stop()
        if (!root.active && !root.shown) return
        root.active = false
        ySpring.target = Theme.isBarIslands ? -18 : -slide.height
    }

    Connections {
        target: Barmenu
        function onIsOpenChanged() {
            if (Barmenu.isOpen) root.closeMenu()
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.active
        onActivated: root.closeMenu()
    }

    Spring {
        id: ySpring
        open: root.active
        epsilon: 0.1
        vEpsilon: 0.5
        onSettled: {
            if (!root.active) {
                root.shown = false
                root.menuStack = []
                root.targetItem = null
                root.targetAnchorItem = null
                root.targetHoverMouse = null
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
        x: root.cardLeft
        width: root.cardWidth
        height: root.cardHeight
        y: ySpring.value
        opacity: Theme.isBarDetached ? (root.active ? 1.0 : 0.0) : 1.0
        Behavior on opacity {
            enabled: Theme.isBarDetached
            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
        }

        HoverHandler {
            id: menuHover
        }

        Behavior on height {
            NumberAnimation {
                duration: 190
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            id: backgroundCard
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.top: parent.top
            anchors.topMargin: Theme.isBarDetached ? 0 : -120
            radius: Theme.panelrounding
            topLeftRadius: Theme.isBarDetached ? Theme.panelrounding : 0
            topRightRadius: Theme.isBarDetached ? Theme.panelrounding : 0
            color: Theme.colPanelBg
            border.width: 0
        }

        Flickable {
            id: menuFlick
            anchors.fill: parent
            anchors.margins: 8
            contentWidth: width
            contentHeight: menuContentCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: menuContentCol
                width: menuFlick.width
                spacing: 3

                // Header (Tray App Name or Submenu Back Header)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    radius: 10
                    color: root.inSubMenu
                         ? (backHover.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.05))
                         : Qt.rgba(1, 1, 1, 0.04)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 6

                        Text {
                            visible: root.inSubMenu
                            text: "\ue5c4"
                            color: Theme.colMain
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.fontSize
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.headerTitle
                            color: root.inSubMenu ? Theme.colFg : Theme.colMain
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 2
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: backHover
                        anchors.fill: parent
                        enabled: root.inSubMenu
                        hoverEnabled: root.inSubMenu
                        cursorShape: root.inSubMenu ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (root.menuStack.length > 0) {
                                let next = root.menuStack.slice()
                                next.pop()
                                root.menuStack = next
                            }
                        }
                    }
                }

                // Menu Entries from QsMenuOpener
                Repeater {
                    id: entryRepeater
                    model: menuOpener.children

                    delegate: Item {
                        id: entryItem
                        required property var modelData
                        readonly property bool isSep: Boolean(modelData && modelData.isSeparator)
                        readonly property bool isEnabled: Boolean(modelData && modelData.enabled)
                        readonly property bool hasSub: Boolean(modelData && modelData.hasChildren)
                        readonly property bool isCheckable: Boolean(modelData && modelData.buttonType !== QsMenuButtonType.None)
                        readonly property bool isChecked: Boolean(modelData && modelData.checkState === Qt.Checked)
                        readonly property string entryIcon: (modelData && modelData.icon) ? String(modelData.icon).trim() : ""

                        Layout.fillWidth: true
                        Layout.preferredHeight: isSep ? 7 : 32

                        // Separator
                        Rectangle {
                            visible: entryItem.isSep
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            height: 1
                            color: Qt.rgba(1, 1, 1, 0.08)
                        }

                        // Action / Submenu Row
                        Rectangle {
                            visible: !entryItem.isSep
                            anchors.fill: parent
                            radius: 10
                            opacity: entryItem.isEnabled ? 1.0 : 0.42
                            color: entryMouse.pressed && entryItem.isEnabled
                                 ? Qt.rgba(Theme.colMain.r, Theme.colMain.g, Theme.colMain.b, 0.22)
                                 : (entryMouse.containsMouse && entryItem.isEnabled
                                    ? Qt.rgba(1, 1, 1, 0.09)
                                    : "transparent")
                            Behavior on color { ColorAnimation { duration: 110 } }

                            MaterialRipple {
                                id: entryRipple
                                rippleColor: Theme.withOpacity(Theme.colMain, 0.25)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                // Check/Radio or Icon Slot
                                Item {
                                    visible: entryItem.isCheckable || entryItem.entryIcon !== ""
                                    Layout.preferredWidth: 16
                                    Layout.preferredHeight: 16
                                    Layout.alignment: Qt.AlignVCenter

                                    Text {
                                        anchors.centerIn: parent
                                        visible: entryItem.isCheckable
                                        text: {
                                            if (entryItem.modelData && entryItem.modelData.buttonType === QsMenuButtonType.RadioButton) {
                                                return entryItem.isChecked ? "\ue837" : "\ue836"
                                            }
                                            return entryItem.isChecked ? "\ue834" : "\ue835"
                                        }
                                        color: entryItem.isChecked ? Theme.colMain : Theme.colMuted
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize + 1
                                    }

                                    IconImage {
                                        anchors.fill: parent
                                        visible: !entryItem.isCheckable && entryItem.entryIcon !== "" && status === Image.Ready
                                        source: {
                                            if (entryItem.isCheckable || entryItem.entryIcon === "") return ""
                                            if (entryItem.entryIcon.startsWith("image://") || entryItem.entryIcon.startsWith("file://")) return entryItem.entryIcon
                                            if (entryItem.entryIcon.startsWith("/")) return "file://" + entryItem.entryIcon
                                            return Quickshell.iconPath(entryItem.entryIcon, "")
                                        }
                                        asynchronous: true
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: (entryItem.modelData && entryItem.modelData.text) ? String(entryItem.modelData.text).replace(/&/g, "") : ""
                                    color: (entryMouse.containsMouse && entryItem.isEnabled) ? Theme.colFg : Qt.rgba(Theme.colFg.r, Theme.colFg.g, Theme.colFg.b, 0.9)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize - 2
                                    font.weight: entryItem.isChecked ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: entryItem.hasSub
                                    text: "\ue5cc"
                                    color: Theme.colMuted
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize
                                }
                            }

                            MouseArea {
                                id: entryMouse
                                anchors.fill: parent
                                enabled: !entryItem.isSep && entryItem.isEnabled
                                hoverEnabled: enabled
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: (m) => {
                                    if (!entryItem.modelData || !entryItem.isEnabled) return
                                    entryRipple.trigger(m.x, m.y)
                                    if (entryItem.hasSub) {
                                        let next = root.menuStack.slice()
                                        next.push(entryItem.modelData)
                                        root.menuStack = next
                                    } else {
                                        entryItem.modelData.triggered()
                                        root.closeMenu()
                                    }
                                }
                            }
                        }
                    }
                }

                // Fallback row when the tray item exposes no DBusMenu
                Rectangle {
                    visible: !root.inSubMenu && (!root.targetItem || !root.targetItem.hasMenu || entryRepeater.count === 0)
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    radius: 10
                    color: fallbackActMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.04)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: "\ue89e"
                            color: Theme.colMain
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.fontSize
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Open / Activate"
                            color: Theme.colFg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 2
                        }
                    }

                    MouseArea {
                        id: fallbackActMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.targetItem) {
                                root.targetItem.activate()
                            }
                            root.closeMenu()
                        }
                    }
                }
            }
        }
    }
}
