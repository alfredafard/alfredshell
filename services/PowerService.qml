pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "."

Singleton {
    id: root

    readonly property var battery: UPower.displayDevice ?? null
    readonly property bool hardwareHasBattery: Boolean(battery && battery.isLaptopBattery === true)
    readonly property bool isLaptop: {
        const ov = String(ConfigService.get("laptopModeOverride", "auto"))
        if (ov === "laptop") return true
        if (ov === "desktop") return false
        return root.hardwareHasBattery
    }

    readonly property int batteryPercent: hardwareHasBattery ? Math.round((battery.percentage || 0) * 100) : 100
    readonly property bool charging: hardwareHasBattery && battery.state === UPowerDeviceState.Charging
    readonly property bool isOnBattery: hardwareHasBattery && battery.state === UPowerDeviceState.Discharging
    readonly property real timeToEmptySec: hardwareHasBattery ? Number(battery.timeToEmpty || 0) : 0
    readonly property real timeToFullSec: hardwareHasBattery ? Number(battery.timeToFull || 0) : 0
    readonly property real batteryHealth: {
        if (!hardwareHasBattery) return 100
        const full = Number(battery.energyCapacity || 0)
        const rate = Number(battery.energyFull || full)
        if (full <= 0) return 100
        return Math.max(0, Math.min(100, Math.round((rate / full) * 100)))
    }

    property int chargeThreshold: -1
    property string powerProfile: "balanced"
    property bool powerProfilesAvailable: false
    property int brightnessPercent: 100
    property bool brightnessAvailable: false
    property string lastIdleStatus: ""

    property bool _warnedLow: false
    property bool _warnedCritical: false

    function formatDuration(sec) {
        if (!sec || sec <= 0 || !isFinite(sec)) return ""
        const mins = Math.round(sec / 60)
        const h = Math.floor(mins / 60)
        const m = mins % 60
        if (h > 0) return h + "h " + m + "m"
        return m + "m"
    }

    readonly property string timeRemainingText: {
        if (!hardwareHasBattery) return ""
        if (charging && timeToFullSec > 0) return formatDuration(timeToFullSec) + " to full"
        if (isOnBattery && timeToEmptySec > 0) return formatDuration(timeToEmptySec) + " left"
        return charging ? "Charging" : "Full"
    }

    onBatteryPercentChanged: checkBatteryAlerts()
    onChargingChanged: {
        if (charging) {
            root._warnedLow = false
            root._warnedCritical = false
        }
        applyAutoPowerProfile()
    }
    onIsOnBatteryChanged: applyAutoPowerProfile()

    function checkBatteryAlerts() {
        if (!root.isLaptop || !root.hardwareHasBattery || root.charging) return
        const lowPct = Number(ConfigService.get("lowBatteryPercent", 20))
        const critPct = Number(ConfigService.get("criticalBatteryPercent", 10))
        if (root.batteryPercent <= critPct && !root._warnedCritical) {
            root._warnedCritical = true
            Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Power", "Critical Battery", "Battery is at " + root.batteryPercent + "%!"])
        } else if (root.batteryPercent <= lowPct && !root._warnedLow) {
            root._warnedLow = true
            Quickshell.execDetached(["notify-send", "-u", "normal", "-a", "Power", "Low Battery", "Battery is at " + root.batteryPercent + "%."])
        }
    }

    function applyAutoPowerProfile() {
        if (!root.isLaptop || !root.powerProfilesAvailable) return
        if (!Boolean(ConfigService.get("autoPowerProfileSwitch", false))) return
        const target = root.isOnBattery
            ? String(ConfigService.get("batteryPowerProfile", "power-saver"))
            : String(ConfigService.get("acPowerProfile", "balanced"))
        if (target && target !== root.powerProfile) {
            root.setPowerProfile(target)
        }
    }

    function refreshPowerProfile() {
        if (!profileGetProc.running) profileGetProc.running = true
    }

    function setPowerProfile(profile) {
        if (!profile) return
        root.powerProfile = profile
        profileSetProc.running = false
        profileSetProc.command = ["powerprofilesctl", "set", profile]
        profileSetProc.running = true
    }

    function refreshBrightness() {
        if (!brightGetProc.running) brightGetProc.running = true
    }

    function setBrightness(percent) {
        if (!root.brightnessAvailable) return
        const pct = Math.max(5, Math.min(100, Math.round(percent)))
        root.brightnessPercent = pct
        brightDebounce.pendingPct = pct
        brightDebounce.restart()
    }

    function refreshChargeThreshold() {
        if (!chargeThreshProc.running) chargeThreshProc.running = true
    }

    function generateHypridleConfig() {
        const idleEnabled = Boolean(ConfigService.get("idleEnabled", true))
        const acMin = Math.max(0, Number(ConfigService.get("idleTimeoutMinutes", 15)))
        const dimMin = Math.max(0, Number(ConfigService.get("idleDimMinutes", 0)))
        const respectWl = Boolean(ConfigService.get("idleRespectWaylandInhibit", true))
        const respectDbus = Boolean(ConfigService.get("idleRespectDbusInhibit", true))

        const lines = [
            "general {",
            "    ignore_dbus_inhibit = " + (respectDbus ? "false" : "true"),
            "    ignore_wayland_inhibit = " + (respectWl ? "false" : "true"),
            "}",
            ""
        ]

        if (idleEnabled && dimMin > 0) {
            lines.push("listener {")
            lines.push("    timeout = " + (dimMin * 60))
            lines.push("    on-timeout = brightnessctl -s set 15% 2>/dev/null || true")
            lines.push("    on-resume = brightnessctl -r 2>/dev/null || true")
            lines.push("}")
            lines.push("")
        }

        if (idleEnabled && acMin > 0) {
            lines.push("# Turn screen off after " + acMin + " minutes of inactivity")
            lines.push("# Automatically wakes up when mouse moves or a key is pressed.")
            lines.push("# Respects Caffeine mode (systemd-inhibit) and video playback inhibitors.")
            lines.push("listener {")
            lines.push("    timeout = " + (acMin * 60))
            lines.push("    on-timeout = hyprctl dispatch 'hl.dsp.dpms(\"off\")'")
            lines.push("    on-resume = hyprctl dispatch 'hl.dsp.dpms(\"on\")'")
            lines.push("}")
            lines.push("")
        }

        return lines.join("\n")
    }

    function applyHypridleConfig(restartDaemon) {
        const conf = root.generateHypridleConfig()
        const confPath = Quickshell.env("HOME") + "/.config/hypr/hypridle.conf"
        idleWriteProc.running = false
        if (restartDaemon) {
            idleWriteProc.command = [
                "bash", "-c",
                'mkdir -p "$(dirname "$1")"; printf "%s" "$2" > "$1"; if command -v hypridle >/dev/null 2>&1; then pkill -x hypridle 2>/dev/null || true; sleep 0.2; nohup hypridle >/dev/null 2>&1 & echo "Applied & restarted hypridle"; else echo "Saved hypridle.conf (hypridle not installed)"; fi',
                "_", confPath, conf
            ]
        } else {
            idleWriteProc.command = [
                "bash", "-c",
                'mkdir -p "$(dirname "$1")"; printf "%s" "$2" > "$1"; echo "Saved hypridle.conf"',
                "_", confPath, conf
            ]
        }
        idleWriteProc.running = true
    }

    Timer {
        id: brightDebounce
        property int pendingPct: 100
        interval: 40
        repeat: false
        onTriggered: {
            brightSetProc.running = false
            brightSetProc.command = ["brightnessctl", "set", pendingPct + "%"]
            brightSetProc.running = true
        }
    }

    Process {
        id: profileGetProc
        command: ["sh", "-c", "command -v powerprofilesctl >/dev/null 2>&1 && powerprofilesctl get || echo __NONE__"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = (this.text || "").trim()
                if (t && t !== "__NONE__") {
                    root.powerProfilesAvailable = true
                    root.powerProfile = t
                } else {
                    root.powerProfilesAvailable = false
                }
            }
        }
    }

    Process {
        id: profileSetProc
        onExited: root.refreshPowerProfile()
    }

    Process {
        id: brightGetProc
        command: ["sh", "-c", "command -v brightnessctl >/dev/null 2>&1 && brightnessctl -m 2>/dev/null | head -n 1 || echo __NONE__"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = (this.text || "").trim()
                if (!t || t === "__NONE__") {
                    root.brightnessAvailable = false
                    return
                }
                const parts = t.split(",")
                if (parts.length >= 4) {
                    const pct = parseInt(parts[3])
                    if (!isNaN(pct)) {
                        root.brightnessAvailable = true
                        root.brightnessPercent = pct
                    }
                }
            }
        }
    }

    Process {
        id: brightSetProc
    }

    Process {
        id: chargeThreshProc
        command: ["sh", "-c", "cat /sys/class/power_supply/BAT*/charge_control_end_threshold 2>/dev/null | head -n 1 || true"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseInt((this.text || "").trim())
                root.chargeThreshold = isNaN(v) ? -1 : v
            }
        }
    }

    Process {
        id: idleWriteProc
        stdout: StdioCollector {
            onStreamFinished: {
                const msg = (this.text || "").trim()
                if (msg) root.lastIdleStatus = msg
            }
        }
    }

    Component.onCompleted: {
        root.refreshPowerProfile()
        root.refreshBrightness()
        root.refreshChargeThreshold()
    }
}
