pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var allEmojis: []

    readonly property string jsonPath: Quickshell.env("HOME") + "/.config/quickshell/services/data/emojis.json"

    Process {
        id: copyProc
    }

    FileView {
        id: emojiFile
        path: root.jsonPath
        blockLoading: false
        onLoaded: {
            try {
                root.allEmojis = JSON.parse(text() || "[]")
            } catch (e) {
                root.allEmojis = []
            }
        }
    }

    function search(query) {
        const q = (query || "").trim().toLowerCase()
        if (q === "") return root.allEmojis
        return root.allEmojis.filter(item => {
            return item.e.includes(q) ||
                item.n.toLowerCase().includes(q) ||
                item.k.toLowerCase().includes(q)
        })
    }

    function copyEmoji(emoji) {
        if (!emoji) return
        const script = `printf "%s" "$1" | wl-copy; printf "%s" "$1" | wl-copy --primary; (sleep 0.15 && wtype -- "$1" 2>/dev/null &)`
        copyProc.running = false
        copyProc.command = ["bash", "-c", script, "_", emoji]
        copyProc.running = true
    }

    function typeEmoji(emoji) {
        copyEmoji(emoji)
    }
}
