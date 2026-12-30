pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Io
import "../functions"
import "."

Singleton {
    id: root

    readonly property var audioSink: Pipewire.defaultAudioSink || (sinks.length > 0 ? sinks[0].node : null)
    readonly property var audioSource: {
        var defSrc = Pipewire.defaultAudioSource
        if (defSrc && !(defSrc.name && unavailableSourceNames[defSrc.name])) return defSrc
        return sources.length > 0 ? sources[0].node : null
    }
    readonly property bool hasMic: sources.length > 0 && audioSource !== null

    readonly property real rawVolume: audioSink && audioSink.audio ? audioSink.audio.volume : 0
    readonly property int volumePercent: Math.round(rawVolume * 100)
    readonly property bool muted: audioSink && audioSink.audio ? audioSink.audio.muted : false

    readonly property real rawInputVolume: audioSource && audioSource.audio ? audioSource.audio.volume : 0
    readonly property int inputVolumePercent: Math.round(rawInputVolume * 100)
    readonly property bool inputMuted: audioSource && audioSource.audio ? audioSource.audio.muted : false

    readonly property string sinkName: audioSink ? (audioSink.description || audioSink.name || "Default Speaker") : "Speaker"
    readonly property string sourceName: audioSource ? (audioSource.description || audioSource.name || "Default Mic") : "Microphone"

    property var nodes: []
    property var sinks: []
    property var sources: []
    property var unavailableSourceNames: ({})
    property var appStreams: []
    property ListModel appStreamsModel: ListModel {}

    function deviceListsEqual(a, b) {
        if (!a || !b || a.length !== b.length) return false
        for (var i = 0; i < a.length; i++) {
            if (a[i].id !== b[i].id || a[i].name !== b[i].name) return false
        }
        return true
    }

    function syncAppStreamsModel(list) {
        root.appStreams = list
        var targetNames = {}
        for (var i = 0; i < list.length; i++) {
            targetNames[list[i].name] = true
        }
        // Remove disappeared apps
        for (var j = appStreamsModel.count - 1; j >= 0; j--) {
            if (!targetNames[appStreamsModel.get(j).name]) {
                appStreamsModel.remove(j)
            }
        }
        // Update existing or append new apps in order
        for (var k = 0; k < list.length; k++) {
            var item = list[k]
            var foundIdx = -1
            for (var m = 0; m < appStreamsModel.count; m++) {
                if (appStreamsModel.get(m).name === item.name) {
                    foundIdx = m
                    break
                }
            }
            if (foundIdx >= 0) {
                var row = appStreamsModel.get(foundIdx)
                if (row.streamId !== item.id) appStreamsModel.setProperty(foundIdx, "streamId", item.id)
                if (row.streamIdsCsv !== item.streamIdsCsv) appStreamsModel.setProperty(foundIdx, "streamIdsCsv", item.streamIdsCsv)
                if (row.mediaTitle !== item.mediaTitle) appStreamsModel.setProperty(foundIdx, "mediaTitle", item.mediaTitle)
                if (row.iconName !== item.iconName) appStreamsModel.setProperty(foundIdx, "iconName", item.iconName)
                if (row.volumePercent !== item.volumePercent) appStreamsModel.setProperty(foundIdx, "volumePercent", item.volumePercent)
                if (row.muted !== item.muted) appStreamsModel.setProperty(foundIdx, "muted", item.muted)
            } else {
                appStreamsModel.append({
                    streamId: item.id,
                    streamIdsCsv: item.streamIdsCsv,
                    name: item.name,
                    mediaTitle: item.mediaTitle,
                    iconName: item.iconName,
                    volumePercent: item.volumePercent,
                    muted: item.muted
                })
            }
        }
    }

    PwObjectTracker {
        objects: [root.audioSink, root.audioSource]
    }

    PwObjectTracker {
        id: tracker
        objects: Pipewire.nodes ? Pipewire.nodes.values : []
    }

    Timer {
        id: updateDebounceTimer
        interval: 150
        repeat: false
        onTriggered: root.doUpdateNodes()
    }

    function updateNodes() {
        updateDebounceTimer.restart()
    }

    function doUpdateNodes() {
        if (!Pipewire.nodes) return
        var vals = Pipewire.nodes.values || []
        tracker.objects = vals
        nodes = vals

        var sList = []
        var srcList = []
        for (var i = 0; i < vals.length; i++) {
            var n = vals[i]
            if (n.isSink && !n.isStream) {
                var sProps = n.properties || {}
                var sClass = sProps["media.class"] || ""
                var sNodeName = (n.name || "").toLowerCase()
                if ((sClass.startsWith("Audio/Sink") || (sClass === "" && n.audio))
                        && !sNodeName.includes("dummy") && !sNodeName.includes("freewheel") && !sNodeName.includes("midi")) {
                    var sName = n.description || n.name || sProps["node.description"] || `Output ${n.id}`
                    sList.push({
                        node: n,
                        id: n.id,
                        name: sName,
                        isDefault: Boolean(audioSink && audioSink.id === n.id)
                    })
                }
            }
            if (!n.isSink && !n.isStream) {
                var srcProps = n.properties || {}
                var srcClass = srcProps["media.class"] || ""
                var srcNodeName = (n.name || "").toLowerCase()
                var isMon = srcProps["device.class"] === "monitor" || srcNodeName.includes("monitor")
                var isVirtualNonAudio = srcClass.startsWith("Midi") || srcNodeName.includes("dummy") || srcNodeName.includes("freewheel") || srcNodeName.includes("midi")
                var isUnplugged = Boolean(n.name && root.unavailableSourceNames[n.name])
                if (!isMon && !isVirtualNonAudio && !isUnplugged && (srcClass.startsWith("Audio/Source") || Boolean(n.audio))) {
                    var srcName = n.description || n.name || srcProps["node.description"] || `Input ${n.id}`
                    srcList.push({
                        node: n,
                        id: n.id,
                        name: srcName,
                        isDefault: Boolean(audioSource && audioSource.id === n.id)
                    })
                }
            }
        }
        if (!deviceListsEqual(sinks, sList)) {
            sinks = sList
        }
        if (!deviceListsEqual(sources, srcList)) {
            sources = srcList
        }
        if (Barmenu.isOpen && Barmenu.currentTab === "control") {
            root.refreshAppStreams()
        }
    }

    Process {
        id: pactlStreamsProc
        command: ["pactl", "-f", "json", "list", "sink-inputs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var raw = (this.text || "").trim()
                    if (!raw || raw === "" || raw === "[]") {
                        root.syncAppStreamsModel([])
                        return
                    }
                    var data = JSON.parse(raw)
                    var list = []
                    var byApp = {}
                    for (var i = 0; i < data.length; i++) {
                        var it = data[i]
                        var props = it.properties || {}
                        var appName = props["application.name"] || props["media.name"] || `App ${it.index}`
                        if (appName === "cava" || appName.toLowerCase().includes("peak") || appName.toLowerCase().includes("quickshell")) continue

                        var icon = props["application.icon_name"] || props["application.icon-name"] || props["application.process.binary"] || ""
                        var volObj = it.volume || {}
                        var chs = Object.values(volObj)
                        var volPct = 100
                        if (chs.length > 0 && chs[0].value_percent !== undefined) {
                            var parsed = parseInt(chs[0].value_percent)
                            volPct = isNaN(parsed) ? 100 : parsed
                        }
                        var isMuted = Boolean(it.mute)
                        var media = props["media.name"] || ""
                        var key = appName.toLowerCase()

                        if (byApp[key] === undefined) {
                            var entry = {
                                id: it.index,
                                streamIds: [it.index],
                                streamIdsCsv: String(it.index),
                                name: appName,
                                mediaTitle: media,
                                iconName: icon,
                                volumePercent: volPct,
                                muted: isMuted
                            }
                            byApp[key] = entry
                            list.push(entry)
                        } else {
                            var existing = byApp[key]
                            existing.streamIds.push(it.index)
                            existing.streamIdsCsv = existing.streamIds.join(",")
                            if (!existing.iconName && icon) existing.iconName = icon
                            // Collapse generic "audio stream #1/#2" subtitles when merged
                            if (existing.mediaTitle && existing.mediaTitle.toLowerCase().startsWith("audio stream")) {
                                existing.mediaTitle = ""
                            }
                            existing.muted = existing.muted && isMuted
                        }
                    }
                    root.syncAppStreamsModel(list)
                } catch (e) {
                    root.syncAppStreamsModel([])
                }
            }
        }
    }

    Timer {
        id: appStreamTimer
        interval: 1500
        repeat: true
        running: Barmenu.isOpen && Barmenu.currentTab === "control"
        onTriggered: root.refreshAppStreams()
    }

    Connections {
        target: Barmenu
        function onIsOpenChanged() {
            if (Barmenu.isOpen && Barmenu.currentTab === "control") {
                root.refreshAppStreams()
                root.refreshSourcePorts()
            }
        }
        function onCurrentTabChanged() {
            if (Barmenu.isOpen && Barmenu.currentTab === "control") {
                root.refreshAppStreams()
                root.refreshSourcePorts()
            }
        }
    }

    Process {
        id: pactlSourcePortsProc
        command: ["pactl", "-f", "json", "list", "sources"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var raw = (this.text || "").trim()
                    if (!raw || raw === "" || raw === "[]") return
                    var data = JSON.parse(raw)
                    var unavail = {}
                    for (var i = 0; i < data.length; i++) {
                        var s = data[i]
                        var ports = s.ports || []
                        if (ports.length > 0) {
                            var anyAvailable = false
                            for (var j = 0; j < ports.length; j++) {
                                if (ports[j].availability !== "not available") {
                                    anyAvailable = true
                                    break
                                }
                            }
                            if (!anyAvailable && s.name) {
                                unavail[s.name] = true
                            }
                        }
                    }
                    var prevKeys = Object.keys(root.unavailableSourceNames).sort().join("|")
                    var nextKeys = Object.keys(unavail).sort().join("|")
                    if (prevKeys !== nextKeys) {
                        root.unavailableSourceNames = unavail
                        root.doUpdateNodes()
                    }
                } catch (e) {}
            }
        }
    }

    function refreshAppStreams() {
        if (!pactlStreamsProc.running) {
            pactlStreamsProc.running = true
        }
    }

    function refreshSourcePorts() {
        if (!pactlSourcePortsProc.running) {
            pactlSourcePortsProc.running = true
        }
    }

    Connections {
        target: Pipewire.nodes
        function onValuesChanged() {
            root.updateNodes()
        }
    }

    Connections {
        target: Pipewire
        function onDefaultAudioSinkChanged() {
            root.updateNodes()
        }
        function onDefaultAudioSourceChanged() {
            root.updateNodes()
        }
    }

    Component.onCompleted: {
        root.updateNodes()
    }

    Process {
        id: wpctlProc
    }

    function setVolume(percent) {
        if (!audioSink || !audioSink.audio) return
        const val = Math.max(0, Math.min(1.0, Math.max(0, percent) / 100))
        audioSink.audio.volume = val
        if (val <= 0.001) {
            audioSink.audio.muted = true
        } else if (audioSink.audio.muted) {
            audioSink.audio.muted = false
        }
    }

    function setInputVolume(percent) {
        if (!audioSource || !audioSource.audio) return
        const val = Math.max(0, Math.min(1.0, Math.max(0, percent) / 100))
        audioSource.audio.volume = val
        if (val <= 0.001) {
            audioSource.audio.muted = true
        } else if (audioSource.audio.muted) {
            audioSource.audio.muted = false
        }
    }

    function toggleMute() {
        if (!audioSink || !audioSink.audio) return
        audioSink.audio.muted = !audioSink.audio.muted
    }

    function toggleInputMute() {
        if (!audioSource || !audioSource.audio) return
        audioSource.audio.muted = !audioSource.audio.muted
    }

    function increaseVolume(step) {
        const delta = (step !== undefined) ? step : 5
        setVolume(volumePercent + delta)
    }

    function decreaseVolume(step) {
        const delta = (step !== undefined) ? step : 5
        setVolume(volumePercent - delta)
    }

    function setDefaultSink(item) {
        if (!item) return
        if (item.node) {
            Pipewire.preferredDefaultAudioSink = item.node
        }
        wpctlProc.running = false
        wpctlProc.command = ["wpctl", "set-default", String(item.id)]
        wpctlProc.running = true
        Qt.callLater(root.updateNodes)
    }

    function setDefaultSource(item) {
        if (!item) return
        if (item.node) {
            Pipewire.preferredDefaultAudioSource = item.node
        }
        wpctlProc.running = false
        wpctlProc.command = ["wpctl", "set-default", String(item.id)]
        wpctlProc.running = true
        Qt.callLater(root.updateNodes)
    }

    Process {
        id: appVolProc
    }

    Process {
        id: appMuteProc
    }

    property var _pendingAppVol: null

    Timer {
        id: appVolDebounce
        interval: 40
        repeat: false
        onTriggered: {
            if (!root._pendingAppVol) return
            var req = root._pendingAppVol
            root._pendingAppVol = null
            appVolProc.running = false
            appVolProc.command = ["sh", "-c", 'v="$1"; shift; for sid in "$@"; do pactl set-sink-input-volume "$sid" "$v"; done', "_", req.pct + "%"].concat(req.targetIds)
            appVolProc.running = true
        }
    }

    function setAppVolume(id, percent) {
        var pct = Math.max(0, Math.min(100, Math.round(percent)))
        var targetIds = [String(id)]
        var copy = root.appStreams.slice()
        for (var i = 0; i < copy.length; i++) {
            if (copy[i].id === id) {
                copy[i].volumePercent = pct
                if (pct <= 0) copy[i].muted = true
                else if (copy[i].muted) copy[i].muted = false
                if (copy[i].streamIdsCsv) targetIds = copy[i].streamIdsCsv.split(",")
                break
            }
        }
        root.appStreams = copy
        for (var j = 0; j < appStreamsModel.count; j++) {
            var row = appStreamsModel.get(j)
            if (row.streamId === id) {
                if (row.streamIdsCsv) targetIds = row.streamIdsCsv.split(",")
                appStreamsModel.setProperty(j, "volumePercent", pct)
                if (pct <= 0) appStreamsModel.setProperty(j, "muted", true)
                else if (row.muted) appStreamsModel.setProperty(j, "muted", false)
                break
            }
        }

        root._pendingAppVol = { pct: pct, targetIds: targetIds }
        appVolDebounce.restart()
    }

    function toggleAppMute(id) {
        var targetIds = [String(id)]
        var newMuted = false
        var copy = root.appStreams.slice()
        for (var i = 0; i < copy.length; i++) {
            if (copy[i].id === id) {
                copy[i].muted = !copy[i].muted
                newMuted = copy[i].muted
                if (copy[i].streamIdsCsv) targetIds = copy[i].streamIdsCsv.split(",")
                break
            }
        }
        root.appStreams = copy
        for (var j = 0; j < appStreamsModel.count; j++) {
            var row = appStreamsModel.get(j)
            if (row.streamId === id) {
                newMuted = !row.muted
                if (row.streamIdsCsv) targetIds = row.streamIdsCsv.split(",")
                appStreamsModel.setProperty(j, "muted", newMuted)
                break
            }
        }

        appMuteProc.running = false
        appMuteProc.command = ["sh", "-c", 'm="$1"; shift; for sid in "$@"; do pactl set-sink-input-mute "$sid" "$m"; done', "_", newMuted ? "1" : "0"].concat(targetIds)
        appMuteProc.running = true
    }
}
