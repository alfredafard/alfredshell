//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import QtQuick
import "modules/bar"
import "modules/launcher"
import "modules/settings"
import "services"

ShellRoot {
    id: root

    IpcHandler {
        target: "screenshot"
        function captureRegion(): void { ScreenshotService.captureRegion() }
        function captureFullscreen(): void { ScreenshotService.captureFullscreen() }
        function captureDirect(): void { ScreenshotService.captureRegion() }
        function captureAnnotate(): void { ScreenshotService.captureFullscreen() }
    }

    IpcHandler {
        target: "settings"
        function toggle(): void { ConfigService.settingsOpen = !ConfigService.settingsOpen }
        function open(): void { ConfigService.settingsOpen = true }
        function close(): void { ConfigService.settingsOpen = false }
        function openSection(section: string): void { settingsWindow.openSection(section) }
        function openWizard(): void { firstRunWizard.openWizard() }
    }

    Loader {
        active: !Boolean(ConfigService.get("multiMonitorBar", false))
        sourceComponent: Bar {}
    }

    Variants {
        model: Boolean(ConfigService.get("multiMonitorBar", false)) ? Quickshell.screens : []
        delegate: Bar {
            required property var modelData
            screen: modelData
        }
    }

    Launcher {}

    SettingsWindow {
        id: settingsWindow
        onOpenWizardRequested: firstRunWizard.openWizard()
    }

    FirstRunWizard {
        id: firstRunWizard
    }

    Connections {
        target: ConfigService
        function onConfigReloaded() {
            if (ConfigService.loaded && !ConfigService.setupCompleted && !firstRunWizard.active) {
                firstRunWizard.openWizard()
            }
        }
    }

    Component.onCompleted: {
        // Ensure singleton services start syncing immediately
        HyprSyncService.syncShellBlur()
        if (ConfigService.loaded && !ConfigService.setupCompleted) {
            firstRunWizard.openWizard()
        }
    }
}
