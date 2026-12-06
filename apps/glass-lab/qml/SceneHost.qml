// SPDX-License-Identifier: MIT
// Background scenes rendered behind the glass. All are live (GPU shaders or Qt Quick items);
// none is a pre-rendered picture of refraction.
import QtQuick
import Jadro.Glass

Item {
    id: root

    property string sceneKey: "aurora"
    property real time: 0
    property bool animate: true

    readonly property int patternMode: ({ checker: 0, grid: 1, stripes: 2, rings: 3 })[sceneKey] ?? -1

    ShaderEffect {
        anchors.fill: parent
        visible: root.sceneKey === "aurora"
        property vector2d size: Qt.vector2d(width, height)
        property real time: root.time
        property real light: 0
        fragmentShader: "qrc:/glasslab/shaders/aurora.frag.qsb"
    }

    ShaderEffect {
        anchors.fill: parent
        visible: root.patternMode >= 0
        property vector2d size: Qt.vector2d(width, height)
        property real time: root.time
        property real cell: root.patternMode === 1 ? 24 : (root.patternMode === 3 ? 28 : 40)
        property real mode: root.patternMode
        property real speed: root.patternMode === 3 ? 18 : 24
        property vector4d colorA: root.patternMode === 1 ? Qt.vector4d(0.08, 0.09, 0.12, 1) : Qt.vector4d(0.96, 0.96, 0.97, 1)
        property vector4d colorB: root.patternMode === 3 ? Qt.vector4d(0.10, 0.36, 0.86, 1) : Qt.vector4d(0.07, 0.07, 0.09, 1)
        property vector4d colorLine: Qt.vector4d(0.36, 0.62, 1.0, 1)
        fragmentShader: "qrc:/glasslab/shaders/pattern.frag.qsb"
    }

    ArticleScene {
        anchors.fill: parent
        visible: root.sceneKey === "article"
        time: root.time
        autoScroll: root.animate && visible
    }

    // Light background: material test on bright content.
    Rectangle {
        anchors.fill: parent
        visible: root.sceneKey === "light"
        gradient: Gradient {
            GradientStop { position: 0; color: "#F4F5F8" }
            GradientStop { position: 1; color: "#DCE6F2" }
        }
        SwatchesAndText { dark: false }
    }

    // Dark background: material test on dark content.
    Rectangle {
        anchors.fill: parent
        visible: root.sceneKey === "dark"
        gradient: Gradient {
            GradientStop { position: 0; color: "#18181A" }
            GradientStop { position: 1; color: "#0B0B0D" }
        }
        SwatchesAndText { dark: true }
    }

    // Gallery: a photo library grid, the typical content a glass sidebar and toolbar float
    // over. Starts at x = 0 so the content extends underneath the sidebar, as on macOS.
    Item {
        id: gallery
        anchors.fill: parent
        visible: root.sceneKey === "gallery"
        clip: true
        Rectangle { anchors.fill: parent; color: "#141416" }
        readonly property int cols: Math.max(3, Math.round(width / 230))
        readonly property real tile: (width - (cols + 1) * 6) / cols
        readonly property real rowH: tile * 0.75 + 6
        Grid {
            x: 6
            y: 6 - (root.time * 18) % (gallery.rowH * 4)
            columns: gallery.cols
            spacing: 6
            Repeater {
                model: gallery.visible ? gallery.cols * (Math.ceil(gallery.height / gallery.rowH) + 5) : 0
                delegate: Item {
                    id: tileItem
                    required property int index
                    readonly property int cycle: index % 12
                    width: gallery.tile
                    height: gallery.tile * 0.75
                    clip: true
                    Image {
                        // Different crops of the three original artworks, so neighbouring
                        // tiles never look the same.
                        width: tileItem.width * (1.6 + (tileItem.cycle % 4) * 0.35)
                        height: width * 0.625
                        x: -(tileItem.cycle * 37 % 100) / 100 * (width - tileItem.width)
                        y: -((tileItem.cycle * 53 + 20) % 100) / 100 * (height - tileItem.height)
                        source: "qrc:/qt/qml/JadroGlassLab/assets/" + ["peaks", "dunes", "orbits"][tileItem.index % 3] + ".svg"
                        sourceSize: Qt.size(800, 500)
                        smooth: true
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: ["#00000000", "#30FF6A3D", "#2A2A70E0", "#00000000", "#284CC860", "#22A46BE8"][tileItem.cycle % 6]
                    }
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: root.sceneKey === "photo"
        clip: true
        Image {
            // Slow Ken Burns drift so the photo moves under the glass.
            width: parent.width * 1.15
            height: parent.height * 1.15
            x: -parent.width * 0.075 + Math.sin(root.time * 0.15) * parent.width * 0.06
            y: -parent.height * 0.075 + Math.cos(root.time * 0.11) * parent.height * 0.05
            source: "qrc:/qt/qml/JadroGlassLab/assets/peaks.svg"
            sourceSize: Qt.size(1600, 1000)
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
    }

    component SwatchesAndText: Item {
        id: sw
        property bool dark: false
        anchors.fill: parent
        readonly property color ink: dark ? "#F2F2F4" : "#1C1C1E"
        Column {
            x: parent.width * 0.22
            y: parent.height * 0.16
            spacing: 18
            Text {
                text: sw.dark ? "Dark material test" : "Light material test"
                color: sw.ink
                font.family: GlassStyle.fontFamily
                font.pixelSize: 54
                font.weight: Font.Bold
            }
            Text {
                width: sw.width * 0.55
                wrapMode: Text.WordWrap
                text: "The quick brown fox jumps over the lazy dog. Glass must stay legible on both bright and dark content: adaptive luminance shifts the material against what lies behind it."
                color: sw.ink
                font.family: GlassStyle.fontFamily
                font.pixelSize: 20
                lineHeight: 1.25
            }
            Row {
                spacing: 14
                Repeater {
                    model: ["#FF5A4E", "#FFA43A", "#F5BE4F", "#4CC860", "#2A70E0", "#A46BE8", sw.ink]
                    delegate: Rectangle {
                        required property var modelData
                        width: 64; height: 64; radius: 14
                        color: modelData
                    }
                }
            }
            Grid {
                columns: 12
                spacing: 0
                Repeater {
                    model: 48
                    delegate: Rectangle {
                        required property int index
                        width: 26; height: 26
                        color: (index + Math.floor(index / 12)) % 2 ? sw.ink : "transparent"
                    }
                }
            }
        }
    }
}
