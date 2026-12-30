pragma ComponentBehavior: Bound
// qmllint disable missing-property
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Io
import "../../"
import "../../functions"
import "../../services"

Scope {
    id: launcherScope

    property bool launcherOpen: false
    property bool popupVisible: false
    property bool isLaunching: false
    property bool animatingOut: false
    property bool programmaticTextChange: false

    property string currentMode: "apps"

    readonly property int offscreen: 520

    readonly property int itemH: 56
    readonly property int itemGap: 3
    readonly property int maxVisibleItems: 6
    readonly property int chromeHeight: 82

    readonly property int naturalListHeight: {
        const isSearching = searchField.text.trim() !== ""
        const count = appListView ? appListView.count : (launcherScope.allApps.length || 0)
        const n = isSearching ? count : Math.max(count, maxVisibleItems)
        if (n <= 0) return 96
        const visible = Math.min(n, maxVisibleItems)
        return visible * itemH + (visible - 1) * itemGap
    }
    readonly property int naturalCardHeight: naturalListHeight + chromeHeight

    readonly property int clipboardNaturalHeight: {
        if (currentMode !== "clipboard") return 180
        const items = ClipboardService.items || []
        const q = searchField.text.trim().toLowerCase()
        const filtered = q === "" ? items : items.filter(it => (it.text || "").toLowerCase().includes(q))
        const n = filtered.length
        if (n <= 0) return 180
        const visibleCount = Math.min(n, 5)
        let total = 0
        for (let i = 0; i < visibleCount; i++) {
            total += filtered[i].isImage ? 90 : 46
            if (i > 0) total += 6
        }
        return total + chromeHeight + 36
    }

    readonly property int emojiNaturalHeight: {
        if (currentMode !== "emojis") return 180
        const items = EmojiService.search(searchField.text.trim())
        const n = items.length
        if (n <= 0) return 180
        const cols = 11
        const rows = Math.min(Math.ceil(n / cols), 6)
        const cellH = 46
        return rows * cellH + chromeHeight
    }

    readonly property int targetCardWidth: currentMode === "wallpapers" ? 1150 : Number(ConfigService.get("launcherCardWidth", 560))
    readonly property int targetCardHeight: {
        if (currentMode === "wallpapers") return 300
        if (currentMode === "clipboard") return Math.min(clipboardNaturalHeight, 460)
        if (currentMode === "emojis") return Math.min(emojiNaturalHeight, 420)
        if (currentMode === "help") return 420
        return naturalCardHeight
    }

    readonly property var googleItem: {
        const query = searchField.text.trim().replace(/^@+/, "").trim()
        return [{
            name: query === "" ? "Google Search" : `Search Google for "${query}"`,
            comment: query === "" ? "Type your query and press Enter to search in browser" : `Press Enter to search Google for "${query}" in browser`,
            fontIcon: "\ue8b6",
            execute: function() {
                const url = query !== "" ? "https://www.google.com/search?q=" + encodeURIComponent(query) : "https://www.google.com"
                Qt.openUrlExternally(url)
                launcherScope.launcherOpen = false
            }
        }]
    }

    Spring {
        id: ySpring
        open: launcherScope.launcherOpen
        onSettled: {
            if (!launcherScope.launcherOpen) {
                launcherScope.animatingOut = false
                launcherScope.popupVisible = false
                launcherScope.currentMode = "apps"
                launcherScope.programmaticTextChange = true
                searchField.text = ""
                launcherScope.programmaticTextChange = false
                launcherScope.selectedIndex = 0
            }
        }
    }

    property var fileResults: []

    Timer {
        id: balooDebounce
        interval: 60
        repeat: false
        onTriggered: {
            launcherScope.triggerFileSearch()
        }
    }

    Process {
        id: balooProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n")
                const results = []
                for (let i = 0; i < lines.length; i++) {
                    const path = lines[i].trim()
                    if (path === "" || path.startsWith("Elapsed:")) continue
                    const fileName = path.substring(path.lastIndexOf("/") + 1)
                    results.push({
                        name: fileName,
                        comment: path,
                        path: path,
                        fontIcon: launcherScope.getFileFontIcon(fileName),
                        execute: function() {
                            launcherScope.openPathExternally(path)
                        }
                    })
                }
                launcherScope.fileResults = results
            }
        }
    }

    Process {
        id: openPathProc
    }

    function closeImmediately() {
        launcherOpen = false
        animatingOut = false
        popupVisible = false
        currentMode = "apps"
        programmaticTextChange = true
        searchField.text = ""
        programmaticTextChange = false
        selectedIndex = 0
        ySpring.park(launcherScope.offscreen)
    }

    function openPathExternally(path) {
        if (!path) return
        launcherScope.launcherOpen = false
        openPathProc.running = false
        const script = [
            'p="$1"',
            'if [ -d "$p" ]; then',
            '    dolphin "$p" 2>/dev/null || xdg-open "$p" 2>/dev/null',
            'else',
            '    xdg-open "$p" 2>/dev/null || dolphin --select "$p" 2>/dev/null',
            'fi'
        ].join("\n")
        openPathProc.command = ["bash", "-c", script, "_", path]
        openPathProc.running = true
    }

    function triggerFileSearch() {
        const raw = searchField.text.trim()
        if (raw.startsWith("!") || raw.startsWith("f ") || raw.startsWith("~") || raw.startsWith("/")) {
            const query = raw.replace(/^!+|^f\s+|^[@~/]+/, "").trim()
            if (query === "") {
                launcherScope.fileResults = []
            } else {
                balooProc.running = false
                const script = [
                    'query="$1"',
                    'res=$(baloosearch6 -l 10 "$query" 2>/dev/null | grep -v "^Elapsed:" | grep -v "^$" || true)',
                    'if [ -z "$res" ]; then',
                    '    res=$(find "$HOME" -maxdepth 4 -iname "*$query*" 2>/dev/null | head -n 10)',
                    'fi',
                    'printf "%s\\n" "$res"'
                ].join("\n")
                balooProc.command = ["bash", "-c", script, "_", query]
                balooProc.running = true
            }
        } else {
            launcherScope.fileResults = []
        }
    }

    function getFileFontIcon(name) {
        if (!name || !name.includes(".")) return "\ue2c7"
        const ext = name.split(".").pop().toLowerCase()
        switch (ext) {
            case "png": case "jpg": case "jpeg": case "webp": case "svg": case "gif":
                return "\ue3f4"
            case "mp3": case "flac": case "wav": case "ogg": case "m4a":
                return "\ue050"
            case "mp4": case "mkv": case "avi": case "webm":
                return "\ue04b"
            case "zip": case "tar": case "gz": case "xz": case "7z": case "rar":
                return "\ue2c8"
            case "pdf": case "doc": case "docx": case "odt":
                return "\ue24d"
            case "sh": case "bash": case "py": case "rs": case "c": case "cpp": case "js": case "ts": case "qml": case "json": case "html": case "css":
                return "\ue86f"
            default:
                return "\ue24d"
        }
    }

    function getFileIcon(name) {
        if (!name.includes(".")) return "folder"
        const ext = name.split(".").pop().toLowerCase()
        switch (ext) {
            case "pdf": return "application-pdf"
            case "png": case "jpg": case "jpeg": case "webp": case "svg": return "image-x-generic"
            case "mp3": case "flac": case "wav": case "ogg": case "m4a": return "audio-x-generic"
            case "mp4": case "mkv": case "avi": case "webm": return "video-x-generic"
            case "zip": case "tar": case "gz": case "xz": case "7z": return "package-x-generic"
            case "txt": case "md": return "text-plain"
            case "sh": case "bash": return "application-x-shellscript"
            case "qml": case "js": case "py": case "rs": case "c": case "cpp": return "text-x-script"
            default: return "text-x-generic"
        }
    }

    function openInMode(modeName) {
        currentMode = modeName
        programmaticTextChange = true
        searchField.text = ""
        programmaticTextChange = false
        selectedIndex = 0
        if (modeName === "apps") {
            if (launcherScope.allApps.length === 0 || appScanDebounce.running) {
                appScanDebounce.stop()
                launcherScope.refreshApps()
            }
        }
        if (modeName === "clipboard") ClipboardService.refresh()
        if (modeName === "wallpapers") WallpaperService.refresh()
        if (!launcherOpen) {
            animatingOut = false
            popupVisible = true
            ySpring.snap(launcherScope.offscreen)
            launcherOpen = true
            ySpring.target = 0
        }
        Qt.callLater(function() {
            searchField.forceActiveFocus()
        })
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void {
            if (launcherScope.launcherOpen) {
                launcherScope.launcherOpen = false
            } else {
                launcherScope.openInMode("apps")
            }
        }
        function open(): void { launcherScope.openInMode("apps") }
        function openWallpapers(): void { launcherScope.openInMode("wallpapers") }
        function openClipboard(): void { launcherScope.openInMode("clipboard") }
        function openEmojis(): void { launcherScope.openInMode("emojis") }
        function openHelp(): void { launcherScope.openInMode("help") }
        function openMode(mode: string): void { launcherScope.openInMode(mode) }
        function close(): void { launcherScope.launcherOpen = false }
    }

    onLauncherOpenChanged: {
        if (launcherOpen) {
            if (launcherScope.allApps.length === 0 || appScanDebounce.running) {
                appScanDebounce.stop()
                launcherScope.refreshApps()
            }
            animatingOut = false
            if (!popupVisible) {
                popupVisible = true
                ySpring.snap(launcherScope.offscreen)
            }
            launcherScope.selectedIndex = 0
            appListView.currentIndex = 0
            appListView.positionViewAtBeginning()

            Qt.callLater(function() {
                searchField.forceActiveFocus()
            })

            ySpring.target = 0
        } else {
            animatingOut = true
            ySpring.target = launcherScope.offscreen
            searchField.focus = false
        }
    }

    property var allApps: []

    function refreshApps() {
        const list = [...DesktopEntries.applications.values]
        list.sort((a, b) => {
            const na = (a.name || "").toLowerCase()
            const nb = (b.name || "").toLowerCase()
            return na.localeCompare(nb)
        })
        allApps = list
    }

    Timer {
        id: appScanDebounce
        interval: 60
        repeat: false
        onTriggered: launcherScope.refreshApps()
    }

    Component.onCompleted: {
        if (DesktopEntries.applications.values.length > 0) {
            launcherScope.refreshApps()
        }
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() {
            appScanDebounce.restart()
        }
        function onRowsInserted() {
            appScanDebounce.restart()
        }
        function onModelReset() {
            appScanDebounce.restart()
        }
    }

    Process {
        id: calcCopyProc
    }

    function evalCalcExpression(expr) {
        const cleaned = (expr || "").trim().replace(/\^/g, "**")
        if (!cleaned) return null
        // Allow only safe arithmetic characters
        if (!/^[0-9+\-*/%().,\s]+$/.test(cleaned)) return null
        try {
            const val = Function('"use strict"; return (' + cleaned + ')')()
            if (typeof val === "number" && isFinite(val)) {
                return Number.isInteger(val) ? String(val) : String(Math.round(val * 1e8) / 1e8)
            }
        } catch (e) {}
        return null
    }

    ScriptModel {
        id: filteredModel
        values: {
            const raw = searchField.text.trim()
            if (raw.startsWith("=") && Boolean(ConfigService.get("launcherEnableCalc", true))) {
                const expr = raw.slice(1).trim()
                const result = launcherScope.evalCalcExpression(expr)
                return [{
                    name: result !== null ? ("= " + result) : (expr === "" ? "Calculator" : "Invalid expression"),
                    comment: result !== null ? ("Press Enter to copy " + result + " to clipboard") : "Type an expression like = (12 + 8) * 3",
                    fontIcon: "\uea5f",
                    execute: function() {
                        if (result !== null) {
                            calcCopyProc.running = false
                            calcCopyProc.command = ["wl-copy", result]
                            calcCopyProc.running = true
                        }
                    }
                }]
            }
            if (raw.startsWith("@") && Boolean(ConfigService.get("launcherEnableWeb", true))) {
                return launcherScope.googleItem
            }
            if ((raw.startsWith("!") || raw.startsWith("f ") || raw.startsWith("~") || raw.startsWith("/")) && Boolean(ConfigService.get("launcherEnableFiles", true))) {
                const query = raw.replace(/^!+|^f\s+|^[@~/]+/, "").trim()
                const primaryItem = {
                    name: "File Search",
                    comment: "Type a filename or path to search home directory",
                    fontIcon: "\ue2c7",
                    execute: function() {
                        if (launcherScope.fileResults.length > 0 && launcherScope.fileResults[0].path) {
                            launcherScope.openPathExternally(launcherScope.fileResults[0].path)
                        } else if (query !== "") {
                            openPathProc.running = false
                            openPathProc.command = [
                                "bash", "-c",
                                'f="$(find "$HOME" -maxdepth 4 -iname "*$1*" 2>/dev/null | head -n 1)"; [ -n "$f" ] && xdg-open "$f" || xdg-open "$HOME"',
                                "_", query
                            ]
                            openPathProc.running = true
                            launcherScope.launcherOpen = false
                        } else {
                            launcherScope.openPathExternally(Quickshell.env("HOME"))
                        }
                    }
                }
                if (query === "") {
                    return [primaryItem]
                }
                return [primaryItem, ...launcherScope.fileResults]
            }

            const q = raw.toLowerCase()
            const all = launcherScope.allApps
            if (q === "") return all

            return all.filter(app => {
                const name = (app.name || "").toLowerCase()
                const comment = (app.comment || "").toLowerCase()
                return name.includes(q) || comment.includes(q)
            })
        }
        onValuesChanged: {
            launcherScope.selectedIndex = 0
            appListView.currentIndex = 0
            appListView.positionViewAtBeginning()
        }
    }

    property int selectedIndex: 0
    onSelectedIndexChanged: {
        appListView.currentIndex = selectedIndex
        appListView.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    function launchSelected() {
        const vals = filteredModel.values || []
        if (selectedIndex < 0 || selectedIndex >= vals.length) return
        const item = vals[selectedIndex]
        if (!item) return
        if (item.runInTerminal && item.command && item.command.length > 0) {
            const cmd = ["kitty", "-e", ...item.command]
            if (item.workingDirectory) {
                Quickshell.execDetached({
                    command: cmd,
                    workingDirectory: item.workingDirectory
                })
            } else {
                Quickshell.execDetached(cmd)
            }
        } else if (typeof item.execute === "function") {
            item.execute()
        } else {
            return
        }
        isLaunching = true
        launcherOpen = false
    }

    function handleSearchTextChanged(text) {
        if (programmaticTextChange) return
        const raw = text.trim()
        if (raw === "?") {
            currentMode = "help"
            if (helpViewLoader.item) helpViewLoader.item.currentIndex = 0
        } else if (raw === "?s") {
            closeImmediately()
            ScreenshotService.captureRegion()
        } else if (raw === "?a") {
            closeImmediately()
            ScreenshotService.captureFullscreen()
        } else if (raw === "?w" && Boolean(ConfigService.get("launcherEnableWallpapers", true))) {
            openInMode("wallpapers")
        } else if (raw === "?c" && Boolean(ConfigService.get("launcherEnableClipboard", true))) {
            openInMode("clipboard")
        } else if (raw === "?e" && Boolean(ConfigService.get("launcherEnableEmojis", true))) {
            openInMode("emojis")
        } else if (raw.startsWith("!") || raw.startsWith("@") || raw.startsWith("=")) {
            currentMode = "apps"
        } else if (currentMode === "help" && !raw.startsWith("?") && raw !== "w" && raw !== "c" && raw !== "e" && raw !== "s" && raw !== "a" && raw !== "!" && raw !== "@" && raw !== "app") {
            currentMode = "apps"
        }
    }

    PanelWindow {
        id: launcherWindow
        visible: launcherScope.popupVisible
        color: "transparent"

        anchors { bottom: true; left: true; right: true }
        implicitHeight: 520
        exclusiveZone: -1

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        WlrLayershell.namespace: "alfred_quickshell:launcher"

        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (launcherScope.launcherOpen)
                    launcherScope.launcherOpen = false
            }
        }

        Item {
            id: card
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: launcherScope.targetCardWidth
            height: launcherScope.targetCardHeight

            Behavior on width {
                enabled: launcherScope.launcherOpen && !launcherScope.animatingOut
                NumberAnimation {
                    duration: 250
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on height {
                enabled: launcherScope.launcherOpen && !launcherScope.animatingOut
                NumberAnimation {
                    duration: 250
                    easing.type: Easing.OutCubic
                }
            }

            transform: Translate { y: ySpring.value }

            Rectangle {
                id: backgroundCard
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.bottomMargin: -120
                radius: Theme.panelrounding
                bottomLeftRadius: 0
                bottomRightRadius: 0
                color: Theme.colPanelBg
                border.width: 0
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                // Content View Container
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    // 1. Desktop Applications View
                    ListView {
                        id: appListView
                        anchors.fill: parent
                        visible: launcherScope.currentMode === "apps"
                        clip: true
                        spacing: launcherScope.itemGap
                        model: filteredModel
                        currentIndex: launcherScope.selectedIndex

                        // Smooth search transitions (add, remove, displaced)
                        add: Transition {
                            NumberAnimation { properties: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                            NumberAnimation { properties: "scale"; from: 0.88; to: 1; duration: 200; easing.type: Easing.OutCubic }
                        }

                        remove: Transition {
                            NumberAnimation { properties: "opacity"; to: 0; duration: 140; easing.type: Easing.InCubic }
                            NumberAnimation { properties: "scale"; to: 0.88; duration: 140; easing.type: Easing.InCubic }
                        }

                        displaced: Transition {
                            NumberAnimation { properties: "y"; duration: 200; easing.type: Easing.OutCubic }
                        }

                        // Smooth sliding rectangle highlight
                        highlightFollowsCurrentItem: false
                        highlight: Rectangle {
                            width: appListView.width
                            height: launcherScope.itemH
                            radius: 12
                            color: Theme.colMain
                            z: 0

                            y: appListView.currentItem ? appListView.currentItem.y : 0
                            Behavior on y {
                                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                            }
                        }

                        delegate: Item {
                            id: delegateRoot
                            required property var modelData
                            required property int index

                            width: appListView.width
                            height: launcherScope.itemH
                            z: 1

                            readonly property bool isSelected: index === launcherScope.selectedIndex

                            Rectangle {
                                anchors.fill: parent
                                radius: 12
                                color: mouseArea.containsMouse && !delegateRoot.isSelected ? Qt.rgba(1, 1, 1, 0.05) : "transparent"
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }

                            MouseArea {
                                id: mouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    launcherScope.selectedIndex = index
                                    launcherScope.launchSelected()
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 12

                                Item {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32

                                    Text {
                                        anchors.centerIn: parent
                                        visible: Boolean(modelData.fontIcon)
                                        text: modelData.fontIcon || ""
                                        color: delegateRoot.isSelected ? Theme.colOnMain : Theme.colMain
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize + 8
                                        scale: delegateRoot.isSelected ? 1.08 : 1.0
                                        Behavior on scale {
                                            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                                        }
                                    }

                                    IconImage {
                                        id: appIcon
                                        anchors.fill: parent
                                        visible: !modelData.fontIcon && status === Image.Ready
                                        source: !modelData.fontIcon ? Quickshell.iconPath(modelData.icon || "application-x-executable") : ""
                                        scale: delegateRoot.isSelected ? 1.08 : 1.0
                                        Behavior on scale {
                                            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                                        }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        visible: !modelData.fontIcon && appIcon.status !== Image.Ready
                                        text: "\ue5c3"
                                        color: delegateRoot.isSelected ? Theme.colOnMain : Theme.colMain
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: Theme.fontSize + 6
                                        scale: delegateRoot.isSelected ? 1.08 : 1.0
                                        Behavior on scale {
                                            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        text: modelData.name || ""
                                        color: delegateRoot.isSelected ? Theme.colOnMain : Theme.colFg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize
                                        font.weight: Font.Normal
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                        Behavior on color { ColorAnimation { duration: 140 } }
                                    }

                                    Text {
                                        text: modelData.comment || ""
                                        color: delegateRoot.isSelected ? Theme.colOnMain : Theme.colMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize - 3
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                        visible: text !== ""
                                        Behavior on color { ColorAnimation { duration: 140 } }
                                    }
                                }
                            }
                        }

                        Item {
                            anchors.centerIn: parent
                            width: emptyCol.implicitWidth
                            height: emptyCol.implicitHeight
                            visible: appListView.count === 0 && searchField.text.trim() !== ""

                            ColumnLayout {
                                id: emptyCol
                                spacing: 6

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "\ue8b6"
                                    color: Theme.colMuted
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: Theme.fontSize + 16
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: searchField.text.trim().startsWith("!") ? "No files found" : "No applications found"
                                    color: Theme.colFg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize
                                }
                            }
                        }
                    }

                    // 2. Wallpaper Chooser View (lazy loaded on first open)
                    Connections {
                        target: launcherScope
                        function onCurrentModeChanged() {
                            if (launcherScope.currentMode === "wallpapers") wallpaperViewLoader.hasLoaded = true
                            else if (launcherScope.currentMode === "clipboard") clipboardViewLoader.hasLoaded = true
                            else if (launcherScope.currentMode === "emojis") emojiViewLoader.hasLoaded = true
                            else if (launcherScope.currentMode === "help") helpViewLoader.hasLoaded = true
                        }
                    }

                    Loader {
                        id: wallpaperViewLoader
                        property bool hasLoaded: false
                        anchors.fill: parent
                        visible: launcherScope.currentMode === "wallpapers"
                        active: hasLoaded
                        sourceComponent: WallpaperView {
                            filterText: launcherScope.currentMode === "wallpapers" ? searchField.text : ""
                        }
                    }

                    // 3. Clipboard History View (lazy loaded on first open)
                    Loader {
                        id: clipboardViewLoader
                        property bool hasLoaded: false
                        anchors.fill: parent
                        visible: launcherScope.currentMode === "clipboard"
                        active: hasLoaded
                        sourceComponent: ClipboardView {
                            filterText: launcherScope.currentMode === "clipboard" ? searchField.text.trim() : ""
                            onItemSelected: (id) => {
                                ClipboardService.copyItem(id)
                                launcherScope.launcherOpen = false
                            }
                        }
                    }

                    Loader {
                        id: emojiViewLoader
                        property bool hasLoaded: false
                        anchors.fill: parent
                        visible: launcherScope.currentMode === "emojis"
                        active: hasLoaded
                        sourceComponent: EmojiView {
                            filterText: launcherScope.currentMode === "emojis" ? searchField.text.trim() : ""
                            onItemSelected: (emoji) => {
                                launcherScope.launcherOpen = false
                                EmojiService.copyEmoji(emoji)
                            }
                        }
                    }

                    Loader {
                        id: helpViewLoader
                        property bool hasLoaded: false
                        anchors.fill: parent
                        visible: launcherScope.currentMode === "help"
                        active: hasLoaded
                        sourceComponent: HelpView {
                            onActionSelected: (mode, action) => {
                                if (action === "screenshot_direct" || action === "screenshot_region") {
                                    launcherScope.closeImmediately()
                                    ScreenshotService.captureRegion()
                                } else if (action === "screenshot_annotate" || action === "screenshot_fullscreen") {
                                    launcherScope.closeImmediately()
                                    ScreenshotService.captureFullscreen()
                                } else if (action === "web") {
                                    launcherScope.currentMode = "apps"
                                    launcherScope.programmaticTextChange = true
                                    searchField.text = "@"
                                    launcherScope.programmaticTextChange = false
                                    searchField.forceActiveFocus()
                                } else if (action === "calc") {
                                    launcherScope.currentMode = "apps"
                                    launcherScope.programmaticTextChange = true
                                    searchField.text = "="
                                    launcherScope.programmaticTextChange = false
                                    searchField.forceActiveFocus()
                                } else if (action === "files") {
                                    launcherScope.currentMode = "apps"
                                    launcherScope.programmaticTextChange = true
                                    searchField.text = "!"
                                    launcherScope.programmaticTextChange = false
                                    launcherScope.triggerFileSearch()
                                    searchField.forceActiveFocus()
                                } else {
                                    launcherScope.openInMode(mode)
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    radius: 12
                    color: Qt.rgba(1, 1, 1, 0.06)

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 8

                        Text {
                            text: "\ue8b6"
                            color: Theme.colMuted
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.fontSize + 2
                        }

                        TextInput {
                            id: searchField
                            Layout.fillWidth: true
                            selectByMouse: true
                            selectionColor: Theme.colMain
                            selectedTextColor: Theme.colOnMain
                            color: Theme.colFg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            clip: true

                            onTextChanged: {
                                launcherScope.selectedIndex = 0
                                appListView.positionViewAtBeginning()
                                launcherScope.handleSearchTextChanged(text)
                                const trimmed = text.trim()
                                if (!launcherScope.programmaticTextChange && launcherScope.currentMode === "apps"
                                        && (trimmed.startsWith("!") || trimmed.startsWith("f ") || trimmed.startsWith("~") || trimmed.startsWith("/"))) {
                                    balooDebounce.restart()
                                } else {
                                    balooDebounce.stop()
                                    if (launcherScope.fileResults.length > 0) launcherScope.fileResults = []
                                }
                            }

                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Backspace && searchField.text === "") {
                                    if (launcherScope.currentMode !== "help" && launcherScope.currentMode !== "apps") {
                                        launcherScope.openInMode("help")
                                        searchField.text = "?"
                                        event.accepted = true
                                    } else if (launcherScope.currentMode === "help") {
                                        launcherScope.openInMode("apps")
                                        event.accepted = true
                                    }
                                }
                            }

                            Keys.onLeftPressed: event => {
                                if (launcherScope.currentMode === "wallpapers") {
                                    if (wallpaperViewLoader.item) wallpaperViewLoader.item.moveLeft()
                                    event.accepted = true
                                } else if (launcherScope.currentMode === "emojis") {
                                    if (emojiViewLoader.item) emojiViewLoader.item.moveLeft()
                                    event.accepted = true
                                }
                            }

                            Keys.onRightPressed: event => {
                                if (launcherScope.currentMode === "wallpapers") {
                                    if (wallpaperViewLoader.item) wallpaperViewLoader.item.moveRight()
                                    event.accepted = true
                                } else if (launcherScope.currentMode === "emojis") {
                                    if (emojiViewLoader.item) emojiViewLoader.item.moveRight()
                                    event.accepted = true
                                }
                            }

                            Keys.onDownPressed: event => {
                                if (launcherScope.currentMode === "apps") {
                                    if (launcherScope.selectedIndex < appListView.count - 1)
                                        launcherScope.selectedIndex++
                                } else if (launcherScope.currentMode === "wallpapers") {
                                    if (wallpaperViewLoader.item) wallpaperViewLoader.item.moveRight()
                                } else if (launcherScope.currentMode === "clipboard") {
                                    if (clipboardViewLoader.item) clipboardViewLoader.item.moveDown()
                                } else if (launcherScope.currentMode === "help") {
                                    if (helpViewLoader.item) helpViewLoader.item.moveDown()
                                } else if (launcherScope.currentMode === "emojis") {
                                    if (emojiViewLoader.item) emojiViewLoader.item.moveDown()
                                }
                                event.accepted = true
                            }

                            Keys.onUpPressed: event => {
                                if (launcherScope.currentMode === "apps") {
                                    if (launcherScope.selectedIndex > 0)
                                        launcherScope.selectedIndex--
                                } else if (launcherScope.currentMode === "wallpapers") {
                                    if (wallpaperViewLoader.item) wallpaperViewLoader.item.moveLeft()
                                } else if (launcherScope.currentMode === "clipboard") {
                                    if (clipboardViewLoader.item) clipboardViewLoader.item.moveUp()
                                } else if (launcherScope.currentMode === "help") {
                                    if (helpViewLoader.item) helpViewLoader.item.moveUp()
                                } else if (launcherScope.currentMode === "emojis") {
                                    if (emojiViewLoader.item) emojiViewLoader.item.moveUp()
                                }
                                event.accepted = true
                            }

                            Keys.onReturnPressed: event => {
                                if (launcherScope.currentMode === "apps") {
                                    launcherScope.launchSelected()
                                } else if (launcherScope.currentMode === "wallpapers") {
                                    if (wallpaperViewLoader.item) wallpaperViewLoader.item.selectCurrent()
                                } else if (launcherScope.currentMode === "clipboard") {
                                    if (clipboardViewLoader.item) clipboardViewLoader.item.selectCurrent()
                                } else if (launcherScope.currentMode === "emojis") {
                                    if (emojiViewLoader.item) emojiViewLoader.item.selectCurrent()
                                } else if (launcherScope.currentMode === "help") {
                                    if (helpViewLoader.item) helpViewLoader.item.selectCurrent()
                                }
                                event.accepted = true
                            }

                            Keys.onEscapePressed: event => {
                                launcherScope.isLaunching = false
                                launcherScope.launcherOpen = false
                                event.accepted = true
                            }
                        }
                    }
                }
            }
        }

        InvertedCorner {
            id: leftCorner
            visible: Theme.useInvertedCorners
            corner: "bottomLeft"
            radius: Theme.panelrounding
            color: Theme.colPanelBg
            x: card.x - radius
            y: launcherWindow.height - height
            animated: true
            open: launcherScope.launcherOpen && Theme.useInvertedCorners
        }

        InvertedCorner {
            id: rightCorner
            visible: Theme.useInvertedCorners
            corner: "bottomRight"
            radius: Theme.panelrounding
            color: Theme.colPanelBg
            x: card.x + card.width - overlap
            y: launcherWindow.height - height
            animated: true
            open: launcherScope.launcherOpen && Theme.useInvertedCorners
        }
    }
}
