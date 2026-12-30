pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "."

Singleton {
    id: root

    readonly property bool enabled: Boolean(ConfigService.get("privacyShowIndicator", false))

    property bool micActive: false
    property bool camActive: false
    property bool screenShareActive: false
    property string micApps: ""

    readonly property bool anyActive: enabled && (micActive || camActive || screenShareActive)

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!root.enabled) return
            if (event && event.name === "screencast") {
                const parts = event.parse(2)
                root.screenShareActive = parts.length > 0 && parts[0] === "1"
            }
        }
    }

    Timer {
        id: pollTimer
        interval: 3000
        repeat: true
        running: root.enabled
        onTriggered: root.poll()
    }

    function poll() {
        if (!root.enabled) return
        if (!micProc.running) micProc.running = true
        if (!camProc.running) camProc.running = true
    }

    onEnabledChanged: {
        if (enabled) {
            root.poll()
        } else {
            root.micActive = false
            root.camActive = false
            root.screenShareActive = false
            root.micApps = ""
        }
    }

    Process {
        id: micProc
        command: ["pactl", "-f", "json", "list", "source-outputs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const raw = (this.text || "").trim()
                    if (!raw || raw === "[]") {
                        root.micActive = false
                        root.micApps = ""
                        return
                    }
                    const arr = JSON.parse(raw)
                    const names = []
                    for (let i = 0; i < arr.length; i++) {
                        const props = arr[i].properties || {}
                        const n = props["application.name"] || props["media.name"] || ""
                        const low = n.toLowerCase()
                        if (!n || low.includes("cava") || low.includes("peak") || low.includes("pavucontrol") || low.includes("quickshell")) continue
                        if (names.indexOf(n) === -1) names.push(n)
                    }
                    root.micActive = names.length > 0
                    root.micApps = names.join(", ")
                } catch (e) {
                    root.micActive = false
                    root.micApps = ""
                }
            }
        }
    }

    Process {
        id: camProc
        command: ["sh", "-c", "fuser /dev/video* 2>/dev/null | tr -d ' ' || true"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.camActive = (this.text || "").trim().length > 0
            }
        }
    }
}
