// SPDX-License-Identifier: MIT
// GlassIcon: a small set of original line icons drawn as vector paths (24x24 grid).
// No font or image dependency, crisp at every device pixel ratio.
import QtQuick
import QtQuick.Shapes

Item {
    id: root

    property string name: "circle"
    property color color: GlassStyle.label
    property real lineWidth: 1.8

    implicitWidth: 18
    implicitHeight: 18

    readonly property var paths: ({
        "circle": "M12 4 A8 8 0 1 1 11.99 4 Z",
        "plus": "M12 5 L12 19 M5 12 L19 12",
        "minus": "M5 12 L19 12",
        "close": "M6 6 L18 18 M18 6 L6 18",
        "check": "M5 12.5 L10 17 L19 7",
        "search": "M10.5 4 A6.5 6.5 0 1 1 10.49 4 Z M15.3 15.3 L20 20",
        "chevronLeft": "M15 5 L8 12 L15 19",
        "chevronRight": "M9 5 L16 12 L9 19",
        "chevronDown": "M5 9 L12 16 L19 9",
        "play": "M8 5 L19 12 L8 19 Z",
        "pause": "M8 5 L8 19 M16 5 L16 19",
        "heart": "M12 19 C5 14 3.5 11 3.5 8.5 C3.5 6 5.5 4.5 7.6 4.5 C9.5 4.5 11 5.6 12 7.2 C13 5.6 14.5 4.5 16.4 4.5 C18.5 4.5 20.5 6 20.5 8.5 C20.5 11 19 14 12 19 Z",
        "star": "M12 3.5 L14.6 9 L20.5 9.6 L16 13.6 L17.3 19.5 L12 16.5 L6.7 19.5 L8 13.6 L3.5 9.6 L9.4 9 Z",
        "share": "M12 3.5 L12 14 M8 7.5 L12 3.5 L16 7.5 M7 10.5 L5.5 10.5 L5.5 20 L18.5 20 L18.5 10.5 L17 10.5",
        "gear": "M12 8.5 A3.5 3.5 0 1 1 11.99 8.5 Z M12 2.5 L12 5 M12 19 L12 21.5 M2.5 12 L5 12 M19 12 L21.5 12 M5.3 5.3 L7.1 7.1 M16.9 16.9 L18.7 18.7 M5.3 18.7 L7.1 16.9 M16.9 7.1 L18.7 5.3",
        "sidebar": "M4 5 L20 5 L20 19 L4 19 Z M9.5 5 L9.5 19",
        "grid": "M4.5 4.5 L10.5 4.5 L10.5 10.5 L4.5 10.5 Z M13.5 4.5 L19.5 4.5 L19.5 10.5 L13.5 10.5 Z M4.5 13.5 L10.5 13.5 L10.5 19.5 L4.5 19.5 Z M13.5 13.5 L19.5 13.5 L19.5 19.5 L13.5 19.5 Z",
        "sun": "M12 8 A4 4 0 1 1 11.99 8 Z M12 2.5 L12 4.5 M12 19.5 L12 21.5 M2.5 12 L4.5 12 M19.5 12 L21.5 12 M5.3 5.3 L6.7 6.7 M17.3 17.3 L18.7 18.7 M5.3 18.7 L6.7 17.3 M17.3 6.7 L18.7 5.3",
        "moon": "M19.5 14.5 A8 8 0 1 1 9.5 4.5 A6.5 6.5 0 0 0 19.5 14.5 Z",
        "sliders": "M4 7 L20 7 M4 17 L20 17 M9 4.5 L9 9.5 M15 14.5 L15 19.5",
        "sparkles": "M10 3 L11.5 8.5 L17 10 L11.5 11.5 L10 17 L8.5 11.5 L3 10 L8.5 8.5 Z M18 14 L18.8 16.2 L21 17 L18.8 17.8 L18 20 L17.2 17.8 L15 17 L17.2 16.2 Z",
        "bell": "M6 16.5 L6 11 A6 6 0 0 1 18 11 L18 16.5 L19.5 18 L4.5 18 Z M10 20.5 L14 20.5",
        "trash": "M4.5 6.5 L19.5 6.5 M9.5 6.5 L9.5 4 L14.5 4 L14.5 6.5 M6.5 6.5 L7.5 20 L16.5 20 L17.5 6.5",
        "house": "M3.5 11 L12 4 L20.5 11 M6 9 L6 20 L18 20 L18 9 M10 20 L10 14 L14 14 L14 20",
        "folder": "M3.5 6.5 L9.5 6.5 L11.5 8.5 L20.5 8.5 L20.5 19 L3.5 19 Z",
        "photo": "M3.5 5.5 L20.5 5.5 L20.5 18.5 L3.5 18.5 Z M3.5 15.5 L9 10.5 L14 15 L16.5 12.5 L20.5 16.5 M15.5 8 A1.2 1.2 0 1 1 15.49 8 Z",
        "music": "M9 17.5 L9 5.5 L19 3.5 L19 15.5 M9 17.5 A2.5 2.5 0 1 1 8.99 17.5 Z M19 15.5 A2.5 2.5 0 1 1 18.99 15.5 Z",
        "layers": "M12 4 L21 8.5 L12 13 L3 8.5 Z M3 12.5 L12 17 L21 12.5 M3 16.5 L12 21 L21 16.5",
        "drop": "M12 3.5 C9 8 6 11 6 14.5 A6 6 0 0 0 18 14.5 C18 11 15 8 12 3.5 Z",
        "gauge": "M4 16 A8 8 0 1 1 20 16 M12 16 L16 9.5",
        "wifi": "M2.5 9 A14 14 0 0 1 21.5 9 M5.5 12.5 A9.5 9.5 0 0 1 18.5 12.5 M8.5 16 A5 5 0 0 1 15.5 16 M12 19.5 L12 19.6",
        "eye": "M2.5 12 C5 7 8.5 5.5 12 5.5 C15.5 5.5 19 7 21.5 12 C19 17 15.5 18.5 12 18.5 C8.5 18.5 5 17 2.5 12 Z M12 9 A3 3 0 1 1 11.99 9 Z",
        "info": "M12 3.5 A8.5 8.5 0 1 1 11.99 3.5 Z M12 11 L12 16.5 M12 7.8 L12 7.9",
        "copy": "M8.5 8.5 L19.5 8.5 L19.5 19.5 L8.5 19.5 Z M15.5 8.5 L15.5 4.5 L4.5 4.5 L4.5 15.5 L8.5 15.5",
        "download": "M12 4 L12 15 M7.5 10.5 L12 15 L16.5 10.5 M5 19.5 L19 19.5",
        "upload": "M12 15 L12 4 M7.5 8.5 L12 4 L16.5 8.5 M5 19.5 L19 19.5",
        "reset": "M5 12 A7 7 0 1 0 7.1 7 M5 4 L5 9 L10 9",
        "bolt": "M13 3 L5.5 13.5 L11.5 13.5 L10.5 21 L18.5 10 L12.5 10 Z",
        "cube": "M12 3.5 L19.5 7.5 L19.5 16.5 L12 20.5 L4.5 16.5 L4.5 7.5 Z M4.5 7.5 L12 11.5 L19.5 7.5 M12 11.5 L12 20.5",
        "split": "M4 5 L20 5 L20 19 L4 19 Z M12 5 L12 19",
        "chart": "M4 20 L20 20 M7 16.5 L7 11 M11.5 16.5 L11.5 6.5 M16 16.5 L16 9.5",
        "bubble": "M4 6 L20 6 L20 16 L11 16 L7 19.5 L7 16 L4 16 Z"
    })
    readonly property bool filled: name === "play"

    Shape {
        anchors.centerIn: parent
        width: 24
        height: 24
        scale: Math.min(root.width, root.height) / 24
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.color
            strokeWidth: root.lineWidth * 24 / Math.max(1, Math.min(root.width, root.height))
            fillColor: root.filled ? root.color : "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.paths[root.name] ?? root.paths["circle"] }
        }
    }
}
