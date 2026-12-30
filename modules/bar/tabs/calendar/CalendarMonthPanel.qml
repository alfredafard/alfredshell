pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../../../../"
import "../../../../functions"
import "../../../../services"
import "../../../../functions/Jalali.js" as Jalali

Rectangle {
    id: panelRoot
    required property var tabRoot
    property real bloopValue: 1.0

    function playMonthTransition() {
        monthTransitionAnim.restart()
    }

    Layout.preferredWidth: 398
    Layout.fillHeight: true
    radius: 18
    color: Qt.rgba(1, 1, 1, 0.05)
    transformOrigin: Item.Center
    scale: 0.96 + 0.04 * panelRoot.bloopValue
    transform: Translate { y: (1.0 - panelRoot.bloopValue) * 14 }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        // Month / Year Navigation Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            ColumnLayout {
                spacing: 1

                Text {
                    id: monthHeaderLabel
                    text: `${panelRoot.tabRoot.monthNames[panelRoot.tabRoot.viewDate.getMonth()]} ${panelRoot.tabRoot.viewDate.getFullYear()}`
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 2
                    font.weight: Font.Bold
                }

                Text {
                    visible: Boolean(ConfigService.get("showJalaliDate", false))
                    text: Jalali.formatJalali(panelRoot.tabRoot.selectedDate, "en")
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.max(10, Theme.fontSize - 3)
                }
            }

            Item { Layout.fillWidth: true }

            // Reset today button
            Rectangle {
                width: 28
                height: 28
                radius: 14
                color: todayMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(1, 1, 1, 0.06)
                scale: todayMouse.pressed ? 0.90 : 1.0
                Behavior on color { ColorAnimation { duration: 130 } }
                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                MaterialRipple { id: todayRipple }

                Text {
                    anchors.centerIn: parent
                    text: "\ue8df" // today
                    color: Theme.colFg
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSize
                }

                MouseArea {
                    id: todayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (m) => {
                        todayRipple.trigger(m.x, m.y)
                        panelRoot.tabRoot.resetToToday()
                    }
                }
            }

            // Prev Month
            Rectangle {
                width: 28
                height: 28
                radius: 14
                color: prevM.containsMouse ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(1, 1, 1, 0.06)
                scale: prevM.pressed ? 0.90 : 1.0
                Behavior on color { ColorAnimation { duration: 130 } }
                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                MaterialRipple { id: prevMRipple }

                Text {
                    anchors.centerIn: parent
                    text: "\ue5cb" // chevron_left
                    color: Theme.colFg
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSize + 1
                }

                MouseArea {
                    id: prevM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (m) => {
                        prevMRipple.trigger(m.x, m.y)
                        panelRoot.tabRoot.changeMonth(-1)
                    }
                }
            }

            // Next Month
            Rectangle {
                width: 28
                height: 28
                radius: 14
                color: nextM.containsMouse ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(1, 1, 1, 0.06)
                scale: nextM.pressed ? 0.90 : 1.0
                Behavior on color { ColorAnimation { duration: 130 } }
                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                MaterialRipple { id: nextMRipple }

                Text {
                    anchors.centerIn: parent
                    text: "\ue5cc" // chevron_right
                    color: Theme.colFg
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSize + 1
                }

                MouseArea {
                    id: nextM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (m) => {
                        nextMRipple.trigger(m.x, m.y)
                        panelRoot.tabRoot.changeMonth(1)
                    }
                }
            }
        }

        // Days of week header
        Row {
            Layout.fillWidth: true
            Repeater {
                model: panelRoot.tabRoot.dayNames
                delegate: Item {
                    required property var modelData
                    width: parent.width / 7
                    height: 20

                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 4
                        font.weight: Font.DemiBold
                    }
                }
            }
        }

        // 42-cell Calendar Grid with Smooth Month Slide & Fade
        Item {
            id: calGridViewport
            Layout.fillWidth: true
            Layout.preferredHeight: 180
            clip: true

            ParallelAnimation {
                id: monthTransitionAnim
                NumberAnimation {
                    target: calendarGrid
                    property: "x"
                    from: panelRoot.tabRoot.monthSlideDir * 24
                    to: 0
                    duration: 240
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: calendarGrid
                    property: "opacity"
                    from: 0.25
                    to: 1.0
                    duration: 220
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: monthHeaderLabel
                    property: "opacity"
                    from: 0.35
                    to: 1.0
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }

            Grid {
                id: calendarGrid
                width: parent.width
                height: parent.height
                columns: 7
                rows: 6

                readonly property int currentYear: panelRoot.tabRoot.viewDate.getFullYear()
                readonly property int currentMonth: panelRoot.tabRoot.viewDate.getMonth()
                readonly property int totalDays: panelRoot.tabRoot.daysInMonth(currentYear, currentMonth)
                readonly property int startDay: panelRoot.tabRoot.firstWeekday(currentYear, currentMonth)
                readonly property date todayDate: panelRoot.tabRoot.todayDate

                Repeater {
                    model: 42

                    delegate: Item {
                        id: dayCell
                        required property int index
                        width: calendarGrid.width / 7
                        height: calendarGrid.height / 6

                        readonly property date cellDate: new Date(calendarGrid.currentYear, calendarGrid.currentMonth, index - calendarGrid.startDay + 1)
                        readonly property int dayNumber: cellDate.getDate()
                        readonly property int cellMonth: cellDate.getMonth()
                        readonly property int cellYear: cellDate.getFullYear()

                        readonly property bool isCurrentMonth: index >= calendarGrid.startDay && index < calendarGrid.startDay + calendarGrid.totalDays
                        readonly property bool isToday:
                            dayNumber === calendarGrid.todayDate.getDate() &&
                            cellMonth === calendarGrid.todayDate.getMonth() &&
                            cellYear === calendarGrid.todayDate.getFullYear()

                        readonly property bool isSelected:
                            dayNumber === panelRoot.tabRoot.selectedDate.getDate() &&
                            cellMonth === panelRoot.tabRoot.selectedDate.getMonth() &&
                            cellYear === panelRoot.tabRoot.selectedDate.getFullYear()

                        readonly property string cellDateStr: Qt.formatDate(cellDate, "yyyy-MM-dd")
                        readonly property bool hasNotes: {
                            var _rev = CalendarNotesService.revision
                            return CalendarNotesService.hasNotes(cellDateStr)
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 28
                            height: 28
                            radius: 14
                            color: dayCell.isSelected
                                 ? Theme.colMain
                                 : (dayCell.isToday
                                    ? Theme.withOpacity(Theme.colMain, 0.22)
                                    : (cellMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent"))
                            scale: cellMouse.pressed
                                 ? 0.88
                                 : (dayCell.isSelected ? 1.06 : (cellMouse.containsMouse ? 1.04 : 1.0))

                            Behavior on color { ColorAnimation { duration: 160 } }
                            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                            MaterialRipple { id: cellRipple; rippleColor: Theme.withOpacity(Theme.colMain, 0.28) }

                            Text {
                                anchors.centerIn: parent
                                text: dayCell.dayNumber
                                color: dayCell.isSelected
                                     ? Theme.colOnMain
                                     : (dayCell.isToday
                                        ? Theme.colMain
                                        : (dayCell.isCurrentMonth ? Theme.colFg : Theme.withOpacity(Theme.colMuted, 0.35)))
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 2
                                font.weight: (dayCell.isSelected || dayCell.isToday) ? Font.Bold : Font.Normal
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }

                            // Note dot indicator
                            Rectangle {
                                visible: dayCell.hasNotes && !dayCell.isSelected
                                width: 4
                                height: 4
                                radius: 2
                                color: Theme.colMain
                                opacity: dayCell.isCurrentMonth ? 1.0 : 0.45
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 2
                            }
                        }

                        MouseArea {
                            id: cellMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (m) => {
                                cellRipple.trigger(m.x, m.y)
                                var target = dayCell.cellDate
                                panelRoot.tabRoot.selectedDate = target
                                if (!dayCell.isCurrentMonth) {
                                    var curYM = calendarGrid.currentYear * 12 + calendarGrid.currentMonth
                                    var tgtYM = target.getFullYear() * 12 + target.getMonth()
                                    panelRoot.tabRoot.monthSlideDir = tgtYM >= curYM ? 1 : -1
                                    panelRoot.tabRoot.viewDate = new Date(target.getFullYear(), target.getMonth(), 1)
                                    monthTransitionAnim.restart()
                                }
                            }
                        }
                    }
                }
            }
        }

        // Divider line
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Qt.rgba(1, 1, 1, 0.08)
        }

        // ---------------------------------------------------------
        // DAILY NOTES / TASKS SECTION
        // ---------------------------------------------------------
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: `Notes • ${Qt.formatDate(panelRoot.tabRoot.selectedDate, "MMM d")}`
                color: Theme.colFg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
                font.weight: Font.DemiBold
            }

            Rectangle {
                implicitWidth: Math.max(20, calNotesBadgeTxt.implicitWidth + 10)
                implicitHeight: 18
                radius: 9
                color: panelRoot.tabRoot.selectedNotes.length > 0 ? Theme.withOpacity(Theme.colMain, 0.20) : Qt.rgba(1, 1, 1, 0.07)

                Text {
                    id: calNotesBadgeTxt
                    anchors.centerIn: parent
                    text: `${panelRoot.tabRoot.selectedNotes.length}`
                    color: panelRoot.tabRoot.selectedNotes.length > 0 ? Theme.colMain : Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 4
                    font.weight: Font.Bold
                }
            }

            Item { Layout.fillWidth: true }
        }

        // Notes List with Entrance / Remove / Displaced Transitions
        ListView {
            id: notesList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 5
            model: panelRoot.tabRoot.selectedNotes
            visible: panelRoot.tabRoot.selectedNotes.length > 0

            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "x"; from: -16; to: 0; duration: 220; easing.type: Easing.OutCubic }
                }
            }
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; to: 0; duration: 150 }
                    NumberAnimation { property: "x"; to: 20; duration: 150 }
                }
            }
            displaced: Transition {
                NumberAnimation { properties: "x,y"; duration: 200; easing.type: Easing.OutCubic }
            }

            delegate: Rectangle {
                id: noteDelegate
                required property var modelData
                required property int index

                width: notesList.width
                height: Math.max(32, noteRow.implicitHeight + 12)
                radius: 9
                color: noteHover.hovered ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.05)
                Behavior on color { ColorAnimation { duration: 120 } }

                HoverHandler {
                    id: noteHover
                }

                RowLayout {
                    id: noteRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 10
                    anchors.rightMargin: 6
                    spacing: 8

                    Rectangle {
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: 6
                        width: 5
                        height: 5
                        radius: 2.5
                        color: Theme.colMain
                    }

                    Text {
                        id: noteBodyTxt
                        Layout.fillWidth: true
                        text: modelData
                        color: Theme.colFg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 3
                        wrapMode: Text.Wrap
                        lineHeight: 1.25
                        horizontalAlignment: Text.AlignLeft
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignTop
                        width: 22
                        height: 22
                        radius: 11
                        color: delMouse.pressed ? Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.25) : (delMouse.containsMouse ? Qt.rgba(Theme.colError.r, Theme.colError.g, Theme.colError.b, 0.14) : "transparent")
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Text {
                            anchors.centerIn: parent
                            text: "\ue5cd" // close
                            color: delMouse.containsMouse ? Theme.colError : Theme.colMuted
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: delMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: CalendarNotesService.removeNote(panelRoot.tabRoot.selectedDateStr, index)
                        }
                    }
                }
            }
        }

        // Empty notes notice
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: panelRoot.tabRoot.selectedNotes.length === 0

            Text {
                anchors.centerIn: parent
                text: "No notes for this date"
                color: Theme.colMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 3
            }
        }

        // Add note input row (Borderless)
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                radius: 11
                color: noteInput.activeFocus ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.07)
                Behavior on color { ColorAnimation { duration: 130 } }

                TextInput {
                    id: noteInput
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.colFg
                    selectionColor: Theme.colMain
                    selectedTextColor: Theme.colOnMain
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 3
                    selectByMouse: true
                    activeFocusOnPress: true
                    clip: true

                    Text {
                        text: "Add a note or task..."
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 3
                        visible: !noteInput.text && !noteInput.activeFocus
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    onAccepted: {
                        if (text.trim() !== "") {
                            CalendarNotesService.addNote(panelRoot.tabRoot.selectedDateStr, text.trim())
                            text = ""
                        }
                    }
                }
            }

            // Add Button (+)
            Rectangle {
                width: 34
                height: 34
                radius: 11
                color: addNoteMouse.pressed ? Qt.darker(Theme.colMain, 1.15) : addNoteMouse.containsMouse ? Theme.colMain : Theme.withOpacity(Theme.colMain, 0.88)
                scale: addNoteMouse.pressed ? 0.92 : 1.0
                Behavior on color { ColorAnimation { duration: 100 } }
                Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

                MaterialRipple { id: addNoteRipple }

                Text {
                    anchors.centerIn: parent
                    text: "\ue145" // add
                    color: Theme.colOnMain
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSize + 1
                }

                MouseArea {
                    id: addNoteMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (m) => {
                        addNoteRipple.trigger(m.x, m.y)
                        if (noteInput.text.trim() !== "") {
                            CalendarNotesService.addNote(panelRoot.tabRoot.selectedDateStr, noteInput.text.trim())
                            noteInput.text = ""
                        } else {
                            noteInput.forceActiveFocus()
                        }
                    }
                }
            }
        }
    }
}
