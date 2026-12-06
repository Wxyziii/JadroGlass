// SPDX-License-Identifier: MIT
// Coloured objects travelling behind the glass (real Qt Quick items, re-captured every
// frame they move) for testing refraction of moving content.
import QtQuick
import Jadro.Glass

Item {
    id: root
    property real time: 0

    Repeater {
        model: [
            { c: "#FF5A4E", s: 110, r: 0.5, ax: 0.34, ay: 0.30, fx: 0.31, fy: 0.47, p: 0.0 },
            { c: "#4CC860", s: 90, r: 0.22, ax: 0.30, ay: 0.36, fx: 0.43, fy: 0.29, p: 1.7 },
            { c: "#2A70E0", s: 140, r: 0.5, ax: 0.38, ay: 0.26, fx: 0.23, fy: 0.37, p: 3.1 },
            { c: "#F5BE4F", s: 70, r: 0.18, ax: 0.28, ay: 0.38, fx: 0.52, fy: 0.41, p: 4.4 },
            { c: "#A46BE8", s: 100, r: 0.5, ax: 0.36, ay: 0.32, fx: 0.37, fy: 0.21, p: 5.6 }
        ]
        delegate: Rectangle {
            required property var modelData
            width: modelData.s
            height: modelData.s
            radius: modelData.s * modelData.r
            color: modelData.c
            rotation: root.time * 20 * (modelData.r < 0.3 ? 1 : 0)
            x: root.width * (0.5 + modelData.ax * Math.sin(root.time * modelData.fx + modelData.p)) - width / 2
            y: root.height * (0.5 + modelData.ay * Math.cos(root.time * modelData.fy + modelData.p * 0.7)) - height / 2
            border.color: Qt.lighter(modelData.c, 1.4)
            border.width: 3
            Text {
                anchors.centerIn: parent
                text: "Aa"
                color: "white"
                font.pixelSize: parent.width * 0.32
                font.weight: Font.Black
                font.family: GlassStyle.fontFamily
            }
        }
    }
}
