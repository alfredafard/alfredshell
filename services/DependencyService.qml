pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var results: []
    property var installedFonts: ["Google Sans", "Inter", "Noto Sans", "JetBrains Mono", "Sans Serif"]
    property bool checking: false

    readonly property var tools: [
        { bin: "cava", label: "Cava", desc: "Audio visualizer bars/circle", pkg: "cava", required: false },
        { bin: "cliphist", label: "Cliphist", desc: "Clipboard history manager", pkg: "cliphist", required: false },
        { bin: "wl-copy", label: "wl-clipboard", desc: "Wayland copy/paste utility", pkg: "wl-clipboard", required: true },
        { bin: "wtype", label: "wtype", desc: "Auto-type selected emoji", pkg: "wtype", required: false },
        { bin: "awww-daemon", label: "awww", desc: "Animated Wayland wallpaper daemon", pkg: "awww", required: false },
        { bin: "matugen", label: "Matugen", desc: "Material You color palette generator", pkg: "matugen", required: false },
        { bin: "hypridle", label: "hypridle", desc: "Idle screen-off / dim daemon", pkg: "hypridle", required: false },
        { bin: "brightnessctl", label: "brightnessctl", desc: "Laptop backlight brightness control", pkg: "brightnessctl", required: false },
        { bin: "powerprofilesctl", label: "power-profiles-daemon", desc: "Power Saver / Balanced / Performance", pkg: "power-profiles-daemon", required: false },
        { bin: "playerctl", label: "playerctl", desc: "Media metadata & cover fallback", pkg: "playerctl", required: false },
        { bin: "slurp", label: "slurp", desc: "Screen region selector", pkg: "slurp", required: false },
        { bin: "grim", label: "grim", desc: "Wayland screenshot tool", pkg: "grim", required: false },
        { bin: "satty", label: "satty", desc: "Screenshot annotation tool", pkg: "satty", required: false },
        { bin: "swappy", label: "swappy", desc: "Screenshot annotation tool (alt)", pkg: "swappy", required: false },
        { bin: "ffmpeg", label: "ffmpeg", desc: "Embedded album art & dominant color", pkg: "ffmpeg", required: false },
        { bin: "baloosearch6", label: "baloo", desc: "Fast file indexing in launcher", pkg: "baloo", required: false },
        { bin: "nmcli", label: "NetworkManager", desc: "Wi-Fi management & saved profiles", pkg: "networkmanager", required: false },
        { bin: "bluetoothctl", label: "BlueZ", desc: "Bluetooth pairing & scanning", pkg: "bluez-utils", required: false },
        { bin: "pactl", label: "pactl", desc: "Per-app audio mixer & privacy check", pkg: "libpulse", required: false },
        { bin: "wpctl", label: "WirePlumber", desc: "Default PipeWire sink/source switching", pkg: "wireplumber", required: false }
    ]

    function checkAll() {
        if (root.checking) return
        root.checking = true
        const bins = root.tools.map(t => t.bin)
        checkProc.running = false
        checkProc.command = [
            "sh", "-c",
            'for b in "$@"; do if command -v "$b" >/dev/null 2>&1; then printf "%s\\t1\\n" "$b"; else printf "%s\\t0\\n" "$b"; fi; done',
            "_"
        ].concat(bins)
        checkProc.running = true
    }

    function loadFonts() {
        if (!fontsProc.running) {
            fontsProc.running = true
        }
    }

    function hasTool(binName) {
        for (let i = 0; i < root.results.length; i++) {
            if (root.results[i].bin === binName) return root.results[i].installed
        }
        return false
    }

    Process {
        id: checkProc
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {}
                const lines = (this.text || "").trim().split("\n")
                for (let i = 0; i < lines.length; i++) {
                    const parts = lines[i].split("\t")
                    if (parts.length >= 2) {
                        map[parts[0].trim()] = parts[1].trim() === "1"
                    }
                }
                const out = []
                for (let j = 0; j < root.tools.length; j++) {
                    const t = root.tools[j]
                    out.push({
                        bin: t.bin,
                        label: t.label,
                        desc: t.desc,
                        pkg: t.pkg,
                        required: t.required,
                        installed: Boolean(map[t.bin])
                    })
                }
                root.results = out
                root.checking = false
            }
        }
        onExited: root.checking = false
    }

    Process {
        id: fontsProc
        command: ["sh", "-c", "fc-list : family 2>/dev/null | cut -d, -f1 | sort -u"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = (this.text || "").trim().split("\n")
                const seen = {}
                const available = {}
                const out = []
                for (let i = 0; i < lines.length; i++) {
                    const f = lines[i].trim()
                    if (!f || seen[f]) continue
                    seen[f] = true
                    available[f] = true
                }
                // Prioritize clean UI fonts first and skip legacy Adobe/bitmap/emoji fonts
                const preferred = [
                    "Google Sans", "Inter", "Noto Sans", "Adwaita Sans",
                    "Cantarell", "Roboto", "Ubuntu", "Fira Sans",
                    "JetBrains Mono", "Liberation Sans", "DejaVu Sans", "Vazirmatn"
                ]
                for (let p = 0; p < preferred.length; p++) {
                    if (available[preferred[p]]) out.push(preferred[p])
                }
                const allKeys = Object.keys(available)
                for (let j = 0; j < allKeys.length; j++) {
                    const k = allKeys[j]
                    const low = k.toLowerCase()
                    if (out.indexOf(k) !== -1) continue
                    if (low.startsWith("adobe ") || low.indexOf("emoji") !== -1 || low.indexOf("symbol") !== -1 || low.indexOf("dingbat") !== -1) continue
                    out.push(k)
                }
                if (out.length > 0) {
                    root.installedFonts = out
                }
            }
        }
    }

    readonly property int installedCount: {
        let c = 0
        for (let i = 0; i < root.results.length; i++) {
            if (root.results[i].installed) c++
        }
        return c
    }

    readonly property int totalCount: root.tools.length

    Component.onCompleted: {
        root.checkAll()
        root.loadFonts()
    }
}
