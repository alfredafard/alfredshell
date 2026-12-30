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
    property real bloopValue: 1.0

    id: weatherCard
    Layout.fillWidth: true
    Layout.fillHeight: true
    radius: 18
    color: weatherMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.05)
    border.width: 0
    Behavior on color { ColorAnimation { duration: 140 } }
    transformOrigin: Item.Center
    scale: 0.955 + 0.045 * weatherCard.bloopValue
    transform: Translate { y: (1.0 - weatherCard.bloopValue) * 18 }

    MaterialRipple { id: weatherRipple }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 8

        // Header Row: City, Condition, and Min/Max
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: "\ue0c8" // location_on
                color: Theme.colMain
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSize + 2
            }

            Text {
                text: WeatherService.city
                color: Theme.colFg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 1
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                text: `• ${WeatherService.conditionText}`
                color: Theme.colMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
                elide: Text.ElideRight
            }

            Item { Layout.fillWidth: true }

            Text {
                text: `${WeatherService.tempMin}° / ${WeatherService.tempMax}°`
                color: Theme.colFg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
                font.weight: Font.Medium
            }
        }

        // Hero Row: Current Weather Details & Mini Sunrise/Sunset Trajectory Arc
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: WeatherService.conditionIcon
                color: Theme.colMain
                font.pixelSize: 42
            }

            ColumnLayout {
                spacing: 1

                Text {
                    text: `${WeatherService.temp}°C`
                    color: Theme.colFg
                    font.family: Theme.fontFamily
                    font.pixelSize: 28
                    font.weight: Font.Bold
                }

                Text {
                    text: `Feels like ${WeatherService.feelsLike}°C`
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 2
                }
            }

            Item { Layout.fillWidth: true }

            // Mini Sunrise & Sunset Trajectory Arc Box (like Calendar tab, compact)
            Rectangle {
                Layout.preferredWidth: 170
                Layout.preferredHeight: 52
                radius: 10
                color: Qt.rgba(1, 1, 1, 0.04)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 1

                    Canvas {
                        id: miniSunArcCanvas
                        Layout.fillWidth: true
                        Layout.preferredHeight: 26

                        Connections {
                            target: WeatherService
                            function onSunriseChanged() { miniSunArcCanvas.requestPaint() }
                            function onSunsetChanged() { miniSunArcCanvas.requestPaint() }
                            function onSunProgressChanged() { miniSunArcCanvas.requestPaint() }
                        }

                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.clearRect(0, 0, width, height)

                            var w = width
                            var h = height
                            var marginX = 14
                            var baseY = h - 4

                            // 1. Baseline
                            ctx.beginPath()
                            ctx.moveTo(marginX, baseY)
                            ctx.lineTo(w - marginX, baseY)
                            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.12)
                            ctx.lineWidth = 1.0
                            ctx.setLineDash([2, 2])
                            ctx.stroke()
                            ctx.setLineDash([])

                            // 2. Parabolic Arc
                            var cpX = w / 2
                            var cpY = -4
                            ctx.beginPath()
                            ctx.moveTo(marginX, baseY)
                            ctx.quadraticCurveTo(cpX, cpY, w - marginX, baseY)
                            ctx.strokeStyle = Qt.rgba(Theme.colMain.r, Theme.colMain.g, Theme.colMain.b, 0.40)
                            ctx.lineWidth = 1.5
                            ctx.stroke()

                            // 3. Sun Position
                            var t = Math.max(0.0, Math.min(1.0, WeatherService.sunProgress))
                            var sunX = (1 - t) * (1 - t) * marginX + 2 * (1 - t) * t * cpX + t * t * (w - marginX)
                            var sunY = (1 - t) * (1 - t) * baseY + 2 * (1 - t) * t * cpY + t * t * baseY

                            // Glow
                            ctx.beginPath()
                            ctx.arc(sunX, sunY, 5.5, 0, 2 * Math.PI)
                            ctx.fillStyle = Qt.rgba(Theme.colMain.r, Theme.colMain.g, Theme.colMain.b, 0.25)
                            ctx.fill()

                            // Sun Core
                            ctx.beginPath()
                            ctx.arc(sunX, sunY, 3, 0, 2 * Math.PI)
                            ctx.fillStyle = WeatherService.isDaytime ? Theme.colMain : Theme.colMuted
                            ctx.fill()
                        }
                    }

                    // Sunrise / Sunset Labels
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        Layout.rightMargin: 6

                        RowLayout {
                            spacing: 3
                            Text { text: "\ue518"; color: Theme.colMain; font.family: Theme.iconFontFamily; font.pixelSize: 11 }
                            Text { text: WeatherService.sunrise; color: Theme.colFg; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize - 4 }
                        }

                        Item { Layout.fillWidth: true }

                        RowLayout {
                            spacing: 3
                            Text { text: WeatherService.sunset; color: Theme.colFg; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize - 4 }
                            Text { text: "\ue51c"; color: Theme.colMain; font.family: Theme.iconFontFamily; font.pixelSize: 11 }
                        }
                    }
                }
            }
        }

        // 5-Day Daily Forecast Strip (Balanced margins & vertical centering)
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            spacing: 8
            visible: WeatherService.dailyForecast.length > 0

            Repeater {
                model: WeatherService.dailyForecast.slice(0, 5)

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    radius: 10
                    color: Qt.rgba(1, 1, 1, 0.04)

                    ColumnLayout {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: 3
                        spacing: 2

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.day
                            color: Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 4
                            font.weight: Font.Medium
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.icon
                            color: Theme.colMain
                            font.pixelSize: 14
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: `${modelData.max}°/${modelData.min}°`
                            color: Theme.colFg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 4
                        }
                    }
                }
            }
        }

        // Summary Pills (Humidity, Wind Speed, Day Time / Night Time with space)
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                radius: 8
                color: Qt.rgba(1, 1, 1, 0.04)
                RowLayout {
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "\ue819"; color: Theme.colMain; font.family: Theme.iconFontFamily; font.pixelSize: 12 }
                    Text { text: `Humidity ${WeatherService.humidity}%`; color: Theme.colFg; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize - 3 }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                radius: 8
                color: Qt.rgba(1, 1, 1, 0.04)
                RowLayout {
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "\ue95d"; color: Theme.colMain; font.family: Theme.iconFontFamily; font.pixelSize: 12 }
                    Text { text: `Wind ${WeatherService.wind} km/h`; color: Theme.colFg; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize - 3 }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                radius: 8
                color: Qt.rgba(1, 1, 1, 0.04)
                RowLayout {
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: WeatherService.isDaytime ? "\ue430" : "\ue51c"; color: Theme.colMain; font.family: Theme.iconFontFamily; font.pixelSize: 12 }
                    Text { text: WeatherService.isDaytime ? "Day Time" : "Night Time"; color: Theme.colFg; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize - 3 }
                }
            }
        }
    }

    MouseArea {
        id: weatherMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: (m) => {
            weatherRipple.trigger(m.x, m.y)
            Barmenu.open("calendar")
        }
    }
}
