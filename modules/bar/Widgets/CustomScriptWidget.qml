import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../../"
import "../../../functions"

Item {
    id: root
    property var widgetConfig: ({})
    property string outputText: ""

    readonly property string cmd: String((widgetConfig && widgetConfig.command) || "")
    readonly property string iconGlyph: String((widgetConfig && widgetConfig.icon) || "")
    readonly property string labelText: String((widgetConfig && widgetConfig.label) || "")
    readonly property int intervalMs: Math.max(1000, Number((widgetConfig && widgetConfig.intervalSec) || 10) * 1000)

    implicitWidth: capsule.implicitWidth
    implicitHeight: capsule.implicitHeight
    visible: cmd !== "" || labelText !== ""

    Process {
        id: proc
        command: ["sh", "-c", root.cmd]
        stdout: StdioCollector {
            onStreamFinished: {
                root.outputText = (this.text || "").trim().split("\n")[0] || ""
            }
        }
    }

    Timer {
        interval: root.intervalMs
        running: root.cmd !== ""
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!proc.running) proc.running = true
        }
    }

    Capsule {
        id: capsule
        hovered: cwMouse.containsMouse
        RowLayout {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            Text {
                visible: root.iconGlyph !== ""
                text: root.iconGlyph
                color: Theme.colMain
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSize + 1
            }

            Text {
                text: root.outputText !== "" ? root.outputText : root.labelText
                color: Theme.colFg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
            }
        }
    }

    MouseArea {
        id: cwMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.widgetConfig && root.widgetConfig.onClick) {
                Quickshell.execDetached(["sh", "-c", String(root.widgetConfig.onClick)])
            } else if (root.cmd !== "") {
                proc.running = false
                proc.running = true
            }
        }
    }
}
