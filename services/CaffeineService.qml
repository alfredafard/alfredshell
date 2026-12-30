pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool enabled: false

    function toggle() {
        root.enabled = !root.enabled
    }

    function enable() {
        root.enabled = true
    }

    function disable() {
        root.enabled = false
    }

    Process {
        id: inhibitProc
        command: [
            "systemd-inhibit",
            "--what=idle",
            "--who=Quickshell",
            "--why=Caffeine mode enabled",
            "sleep", "infinity"
        ]
        running: root.enabled
    }

    IpcHandler {
        target: "caffeine"
        function toggle(): void { root.toggle() }
        function enable(): void { root.enable() }
        function disable(): void { root.disable() }
        function status(): bool { return root.enabled }
    }
}
