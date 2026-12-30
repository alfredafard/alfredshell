pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io

Singleton {
    id: root

    property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter ? adapter.enabled : false

    property bool isDiscovering: false
    property var devices: []

    function updateDevices() {
        if (!Bluetooth.devices) {
            devices = []
            return
        }
        var raw = Bluetooth.devices.values || []
        var list = []
        for (var i = 0; i < raw.length; i++) {
            var d = raw[i]
            var name = (d.name || d.deviceName || "").trim()
            if (!name) continue
            list.push(d)
        }
        list.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1
            if (a.paired !== b.paired) return a.paired ? -1 : 1
            var na = a.name || a.deviceName || ""
            var nb = b.name || b.deviceName || ""
            return na.localeCompare(nb)
        })
        devices = list
    }

    Connections {
        target: Bluetooth
        function onDefaultAdapterChanged() {
            root.adapter = Bluetooth.defaultAdapter
            if (root.adapter && root.enabled) {
                root.adapter.pairable = true
            }
        }
    }

    Connections {
        target: Bluetooth.devices
        function onValuesChanged() {
            root.updateDevices()
        }
    }

    Component.onCompleted: {
        root.adapter = Bluetooth.defaultAdapter
        if (root.adapter && root.enabled) {
            root.adapter.pairable = true
        }
        root.updateDevices()
    }

    readonly property var connectedDevice: {
        for (var i = 0; i < devices.length; i++) {
            if (devices[i].connected) return devices[i]
        }
        return null
    }

    readonly property bool hasConnectedDevice: connectedDevice !== null
    readonly property string connectedName: connectedDevice ? (connectedDevice.name || connectedDevice.deviceName || "Connected") : ""

    Process {
        id: btToggleProc
    }

    Process {
        id: btScanProc
        command: ["bluetoothctl", "--timeout", "30", "scan", "on"]
        onRunningChanged: {
            if (!running && root.isDiscovering) {
                // If still on the bluetooth page, restart scan
                restartTimer.start()
            }
        }
    }

    Timer {
        id: restartTimer
        interval: 1000
        repeat: false
        onTriggered: {
            if (root.isDiscovering && root.enabled) {
                btScanProc.running = true
            }
        }
    }

    Process {
        id: btActionProc
    }

    function startDiscovery() {
        if (!root.enabled) {
            root.isDiscovering = false
            return
        }
        if (adapter) {
            adapter.pairable = true
        }
        root.isDiscovering = true
        btScanProc.running = false
        btScanProc.running = true
        root.updateDevices()
    }

    function stopDiscovery() {
        root.isDiscovering = false
        restartTimer.stop()
        btScanProc.running = false
    }

    function toggle() {
        if (adapter) {
            adapter.enabled = !adapter.enabled
            if (adapter.enabled) {
                adapter.pairable = true
            } else {
                stopDiscovery()
            }
        } else {
            btToggleProc.running = false
            btToggleProc.command = ["bash", "-c", "bluetoothctl power $(bluetoothctl show | grep -q 'Powered: yes' && echo off || echo on)"]
            btToggleProc.running = true
        }
    }

    function connectDevice(dev) {
        if (!dev) return
        var addr = dev.address || dev.deviceAddress || ""
        if (dev.connected) {
            dev.disconnect()
        } else if (dev.paired) {
            dev.connect()
        } else {
            // Pair and connect via bluetoothctl only to avoid racing with dev.pair()
            btActionProc.running = false
            btActionProc.command = ["bash", "-c", 'bluetoothctl pair "$1" && bluetoothctl connect "$1"', "_", addr]
            btActionProc.running = true
        }
    }

    function removeDevice(dev) {
        if (!dev) return
        var addr = dev.address || dev.deviceAddress || ""
        btActionProc.running = false
        btActionProc.command = ["bluetoothctl", "remove", addr]
        btActionProc.running = true
        root.updateDevices()
    }

    function setTrusted(dev, trusted) {
        if (!dev) return
        var addr = dev.address || dev.deviceAddress || ""
        try {
            dev.trusted = Boolean(trusted)
        } catch (e) {}
        if (addr) {
            btActionProc.running = false
            btActionProc.command = ["bluetoothctl", trusted ? "trust" : "untrust", addr]
            btActionProc.running = true
        }
        Qt.callLater(root.updateDevices)
    }

    function toggleTrust(dev) {
        if (!dev) return
        setTrusted(dev, !dev.trusted)
    }
}
