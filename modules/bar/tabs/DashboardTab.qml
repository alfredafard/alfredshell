pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../../../"
import "../../../functions"
import "../../../services"
import "dashboard"

Item {
    id: root

    property string currentTime: Qt.formatTime(new Date(), "hh:mm")
    property string currentDate: Qt.formatDate(new Date(), "dddd, MMMM d")
    property date now: new Date()

    Spring {
        id: topBloopSpring
        open: true
        bloopZeta: 0.54
        stiffness: 300
        epsilon: 0.002
        vEpsilon: 0.01
        target: 1.0
        Component.onCompleted: snap(1.0)
    }

    Spring {
        id: botBloopSpring
        open: true
        bloopZeta: 0.50
        stiffness: 265
        epsilon: 0.002
        vEpsilon: 0.01
        target: 1.0
        Component.onCompleted: snap(1.0)
    }

    Timer {
        id: botStaggerTimer
        interval: 40
        repeat: false
        onTriggered: {
            botBloopSpring.target = 1.0
            botBloopSpring.snap(0.0)
        }
    }

    function playDashBloop() {
        topBloopSpring.target = 1.0
        topBloopSpring.snap(0.0)
        botBloopSpring.park(0.0)
        botStaggerTimer.restart()
    }

    function syncClock() {
        root.now = new Date()
        root.currentTime = Qt.formatTime(root.now, "hh:mm")
        root.currentDate = Qt.formatDate(root.now, "dddd, MMMM d")
        analogCard.repaintClock()
    }

    Connections {
        target: Barmenu
        function onIsOpenChanged() {
            if (Barmenu.isOpen && (Barmenu.currentTab === "dashboard" || Barmenu.currentTab === "clock")) {
                root.syncClock()
                root.playDashBloop()
            }
        }
        function onCurrentTabChanged() {
            if (Barmenu.isOpen && (Barmenu.currentTab === "dashboard" || Barmenu.currentTab === "clock")) {
                root.syncClock()
                root.playDashBloop()
            }
        }
    }

    Timer {
        interval: 1000
        running: Barmenu.isOpen && (Barmenu.currentTab === "dashboard" || Barmenu.currentTab === "clock")
        repeat: true
        onTriggered: root.syncClock()
    }

    readonly property bool hasTodayNotes: CalendarNotesService.todayNotes.length > 0

    function getGreeting() {
        var h = root.now.getHours()
        if (h >= 5 && h < 12) return "Good Morning"
        if (h >= 12 && h < 17) return "Good Afternoon"
        if (h >= 17 && h < 21) return "Good Evening"
        return "Good Night"
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        // =============================================================
        // LEFT COLUMN: Analog Clock Square (Top) + Media Player (Bottom)
        // =============================================================
        ColumnLayout {
            Layout.preferredWidth: 260
            Layout.maximumWidth: 260
            Layout.minimumWidth: 260
            Layout.fillHeight: true
            spacing: 12

            AnalogClockCard { id: analogCard; tabRoot: root; bloopValue: topBloopSpring.value }
            DashboardMediaCard { bloopValue: botBloopSpring.value }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12
            DashboardClockNotesCard { tabRoot: root; bloopValue: topBloopSpring.value }
            DashboardWeatherCard { bloopValue: botBloopSpring.value }
        }
    }
}
