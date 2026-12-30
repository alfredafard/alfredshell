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
    id: weatherPanelRoot
    required property var tabRoot
    property real bloopValue: 1.0

    Layout.fillWidth: true
    Layout.fillHeight: true
    radius: 18
    color: Qt.rgba(1, 1, 1, 0.05)
    transformOrigin: Item.Center
    scale: 0.955 + 0.045 * weatherPanelRoot.bloopValue
    transform: Translate { y: (1.0 - weatherPanelRoot.bloopValue) * 18 }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 8

        // Header: City, Day/Night Pill & Animated Refresh
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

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
                font.pixelSize: Theme.fontSize + 2
                font.weight: Font.Bold
            }

            Rectangle {
                implicitWidth: dayPhaseTxt.implicitWidth + 12
                implicitHeight: 20
                radius: 10
                color: Theme.withOpacity(Theme.colMain, 0.16)

                Text {
                    id: dayPhaseTxt
                    anchors.centerIn: parent
                    text: WeatherService.isDaytime ? "Daytime" : "Night"
                    color: Theme.colMain
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 4
                    font.weight: Font.Bold
                }
            }

            Item { Layout.fillWidth: true }

            // Refresh Button with 360° Spin Animation
            Rectangle {
                width: 28
                height: 28
                radius: 14
                color: refreshMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(1, 1, 1, 0.06)
                scale: refreshMouse.pressed ? 0.90 : 1.0
                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on scale { NumberAnimation { duration: 110 } }

                MaterialRipple { id: weatherRefreshRipple }

                Text {
                    id: weatherRefreshIcon
                    anchors.centerIn: parent
                    text: "\ue5d5" // refresh
                    color: WeatherService.loading ? Theme.colMain : Theme.colMuted
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSize + 1

                    RotationAnimation on rotation {
                        id: weatherSpinAnim
                        running: false
                        from: 0
                        to: 360
                        duration: 600
                        easing.type: Easing.OutCubic
                    }
                }

                MouseArea {
                    id: refreshMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (m) => {
                        weatherRefreshRipple.trigger(m.x, m.y)
                        weatherSpinAnim.restart()
                        WeatherService.refresh()
                    }
                }
            }
        }

        // Current Weather Hero Row
        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Text {
                text: WeatherService.conditionIcon
                color: Theme.colMain
                font.pixelSize: 48
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                RowLayout {
                    spacing: 8
                    Text {
                        text: `${WeatherService.temp}°C`
                        color: Theme.colFg
                        font.family: Theme.fontFamily
                        font.pixelSize: 30
                        font.weight: Font.Bold
                    }
                    Text {
                        text: WeatherService.conditionText
                        color: Theme.colMain
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.DemiBold
                    }
                }

                Text {
                    text: `Feels like ${WeatherService.feelsLike}°C • High ${WeatherService.tempMax}° • Low ${WeatherService.tempMin}°`
                    color: Theme.colMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize - 3
                }
            }
        }

        // ---------------------------------------------------------
        // SUNRISE & SUNSET ANIMATED TRAJECTORY ARC
        // ---------------------------------------------------------
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 66
            radius: 14
            color: Qt.rgba(1, 1, 1, 0.04)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 2

                Canvas {
                    id: sunArcCanvas
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34

                    property real animatedProgress: WeatherService.sunProgress
                    Behavior on animatedProgress {
                        NumberAnimation { duration: 650; easing.type: Easing.OutCubic }
                    }
                    onAnimatedProgressChanged: requestPaint()

                    Connections {
                        target: WeatherService
                        function onSunriseChanged() { sunArcCanvas.requestPaint() }
                        function onSunsetChanged() { sunArcCanvas.requestPaint() }
                        function onIsDaytimeChanged() { sunArcCanvas.requestPaint() }
                    }

                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)

                        var w = width
                        var h = height
                        var marginX = 20
                        var baseY = h - 5

                        // 1. Horizon Baseline
                        ctx.beginPath()
                        ctx.moveTo(marginX, baseY)
                        ctx.lineTo(w - marginX, baseY)
                        ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.12)
                        ctx.lineWidth = 1.5
                        ctx.setLineDash([3, 3])
                        ctx.stroke()
                        ctx.setLineDash([])

                        // 2. Parabolic Arc
                        var cpX = w / 2
                        var cpY = -6
                        ctx.beginPath()
                        ctx.moveTo(marginX, baseY)
                        ctx.quadraticCurveTo(cpX, cpY, w - marginX, baseY)
                        ctx.strokeStyle = Qt.rgba(Theme.colMain.r, Theme.colMain.g, Theme.colMain.b, 0.38)
                        ctx.lineWidth = 2.0
                        ctx.stroke()

                        // 3. Sun Position along Quadratic Curve
                        var t = Math.max(0.0, Math.min(1.0, animatedProgress))
                        var sunX = (1 - t) * (1 - t) * marginX + 2 * (1 - t) * t * cpX + t * t * (w - marginX)
                        var sunY = (1 - t) * (1 - t) * baseY + 2 * (1 - t) * t * cpY + t * t * baseY

                        // Sun Glow
                        ctx.beginPath()
                        ctx.arc(sunX, sunY, 7, 0, 2 * Math.PI)
                        ctx.fillStyle = Qt.rgba(Theme.colMain.r, Theme.colMain.g, Theme.colMain.b, 0.25)
                        ctx.fill()

                        // Sun Core
                        ctx.beginPath()
                        ctx.arc(sunX, sunY, 4, 0, 2 * Math.PI)
                        ctx.fillStyle = WeatherService.isDaytime ? Theme.colMain : Theme.colMuted
                        ctx.fill()
                    }
                }

                // Sunrise / Daylight / Sunset labels
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    Layout.rightMargin: 6

                    RowLayout {
                        spacing: 4
                        Text { text: "\ue518"; color: Theme.colMain; font.family: Theme.iconFontFamily; font.pixelSize: 13 }
                        Text { text: `Sunrise ${WeatherService.sunrise}`; color: Theme.colFg; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize - 4 }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: `Daylight ${WeatherService.daylightDuration}`
                        color: Theme.colMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 5
                    }

                    Item { Layout.fillWidth: true }

                    RowLayout {
                        spacing: 4
                        Text { text: `Sunset ${WeatherService.sunset}`; color: Theme.colFg; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSize - 4 }
                        Text { text: "\ue51c"; color: Theme.colMain; font.family: Theme.iconFontFamily; font.pixelSize: 13 }
                    }
                }
            }
        }

        // 6-Item Weather Metrics Grid (Humidity, Wind, UV, Pressure, Rain %, Visibility)
        GridLayout {
            Layout.fillWidth: true
            columns: 3
            columnSpacing: 6
            rowSpacing: 6

            Repeater {
                model: [
                    { icon: "\ue819", label: "Humidity", val: `${WeatherService.humidity}%` },
                    { icon: "\ue95d", label: "Wind", val: `${WeatherService.wind} km/h ${WeatherService.windDir}` },
                    { icon: "\ue430", label: "UV Index", val: `${WeatherService.uvIndex} · ${weatherPanelRoot.tabRoot.uvCategory(WeatherService.uvIndex)}` },
                    { icon: "\ue9e4", label: "Pressure", val: `${WeatherService.pressure} hPa` },
                    { icon: "\ue2bd", label: "Clouds", val: `${WeatherService.cloudCover}%` },
                    { icon: "\ue8f4", label: "Visibility", val: `${WeatherService.visibilityKm} km` }
                ]

                delegate: Rectangle {
                    id: metricCard
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    radius: 10
                    color: metricHover.hovered ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.04)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    HoverHandler { id: metricHover }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 6

                        Text {
                            text: metricCard.modelData.icon
                            color: Theme.colMain
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.fontSize
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: metricCard.modelData.label
                                color: Theme.colMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 5
                            }

                            Text {
                                Layout.fillWidth: true
                                text: metricCard.modelData.val
                                color: Theme.colFg
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 3
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
        }

        // Hourly Forecast Strip
        Text {
            visible: WeatherService.hourlyForecast.length > 0
            text: "HOURLY FORECAST"
            color: Theme.colMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize - 4
            font.weight: Font.Bold
        }

        RowLayout {
            visible: WeatherService.hourlyForecast.length > 0
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: WeatherService.hourlyForecast

                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    radius: 10
                    color: hourlyHover.hovered ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.04)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    HoverHandler { id: hourlyHover }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 1

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.time
                            color: modelData.time === "Now" ? Theme.colMain : Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 5
                            font.weight: modelData.time === "Now" ? Font.Bold : Font.Normal
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.icon
                            color: Theme.colMain
                            font.pixelSize: Theme.fontSize + 1
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: `${modelData.temp}°`
                            color: Theme.colFg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 3
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }

        // 5-Day Daily Forecast Strip
        Text {
            text: "5-DAY FORECAST"
            color: Theme.colMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize - 4
            font.weight: Font.Bold
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 6

            Repeater {
                model: WeatherService.dailyForecast

                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 58
                    Layout.maximumHeight: 68
                    radius: 10
                    color: dailyHover.hovered ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.04)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    HoverHandler { id: dailyHover }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.day
                            color: modelData.day === "Today" ? Theme.colMain : Theme.colMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 4
                            font.weight: modelData.day === "Today" ? Font.Bold : Font.Normal
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.icon
                            color: Theme.colMain
                            font.pixelSize: Theme.fontSize + 2
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: `${modelData.max}° / ${modelData.min}°`
                            color: Theme.colFg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize - 4
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }
}
