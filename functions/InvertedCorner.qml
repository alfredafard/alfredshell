// qmllint disable missing-property
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import "../"

Shape {
    id: root

    property string corner: "topLeft" // "topLeft" | "topRight" | "bottomLeft" | "bottomRight"
    property real radius: Theme.panelrounding
    // Avoid double-blending translucent colors across the seam when blur/opacity is active.
    property real overlap: color.a < 0.99 ? 0 : 3
    property color color: Theme.colBg

    width: radius + overlap
    height: radius
    implicitWidth: radius + overlap
    implicitHeight: radius

    preferredRendererType: Shape.CurveRenderer
    asynchronous: false
    antialiasing: true
    smooth: true

    enabled: false

    // Built-in animation support for attaching/docking into card
    property bool animated: false
    property bool open: true
    property int openDuration: 250
    property int closeDuration: 160
    property real animProgress: open ? 1.0 : 0.0

    Behavior on animProgress {
        enabled: root.animated
        NumberAnimation {
            duration: root.open ? root.openDuration : root.closeDuration
            easing.type: Easing.OutCubic
        }
    }

    function snap(v) {
        animProgress = v
    }

    readonly property real originX: {
        switch (root.corner) {
            case "topLeft":
            case "bottomLeft":
                return root.radius;
            case "topRight":
            case "bottomRight":
                return root.overlap;
            default:
                return 0;
        }
    }

    readonly property real originY: {
        switch (root.corner) {
            case "topLeft":
            case "topRight":
                return 0;
            case "bottomLeft":
            case "bottomRight":
                return root.height;
            default:
                return 0;
        }
    }

    opacity: root.animated ? Math.max(0, Math.min(1, root.animProgress)) : 1.0
    visible: !root.animated || root.animProgress > 0.001

    transform: Scale {
        origin.x: root.originX
        origin.y: root.originY
        xScale: root.animated ? Math.max(0.0001, root.animProgress) : 1.0
        yScale: root.animated ? Math.max(0.0001, root.animProgress) : 1.0
    }

    ShapePath {
        strokeWidth: 0
        strokeColor: "transparent"
        fillColor: root.color

        startX: {
            switch (root.corner) {
                case "topLeft": return 0;
                case "topRight": return root.width;
                case "bottomLeft": return 0;
                case "bottomRight": return root.width;
                default: return 0;
            }
        }
        startY: {
            switch (root.corner) {
                case "topLeft": return 0;
                case "topRight": return 0;
                case "bottomLeft": return root.height;
                case "bottomRight": return root.height;
                default: return 0;
            }
        }

        PathLine {
            x: {
                switch (root.corner) {
                    case "topLeft": return root.width;
                    case "topRight": return 0;
                    case "bottomLeft": return root.width;
                    case "bottomRight": return 0;
                    default: return root.width;
                }
            }
            y: {
                switch (root.corner) {
                    case "topLeft": return 0;
                    case "topRight": return 0;
                    case "bottomLeft": return root.height;
                    case "bottomRight": return root.height;
                    default: return 0;
                }
            }
        }

        PathLine {
            x: {
                switch (root.corner) {
                    case "topLeft": return root.width;
                    case "topRight": return 0;
                    case "bottomLeft": return root.width;
                    case "bottomRight": return 0;
                    default: return root.width;
                }
            }
            y: {
                switch (root.corner) {
                    case "topLeft": return root.height;
                    case "topRight": return root.height;
                    case "bottomLeft": return 0;
                    case "bottomRight": return 0;
                    default: return root.height;
                }
            }
        }

        PathLine {
            x: {
                switch (root.corner) {
                    case "topLeft": return root.radius;
                    case "topRight": return root.overlap;
                    case "bottomLeft": return root.radius;
                    case "bottomRight": return root.overlap;
                    default: return root.radius;
                }
            }
            y: {
                switch (root.corner) {
                    case "topLeft": return root.height;
                    case "topRight": return root.height;
                    case "bottomLeft": return 0;
                    case "bottomRight": return 0;
                    default: return root.height;
                }
            }
        }

        PathArc {
            x: {
                switch (root.corner) {
                    case "topLeft": return 0;
                    case "topRight": return root.width;
                    case "bottomLeft": return 0;
                    case "bottomRight": return root.width;
                    default: return 0;
                }
            }
            y: {
                switch (root.corner) {
                    case "topLeft": return 0;
                    case "topRight": return 0;
                    case "bottomLeft": return root.height;
                    case "bottomRight": return root.height;
                    default: return 0;
                }
            }
            radiusX: root.radius
            radiusY: root.height
            useLargeArc: false
            direction: (root.corner === "topRight" || root.corner === "bottomLeft")
                ? PathArc.Clockwise
                : PathArc.Counterclockwise
        }
    }
}
