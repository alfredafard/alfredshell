pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../functions"
import "."

Singleton {
    id: root

    property bool gameMode: false
    property bool presentationMode: false
    property bool batterySaverMode: false

    property bool _gameSavedDnd: false
    property bool _gameSavedCaffeine: false
    property bool _presSavedDnd: false
    property bool _presSavedCaffeine: false
    property bool _autoGameActive: false

    // Effective flags read by UI & services
    readonly property bool effectiveReduceMotion: ConfigService.reduceMotion || root.gameMode || root.batterySaverMode
    readonly property bool effectiveDisableCava: !Boolean(ConfigService.get("cavaEnabled", true)) || root.gameMode || root.batterySaverMode
    readonly property bool effectiveDisableBlur: root.gameMode || root.batterySaverMode
    readonly property bool effectiveHideAppTray: root.presentationMode && Boolean(ConfigService.get("presentationHideAppTray", true))
    readonly property int effectiveFontBump: (root.presentationMode && Boolean(ConfigService.get("presentationLargerFont", true))) ? 2 : 0

    function setGameMode(enabled) {
        if (root.gameMode === enabled) return
        root.gameMode = enabled
        if (enabled) {
            root._gameSavedDnd = NotificationService.dndEnabled
            root._gameSavedCaffeine = CaffeineService.enabled
            NotificationService.dndEnabled = true
            CaffeineService.enable()
        } else {
            if (!root.presentationMode) {
                NotificationService.dndEnabled = root._gameSavedDnd
                if (!root._gameSavedCaffeine) CaffeineService.disable()
            }
        }
    }

    function toggleGameMode() {
        root._autoGameActive = false
        setGameMode(!root.gameMode)
    }

    function setPresentationMode(enabled) {
        if (root.presentationMode === enabled) return
        root.presentationMode = enabled
        if (enabled) {
            root._presSavedDnd = NotificationService.dndEnabled
            root._presSavedCaffeine = CaffeineService.enabled
            NotificationService.dndEnabled = true
            CaffeineService.enable()
        } else {
            if (!root.gameMode) {
                NotificationService.dndEnabled = root._presSavedDnd
                if (!root._presSavedCaffeine) CaffeineService.disable()
            }
        }
    }

    function togglePresentationMode() {
        setPresentationMode(!root.presentationMode)
    }

    function setBatterySaverMode(enabled) {
        if (!PowerService.isLaptop && enabled) return
        if (root.batterySaverMode === enabled) return
        root.batterySaverMode = enabled
        if (PowerService.powerProfilesAvailable) {
            PowerService.setPowerProfile(enabled ? "power-saver" : String(ConfigService.get("acPowerProfile", "balanced")))
        }
    }

    function toggleBatterySaverMode() {
        setBatterySaverMode(!root.batterySaverMode)
    }

    function checkAutoGame() {
        if (!Boolean(ConfigService.get("gameModeAutoFullscreen", false))) {
            if (root._autoGameActive) {
                root._autoGameActive = false
                root.setGameMode(false)
            }
            return
        }
        const activeWsId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1
        const wins = HyprlandData.windowList || []
        let hasFs = false
        for (let i = 0; i < wins.length; i++) {
            const w = wins[i]
            if (w.workspace && w.workspace.id === activeWsId && (w.fullscreen ?? 0) >= 2) {
                hasFs = true
                break
            }
        }
        if (hasFs && !root.gameMode) {
            root._autoGameActive = true
            root.setGameMode(true)
        } else if (!hasFs && root._autoGameActive) {
            root._autoGameActive = false
            root.setGameMode(false)
        }
    }

    function checkAutoBatterySaver() {
        if (!PowerService.isLaptop || !PowerService.hardwareHasBattery) return
        if (!Boolean(ConfigService.get("batterySaverAutoEnabled", false))) return
        const thresh = Number(ConfigService.get("batterySaverAutoPercent", 25))
        if (PowerService.isOnBattery && PowerService.batteryPercent <= thresh && !root.batterySaverMode) {
            root.setBatterySaverMode(true)
        } else if (PowerService.charging && root.batterySaverMode) {
            root.setBatterySaverMode(false)
        }
    }

    Connections {
        target: HyprlandData
        function onWindowListChanged() { root.checkAutoGame() }
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() { root.checkAutoGame() }
    }

    Connections {
        target: PowerService
        function onBatteryPercentChanged() { root.checkAutoBatterySaver() }
        function onChargingChanged() { root.checkAutoBatterySaver() }
    }

    IpcHandler {
        target: "modes"
        function toggleGame(): void { root.toggleGameMode() }
        function togglePresentation(): void { root.togglePresentationMode() }
        function toggleBatterySaver(): void { root.toggleBatterySaverMode() }
    }
}
