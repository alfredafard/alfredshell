pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property alias background: jsonAdapter.background
    property alias on_background: jsonAdapter.on_background
    property alias surface: jsonAdapter.surface
    property alias surface_variant: jsonAdapter.surface_variant
    property alias surface_container: jsonAdapter.surface_container
    property alias surface_container_high: jsonAdapter.surface_container_high
    property alias on_surface: jsonAdapter.on_surface
    property alias on_surface_variant: jsonAdapter.on_surface_variant

    property alias primary: jsonAdapter.primary
    property alias on_primary: jsonAdapter.on_primary
    property alias primary_container: jsonAdapter.primary_container
    property alias on_primary_container: jsonAdapter.on_primary_container

    property alias secondary: jsonAdapter.secondary
    property alias secondary_container: jsonAdapter.secondary_container

    property alias tertiary: jsonAdapter.tertiary
    property alias tertiary_container: jsonAdapter.tertiary_container

    property alias error: jsonAdapter.error
    property alias on_error: jsonAdapter.on_error

    property alias outline: jsonAdapter.outline
    property alias outline_variant: jsonAdapter.outline_variant

    FileView {
        id: colorsFile

        path: Quickshell.env("HOME")
              + "/.config/quickshell/generated/colors.json"

        watchChanges: true

        onFileChanged: reload()

        JsonAdapter {
            id: jsonAdapter
            property string background: "#0e0d0d"
            property string on_background: "#a9b1d6"
            property string surface: "#1a1b26"
            property string surface_variant: "#20222e"
            property string surface_container: "#20222e"
            property string surface_container_high: "#282a3a"
            property string on_surface: "#c0caf5"
            property string on_surface_variant: "#444b6a"

            property string primary: "#7aa2f7"
            property string on_primary: "#0e0d0d"
            property string primary_container: "#2d4270"
            property string on_primary_container: "#c5d6ff"

            property string secondary: "#9aa5ce"
            property string secondary_container: "#2a2e42"

            property string tertiary: "#0db9d7"
            property string tertiary_container: "#1c3a42"

            property string error: "#f7768e"
            property string on_error: "#0e0d0d"

            property string outline: "#444b6a"
            property string outline_variant: "#2a2e42"
        }
    }
}
