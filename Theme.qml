pragma Singleton
import QtQuick
import QtQml
import "functions"
import "services"

QtObject {

    function cooler(color) {
        if (!color) return "transparent";

        var c = Qt.color(color);
        if (!c || c.r === undefined) return color;

        var newR = Math.min(1, Math.max(0, c.r * 0.72));
        var newG = Math.min(1, Math.max(0, c.g * 0.78));
        var newB = Math.min(1, Math.max(0, c.b * 0.88));

        return Qt.rgba(newR, newG, newB, c.a);
    }

    function withOpacity(color, alpha) {
        var c = Qt.color(color);
        return Qt.rgba(c.r, c.g, c.b, alpha);
    }

    function hoverLayer(baseColor) {
        return withOpacity(baseColor, 0.08);
    }

    function pressLayer(baseColor) {
        return withOpacity(baseColor, 0.10);
    }

    property color colBg: Colors.background
    property color colFg: Colors.on_background
    property color colSurface: Colors.surface
    property color colSurfaceContainer: Colors.surface_container
    property color colSurfaceContainerHigh: Colors.surface_container_high
    property color colOnSurface: Colors.on_surface
    property color colOnSurfaceVariant: Colors.on_surface_variant

    property color colMain: AlbumArtColorService.hasColor
                          ? Qt.color(AlbumArtColorService.extractedHex)
                          : (ConfigService.colorSource === "manual" && ConfigService.manualAccent !== ""
                             ? Qt.color(ConfigService.manualAccent)
                             : Colors.primary)
    property color colOnMain: Colors.on_primary
    property color colPrimaryContainer: Colors.primary_container
    property color colOnPrimaryContainer: Colors.on_primary_container

    property color colSecondary: Colors.secondary
    property color colSecondaryContainer: Colors.secondary_container

    property color colTertiary: Colors.tertiary
    property color colTertiaryContainer: Colors.tertiary_container
    
    property color colError: Colors.error
    property color colOnError: Colors.on_error

    property color colMuted: Colors.on_surface_variant


    property color colHover: Qt.rgba(1, 1, 1, 0.06)

    property string fontFamily: ConfigService.fontFamily
    property string iconFontFamily: ConfigService.iconFontFamily
    property int fontSize: Math.round(ConfigService.fontSize * ConfigService.fontScale)

    property int barHeight: ConfigService.barHeight
    // Maps Bar Height [34..76] smoothly to Islands pill height [28..50] so the slider visibly resizes islands
    property int islandHeight: isBarIslands
        ? Math.round(28 + (Math.max(34, Math.min(76, ConfigService.barHeight)) - 34) * (22 / 42))
        : 33

    property int rounding: ConfigService.shapeLanguage === "sharp" ? 4
                         : (ConfigService.shapeLanguage === "pill" ? Math.max(ConfigService.rounding, 24)
                         : ConfigService.rounding)
    property int panelrounding: ConfigService.shapeLanguage === "sharp" ? 6
                              : ConfigService.panelrounding

    property real panelOpacity: ConfigService.panelOpacity
    // Inverted corners are ALWAYS enabled (center Workspaces morphs like Dynamic Island in Islands mode)
    property bool useInvertedCorners: true

    // Derived bar layout state (only 2 clean modes: Minimal / Islands, borderless)
    property string barStyle: String(ConfigService.get("barStyle", "attached")) === "islands" ? "islands" : "attached"
    property bool isBarAttached: barStyle === "attached"
    property bool isBarFloating: false
    property bool isBarIslands: barStyle === "islands"
    property bool isBarDetached: isBarIslands
    property bool isBarBottom: String(ConfigService.get("barPosition", "top")) === "bottom"

    // Shell-wide effective opacity (disabled blur modes fall back cleanly to solid)
    property bool shellBlurRequested: Boolean(ConfigService.get("shellBlurEnabled", false))
    property real effectivePanelOpacity: {
        if (ModesService.effectiveDisableBlur) return 1.0
        if (shellBlurRequested) return panelOpacity >= 0.99 ? 0.76 : Math.min(panelOpacity, 0.88)
        return panelOpacity
    }
    property bool blurActive: !ModesService.effectiveDisableBlur && (shellBlurRequested || effectivePanelOpacity < 0.99)
    // Keep Islands using the exact same colBg base as Minimal so elevated cards keep their contrast
    property color colPanelBase: colBg
    property color colPanelBg: withOpacity(colPanelBase, effectivePanelOpacity)
    property color colSurfacePanel: blurActive ? Qt.rgba(1, 1, 1, 0.04) : colSurfaceContainer

    property int cADuration: ModesService.effectiveReduceMotion ? 0 : ConfigService.cADuration
    property int oADuration: ModesService.effectiveReduceMotion ? 0 : ConfigService.oADuration

}