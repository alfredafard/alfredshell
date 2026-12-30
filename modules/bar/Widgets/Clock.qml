import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../"
import "../../../functions"
import "../../../services"

Item {
    id: clockWidget
    implicitWidth: capsule.implicitWidth
    implicitHeight: capsule.implicitHeight

    readonly property bool use24h: Boolean(ConfigService.get("clock24h", false))
    readonly property bool showSeconds: Boolean(ConfigService.get("clockShowSeconds", false))
    readonly property bool showDate: Boolean(ConfigService.get("clockShowDate", true))
    readonly property string customFormat: String(ConfigService.get("clockCustomFormat", "") || "").trim()

    SystemClock {
        id: sysClock
        precision: clockWidget.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    Capsule {
        id: capsule
        scale: clockMouseArea.containsMouse ? 1.03 : 1.0
        hovered: clockMouseArea.containsMouse
        active: Barmenu.isOpen && Barmenu.currentTab === "calendar"
        Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

        Text {
            id: clockText
            text: {
                if (clockWidget.customFormat !== "") {
                    return Qt.formatDateTime(sysClock.date, clockWidget.customFormat)
                }
                let fmt = clockWidget.use24h
                    ? (clockWidget.showSeconds ? "HH:mm:ss" : "HH:mm")
                    : (clockWidget.showSeconds ? "hh:mm:ss AP" : "hh:mm AP")
                if (clockWidget.showDate) {
                    fmt += " ddd MMM dd"
                }
                return Qt.formatDateTime(sysClock.date, fmt)
            }
            color: Theme.colFg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize + ModesService.effectiveFontBump
            font.bold: true
        }
    }
    MouseArea {
        id: clockMouseArea
        anchors.fill: parent
        hoverEnabled: true
        onClicked: (mouse) => {
            capsule.triggerRipple(mouse.x, mouse.y)
            Barmenu.toggle("calendar")
        }
    }
}
