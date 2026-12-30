pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "."

Singleton {
    id: root

    property string city: ConfigService.weatherCity || "Tehran"
    property real temp: 20
    property real feelsLike: 20
    property int humidity: 50
    property real wind: 5
    property string windDir: "N"
    property int pressure: 1013
    property int cloudCover: 0
    property int uvIndex: 0
    property int precipChance: 0
    property int visibilityKm: 10
    property int weatherCode: 0
    property real tempMin: 12
    property real tempMax: 24
    property string sunrise: "06:30"
    property string sunset: "17:30"
    property string daylightDuration: "11h 00m"
    property real sunProgress: 0.5
    property bool isDaytime: true
    property var dailyForecast: []
    property var hourlyForecast: []
    property bool loading: false
    property bool hasError: false
    property double _lastSunriseMs: 0
    property double _lastSunsetMs: 0
    property string _cachedCity: ""
    property string _cachedLat: ""
    property string _cachedLon: ""
    property int _retryCount: 0
    readonly property int _maxRetries: 6

    readonly property bool isFahrenheit: (ConfigService.tempUnit || "").toLowerCase() === "fahrenheit"
    readonly property string tempUnitSymbol: isFahrenheit ? "°F" : "°C"

    Connections {
        target: ConfigService
        function onWeatherCityChanged() {
            root._cachedCity = ""
            root._cachedLat = ""
            root._cachedLon = ""
            root.refresh()
        }
        function onTempUnitChanged() {
            root.refresh()
        }
    }

    function degToCompass(deg) {
        if (deg === undefined || deg === null || isNaN(deg)) return "N"
        const dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        return dirs[Math.round(((deg % 360) + 360) % 360 / 45) % 8]
    }

    function refreshSunProgress() {
        if (_lastSunriseMs <= 0 || _lastSunsetMs <= _lastSunriseMs) return
        const nowTime = new Date().getTime()
        if (nowTime >= _lastSunriseMs && nowTime <= _lastSunsetMs) {
            root.isDaytime = true
            root.sunProgress = Math.max(0, Math.min(1, (nowTime - _lastSunriseMs) / (_lastSunsetMs - _lastSunriseMs)))
        } else {
            root.isDaytime = false
            root.sunProgress = nowTime < _lastSunriseMs ? 0.0 : 1.0
        }
    }

    function getConditionText(code) {
        switch (code) {
            case 0: return "Clear Sky"
            case 1: return "Mainly Clear"
            case 2: return "Partly Cloudy"
            case 3: return "Overcast"
            case 45: case 48: return "Foggy"
            case 51: case 53: case 55: return "Drizzle"
            case 61: case 63: case 65: return "Rainy"
            case 71: case 73: case 75: return "Snowy"
            case 80: case 81: case 82: return "Rain Showers"
            case 95: case 96: case 99: return "Thunderstorm"
            default: return "Clear"
        }
    }

    function getConditionIcon(code) {
        switch (code) {
            case 0: return "󰖙" // sun
            case 1: case 2: return "󰖕" // partly cloudy
            case 3: return "󰖐" // overcast / cloud
            case 45: case 48: return "󰖑" // fog
            case 51: case 53: case 55: return "󰖗" // drizzle
            case 61: case 63: case 65: return "󰖖" // rain
            case 71: case 73: case 75: return "󰖘" // snow
            case 80: case 81: case 82: return "󰖖" // showers
            case 95: case 96: case 99: return "󰖓" // storm
            default: return "󰖕"
        }
    }

    readonly property string conditionText: getConditionText(weatherCode)
    readonly property string conditionIcon: getConditionIcon(weatherCode)

    Process {
        id: fetchProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false
                try {
                    const data = JSON.parse(this.text.trim())
                    if (data && data.latitude !== undefined && data.longitude !== undefined) {
                        root._cachedCity = root.city
                        root._cachedLat = String(data.latitude)
                        root._cachedLon = String(data.longitude)
                    }
                    if (data && data.current) {
                        root.temp = Math.round(data.current.temperature_2m)
                        root.feelsLike = Math.round(data.current.apparent_temperature)
                        root.humidity = Math.round(data.current.relative_humidity_2m)
                        root.wind = Math.round(data.current.wind_speed_10m)
                        root.windDir = root.degToCompass(data.current.wind_direction_10m)
                        if (data.current.surface_pressure !== undefined) {
                            root.pressure = Math.round(data.current.surface_pressure)
                        }
                        if (data.current.cloud_cover !== undefined) {
                            root.cloudCover = Math.round(data.current.cloud_cover)
                        }
                        root.weatherCode = data.current.weather_code

                        if (data.daily) {
                            root.tempMax = Math.round(data.daily.temperature_2m_max[0])
                            root.tempMin = Math.round(data.daily.temperature_2m_min[0])
                            if (data.daily.uv_index_max && data.daily.uv_index_max[0] !== undefined) {
                                root.uvIndex = Math.round(data.daily.uv_index_max[0])
                            }
                            if (data.daily.precipitation_probability_max && data.daily.precipitation_probability_max[0] !== undefined) {
                                root.precipChance = Math.round(data.daily.precipitation_probability_max[0] || 0)
                            }

                            if (data.daily.sunrise && data.daily.sunrise[0]) {
                                const sr = new Date(data.daily.sunrise[0])
                                root.sunrise = Qt.formatTime(sr, "hh:mm")
                                root._lastSunriseMs = sr.getTime()
                            }
                            if (data.daily.sunset && data.daily.sunset[0]) {
                                const ss = new Date(data.daily.sunset[0])
                                root.sunset = Qt.formatTime(ss, "hh:mm")
                                root._lastSunsetMs = ss.getTime()
                            }

                            if (root._lastSunsetMs > root._lastSunriseMs && root._lastSunriseMs > 0) {
                                const diffMin = Math.round((root._lastSunsetMs - root._lastSunriseMs) / 60000)
                                const dh = Math.floor(diffMin / 60)
                                const dm = diffMin % 60
                                root.daylightDuration = `${dh}h ${dm < 10 ? "0" + dm : dm}m`
                            }

                            root.refreshSunProgress()

                            const list = []
                            const weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
                            const count = Math.min(data.daily.time.length, 5)
                            for (let i = 0; i < count; i++) {
                                const d = new Date(data.daily.time[i] + "T12:00:00")
                                const dayName = i === 0 ? "Today" : weekdays[d.getDay()]
                                const pProb = (data.daily.precipitation_probability_max && data.daily.precipitation_probability_max[i] !== undefined)
                                    ? Math.round(data.daily.precipitation_probability_max[i] || 0)
                                    : 0
                                list.push({
                                    day: dayName,
                                    code: data.daily.weather_code[i],
                                    icon: root.getConditionIcon(data.daily.weather_code[i]),
                                    max: Math.round(data.daily.temperature_2m_max[i]),
                                    min: Math.round(data.daily.temperature_2m_min[i]),
                                    precip: pProb
                                })
                            }
                            root.dailyForecast = list
                        }

                        if (data.hourly && data.hourly.time) {
                            const nowMs = new Date().getTime()
                            let startIdx = 0
                            for (let h = 0; h < data.hourly.time.length; h++) {
                                const tMs = new Date(data.hourly.time[h]).getTime()
                                if (tMs >= nowMs - 1800000) {
                                    startIdx = h
                                    break
                                }
                            }
                            if (data.hourly.uv_index && data.hourly.uv_index[startIdx] !== undefined) {
                                root.uvIndex = Math.round(data.hourly.uv_index[startIdx] || 0)
                            }
                            if (data.hourly.visibility && data.hourly.visibility[startIdx] !== undefined) {
                                root.visibilityKm = Math.max(1, Math.round((data.hourly.visibility[startIdx] || 10000) / 1000))
                            }
                            const hList = []
                            const hEnd = Math.min(data.hourly.time.length, startIdx + 6)
                            for (let k = startIdx; k < hEnd; k++) {
                                const hd = new Date(data.hourly.time[k])
                                hList.push({
                                    time: k === startIdx ? "Now" : Qt.formatTime(hd, "hh:mm"),
                                    temp: Math.round(data.hourly.temperature_2m[k]),
                                    icon: root.getConditionIcon(data.hourly.weather_code[k]),
                                    precip: (data.hourly.precipitation_probability && data.hourly.precipitation_probability[k] !== undefined)
                                        ? Math.round(data.hourly.precipitation_probability[k] || 0)
                                        : 0
                                })
                            }
                            root.hourlyForecast = hList
                        }

                        root.hasError = false
                        root._retryCount = 0
                        retryTimer.stop()
                    }
                } catch (e) {
                    root.hasError = true
                    root.scheduleRetry()
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim()) {
                    root.hasError = true
                    root.scheduleRetry()
                }
            }
        }
        onExited: (exitCode) => {
            root.loading = false
            if (exitCode !== 0) {
                root.hasError = true
                root.scheduleRetry()
            }
        }
    }

    function scheduleRetry() {
        if (root._retryCount >= root._maxRetries) return
        if (retryTimer.running) return
        root._retryCount += 1
        // Backoff: 8s, 16s, 24s, 32s, 40s, 48s
        retryTimer.interval = Math.min(60000, root._retryCount * 8000)
        retryTimer.restart()
    }

    Timer {
        id: retryTimer
        interval: 8000
        repeat: false
        onTriggered: {
            if (root.hasError || root.dailyForecast.length === 0) {
                root.refresh()
            }
        }
    }

    Connections {
        target: NetworkService
        function onIsConnectedChanged() {
            if (NetworkService.isConnected && (root.hasError || root.dailyForecast.length === 0)) {
                root._retryCount = 0
                root.refresh()
            }
        }
    }

    function refresh() {
        const queryCity = (ConfigService.weatherCity || "Tehran").trim()
        root.city = queryCity
        root.loading = true

        const useCache = (root._cachedCity === queryCity && root._cachedLat !== "" && root._cachedLon !== "")
        const tempUnitParam = root.isFahrenheit ? "&temperature_unit=fahrenheit" : "&temperature_unit=celsius"

        const pyScript = [
            "import urllib.request, urllib.parse, json, sys",
            "city = urllib.parse.quote(sys.argv[1])",
            "lat_arg, lon_arg, unit_param = sys.argv[2], sys.argv[3], sys.argv[4]",
            "try:",
            "    if lat_arg and lon_arg:",
            "        lat, lon = lat_arg, lon_arg",
            "    else:",
            "        url_geo = f'https://geocoding-api.open-meteo.com/v1/search?name={city}&count=1&language=en&format=json'",
            "        req = urllib.request.urlopen(url_geo, timeout=12)",
            "        geo = json.loads(req.read().decode())",
            "        res = geo['results'][0]",
            "        lat, lon = res['latitude'], res['longitude']",
            "    url_w = f'https://api.open-meteo.com/v1/forecast?latitude={lat}&longitude={lon}&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m,wind_direction_10m,surface_pressure,cloud_cover&hourly=temperature_2m,weather_code,precipitation_probability,uv_index,visibility&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_probability_max&forecast_days=5&timezone=auto{unit_param}'",
            "    req_w = urllib.request.urlopen(url_w, timeout=12)",
            "    print(req_w.read().decode())",
            "except Exception:",
            "    sys.exit(1)"
        ].join("\n")
        fetchProc.running = false
        fetchProc.command = ["python3", "-c", pyScript, queryCity, useCache ? root._cachedLat : "", useCache ? root._cachedLon : "", tempUnitParam]
        fetchProc.running = true
    }

    Timer {
        id: sunProgressTimer
        interval: 5 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refreshSunProgress()
    }

    Timer {
        id: autoRefreshTimer
        interval: Math.max(5, (ConfigService.weatherRefreshMinutes || 30)) * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: {
        root.refresh()
    }
}
