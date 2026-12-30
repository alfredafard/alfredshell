pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "."

Singleton {
    id: root

    property var wallpapers: []
    property string currentWallpaper: ""
    property bool isApplying: false

    readonly property string wallpaperDir: {
        let dir = (ConfigService.wallpaperDir && ConfigService.wallpaperDir.trim() !== "") ? ConfigService.wallpaperDir.trim() : "~/Pictures/Wallpapers"
        if (dir.startsWith("~")) {
            dir = Quickshell.env("HOME") + dir.slice(1)
        } else if (dir.startsWith("$HOME")) {
            dir = Quickshell.env("HOME") + dir.slice(5)
        }
        return dir
    }

    onWallpaperDirChanged: refresh()

    Process {
        id: initDaemonProc
        command: ["bash", "-c", "pgrep -x awww-daemon >/dev/null || (awww-daemon >/dev/null 2>&1 &)"]
    }

    Process {
        id: listProc
        command: [
            "bash", "-c",
            'mkdir -p "$1"; find "$1" -maxdepth 3 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) | sort',
            "_", root.wallpaperDir
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n")
                const list = []
                for (let i = 0; i < lines.length; i++) {
                    const p = lines[i].trim()
                    if (p === "") continue
                    const name = p.split("/").pop()
                    list.push({
                        path: p,
                        name: name,
                        fileUrl: "file://" + p
                    })
                }
                root.wallpapers = list
            }
        }
    }

    Process {
        id: readCurrentProc
        command: ["bash", "-c", "cat ~/.config/hypr/current-wallpaper 2>/dev/null || true"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = this.text.trim()
                if (p !== "") {
                    root.currentWallpaper = p
                }
            }
        }
    }

    Process {
        id: applyProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (this.text.trim()) console.log("Wallpaper apply output:", this.text.trim())
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim()) console.warn("Wallpaper apply error:", this.text.trim())
            }
        }
        onExited: {
            root.isApplying = false
            // hyprctl reload resets live Hyprland blur rules back to hyprland.lua; re-sync immediately.
            HyprSyncService.syncShellBlur()
            HyprSyncService.applyIfEnabled()
        }
    }

    function refresh() {
        listProc.running = false
        listProc.command = [
            "bash", "-c",
            'mkdir -p "$1"; find "$1" -maxdepth 3 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) | sort',
            "_", root.wallpaperDir
        ]
        listProc.running = true
        readCurrentProc.running = false
        readCurrentProc.running = true
    }

    function setWallpaper(path) {
        if (!path) return
        root.currentWallpaper = path
        root.isApplying = true

        const tType = String(ConfigService.get("awwwTransition", "grow") || "grow")
        const tDur = Number(ConfigService.get("awwwDuration", 1.2))
        const tFps = Math.round(Number(ConfigService.get("awwwFps", 60)))
        const doMatugen = Boolean(ConfigService.get("autoMatugen", true))
        const matugenScheme = String(ConfigService.get("matugenScheme", "scheme-tonal-spot") || "scheme-tonal-spot")

        const lines = [
            'export PATH="$HOME/.local/bin:$PATH:/usr/local/bin:/usr/bin"',
            'mkdir -p "$HOME/.config/hypr"',
            'printf "%s\\n" "$1" > "$HOME/.config/hypr/current-wallpaper"',
            'pgrep -x awww-daemon >/dev/null || (awww-daemon >/dev/null 2>&1 & sleep 0.2)',
            'awww img "$1" -t "' + tType + '" --transition-duration ' + tDur + ' --transition-fps ' + tFps + ' --transition-bezier .54,0,.34,.99'
        ]
        if (doMatugen) {
            lines.push('matugen image "$1" -t "' + matugenScheme + '" --source-color-index 0')
            lines.push('hyprctl reload 2>/dev/null || true')
        }
        const script = lines.join("\n")
        applyProc.running = false
        applyProc.command = ["bash", "-c", script, "_", path]
        applyProc.running = true
    }

    function randomWallpaper() {
        if (!wallpapers || wallpapers.length === 0) return
        const idx = Math.floor(Math.random() * wallpapers.length)
        if (wallpapers[idx] && wallpapers[idx].path) {
            setWallpaper(wallpapers[idx].path)
        }
    }

    Component.onCompleted: {
        initDaemonProc.running = true
        refresh()
    }
}
