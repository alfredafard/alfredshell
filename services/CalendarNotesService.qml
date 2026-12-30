pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string filePath: Quickshell.env("HOME") + "/.config/quickshell/services/data/calendar_notes.json"
    property var notesMap: ({})
    property int revision: 0

    SystemClock {
        id: dayClock
        precision: SystemClock.Minutes
    }

    readonly property string todayStr: Qt.formatDate(dayClock.date, "yyyy-MM-dd")
    property var todayNotes: []

    onTodayStrChanged: refreshTodayNotes()

    function refreshTodayNotes() {
        var d = root.todayStr
        var list = (root.notesMap && Array.isArray(root.notesMap[d])) ? root.notesMap[d] : []
        root.todayNotes = list.slice()
    }

    onNotesMapChanged: {
        root.refreshTodayNotes()
    }

    function notesForDate(dateStr) {
        var _rev = root.revision
        if (!root.notesMap || typeof root.notesMap !== "object") return []
        var list = root.notesMap[dateStr]
        return (list && Array.isArray(list)) ? list.slice() : []
    }

    function hasNotes(dateStr) {
        var _rev = root.revision
        return notesForDate(dateStr).length > 0
    }

    FileView {
        id: notesFile
        path: root.filePath
        blockLoading: false
        onLoaded: {
            try {
                var parsed = JSON.parse((text() || "").trim())
                if (parsed && typeof parsed === "object") {
                    root.notesMap = parsed
                    root.revision++
                    root.refreshTodayNotes()
                }
            } catch (e) {
                root.notesMap = {}
                root.refreshTodayNotes()
            }
        }
    }

    function saveNotesToFile() {
        notesFile.setText(JSON.stringify(root.notesMap, null, 2))
        root.revision++
        root.refreshTodayNotes()
    }

    function addNote(dateStr, text) {
        if (!text || text.trim() === "") return
        var d = dateStr || root.todayStr
        var current = notesForDate(d).slice()
        current.push(text.trim())
        var copy = Object.assign({}, root.notesMap)
        copy[d] = current
        root.notesMap = copy
        root.revision++
        root.refreshTodayNotes()
        saveNotesToFile()
    }

    function removeNote(dateStr, index) {
        var d = dateStr || root.todayStr
        var current = notesForDate(d).slice()
        if (index >= 0 && index < current.length) {
            current.splice(index, 1)
            var copy = Object.assign({}, root.notesMap)
            if (current.length === 0) {
                delete copy[d]
            } else {
                copy[d] = current
            }
            root.notesMap = copy
            root.revision++
            root.refreshTodayNotes()
            saveNotesToFile()
        }
    }
}
