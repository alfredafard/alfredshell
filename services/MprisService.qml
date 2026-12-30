pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Singleton {
    id: root

    readonly property var players: Mpris.players.values
    property string selectedPlayerId: ""

    // Automatically stick to whichever player is currently playing
    Instantiator {
        model: root.players
        delegate: Connections {
            target: modelData
            function onIsPlayingChanged() {
                if (modelData && modelData.isPlaying) {
                    root.selectedPlayerId = modelData.identity || ""
                }
            }
        }
    }

    readonly property var activePlayer: {
        if (!players || players.length === 0) return null

        // 1. Explicit / sticky player identity
        if (selectedPlayerId !== "") {
            for (let i = 0; i < players.length; i++) {
                if ((players[i].identity || "") === selectedPlayerId) {
                    return players[i]
                }
            }
        }

        // 2. Currently playing player
        for (let j = 0; j < players.length; j++) {
            if (players[j].isPlaying) return players[j]
        }

        // 3. Any player with media metadata (title)
        for (let m = 0; m < players.length; m++) {
            if (players[m].trackTitle && players[m].trackTitle !== "") {
                return players[m]
            }
        }

        // 4. Default fallback
        return players[0]
    }

    readonly property bool hasMedia: activePlayer !== null
    readonly property bool isPlaying: activePlayer ? activePlayer.isPlaying : false
    readonly property string identity: activePlayer ? (activePlayer.identity || "Media Player") : ""
    readonly property string title: activePlayer ? (activePlayer.trackTitle || "No title") : "Not Playing"
    readonly property string artist: activePlayer ? (activePlayer.trackArtist || "Unknown Artist") : "No media detected"
    readonly property string album: activePlayer ? (activePlayer.trackAlbum || "") : ""

    function normalizeUrl(url) {
        if (!url || typeof url !== "string") return ""
        const trimmed = url.trim()
        if (trimmed === "") return ""
        if (trimmed.startsWith("/")) return "file://" + trimmed
        return trimmed
    }

    readonly property string rawArtUrl: normalizeUrl(activePlayer ? (activePlayer.trackArtUrl || "") : "")
    property string fallbackArtUrl: ""
    property string fallbackArtSignature: ""
    property var songArtMap: ({})

    readonly property string trackSignature: (identity || "") + "::" + (title || "") + "::" + (artist || "")

    // Sticky artUrl: bound strictly to the active player and track, never leaks between different songs or players
    readonly property string artUrl: {
        if (!activePlayer || title === "Not Playing" || title === "") return ""
        if (rawArtUrl !== "") return rawArtUrl
        if (fallbackArtUrl !== "" && fallbackArtSignature === trackSignature) return fallbackArtUrl
        if (trackSignature !== "" && songArtMap[trackSignature]) {
            return songArtMap[trackSignature]
        }
        return ""
    }

    onRawArtUrlChanged: {
        if (rawArtUrl !== "" && trackSignature !== "") {
            let map = Object.assign({}, songArtMap)
            map[trackSignature] = rawArtUrl
            songArtMap = map
            fallbackArtUrl = ""
            fallbackArtSignature = ""
        } else {
            checkFallbackArt()
        }
    }

    onFallbackArtUrlChanged: {
        if (fallbackArtUrl !== "" && trackSignature !== "") {
            let map = Object.assign({}, songArtMap)
            map[trackSignature] = fallbackArtUrl
            songArtMap = map
        }
    }

    onActivePlayerChanged: {
        fallbackArtUrl = ""
        fallbackArtSignature = ""
        checkFallbackArt()
    }

    onTitleChanged: {
        fallbackArtUrl = ""
        fallbackArtSignature = ""
        if (title !== "" && title !== "Not Playing" && title !== "No title") {
            if (rawArtUrl === "") {
                checkFallbackArt()
            }
        }
    }

    onArtistChanged: {
        fallbackArtUrl = ""
        fallbackArtSignature = ""
    }

    function invalidateArtUrl(badUrl) {
        if (!badUrl) return
        if (fallbackArtUrl === badUrl) {
            fallbackArtUrl = ""
            fallbackArtSignature = ""
        }
        let changed = false
        let nextMap = Object.assign({}, songArtMap)
        for (let k in nextMap) {
            if (nextMap[k] === badUrl) {
                delete nextMap[k]
                changed = true
            }
        }
        if (changed) {
            songArtMap = nextMap
        }
    }

    function checkFallbackArt() {
        fallbackArtUrl = ""
        fallbackArtSignature = ""
        if (!activePlayer) {
            return
        }
        if (rawArtUrl !== "") {
            return
        }
        artExtractorProcess.running = false
        artExtractorProcess.command = [
            Quickshell.env("HOME") + "/.config/quickshell/services/scripts/extract_art.py",
            activePlayer.identity || ""
        ]
        artExtractorProcess.running = true
    }

    Process {
        id: artExtractorProcess
        running: false
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: (line) => {
                const trimmed = line.trim()
                if (trimmed !== "") {
                    root.fallbackArtUrl = root.normalizeUrl(trimmed)
                    root.fallbackArtSignature = root.trackSignature
                }
            }
        }
    }

    readonly property real position: {
        const p = activePlayer ? Number(activePlayer.position) : 0
        return Number.isFinite(p) ? p : 0
    }
    readonly property real length: {
        const l = activePlayer ? Number(activePlayer.length) : 0
        return Number.isFinite(l) ? l : 0
    }
    readonly property real progress: length > 0 ? Math.max(0, Math.min(1, position / length)) : 0
    readonly property string positionStr: formatTime(position)
    readonly property string durationStr: formatTime(length)

    Timer {
        id: positionTrackerTimer
        interval: 500
        repeat: true
        running: root.isPlaying
        onTriggered: {
            if (root.activePlayer && root.activePlayer.positionChanged) {
                root.activePlayer.positionChanged()
            }
        }
    }

    readonly property bool canPlay: activePlayer ? activePlayer.canPlay : false
    readonly property bool canPause: activePlayer ? activePlayer.canPause : false
    readonly property bool canGoNext: activePlayer ? activePlayer.canGoNext : false
    readonly property bool canGoPrevious: activePlayer ? activePlayer.canGoPrevious : false
    readonly property bool canSeek: activePlayer ? activePlayer.canSeek : false

    function playPause() {
        if (!activePlayer) return
        activePlayer.togglePlaying()
    }

    function next() {
        if (!activePlayer || !activePlayer.canGoNext) return
        activePlayer.next()
    }

    function previous() {
        if (!activePlayer || !activePlayer.canGoPrevious) return
        activePlayer.previous()
    }

    function seekToProgress(ratio) {
        if (!activePlayer || !activePlayer.canSeek || length <= 0) return
        const targetPos = Math.max(0, Math.min(1, ratio)) * length
        activePlayer.seek(targetPos - position)
    }

    function selectPlayer(idx) {
        if (idx >= 0 && idx < players.length) {
            selectedPlayerId = players[idx].identity || ""
            checkFallbackArt()
        }
    }

    function formatTime(seconds) {
        if (isNaN(seconds) || seconds <= 0) return "0:00"
        const total = Math.floor(seconds)
        const mins = Math.floor(total / 60)
        const secs = total % 60
        return `${mins}:${secs < 10 ? "0" : ""}${secs}`
    }
}
