// SPDX-License-Identifier: MIT
// GlassContainer: renders up to 8 GlassShape children as ONE glass body. Their signed
// distance fields are smooth-unioned in the shader, so shapes that approach each other
// bridge and merge like liquid (the same idea as SwiftUI's GlassEffectContainer).
//
//   GlassContainer {
//       spacing: 28
//       GlassShape { x: 0;  width: 64; height: 64; radius: 32 }
//       GlassShape { x: 80; width: 64; height: 64; radius: 32 }
//   }
import QtQuick
import Jadro.Glass

GlassSurfaceBase {
    id: root

    // Merge distance in px (0 = shapes only touch, larger = earlier, softer bridges).
    property real spacing: 24
    property real thicknessScale: 1
    property real pressAmount: 0
    property point pressPoint: Qt.point(width / 2, height / 2)
    property real pressRadius: 40
    property real presence: 1
    property color tintColor: "transparent"
    property real tintAmount: 0

    default property alias content: contentArea.data
    readonly property alias contentItem: contentArea
    readonly property var shapes: Array.prototype.filter.call(contentArea.children, c => c.isGlassShape === true).slice(0, 8)
    readonly property int maximumShapes: 8

    implicitWidth: contentArea.childrenRect.x + contentArea.childrenRect.width
    implicitHeight: contentArea.childrenRect.y + contentArea.childrenRect.height

    GlassEffectLayer {
        surface: root
        shapes: root.shapes
        smoothing: root.spacing
        thicknessScale: root.thicknessScale
        pressAmount: root.pressAmount
        pressAt: root.pressPoint
        pressRadius: root.pressRadius
        presence: root.presence
        tintOverride: root.tintColor
        tintOverrideAmount: root.tintAmount
    }

    Item {
        id: contentArea
        anchors.fill: parent
    }
}
