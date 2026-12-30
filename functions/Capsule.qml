import QtQuick
import QtQuick.Layouts
import "../"
Rectangle {
    id: capsule
    default property alias content: contentRow.data

    implicitHeight: Theme.isBarIslands ? Theme.islandHeight : 33
    implicitWidth: contentRow.implicitWidth + horizontalPadding * 2 - 5
    radius: height / 2
    clip: true
    Behavior on implicitHeight { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    property int horizontalPadding: 14
    property bool active: false
    property bool hovered: false

    function triggerRipple(originX, originY) {
        ripple.trigger(originX, originY)
    }

    color: {
        if (Theme.isBarIslands) {
            if (active) return Qt.rgba(
                Math.min(1, Theme.colPanelBase.r + 0.09),
                Math.min(1, Theme.colPanelBase.g + 0.09),
                Math.min(1, Theme.colPanelBase.b + 0.09),
                Math.min(1, Theme.effectivePanelOpacity + 0.06)
            )
            if (hovered) return Qt.rgba(
                Math.min(1, Theme.colPanelBase.r + 0.05),
                Math.min(1, Theme.colPanelBase.g + 0.05),
                Math.min(1, Theme.colPanelBase.b + 0.05),
                Math.min(1, Theme.effectivePanelOpacity + 0.04)
            )
            return Theme.colPanelBg
        }
        return active ? Theme.pressLayer(Theme.colOnSurface) : hovered ? Theme.hoverLayer(Theme.colOnSurface) : Qt.rgba(Theme.colOnSurface.r, Theme.colOnSurface.g, Theme.colOnSurface.b, 0.05)
    }
    border.width: 0
    border.color: "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
    Behavior on implicitWidth { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
    Behavior on width { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }

    MaterialRipple {
        id: ripple
        radius: capsule.radius
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: 7
    }
}
