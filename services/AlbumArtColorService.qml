pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "."

Singleton {
    id: root

    property string extractedHex: ""
    property string _lastArtUrl: ""
    property var _cache: ({})

    readonly property bool active: (Boolean(ConfigService.get("albumArtAccent", false)) || ConfigService.colorSource === "albumArt")
    readonly property bool hasColor: active && extractedHex !== ""

    readonly property string scriptPath: Quickshell.env("HOME") + "/.config/quickshell/services/scripts/dominant_color.py"

    function updateForUrl(url) {
        if (!root.active) {
            root.extractedHex = ""
            root._lastArtUrl = ""
            return
        }
        const u = String(url || "").trim()
        if (!u) {
            root.extractedHex = ""
            root._lastArtUrl = ""
            return
        }
        if (u === root._lastArtUrl && root.extractedHex !== "") return
        root._lastArtUrl = u
        if (root._cache[u]) {
            root.extractedHex = root._cache[u]
            return
        }
        extractProc.running = false
        extractProc.command = ["python3", root.scriptPath, u]
        extractProc.running = true
    }

    Connections {
        target: MprisService
        function onArtUrlChanged() {
            root.updateForUrl(MprisService.artUrl)
        }
    }

    onActiveChanged: {
        root.updateForUrl(MprisService.artUrl)
    }

    Process {
        id: extractProc
        stdout: StdioCollector {
            onStreamFinished: {
                const hex = (this.text || "").trim()
                if (/^#[0-9a-fA-F]{6}$/.test(hex)) {
                    root.extractedHex = hex
                    if (root._lastArtUrl) {
                        const c = Object.assign({}, root._cache)
                        c[root._lastArtUrl] = hex
                        root._cache = c
                    }
                }
            }
        }
    }

    Component.onCompleted: {
        if (root.active) root.updateForUrl(MprisService.artUrl)
    }
}
