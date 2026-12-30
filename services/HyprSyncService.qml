pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "."

Singleton {
    id: root

    property string lastBlurStatus: ""
    readonly property string hyprLuaPath: Quickshell.env("HOME") + "/.config/hypr/hyprland.lua"

    // Strictly opt-in visual sync (rounding, gaps, blur). NEVER touches DPMS or monitor settings.
    function applyIfEnabled() {
        if (!Boolean(ConfigService.get("hyprSyncEnabled", false))) return
        const cmds = []
        if (Boolean(ConfigService.get("hyprSyncRounding", true))) {
            cmds.push("rounding = " + Math.max(0, Math.round(ConfigService.rounding)))
        }
        const generalParts = []
        if (Boolean(ConfigService.get("hyprSyncGaps", false))) {
            generalParts.push("gaps_in = " + Math.max(0, Number(ConfigService.get("hyprSyncGapsIn", 4))))
            generalParts.push("gaps_out = " + Math.max(0, Number(ConfigService.get("hyprSyncGapsOut", 11))))
        }
        const decParts = []
        if (cmds.length > 0) decParts.push(cmds.join(", "))
        if (Boolean(ConfigService.get("hyprSyncBlur", false))) {
            decParts.push("blur = { enabled = " + (ModesService.effectiveDisableBlur ? "false" : "true") + " }")
        }
        const rootParts = []
        if (decParts.length > 0) rootParts.push("decoration = { " + decParts.join(", ") + " }")
        if (generalParts.length > 0) rootParts.push("general = { " + generalParts.join(", ") + " }")
        if (rootParts.length === 0) return

        const luaCode = "hl.config({ " + rootParts.join(", ") + " })"
        syncProc.running = false
        syncProc.command = ["hyprctl", "eval", luaCode]
        syncProc.running = true
    }

    function effectiveIgnoreAlpha() {
        const rawOpacity = Number(ConfigService.panelOpacity)
        const blurOpacity = rawOpacity >= 0.99 ? 0.76 : Math.min(rawOpacity, 0.88)
        const cfgIgnore = Number(ConfigService.get("shellBlurIgnoreAlpha", 0.15))
        // Keep ignore_alpha ~0.01 below the panel's translucent alpha so antialiased rounded pill edges never get a blur halo.
        return Number(Math.max(cfgIgnore, Math.min(0.95, blurOpacity - 0.01)).toFixed(2))
    }

    function buildBlurLuaBlock() {
        const variant = String(ConfigService.get("shellBlurVariant", "kawase") || "kawase")
        const size = Math.max(1, Math.min(20, Math.round(Number(ConfigService.get("shellBlurSize", 7)))))
        const passes = Math.max(1, Math.min(6, Math.round(Number(ConfigService.get("shellBlurPasses", 3)))))
        const vibrancy = Number(Number(ConfigService.get("shellBlurVibrancy", 0.22)).toFixed(2))
        const contrast = Number(Number(ConfigService.get("shellBlurContrast", 0.95)).toFixed(2))
        const brightness = Number(Number(ConfigService.get("shellBlurBrightness", 0.95)).toFixed(2))
        const noise = Number(Number(ConfigService.get("shellBlurNoise", 0.02)).toFixed(3))
        const ignoreAlpha = root.effectiveIgnoreAlpha()
        const popups = Boolean(ConfigService.get("shellBlurPopups", true))
        const xray = Boolean(ConfigService.get("shellBlurXray", false))

        return [
            "-- >>> quickshell-blur-start",
            "hl.config({",
            "    decoration = {",
            "        blur = {",
            "            enabled = true,",
            "            variant = \"" + variant + "\",",
            "            size = " + size + ",",
            "            passes = " + passes + ",",
            "            vibrancy = " + vibrancy + ",",
            "            vibrancy_darkness = 0.2,",
            "            contrast = " + contrast + ",",
            "            brightness = " + brightness + ",",
            "            noise = " + noise + ",",
            "            new_optimizations = true,",
            "            xray = " + (xray ? "true" : "false") + ",",
            "            popups = " + (popups ? "true" : "false") + ",",
            "            popups_ignorealpha = " + ignoreAlpha + ",",
            "        },",
            "    },",
            "})",
            "hl.layer_rule({",
            "    name = \"quickshell-blur\",",
            "    match = { namespace = \"^alfred_quickshell:(bar|launcher)$\" },",
            "    blur = true,",
            "    blur_popups = " + (popups ? "true" : "false") + ",",
            "    ignore_alpha = " + ignoreAlpha + ",",
            "})",
            "-- <<< quickshell-blur-end"
        ].join("\n")
    }

    // Live shell layer & popup blur sync (never touches DPMS or monitor settings).
    function syncShellBlur() {
        const wantBlur = !ModesService.effectiveDisableBlur && (
            Boolean(ConfigService.get("shellBlurEnabled", false)) ||
            ConfigService.panelOpacity < 0.99
        )
        const variant = String(ConfigService.get("shellBlurVariant", "kawase") || "kawase")
        const size = Math.max(1, Math.min(20, Math.round(Number(ConfigService.get("shellBlurSize", 7)))))
        const passes = Math.max(1, Math.min(6, Math.round(Number(ConfigService.get("shellBlurPasses", 3)))))
        const vibrancy = Number(Number(ConfigService.get("shellBlurVibrancy", 0.22)).toFixed(2))
        const contrast = Number(Number(ConfigService.get("shellBlurContrast", 0.95)).toFixed(2))
        const brightness = Number(Number(ConfigService.get("shellBlurBrightness", 0.95)).toFixed(2))
        const noise = Number(Number(ConfigService.get("shellBlurNoise", 0.02)).toFixed(3))
        const ignoreAlpha = root.effectiveIgnoreAlpha()
        const popups = wantBlur && Boolean(ConfigService.get("shellBlurPopups", true))
        const xray = Boolean(ConfigService.get("shellBlurXray", false))

        const luaLines = [
            "hl.layer_rule({ name = \"quickshell-blur\", match = { namespace = \"^alfred_quickshell:(bar|launcher)$\" }, blur = " + (wantBlur ? "true" : "false") + ", blur_popups = " + (popups ? "true" : "false") + ", ignore_alpha = " + ignoreAlpha + " })",
            "hl.config({ decoration = { blur = { enabled = " + (!ModesService.effectiveDisableBlur ? "true" : "false") + ", variant = \"" + variant + "\", size = " + size + ", passes = " + passes + ", vibrancy = " + vibrancy + ", contrast = " + contrast + ", brightness = " + brightness + ", noise = " + noise + ", xray = " + (xray ? "true" : "false") + ", popups = " + (popups ? "true" : "false") + ", popups_ignorealpha = " + ignoreAlpha + " } } })"
        ]
        blurProc.running = false
        blurProc.command = ["hyprctl", "eval", luaLines.join("; ")]
        blurProc.running = true
    }

    function writeBlurToHyprlandLua() {
        const block = root.buildBlurLuaBlock()
        const py = [
            "import os, re, sys",
            "path, block = sys.argv[1], sys.argv[2]",
            "os.makedirs(os.path.dirname(path), exist_ok=True)",
            "txt = open(path, 'r', encoding='utf-8').read() if os.path.exists(path) else ''",
            "pat = re.compile(r'-- >>> quickshell-blur-start.*?-- <<< quickshell-blur-end', re.S)",
            "if pat.search(txt):",
            "    new_txt = pat.sub(lambda _: block, txt)",
            "else:",
            "    sep = '' if (not txt or txt.endswith('\\n\\n')) else ('\\n' if txt.endswith('\\n') else '\\n\\n')",
            "    new_txt = txt + sep + block + '\\n'",
            "open(path, 'w', encoding='utf-8').write(new_txt)",
            "print('Saved blur config to hyprland.lua')"
        ].join("\n")
        fileProc.running = false
        fileProc.command = ["bash", "-c", 'python3 -c "$1" "$2" "$3" && hyprctl reload >/dev/null 2>&1 || true', "_", py, root.hyprLuaPath, block]
        fileProc.running = true
    }

    function removeBlurFromHyprlandLua() {
        const py = [
            "import os, re, sys",
            "path = sys.argv[1]",
            "if not os.path.exists(path): print('hyprland.lua not found'); sys.exit(0)",
            "txt = open(path, 'r', encoding='utf-8').read()",
            "pat = re.compile(r'\\n*-- >>> quickshell-blur-start.*?-- <<< quickshell-blur-end\\n*', re.S)",
            "if not pat.search(txt): print('No managed blur block found'); sys.exit(0)",
            "new_txt = pat.sub('\\n\\n', txt).rstrip() + '\\n'",
            "open(path, 'w', encoding='utf-8').write(new_txt)",
            "print('Removed blur block from hyprland.lua')"
        ].join("\n")
        fileProc.running = false
        fileProc.command = ["bash", "-c", 'python3 -c "$1" "$2" && hyprctl reload >/dev/null 2>&1 || true', "_", py, root.hyprLuaPath]
        fileProc.running = true
    }

    Timer {
        id: syncDebounce
        interval: 250
        repeat: false
        onTriggered: root.applyIfEnabled()
    }

    Timer {
        id: blurDebounce
        interval: 150
        repeat: false
        onTriggered: root.syncShellBlur()
    }

    Connections {
        target: ConfigService
        function onRevisionChanged() {
            if (ConfigService.loaded) {
                blurDebounce.restart()
                if (Boolean(ConfigService.get("hyprSyncEnabled", false))) {
                    syncDebounce.restart()
                }
            }
        }
    }

    Connections {
        target: ModesService
        function onEffectiveDisableBlurChanged() {
            blurDebounce.restart()
        }
    }

    Process {
        id: syncProc
    }

    Process {
        id: blurProc
    }

    Process {
        id: fileProc
        stdout: StdioCollector {
            onStreamFinished: {
                const msg = (this.text || "").trim()
                if (msg) root.lastBlurStatus = msg
            }
        }
    }

    Component.onCompleted: {
        blurDebounce.restart()
    }
}
