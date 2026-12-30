pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../services"

Singleton {
    id: root

    readonly property int tabBarHeight: 56

    readonly property int minW: 420
    readonly property int minH: 260

    readonly property int maxW: {
        let m = minW
        for (let i = 0; i < tabs.length; i++)
            if (typeof tabs[i].w === "number" && tabs[i].w > m) m = tabs[i].w
        return m
    }

    readonly property var _allTabs: ({
        "dashboard": { name: "dashboard", icon: "\ue871", label: "Dashboard",      w: 780, h: 580 },
        "control":   { name: "control",   icon: "\ue043", label: "Control Center", w: 860, h: 540 },
        "media":     { name: "media",     icon: "\ue030", label: "Media Player",   w: 760, h: 490 },
        "calendar":  { name: "calendar",  icon: "\ue935", label: "Calendar",       w: 860, h: 560 }
    })

    readonly property var tabs: {
        const order = ConfigService.get("barmenuTabs", ["dashboard", "control", "media", "calendar"]) || ["dashboard", "control", "media", "calendar"]
        const disabled = ConfigService.get("barmenuDisabledTabs", []) || []
        const out = []
        for (let i = 0; i < order.length; i++) {
            const id = order[i]
            if (root._allTabs[id] && disabled.indexOf(id) === -1) {
                out.push(root._allTabs[id])
            }
        }
        return out.length > 0 ? out : [root._allTabs["dashboard"]]
    }

    property bool isOpen: false
    property bool pointerInMenu: false
    property bool pointerInHotspot: false
    property bool pointerInBar: false
    property string currentTab: "dashboard"

    function tabIndex(name) {
        for (let i = 0; i < tabs.length; i++)
            if (tabs[i].name === name) return i
        return -1
    }

    function tabData(name) {
        const i = tabIndex(name)
        return i >= 0 ? tabs[i] : tabs[0]
    }

    function toggle(tab) {
        const targetTab = tab || "dashboard"
        if (isOpen && currentTab === targetTab) close()
        else open(targetTab)
    }

    function open(tab) {
        const targetTab = tab || "dashboard"
        if (isOpen && currentTab === targetTab) return
        currentTab = targetTab
        isOpen = true
    }

    function close() {
        if (!isOpen) return
        isOpen = false
    } 
}
