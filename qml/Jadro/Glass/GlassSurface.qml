// SPDX-License-Identifier: MIT
// GlassSurface: a single Liquid Glass shape (rounded rectangle, capsule or circle).
// Children are placed above the glass (contentItem).
import QtQuick
import Jadro.Glass

GlassSurfaceBase {
    id: root

    property real radius: GlassStyle.radiusLarge
    property bool circular: false
    readonly property real effectiveRadius: circular ? Math.min(width, height) / 2
                                                     : Math.max(0, Math.min(radius, Math.min(width, height) / 2))
    // Small controls use thinner glass (thickness scales, bezel scales by sqrt).
    property real thicknessScale: 1
    // Interaction & materialization (0..1), usually driven by GlassSpring.
    property real pressAmount: 0
    property point pressPoint: Qt.point(width / 2, height / 2)
    property real pressRadius: Math.max(12, Math.min(width, height) * 0.45)
    property real presence: 1
    // Presence of the glass material alone (content keeps `presence`). Controls that sit
    // inside another glass element use this to show glass only while they are pressed.
    property real glassPresence: presence
    property color tintColor: "transparent"
    property real tintAmount: 0

    // Glyph ink. Small glass elements flip between dark and light ink with the brightness
    // of the content directly behind them (measured per element by the backdrop), as on
    // iOS / macOS. Large elements (sidebars, menus) set adaptiveGlyphs: false and follow the
    // appearance instead; Apple adapts their tone but does not flip them.
    property bool adaptiveGlyphs: true
    readonly property bool glyphsDark: adaptiveGlyphs && backdropLuminance >= 0 ? onLightBackdrop : !GlassStyle.dark
    property color glyphColor: glyphsDark ? "#1D1D1F" : "#F5F5F7"
    property color secondaryGlyphColor: glyphsDark ? "#5E5E64" : "#B9B9C0"
    Behavior on glyphColor { ColorAnimation { duration: 220 } }
    Behavior on secondaryGlyphColor { ColorAnimation { duration: 220 } }

    default property alias content: contentArea.data
    readonly property alias contentItem: contentArea
    readonly property alias effect: layer

    implicitWidth: 160
    implicitHeight: 64

    Item {
        id: shapeProxy
        visible: true
        width: root.width
        height: root.height
        property real radius: root.effectiveRadius
    }

    GlassEffectLayer {
        id: layer
        surface: root
        shapes: [shapeProxy]
        thicknessScale: root.thicknessScale
        pressAmount: root.pressAmount
        pressAt: root.pressPoint
        pressRadius: root.pressRadius
        presence: root.glassPresence
        visible: root.glassPresence > 0.001
        tintOverride: root.tintColor
        tintOverrideAmount: root.tintAmount
    }

    // Dimming layer for the Clear variant over bright media (Apple: about 35 % black), so
    // light glyphs stay legible. 0 = off.
    property real dimming: 0
    Rectangle {
        anchors.fill: parent
        visible: root.dimming > 0
        radius: root.effectiveRadius
        color: "black"
        opacity: root.dimming * root.glassPresence
    }

    // Increase Contrast: a defined, contrasting border around the glass.
    Rectangle {
        anchors.fill: parent
        visible: GlassEngine.increaseContrast && root.glassPresence > 0.5
        radius: root.effectiveRadius
        color: "transparent"
        border.width: 1
        border.color: GlassStyle.dark ? "#B3FFFFFF" : "#B3000000"
    }

    Item {
        id: contentArea
        anchors.fill: parent
        opacity: Math.min(1, root.presence * 1.4)
    }
}
