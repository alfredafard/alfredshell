pragma Singleton
import QtQuick
import "functions"
import "services"

QtObject {
    id: root

    property string weatherCity: ConfigService.weatherCity
    property string tempUnit: ConfigService.tempUnit
    property int weatherRefreshMinutes: ConfigService.weatherRefreshMinutes
    property real realScale: ConfigService.realScale

    property string wallpaperDir: ConfigService.wallpaperDir
    property string defaultWallpaper: ConfigService.defaultWallpaper
}
