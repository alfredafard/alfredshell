pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Io
import "../functions"

Singleton {
    id: root

    property var devices: []
    property var wifiDevice: null
    property var wiredDevice: null
    property var wifiNetworks: []

    readonly property bool wifiAvailable: wifiDevice !== null
    readonly property bool wifiEnabled: Networking.wifiEnabled ?? false

    function updateDevices() {
        if (!Networking.devices) return
        var devs = Networking.devices.values || []
        devices = devs

        var wf = null
        var wr = null
        for (var i = 0; i < devs.length; i++) {
            if (devs[i].type === DeviceType.Wifi) wf = devs[i]
            if (devs[i].type === DeviceType.Wired) wr = devs[i]
        }
        wifiDevice = wf
        wiredDevice = wr

        if (wifiDevice) {
            wifiDevice.scannerEnabled = true
        }
        updateNetworks()
    }

    function updateNetworks() {
        if (!wifiDevice || !wifiDevice.networks) {
            wifiNetworks = []
            return
        }
        var raw = [...wifiDevice.networks.values]

        // Sort: connected first, then signal strength descending, then name
        raw.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1
            if (b.signalStrength !== a.signalStrength) return b.signalStrength - a.signalStrength
            return (a.name || "").localeCompare(b.name || "")
        })

        // Deduplicate SSIDs (keep strongest signal for each unique SSID)
        var result = []
        var seen = new Set()
        for (var i = 0; i < raw.length; i++) {
            var net = raw[i]
            var name = (net.name || "").trim()
            if (!name) continue
            if (!seen.has(name) || net.connected) {
                seen.add(name)
                result.push(net)
            }
        }
        wifiNetworks = result
        if (connectingSsid !== "" && !nmConnectProc.running) {
            for (var j = 0; j < result.length; j++) {
                if ((result[j].name || "").trim() === connectingSsid && result[j].connected) {
                    connectingSsid = ""
                    break
                }
            }
        }
    }

    Connections {
        target: Networking.devices
        function onValuesChanged() {
            root.updateDevices()
        }
    }

    Connections {
        target: root.wifiDevice ? root.wifiDevice.networks : null
        function onValuesChanged() {
            root.updateNetworks()
        }
    }

    Connections {
        target: Networking
        function onWifiEnabledChanged() {
            if (!Networking.wifiEnabled) {
                root.connectingSsid = ""
            } else if (root.wifiDevice) {
                root.wifiDevice.scannerEnabled = true
                root.rescanWifi()
            }
        }
    }

    Component.onCompleted: {
        root.updateDevices()
        root.updateSavedWifi()
    }

    readonly property var activeConnection: {
        if (wiredDevice && wiredDevice.connected) {
            return { type: "wired", name: "Ethernet" }
        }
        if (wifiDevice && wifiDevice.connected) {
            var nets = wifiNetworks
            for (var i = 0; i < nets.length; i++) {
                if (nets[i].connected) return { type: "wifi", name: nets[i].name || "Wi-Fi" }
            }
            return { type: "wifi", name: "Wi-Fi" }
        }
        return null
    }

    readonly property bool isConnected: activeConnection !== null
    readonly property string ssid: (activeConnection && activeConnection.type === "wifi") ? activeConnection.name : ""

    Process {
        id: nmToggleProc
    }

    Process {
        id: nmRescanProc
    }

    Timer {
        id: scanTimer
        interval: 15000
        repeat: true
        running: root.wifiAvailable && root.wifiEnabled && Barmenu.isOpen && (Barmenu.currentTab === "control" || Barmenu.currentTab === "network")
        onTriggered: root.rescanWifi()
    }

    property var savedWifiList: []
    property var savedProfileMap: ({})

    function profileForSsid(ssid) {
        if (!ssid) return ""
        var key = ssid.trim()
        return savedProfileMap[key] || key
    }

    function updateSavedWifi() {
        savedWifiProc.running = false
        savedWifiProc.command = [
            "bash", "-c",
            "nmcli -t -f NAME,TYPE,DEVICE connection show | while IFS=: read -r n t d; do [ \"$t\" = \"802-11-wireless\" ] || continue; s=$(nmcli -g 802-11-wireless.ssid connection show id \"$n\" 2>/dev/null); printf '%s\\t%s\\t%s\\n' \"$n\" \"${s:-$n}\" \"$d\"; done"
        ]
        savedWifiProc.running = true
    }

    Process {
        id: savedWifiProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                let list = []
                let pmap = {}
                let activeFlags = {}
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    const parts = line.split("\t")
                    const profName = (parts[0] || "").trim()
                    const ssidName = (parts[1] || profName).trim()
                    const devName = (parts[2] || "").trim()
                    if (!ssidName) continue
                    if (list.indexOf(ssidName) === -1) list.push(ssidName)
                    if (!pmap[ssidName] || (devName !== "" && !activeFlags[ssidName])) {
                        pmap[ssidName] = profName
                        if (devName !== "") activeFlags[ssidName] = true
                    }
                }
                root.savedProfileMap = pmap
                root.savedWifiList = list
                if (root._inspectTargetSsid !== "") {
                    root.fetchDetails(root._inspectTargetSsid)
                }
            }
        }
    }

    function isSaved(ssid) {
        if (!ssid) return false
        return savedWifiList.indexOf(ssid.trim()) !== -1
    }

    property string connectingSsid: ""
    readonly property bool isConnecting: connectingSsid !== ""
    property string _procConnectSsid: ""

    function connectSaved(ssid) {
        if (!ssid) return
        var target = ssid.trim()
        var prof = profileForSsid(target)
        nmConnectProc.running = false
        root._procConnectSsid = target
        root.connectingSsid = target
        nmConnectProc.command = ["bash", "-c", 'nmcli connection up id "$1" 2>/dev/null || nmcli dev wifi connect "$2"', "_", prof, target]
        nmConnectProc.running = true
    }

    function rescanWifi() {
        if (wifiDevice) {
            wifiDevice.scannerEnabled = true
        }
        nmRescanProc.running = false
        nmRescanProc.command = ["nmcli", "dev", "wifi", "rescan"]
        nmRescanProc.running = true
        Qt.callLater(root.updateNetworks)
    }

    function toggleWifi() {
        try {
            Networking.wifiEnabled = !Networking.wifiEnabled
            if (Networking.wifiEnabled && wifiDevice) {
                wifiDevice.scannerEnabled = true
                rescanWifi()
            }
        } catch (e) {
            nmToggleProc.running = false
            nmToggleProc.command = ["bash", "-c", "nmcli radio wifi $(nmcli radio wifi | grep -q enabled && echo off || echo on)"]
            nmToggleProc.running = true
        }
    }

    property var selectedDetails: ({
        ssid: "",
        security: "",
        autoconnect: true
    })
    property string _inspectTargetSsid: ""

    Process {
        id: detailsProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = (this.text || "").split("\n")
                let secRaw = ""
                let autoRaw = "yes"
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    const idx = line.indexOf(":")
                    if (idx < 0) continue
                    const k = line.slice(0, idx)
                    const v = line.slice(idx + 1).trim()
                    if (k === "802-11-wireless-security.key-mgmt" && v) {
                        secRaw = v.toUpperCase()
                    } else if (k === "connection.autoconnect" && v) {
                        autoRaw = v
                    }
                }
                root.selectedDetails = {
                    ssid: root._inspectTargetSsid,
                    security: secRaw || "WPA2",
                    autoconnect: autoRaw !== "no"
                }
            }
        }
    }

    function fetchDetails(ssid) {
        if (!ssid || ssid.trim() === "") {
            root._inspectTargetSsid = ""
            root.selectedDetails = { ssid: "", security: "", autoconnect: true }
            return
        }
        root._inspectTargetSsid = ssid.trim()
        var prof = profileForSsid(root._inspectTargetSsid)
        detailsProc.running = false
        detailsProc.command = [
            "nmcli", "-t", "-f",
            "802-11-wireless-security.key-mgmt,connection.autoconnect",
            "connection", "show", "id", prof
        ]
        detailsProc.running = true
    }

    function setAutoconnect(ssid, enabled) {
        if (!ssid) return
        var prof = profileForSsid(ssid)
        nmActionProc.running = false
        nmActionProc.command = ["nmcli", "connection", "modify", "id", prof, "connection.autoconnect", enabled ? "yes" : "no"]
        nmActionProc.running = true
        root.selectedDetails = {
            ssid: root.selectedDetails.ssid,
            security: root.selectedDetails.security,
            autoconnect: Boolean(enabled)
        }
    }

    Process {
        id: nmActionProc
        onRunningChanged: {
            if (!running) {
                root.updateSavedWifi()
                root.rescanWifi()
                if (root._inspectTargetSsid !== "") {
                    root.fetchDetails(root._inspectTargetSsid)
                }
            }
        }
    }

    Process {
        id: nmConnectProc
        onExited: (exitCode) => {
            if (root.connectingSsid === root._procConnectSsid) {
                root.connectingSsid = ""
            }
            root.updateSavedWifi()
            root.rescanWifi()
            if (root._inspectTargetSsid !== "") {
                root.fetchDetails(root._inspectTargetSsid)
            }
        }
    }

    function connectWithPassword(ssid, password) {
        if (!ssid) return
        var target = ssid.trim()
        nmConnectProc.running = false
        root._procConnectSsid = target
        root.connectingSsid = target
        if (password && password.trim() !== "") {
            nmConnectProc.command = ["nmcli", "dev", "wifi", "connect", target, "password", password]
        } else {
            nmConnectProc.command = ["nmcli", "dev", "wifi", "connect", target]
        }
        nmConnectProc.running = true
    }

    function forgetConnection(ssid) {
        if (!ssid) return
        var target = ssid.trim()
        if (root.connectingSsid === target) {
            nmConnectProc.running = false
            root.connectingSsid = ""
        }
        var prof = profileForSsid(target)
        nmActionProc.running = false
        nmActionProc.command = ["nmcli", "connection", "delete", "id", prof]
        nmActionProc.running = true
    }

    function connectNetwork(net) {
        if (!net) return
        var target = (net.name || "").trim()
        if (net.connected) {
            if (root.connectingSsid === target) root.connectingSsid = ""
            if (wifiDevice) wifiDevice.disconnect()
        } else {
            if (target !== "") root.connectingSsid = target
            net.connect()
        }
    }
}
