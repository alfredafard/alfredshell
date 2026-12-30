pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "."

Singleton {
    id: root

    property bool dndEnabled: Boolean(ConfigService.get("dndDefault", false))
    property alias activeToastsModel: toastsModel
    property alias historyModel: histModel
    readonly property int historyCount: histModel.count
    readonly property int activeToastsCount: toastsModel.count

    function isAppBlacklisted(appName) {
        const list = ConfigService.get("notifAppBlacklist", []) || []
        if (!list.length || !appName) return false
        const low = String(appName).toLowerCase()
        for (let i = 0; i < list.length; i++) {
            const b = String(list[i] || "").trim().toLowerCase()
            if (b && low.indexOf(b) !== -1) return true
        }
        return false
    }

    property var _nativeNotifMap: ({})

    ListModel { id: histModel }
    ListModel { id: toastsModel }

    NotificationServer {
        id: server

        onNotification: (notif) => {
            let hintPath = ""
            try {
                if (notif.hints) {
                    hintPath = notif.hints["x-file-path"] || notif.hints["image-path"] || notif.hints["image_path"] || ""
                }
            } catch (e) {}

            const resolvedFile = root._resolveFileTarget(
                hintPath,
                notif.image || "",
                notif.appIcon || "",
                notif.body || "",
                notif.summary || ""
            )

            let hasNativeAct = false
            try {
                hasNativeAct = Boolean(notif.actions && notif.actions.length > 0)
            } catch (e) {}

            root._nativeNotifMap[String(notif.id)] = notif

            const item = {
                notifId: notif.id,
                appName: String(notif.appName || "Notification"),
                appIcon: String(notif.appIcon || ""),
                summary: String(notif.summary || ""),
                body: String(notif.body || ""),
                urgency: Number(notif.urgency || 0),
                image: String(notif.image || ""),
                filePath: resolvedFile,
                hasTarget: resolvedFile !== "" || hasNativeAct,
                time: Qt.formatTime(new Date(), "hh:mm")
            }

            const maxHist = Math.max(10, Number(ConfigService.get("notifMaxHistory", 50)))
            // Insert only the new item at index 0 so existing ListView delegates stay intact
            histModel.insert(0, item)
            while (histModel.count > maxHist) {
                const removed = histModel.get(histModel.count - 1)
                const rId = removed ? removed.notifId : -1
                histModel.remove(histModel.count - 1)
                root._pruneNativeIfUnused(rId)
            }

            if (!root.dndEnabled && !root.isAppBlacklisted(item.appName)) {
                root.pushToast(item)
            }
        }
    }

    function _pruneNativeIfUnused(notifId) {
        if (notifId === undefined || notifId === null || notifId < 0) return
        for (let i = 0; i < histModel.count; i++) {
            if (histModel.get(i).notifId === notifId) return
        }
        for (let j = 0; j < toastsModel.count; j++) {
            if (toastsModel.get(j).notifId === notifId) return
        }
        delete _nativeNotifMap[String(notifId)]
    }

    function pushToast(item) {
        for (let i = 0; i < toastsModel.count; i++) {
            if (toastsModel.get(i).notifId === item.notifId) {
                toastsModel.set(i, item)
                return
            }
        }

        const maxActive = Math.max(1, Number(ConfigService.get("toastMaxActive", 2)))
        while (toastsModel.count >= maxActive) {
            const oldest = toastsModel.get(0)
            const oldId = oldest ? oldest.notifId : -1
            const nat = _nativeNotifMap[String(oldId)]
            if (nat) {
                try { nat.dismiss() } catch (e) {}
            }
            toastsModel.remove(0)
            _pruneNativeIfUnused(oldId)
        }
        toastsModel.append(item)
    }

    function dismissToastById(id) {
        for (let i = 0; i < toastsModel.count; i++) {
            if (toastsModel.get(i).notifId === id) {
                const nat = _nativeNotifMap[String(id)]
                if (nat) {
                    try { nat.dismiss() } catch (e) {}
                }
                toastsModel.remove(i)
                _pruneNativeIfUnused(id)
                return
            }
        }
    }

    function dismissToast() {
        if (toastsModel.count > 0) {
            dismissToastById(toastsModel.get(0).notifId)
        }
    }

    function dismissAllToasts() {
        while (toastsModel.count > 0) {
            const row = toastsModel.get(0)
            const id = row ? row.notifId : -1
            const nat = _nativeNotifMap[String(id)]
            if (nat) {
                try { nat.dismiss() } catch (e) {}
            }
            toastsModel.remove(0)
            _pruneNativeIfUnused(id)
        }
    }

    function dismissHistoryItem(id) {
        for (let i = 0; i < histModel.count; i++) {
            if (histModel.get(i).notifId === id) {
                histModel.remove(i)
                break
            }
        }
        dismissToastById(id)
        _pruneNativeIfUnused(id)
    }

    function clearHistory() {
        histModel.clear()
        dismissAllToasts()
        _nativeNotifMap = ({})
    }

    function toggleDnd() {
        root.dndEnabled = !root.dndEnabled
    }

    function _cleanFileCandidate(raw, allowNoExt) {
        if (!raw) return ""
        let p = String(raw).trim()
        if (p.startsWith("file://")) p = decodeURIComponent(p.slice(7))
        if (p.startsWith("~/")) p = Quickshell.env("HOME") + p.slice(1)
        if (!p.startsWith("/")) return ""
        if (p.endsWith("/")) return ""
        if (p.startsWith("/usr/share/icons/") || p.startsWith("/usr/share/pixmaps/")
                || p.indexOf("/.local/share/icons/") !== -1 || p.indexOf("/.icons/") !== -1) {
            return ""
        }
        if (!allowNoExt) {
            const base = p.slice(p.lastIndexOf("/") + 1)
            if (!/\.[A-Za-z0-9]{1,10}$/.test(base)) return ""
        }
        return p
    }

    function _resolveFileTarget(hintPath, image, appIcon, body, summary) {
        const hPath = _cleanFileCandidate(hintPath, true)
        if (hPath !== "") return hPath

        const imgPath = _cleanFileCandidate(image, true)
        if (imgPath !== "") return imgPath

        const iconPath = _cleanFileCandidate(appIcon, true)
        if (iconPath !== "") return iconPath

        const text = (body || "") + " " + (summary || "")
        const regex = /(?:file:\/\/)?((?:~\/|\/(?:home|tmp|mnt|media|run)\/)[^\s"'<>]+)/g
        let match
        while ((match = regex.exec(text)) !== null) {
            if (match[1]) {
                const found = _cleanFileCandidate(match[1].replace(/[.,;:!?)]+$/, ""), false)
                if (found !== "") return found
            }
        }
        return ""
    }

    function openNotificationTarget(item) {
        if (!item) return false
        const target = item.filePath || ""
        if (target !== "") {
            Quickshell.execDetached(["xdg-open", target])
            return true
        }
        const nid = item.notifId !== undefined ? item.notifId : item.id
        const nat = _nativeNotifMap[String(nid)]
        if (nat && nat.actions) {
            try {
                const acts = nat.actions
                for (let i = 0; i < acts.length; i++) {
                    if (acts[i].identifier === "default") {
                        acts[i].invoke()
                        return true
                    }
                }
                if (acts.length > 0) {
                    acts[0].invoke()
                    return true
                }
            } catch (e) {}
        }
        return false
    }
}
