pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "./"
import "../functions"

Singleton {
    id: root

    // Only run cava while media is playing, the media tab is open, and cava isn't disabled by settings/modes
    readonly property bool active: !ModesService.effectiveDisableCava && MprisService.isPlaying && Barmenu.isOpen && Barmenu.currentTab === "media"
    property var values: []

    readonly property int bars: Math.max(8, Math.min(80, Number(ConfigService.get("cavaBars", 48))))
    readonly property int framerate: Math.max(15, Math.min(60, Number(ConfigService.get("cavaFramerate", 30))))
    readonly property int sensitivity: Math.max(20, Math.min(250, Number(ConfigService.get("cavaSensitivity", 100))))
    readonly property string dynamicConfPath: "/tmp/qs_cava_dynamic.conf"

    onActiveChanged: {
        if (!active) {
            values = []
        } else {
            root.writeConfig()
        }
    }

    function writeConfig() {
        const cfg = [
            "[general]",
            "framerate = " + root.framerate,
            "bars = " + root.bars,
            "sensitivity = " + root.sensitivity,
            "[output]",
            "method = raw",
            "raw_target = /dev/stdout",
            "data_format = ascii",
            "ascii_max_range = 100"
        ].join("\n")
        confWriter.running = false
        confWriter.command = ["sh", "-c", 'printf "%s\\n" "$1" > "$2"', "_", cfg, root.dynamicConfPath]
        confWriter.running = true
    }

    Process {
        id: confWriter
    }

    Process {
        id: cavaProc
        command: ["sh", "-c", '[ -f "$1" ] || printf "[general]\\nframerate=30\\nbars=48\\n[output]\\nmethod=raw\\nraw_target=/dev/stdout\\ndata_format=ascii\\nascii_max_range=100\\n" > "$1"; exec cava -p "$1"', "_", root.dynamicConfPath]
        running: root.active
        stdout: SplitParser {
            onRead: (data) => {
                var trimmed = data.trim()
                if (!trimmed) return
                var parts = trimmed.split(';')
                var vals = []
                for (var i = 0; i < parts.length; i++) {
                    var s = parts[i]
                    if (s.length > 0) {
                        var n = Number(s)
                        if (!isNaN(n)) vals.push(n)
                    }
                }
                if (vals.length > 0) {
                    root.values = vals
                }
            }
        }
    }
}
