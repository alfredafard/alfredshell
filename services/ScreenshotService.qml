pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "."

Singleton {
    id: root

    readonly property string scriptPath: Quickshell.env("HOME") + "/.config/quickshell/services/scripts/screenshot.sh"

    function _buildEnvArgs(mode) {
        const dir = String(ConfigService.get("screenshotDir", "~/Pictures/Screenshots") || "~/Pictures/Screenshots")
        const copy = Boolean(ConfigService.get("screenshotCopyClipboard", true)) ? "1" : "0"
        const tool = String(ConfigService.get("screenshotAnnotateTool", "none") || "none")
        return ["env", "QS_SCREENSHOT_DIR=" + dir, "QS_SCREENSHOT_COPY=" + copy, "QS_SCREENSHOT_TOOL=" + tool, "bash", root.scriptPath, mode]
    }

    Process {
        id: regionProc
        stdinEnabled: false
        onExited: (exitCode) => {
            if (exitCode === 0) {
                ClipboardService.refresh()
            }
        }
    }

    Process {
        id: fullscreenProc
        stdinEnabled: false
        onExited: (exitCode) => {
            if (exitCode === 0) {
                ClipboardService.refresh()
            }
        }
    }

    function captureRegion() {
        fullscreenProc.running = false
        regionProc.running = false
        regionProc.command = root._buildEnvArgs("region")
        regionProc.running = true
    }

    function captureFullscreen() {
        regionProc.running = false
        fullscreenProc.running = false
        fullscreenProc.command = root._buildEnvArgs("fullscreen")
        fullscreenProc.running = true
    }

    // Aliases for compatibility
    function captureRegionDirect() { captureRegion() }
    function captureFullscreenDirect() { captureFullscreen() }
    function captureAnnotate() { captureFullscreen() }
    function captureDirect() { captureRegion() }
}
