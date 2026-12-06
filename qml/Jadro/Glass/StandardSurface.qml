// SPDX-License-Identifier: MIT
// StandardSurface: the standard materials of the CONTENT layer, alongside Liquid Glass.
//
// Apple platforms have two material families: Liquid Glass for the functional layer
// (controls and navigation floating above content) and standard materials for structure
// within the content layer (backgrounds, panels, headers). Use this for cards, tables,
// inspectors and app backgrounds; reserve GlassSurface and the Glass* controls for the
// elements that float above them.
//
//   Translucent kinds (blur + vibrancy-style saturation + fill, sampled from the shared
//   GlassBackdrop; no refraction, rim, highlight or shadow):
//     UltraThin, Thin, Regular, Thick, Chrome   - thinner keeps context, thicker = contrast
//   Solid kinds (opaque, no backdrop sampling, zero GPU passes):
//     WindowBackground, ContentBackground, UnderPage, Elevated
//
// Translucent kinds fall back to their solid equivalent when there is no backdrop or when
// GlassEngine.reduceTransparency is on.
import QtQuick
import Jadro.Glass

GlassSurfaceBase {
    id: root

    enum Kind { UltraThin, Thin, Regular, Thick, Chrome, WindowBackground, ContentBackground, UnderPage, Elevated }

    property int kind: StandardSurface.Regular
    property real radius: 0
    // Per-corner radii (tl, tr, br, bl); -1 uses `radius`. Lets edge-to-edge panels keep
    // square outer corners and concentric inner ones.
    property real topLeftRadius: -1
    property real topRightRadius: -1
    property real bottomRightRadius: -1
    property real bottomLeftRadius: -1
    // Hairline separator on one side (macOS panes): Qt.AlignLeft/Right/Top/Bottom or 0.
    property int separatorEdge: 0

    default property alias content: contentArea.data
    readonly property alias contentItem: contentArea

    // [blur, fill opacity, saturation] per translucent kind (dark appearance). Thicker
    // materials are more opaque: better contrast for text, less background context.
    readonly property var _translucent: [
        [0.55, 0.28, 1.55],   // UltraThin
        [0.70, 0.42, 1.50],   // Thin
        [0.85, 0.56, 1.40],   // Regular
        [1.00, 0.70, 1.30],   // Thick
        [1.00, 0.80, 1.20]    // Chrome (title/tool bar backing)
    ]
    readonly property var _solid: [
        GlassStyle.windowBackground, GlassStyle.contentBackground, "#141416", "#2C2C2F"
    ]
    readonly property bool isSolid: kind >= StandardSurface.WindowBackground
    readonly property bool translucentActive: !isSolid && !GlassEngine.reduceTransparency
                                              && activeBackdrop !== null && activeBackdrop.ready && backdropValid
    readonly property color fillColor: GlassStyle.dark ? "#1E1E20" : "#F4F4F6"
    readonly property color solidColor: isSolid ? _solid[kind - StandardSurface.WindowBackground]
                                                : (GlassStyle.dark ? "#262628" : "#EDEDEF")

    function _r(v) { return v >= 0 ? v : radius; }

    effectMargin: 0
    implicitWidth: 200
    implicitHeight: 120

    Rectangle {
        anchors.fill: parent
        visible: !root.translucentActive
        color: root.solidColor
        topLeftRadius: root._r(root.topLeftRadius)
        topRightRadius: root._r(root.topRightRadius)
        bottomRightRadius: root._r(root.bottomRightRadius)
        bottomLeftRadius: root._r(root.bottomLeftRadius)
    }

    ShaderEffect {
        anchors.fill: parent
        visible: root.translucentActive
        blending: true
        fragmentShader: "qrc:/jadroglass/shaders/standard.frag.qsb"
        readonly property var t: root._translucent[Math.min(root.kind, 4)]
        property vector2d effectSize: Qt.vector2d(width, height)
        property vector4d uvRect: root.backdropRect
        property vector4d cornerRadii: Qt.vector4d(root._r(root.topLeftRadius), root._r(root.topRightRadius),
                                                   root._r(root.bottomRightRadius), root._r(root.bottomLeftRadius))
        property real blurAmount: t[0]
        property vector4d fill: Qt.vector4d(root.fillColor.r, root.fillColor.g, root.fillColor.b, t[1])
        property real saturation: t[2]
        property real dpr: root.devicePixelRatio
        property var sharpTex: root.activeBackdrop ? root.activeBackdrop.sharpTexture : null
        property var blurTex: root.activeBackdrop ? root.activeBackdrop.blurTexture : null
        property var wideTex: root.activeBackdrop ? root.activeBackdrop.wideTexture : null
    }

    Rectangle {
        visible: root.separatorEdge !== 0
        color: GlassStyle.separator
        x: root.separatorEdge === Qt.AlignRight ? root.width - 1 : 0
        y: root.separatorEdge === Qt.AlignBottom ? root.height - 1 : 0
        width: root.separatorEdge === Qt.AlignLeft || root.separatorEdge === Qt.AlignRight ? 1 : root.width
        height: root.separatorEdge === Qt.AlignTop || root.separatorEdge === Qt.AlignBottom ? 1 : root.height
    }

    Item {
        id: contentArea
        anchors.fill: parent
    }
}
