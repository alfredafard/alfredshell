pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../"
import "../../../functions"
import "../../../services"
import "calendar"
import "../../../functions/Jalali.js" as Jalali

Item {
    id: root

    property date viewDate: new Date()
    property date selectedDate: new Date()
    property int monthSlideDir: 1
    property string _lastTodayStr: Qt.formatDate(new Date(), "yyyy-MM-dd")

    Spring {
        id: leftBloopSpring
        open: true
        bloopZeta: 0.54
        stiffness: 300
        epsilon: 0.002
        vEpsilon: 0.01
        target: 1.0
        Component.onCompleted: snap(1.0)
    }

    Spring {
        id: rightBloopSpring
        open: true
        bloopZeta: 0.50
        stiffness: 265
        epsilon: 0.002
        vEpsilon: 0.01
        target: 1.0
        Component.onCompleted: snap(1.0)
    }

    Timer {
        id: rightStaggerTimer
        interval: 40
        repeat: false
        onTriggered: {
            rightBloopSpring.target = 1.0
            rightBloopSpring.snap(0.0)
        }
    }

    function playCalBloop() {
        leftBloopSpring.target = 1.0
        leftBloopSpring.snap(0.0)
        rightBloopSpring.park(0.0)
        rightStaggerTimer.restart()
    }

    readonly property string selectedDateStr: Qt.formatDate(selectedDate, "yyyy-MM-dd")
    readonly property var selectedNotes: {
        var _rev = CalendarNotesService.revision
        return CalendarNotesService.notesForDate(selectedDateStr)
    }

    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    readonly property string weekStartsOn: String(ConfigService.get("weekStartsOn", "sun"))
    readonly property var dayNames: weekStartsOn === "mon" ? ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                                  : (weekStartsOn === "sat" ? ["Sa", "Su", "Mo", "Tu", "We", "Th", "Fr"]
                                  : ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"])

    function daysInMonth(year, month) {
        return new Date(year, month + 1, 0).getDate()
    }

    function firstWeekday(year, month) {
        const d = new Date(year, month, 1).getDay()
        if (root.weekStartsOn === "mon") return (d + 6) % 7
        if (root.weekStartsOn === "sat") return (d + 1) % 7
        return d
    }

    readonly property date todayDate: calClock.date

    function changeMonth(offset) {
        if (offset === 0) return
        monthSlideDir = offset > 0 ? 1 : -1
        root.viewDate = new Date(root.viewDate.getFullYear(), root.viewDate.getMonth() + offset, 1)
        monthPanel.playMonthTransition()
    }

    function resetToToday() {
        var now = new Date()
        var curYM = root.viewDate.getFullYear() * 12 + root.viewDate.getMonth()
        var nowYM = now.getFullYear() * 12 + now.getMonth()
        monthSlideDir = nowYM >= curYM ? 1 : -1
        root.viewDate = new Date(now.getFullYear(), now.getMonth(), 1)
        root.selectedDate = now
        if (curYM !== nowYM) {
            monthPanel.playMonthTransition()
        }
    }

    function uvCategory(uv) {
        if (uv <= 2) return "Low"
        if (uv <= 5) return "Moderate"
        if (uv <= 7) return "High"
        return "Very High"
    }

    Component.onCompleted: {
        WeatherService.refreshSunProgress()
    }

    SystemClock {
        id: calClock
        precision: SystemClock.Minutes
        onDateChanged: root.syncDayRollover()
    }

    function syncDayRollover() {
        const now = calClock.date
        const newTodayStr = Qt.formatDate(now, "yyyy-MM-dd")
        if (newTodayStr !== root._lastTodayStr) {
            const selStr = Qt.formatDate(root.selectedDate, "yyyy-MM-dd")
            const oldYear = Number(root._lastTodayStr.slice(0, 4))
            const oldMonth = Number(root._lastTodayStr.slice(5, 7)) - 1
            const wasViewingOldMonth = (root.viewDate.getFullYear() * 12 + root.viewDate.getMonth()) === (oldYear * 12 + oldMonth)

            if (selStr === root._lastTodayStr || !Barmenu.isOpen || Barmenu.currentTab !== "calendar") {
                root.selectedDate = now
            }
            if (wasViewingOldMonth) {
                root.viewDate = new Date(now.getFullYear(), now.getMonth(), 1)
            }
            root._lastTodayStr = newTodayStr
        }
    }

    Connections {
        target: Barmenu
        function onIsOpenChanged() {
            if (Barmenu.isOpen && Barmenu.currentTab === "calendar") {
                root.syncDayRollover()
                WeatherService.refreshSunProgress()
                root.playCalBloop()
            }
        }
        function onCurrentTabChanged() {
            if (Barmenu.isOpen && Barmenu.currentTab === "calendar") {
                root.syncDayRollover()
                WeatherService.refreshSunProgress()
                root.playCalBloop()
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 14

        CalendarMonthPanel {
            id: monthPanel
            tabRoot: root
            bloopValue: leftBloopSpring.value
        }
        CalendarWeatherPanel {
            tabRoot: root
            bloopValue: rightBloopSpring.value
        }
    }
}
