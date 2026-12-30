pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "."

Singleton {
    id: root

    property var items: []
    property bool isRefreshing: false

    readonly property string scriptPath: Quickshell.env("HOME") + "/.config/quickshell/services/scripts/cliphist_fetch.py"

    Process {
        id: fetchProc
        command: [root.scriptPath]
        stdout: StdioCollector {
            onStreamFinished: {
                root.isRefreshing = false
                try {
                    const arr = JSON.parse(this.text || "[]")
                    const maxItems = Math.max(10, Number(ConfigService.get("cliphistMaxItems", 50)))
                    root.items = Array.isArray(arr) ? arr.slice(0, maxItems) : []
                } catch (e) {
                    root.items = []
                }
            }
        }
        onExited: root.isRefreshing = false
    }

    Process {
        id: actionProc
        onExited: root.refresh()
    }

    function refresh() {
        if (root.isRefreshing) return
        root.isRefreshing = true
        fetchProc.running = false
        fetchProc.running = true
    }

    function copyItem(id) {
        if (!id) return
        actionProc.running = false
        actionProc.command = ["bash", "-c", 'cliphist decode "$1" | wl-copy', "_", String(id)]
        actionProc.running = true
    }

    function deleteItem(id) {
        if (!id) return
        actionProc.running = false
        actionProc.command = ["bash", "-c", 'printf "%s\\t" "$1" | cliphist delete', "_", String(id)]
        actionProc.running = true
    }

    function clearAll() {
        actionProc.running = false
        actionProc.command = ["cliphist", "wipe"]
        actionProc.running = true
    }

    Component.onCompleted: refresh()
}
