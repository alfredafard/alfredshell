pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configPath: Quickshell.env("HOME") + "/.config/quickshell/config.json"
    readonly property string backupDir: Quickshell.env("HOME") + "/.config/quickshell/backups"

    readonly property var defaultConfig: ({
        // Setup
        setupCompleted: false,

        // Weather & Calendar
        weatherCity: "Tehran",
        tempUnit: "celsius",
        weatherRefreshMinutes: 30,
        weatherShowDetails: true,
        weekStartsOn: "sun",
        showJalaliDate: false,
        showNotesOnDashboard: true,

        // Appearance & Theme (defaults match the exact existing shell design)
        realScale: 1.0,
        rounding: 20,
        panelrounding: 20,
        fontSize: 14,
        fontScale: 1.0,
        fontFamily: "Google Sans",
        iconFontFamily: "Material Symbols Rounded",
        panelOpacity: 1.0,
        shapeLanguage: "rounded",
        colorSource: "matugen",
        matugenScheme: "scheme-tonal-spot",
        manualAccent: "#a1cafd",
        albumArtAccent: false,

        // Shell Blur (Hyprland compositor blur across bar, islands, menus, OSD, overview & launcher)
        shellBlurEnabled: false,
        shellBlurVariant: "kawase",
        shellBlurSize: 7,
        shellBlurPasses: 3,
        shellBlurVibrancy: 0.22,
        shellBlurContrast: 0.95,
        shellBlurBrightness: 0.95,
        shellBlurNoise: 0.02,
        shellBlurIgnoreAlpha: 0.15,
        shellBlurPopups: true,
        shellBlurXray: false,

        // Motion & Animations
        cADuration: 320,
        oADuration: 520,
        barStartupDuration: 750,
        reduceMotion: false,
        springPreset: "balanced",
        springStiffness: 240,
        springDamping: 0.70,
        materialRippleEnabled: true,

        // Bar & Dynamic Layout
        barHeight: 55,
        barPosition: "top",
        barStyle: "attached",
        barMarginH: 0,
        barMarginV: 0,
        barAutoHide: false,
        barScreenCorners: false,
        barContextOpacity: false,
        multiMonitorBar: false,
        barLayout: {
            left: ["media"],
            center: ["workspaces"],
            right: ["appTray", "systemTray", "clock"]
        },
        widgetSmartHide: {
            media: false,
            battery: false,
            keyboard: false
        },
        customWidgets: [],

        // Per-Widget Settings
        wsStyle: "pill",
        wsScrollInvert: false,
        wsShowScratchpad: true,
        scratchpadName: "magic",

        clock24h: false,
        clockShowSeconds: false,
        clockShowDate: true,
        clockShowJalali: false,
        clockCustomFormat: "",

        mediaWidgetMaxWidth: 190,
        mediaWidgetIconOnly: false,
        mediaWidgetScrollMode: "track",
        mediaIgnoredPlayers: [],
        mediaPreferredPlayer: "",

        sysShowWifi: true,
        sysShowBluetooth: true,
        sysShowVolume: true,
        sysShowKeyboard: true,
        sysShowBattery: true,
        batteryDisplayMode: "iconPercent",

        appTrayIconSize: 16,
        appTraySpacing: 6,
        appTrayHiddenIds: [],

        privacyShowIndicator: false,

        // Hotspots & Barmenu
        barmenuHotspotEnabled: true,
        barmenuHotspotWidth: 420,
        overviewHotspotEnabled: true,
        overviewHotspotWidth: 100,
        hotspotLeaveDelayMs: 350,
        barmenuTabs: ["dashboard", "control", "media", "calendar"],
        barmenuDisabledTabs: [],

        // Audio & Media
        volumeStep: 5,
        mediaWavyBar: true,
        mediaBlurMax: 32,
        cavaEnabled: true,
        cavaSensitivity: 100,
        cavaBars: 48,
        cavaFramerate: 30,

        // Launcher & Screenshot
        launcherMaxItems: 6,
        launcherCardWidth: 560,
        launcherEnableWallpapers: true,
        launcherEnableClipboard: true,
        launcherEnableEmojis: true,
        launcherEnableFiles: true,
        launcherEnableWeb: true,
        launcherEnableCalc: true,
        cliphistMaxItems: 50,
        cliphistShowImages: true,
        cliphistShowClearButton: true,
        cliphistShowDeleteButton: true,
        cliphistMaxTextLines: 2,
        screenshotDir: "~/Pictures/Screenshots",
        screenshotCopyClipboard: true,
        screenshotAnnotateTool: "none",

        // Notifications & OSD
        dndDefault: false,
        toastPosition: "top-center",
        toastTimeoutLow: 3500,
        toastTimeoutNormal: 5000,
        toastTimeoutCritical: 0,
        toastMaxActive: 2,
        notifMaxHistory: 50,
        toastShowImage: true,
        notifAppBlacklist: [],

        osdEnabled: true,
        osdVolumeEnabled: true,
        osdMicEnabled: true,
        osdBrightnessEnabled: true,
        osdLayoutEnabled: false,
        osdTimeoutMs: 1800,
        osdWidth: 430,
        osdHeight: 58,

        // Overview
        overviewScale: 0.16,

        // Wallpapers (NO auto-scheduler per user request)
        wallpaperDir: "~/Wallpapers",
        defaultWallpaper: "",
        awwwTransition: "grow",
        awwwDuration: 1.2,
        awwwFps: 60,
        autoMatugen: true,

        // Modes & Laptop Power
        gameModeAutoFullscreen: false,
        presentationHideAppTray: true,
        presentationLargerFont: true,
        laptopModeOverride: "auto",
        lowBatteryPercent: 20,
        criticalBatteryPercent: 10,
        batterySaverAutoPercent: 25,
        batterySaverAutoEnabled: false,
        autoPowerProfileSwitch: false,
        acPowerProfile: "balanced",
        batteryPowerProfile: "power-saver",
        idleEnabled: true,
        idleTimeoutMinutes: 15,
        idleBatteryTimeoutMinutes: 7,
        idleDimMinutes: 0,
        idleRespectWaylandInhibit: true,
        idleRespectDbusInhibit: true,

        // Hyprland Visual Sync (opt-in, never touches DPMS/monitor)
        hyprSyncEnabled: false,
        hyprSyncRounding: true,
        hyprSyncGaps: false,
        hyprSyncGapsIn: 4,
        hyprSyncGapsOut: 11,
        hyprSyncBlur: false,

        // User-saved presets
        savedPresets: ({})
    })

    readonly property var builtInPresets: ({
        "minimal": {
            label: "Minimal",
            desc: "Default clean attached bar with no borders",
            values: {
                barPosition: "top",
                barStyle: "attached",
                barHeight: 55,
                barMarginH: 0,
                barMarginV: 0,
                panelOpacity: 1.0,
                rounding: 20,
                panelrounding: 20,
                reduceMotion: false,
                springPreset: "balanced"
            }
        },
        "islands": {
            label: "Islands",
            desc: "Separate floating widget pills with no borders",
            values: {
                barPosition: "top",
                barStyle: "islands",
                barHeight: 42,
                barMarginH: 12,
                barMarginV: 8,
                panelOpacity: 1.0,
                rounding: 20,
                panelrounding: 20,
                reduceMotion: false,
                springPreset: "balanced"
            }
        }
    })

    // Working reactive config object
    property var data: deepClone(defaultConfig)
    property int revision: 0
    property bool loaded: false
    property bool _suppressSave: false
    property var _undoSnapshot: null
    property string lastSaveMessage: ""
    property var backupFiles: []
    property bool settingsOpen: false
    property bool wizardOpen: false
    property string _lastBackedUpJson: ""

    signal configReloaded()
    signal testOsdRequested(string mode)

    function deepClone(obj) {
        return JSON.parse(JSON.stringify(obj))
    }

    function deepMerge(base, override) {
        var out = deepClone(base)
        if (!override || typeof override !== "object") return out
        var keys = Object.keys(override)
        for (var i = 0; i < keys.length; i++) {
            var k = keys[i]
            var ov = override[k]
            if (ov === undefined || ov === null) continue
            if (Array.isArray(ov)) {
                out[k] = deepClone(ov)
            } else if (typeof ov === "object" && out[k] && typeof out[k] === "object" && !Array.isArray(out[k])) {
                out[k] = deepMerge(out[k], ov)
            } else {
                out[k] = ov
            }
        }
        return out
    }

    function get(key, fallback) {
        var _r = root.revision
        if (root.data && Object.prototype.hasOwnProperty.call(root.data, key) && root.data[key] !== undefined) {
            return root.data[key]
        }
        if (Object.prototype.hasOwnProperty.call(root.defaultConfig, key)) {
            return root.defaultConfig[key]
        }
        return fallback
    }

    function set(key, value) {
        if (!root.data) root.data = deepClone(root.defaultConfig)
        if (root._undoSnapshot === null) {
            root._undoSnapshot = deepClone(root.data)
        }
        var next = deepClone(root.data)
        next[key] = value
        root.data = next
        root.revision++
        if (!root._suppressSave) saveTimer.restart()
    }

    function setMany(obj) {
        if (!obj || typeof obj !== "object") return
        if (root._undoSnapshot === null) {
            root._undoSnapshot = deepClone(root.data)
        }
        var next = deepClone(root.data)
        var keys = Object.keys(obj)
        for (var i = 0; i < keys.length; i++) {
            next[keys[i]] = deepClone(obj[keys[i]])
        }
        root.data = next
        root.revision++
        if (!root._suppressSave) saveTimer.restart()
    }

    function setNested(section, subKey, value) {
        var cur = deepClone(root.get(section, {}))
        if (!cur || typeof cur !== "object") cur = {}
        cur[subKey] = value
        root.set(section, cur)
    }

    function undoLastChange() {
        if (!root._undoSnapshot) return false
        root.data = deepClone(root._undoSnapshot)
        root._undoSnapshot = null
        root.revision++
        root.saveNow()
        root.lastSaveMessage = "Reverted last changes"
        return true
    }

    function resetSection(keys) {
        if (!Array.isArray(keys) || keys.length === 0) return
        var patch = {}
        for (var i = 0; i < keys.length; i++) {
            var k = keys[i]
            if (Object.prototype.hasOwnProperty.call(root.defaultConfig, k)) {
                patch[k] = deepClone(root.defaultConfig[k])
            }
        }
        root.setMany(patch)
        root.saveNow()
        root.lastSaveMessage = "Section reset to defaults"
    }

    function resetAll() {
        root._undoSnapshot = deepClone(root.data)
        var next = deepClone(root.defaultConfig)
        next.setupCompleted = true
        root.data = next
        root.revision++
        root.saveNow()
        root.lastSaveMessage = "All settings reset to defaults"
    }

    function applyPreset(presetId) {
        var built = root.builtInPresets[presetId]
        if (built && built.values) {
            root.setMany(built.values)
            root.saveNow()
            root.lastSaveMessage = "Applied preset: " + built.label
            return true
        }
        var userPresets = root.get("savedPresets", {})
        if (userPresets && userPresets[presetId]) {
            root.setMany(userPresets[presetId])
            root.saveNow()
            root.lastSaveMessage = "Applied preset: " + presetId
            return true
        }
        return false
    }

    function saveCurrentAsPreset(name) {
        var n = (name || "").trim()
        if (!n) return false
        var snapshot = deepClone(root.data)
        delete snapshot.savedPresets
        delete snapshot.setupCompleted
        delete snapshot.weatherCity
        delete snapshot.wallpaperDir
        delete snapshot.defaultWallpaper
        delete snapshot.screenshotDir
        var presets = deepClone(root.get("savedPresets", {}))
        presets[n] = snapshot
        root.set("savedPresets", presets)
        root.saveNow()
        root.lastSaveMessage = "Saved preset: " + n
        return true
    }

    function deletePreset(name) {
        var presets = deepClone(root.get("savedPresets", {}))
        if (!presets || !presets[name]) return false
        delete presets[name]
        root.set("savedPresets", presets)
        root.saveNow()
        return true
    }

    function exportConfigJson(sanitize) {
        var out = deepClone(root.data)
        if (sanitize) {
            out.weatherCity = "Tehran"
            out.wallpaperDir = "~/Wallpapers"
            out.defaultWallpaper = ""
            out.screenshotDir = "~/Pictures/Screenshots"
            out.savedPresets = {}
            out.customWidgets = []
            out.setupCompleted = false
        }
        return JSON.stringify(out, null, 2)
    }

    function importConfigJson(rawText) {
        try {
            var parsed = JSON.parse(rawText)
            if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
                root.lastSaveMessage = "Invalid JSON object"
                return false
            }
            root._undoSnapshot = deepClone(root.data)
            root.data = root.deepMerge(root.defaultConfig, parsed)
            root.revision++
            root.saveNow()
            root.lastSaveMessage = "Config imported successfully"
            return true
        } catch (e) {
            root.lastSaveMessage = "JSON parse error: " + e
            return false
        }
    }

    function reloadShell() {
        Quickshell.execDetached(["sh", "-c", "sleep 0.15; qs kill 2>/dev/null || true; sleep 0.2; nohup qs >/dev/null 2>&1 &"])
    }

    function backupConfigNow() {
        root._lastBackedUpJson = JSON.stringify(root.data)
        backupProc.running = false
        backupProc.command = [
            "bash", "-c",
            'dir="$1"; src="$2"; mkdir -p "$dir"; [ -f "$src" ] || exit 0; ts=$(date +%Y%m%d_%H%M%S); cp "$src" "$dir/config_$ts.json"; ls -1t "$dir"/config_*.json 2>/dev/null | tail -n +4 | xargs -r rm -f; ls -1t "$dir"/config_*.json 2>/dev/null',
            "_", root.backupDir, root.configPath
        ]
        backupProc.running = true
    }

    function refreshBackups() {
        listBackupsProc.running = false
        listBackupsProc.command = [
            "bash", "-c",
            'ls -1t "$1"/config_*.json 2>/dev/null || true',
            "_", root.backupDir
        ]
        listBackupsProc.running = true
    }

    function restoreBackup(path) {
        if (!path) return
        restoreProc.running = false
        restoreProc.command = ["cat", path]
        restoreProc.running = true
    }

    function saveNow() {
        saveTimer.stop()
        if (!root.loaded) return
        root._writingSelf = true
        configFile.setText(JSON.stringify(root.data, null, 2))
        clearWriteFlagTimer.restart()
    }

    property bool _writingSelf: false

    Timer {
        id: clearWriteFlagTimer
        interval: 600
        repeat: false
        onTriggered: root._writingSelf = false
    }

    Timer {
        id: saveTimer
        interval: 220
        repeat: false
        onTriggered: root.saveNow()
    }

    Timer {
        id: backupDebounceTimer
        interval: 15000
        repeat: false
        onTriggered: {
            const cur = JSON.stringify(root.data)
            if (cur !== root._lastBackedUpJson) {
                root.backupConfigNow()
            }
        }
    }

    Process {
        id: backupProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = (this.text || "").trim().split("\n").filter(Boolean)
                root.backupFiles = lines
            }
        }
    }

    Process {
        id: listBackupsProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = (this.text || "").trim().split("\n").filter(Boolean)
                root.backupFiles = lines
            }
        }
    }

    Process {
        id: restoreProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (this.text && this.text.trim() !== "") {
                    root.importConfigJson(this.text)
                }
            }
        }
    }

    FileView {
        id: configFile
        path: root.configPath
        watchChanges: true
        blockLoading: true

        onFileChanged: {
            if (!root._writingSelf) {
                reload()
            }
        }

        onLoaded: {
            try {
                const raw = (text() || "").trim()
                if (raw !== "") {
                    const parsed = JSON.parse(raw)
                    // Existing configs without setupCompleted should NOT pop the first-run wizard unexpectedly
                    if (parsed && typeof parsed === "object" && !Object.prototype.hasOwnProperty.call(parsed, "setupCompleted")) {
                        parsed.setupCompleted = true
                    }
                    root._suppressSave = true
                    root.data = root.deepMerge(root.defaultConfig, parsed)
                    root._suppressSave = false
                } else {
                    root.data = root.deepClone(root.defaultConfig)
                }
            } catch (e) {
                root.data = root.deepClone(root.defaultConfig)
            }
            root.loaded = true
            root.revision++
            root.configReloaded()
        }

        onLoadFailed: (err) => {
            // Fresh GitHub clone with no config.json -> trigger First-Run Wizard
            root.data = root.deepClone(root.defaultConfig)
            root.data.setupCompleted = false
            root.loaded = true
            root.revision++
            root.configReloaded()
        }
    }

    onRevisionChanged: {
        if (root.loaded && !root._suppressSave) {
            backupDebounceTimer.restart()
        }
    }

    Component.onCompleted: {
        root.refreshBackups()
    }

    // Backwards-compatible properties used across the entire shell
    readonly property string weatherCity: String(get("weatherCity", "Tehran"))
    readonly property string tempUnit: String(get("tempUnit", "celsius"))
    readonly property int weatherRefreshMinutes: Number(get("weatherRefreshMinutes", 30))
    readonly property real realScale: Number(get("realScale", 1.0))

    readonly property int rounding: Number(get("rounding", 20))
    readonly property int panelrounding: Number(get("panelrounding", 20))
    readonly property int fontSize: Number(get("fontSize", 14))
    readonly property real fontScale: Number(get("fontScale", 1.0))
    readonly property string fontFamily: String(get("fontFamily", "Google Sans"))
    readonly property string iconFontFamily: String(get("iconFontFamily", "Material Symbols Rounded"))
    readonly property int barHeight: Number(get("barHeight", 55))

    readonly property int cADuration: Number(get("cADuration", 320))
    readonly property int oADuration: Number(get("oADuration", 520))
    readonly property int barStartupDuration: Number(get("barStartupDuration", 750))

    readonly property string wallpaperDir: String(get("wallpaperDir", "~/Wallpapers"))
    readonly property string defaultWallpaper: String(get("defaultWallpaper", ""))

    // Derived convenience properties
    readonly property real panelOpacity: Number(get("panelOpacity", 1.0))
    readonly property string shapeLanguage: String(get("shapeLanguage", "rounded"))
    readonly property string colorSource: String(get("colorSource", "matugen"))
    readonly property string matugenScheme: String(get("matugenScheme", "scheme-tonal-spot"))
    readonly property string manualAccent: String(get("manualAccent", "#a1cafd"))
    readonly property bool albumArtAccent: Boolean(get("albumArtAccent", false))
    readonly property bool reduceMotion: Boolean(get("reduceMotion", false))
    readonly property bool materialRippleEnabled: Boolean(get("materialRippleEnabled", true))
    readonly property bool setupCompleted: Boolean(get("setupCompleted", true))
}
