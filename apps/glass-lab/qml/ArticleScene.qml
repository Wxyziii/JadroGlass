// SPDX-License-Identifier: MIT
// Scrolling article (text + illustrations) behind the glass. Scroll with the wheel over
// empty stage areas, or let it auto-scroll while the scene is animating.
import QtQuick
import Jadro.Glass

Rectangle {
    id: root
    property real time: 0
    property bool autoScroll: false
    color: "#FBFBFD"

    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.height + 400
        boundsBehavior: Flickable.StopAtBounds
        property real autoY: 0

        Connections {
            target: root
            function onTimeChanged() {
                if (!root.autoScroll || flick.moving)
                    return;
                const max = Math.max(0, flick.contentHeight - flick.height);
                flick.contentY = (flick.contentY + 1.2) % Math.max(1, max);
            }
        }

        Column {
            id: column
            x: Math.max(40, (parent.width - 760) / 2)
            y: 120
            width: Math.min(760, parent.width - 80)
            spacing: 22

            Text {
                width: parent.width
                text: "Light, bent on purpose"
                font.family: GlassStyle.fontFamily
                font.pixelSize: 44
                font.weight: Font.Bold
                color: "#1C1C1E"
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                text: "A field guide to refraction for interface designers"
                font.family: GlassStyle.fontFamily
                font.pixelSize: 20
                color: "#5C5C62"
            }
            Repeater {
                model: 6
                delegate: Column {
                    required property int index
                    width: column.width
                    spacing: 18
                    Image {
                        width: parent.width
                        height: width * 0.5
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(1200, 800)
                        source: ["qrc:/qt/qml/JadroGlassLab/assets/dunes.svg",
                                 "qrc:/qt/qml/JadroGlassLab/assets/orbits.svg",
                                 "qrc:/qt/qml/JadroGlassLab/assets/peaks.svg"][index % 3]
                    }
                    Text {
                        width: parent.width
                        text: ["Snell's law", "Thickness", "The rim", "Fresnel", "Dispersion", "Adaptation"][index]
                        font.family: GlassStyle.fontFamily
                        font.pixelSize: 26
                        font.weight: Font.DemiBold
                        color: "#1C1C1E"
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        lineHeight: 1.3
                        font.family: GlassStyle.fontFamily
                        font.pixelSize: 17
                        color: "#2E2E32"
                        text: [
                            "When a ray of light crosses from air into glass it slows down and changes direction. The ratio of the sines of the angles is the ratio of the refractive indices: n1 sin(a1) = n2 sin(a2). A flat slab barely shifts what is behind it; a curved surface tilts the normal and bends the ray sideways.",
                            "How far the background appears displaced depends on how far the bent ray travels before it reaches the content: thicker glass shifts the image further. Liquid glass is thick at the centre and thins out toward a rounded rim.",
                            "Almost all of the visible lensing happens in the rim, the band where the surface curves down to meet the edge. The steeper the profile, the stronger the bend and the more of the surroundings get pulled into view.",
                            "At grazing angles glass becomes a mirror. Schlick's approximation of the Fresnel equations gives the reflected fraction: F = F0 + (1 - F0)(1 - cos t)^5. That is why the edges of glass catch light.",
                            "The refractive index depends slightly on wavelength, so red and blue bend by different amounts. At strong edges this separates a sharp line into a thin rainbow fringe.",
                            "A material that sits on top of arbitrary content cannot have one fixed colour. It reads the luminance underneath and shifts the other way, keeping text and symbols on the glass legible over bright photos and dark video alike."
                        ][index]
                    }
                }
            }
        }
    }
}
