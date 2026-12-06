// SPDX-License-Identifier: MIT
// Internal: the one ShaderEffect every glass shape renders through. GlassSurface passes a
// single shape, GlassContainer up to eight (smooth-union merged in the shader).
import QtQuick
import QtQuick.Window
import Jadro.Glass

ShaderEffect {
    id: fx

    required property GlassSurfaceBase surface
    property var shapes: []
    property real smoothing: 0
    property real thicknessScale: 1
    property real pressAmount: 0
    property point pressAt: Qt.point(0, 0)         // surface coordinates
    property real pressRadius: 40
    property real presence: 1
    property color tintOverride: "transparent"
    property real tintOverrideAmount: 0

    readonly property GlassMaterial mat: surface.activeMaterial
    readonly property GlassBackdropBase bd: surface.activeBackdrop
    readonly property real m: surface.effectMargin
    // Window focus: glass in an inactive window recedes (less highlight and elevation).
    property real focusK: Window.active === false ? 0 : 1
    Behavior on focusK { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    x: -m
    y: -m
    width: surface.width + 2 * m
    height: surface.height + 2 * m
    visible: bd !== null && bd.ready && surface.backdropValid && presence > 0.001 && surface.width > 0
    blending: true
    fragmentShader: GlassEngine.shaderSource

    function shapeVec(i: int): vector4d {
        if (i >= shapes.length || !shapes[i] || !shapes[i].visible)
            return Qt.vector4d(-1e5, -1e5, 1, 1);
        const s = shapes[i];
        return Qt.vector4d(s.x + m, s.y + m, Math.max(0, s.width), Math.max(0, s.height));
    }
    function shapeRadius(i: int): real {
        if (i >= shapes.length || !shapes[i])
            return 0;
        const s = shapes[i];
        return Math.min(s.radius ?? 0, Math.min(s.width, s.height) / 2);
    }

    property vector2d effectSize: Qt.vector2d(width, height)
    property vector4d uvRect: surface.backdropRect
    property vector4d shape0: shapeVec(0)
    property vector4d shape1: shapeVec(1)
    property vector4d shape2: shapeVec(2)
    property vector4d shape3: shapeVec(3)
    property vector4d shape4: shapeVec(4)
    property vector4d shape5: shapeVec(5)
    property vector4d shape6: shapeVec(6)
    property vector4d shape7: shapeVec(7)
    property vector4d radii0: Qt.vector4d(shapeRadius(0), shapeRadius(1), shapeRadius(2), shapeRadius(3))
    property vector4d radii1: Qt.vector4d(shapeRadius(4), shapeRadius(5), shapeRadius(6), shapeRadius(7))
    property real shapeCount: Math.min(8, Math.max(1, shapes.length))

    property real refraction: mat ? mat.refraction : 0
    property real ior: mat ? mat.refractiveIndex : 1.5
    property real thickness: mat ? mat.thickness * thicknessScale : 0
    property real bezel: mat ? Math.max(1, mat.bezelWidth * Math.sqrt(thicknessScale)) : 20
    property real curvature: mat ? mat.edgeCurvature : 0.5
    property real magnification: mat ? mat.magnification : 0
    property real dispersion: mat && GlassEngine.dispersionEnabled ? mat.dispersion : 0
    // Reduce Transparency: frostier glass that obscures more of the content behind it.
    property real blurAmount: mat ? (GlassEngine.reduceTransparency ? Math.max(mat.blur, 0.9) : mat.blur) : 0
    property real roughness: mat ? mat.roughness : 0
    // Reduce Transparency / Increase Contrast: a more opaque, higher-contrast material.
    property real transparency: mat ? mat.transparency * (GlassEngine.reduceTransparency ? 0.35 : 1) * (GlassEngine.increaseContrast ? 0.6 : 1) : 1
    property real glassOpacity: mat ? mat.opacity : 1
    property real shadowStrength: mat ? mat.shadow * (0.55 + 0.45 * focusK) : 0
    property real specular: mat ? mat.specular * (0.45 + 0.55 * focusK) : 0
    property real fresnel: mat ? mat.fresnel * (0.6 + 0.4 * focusK) : 0
    property real lightAngle: mat ? mat.lightAngle : -135
    property vector4d tint: tintOverrideAmount > 0
                            ? Qt.vector4d(tintOverride.r, tintOverride.g, tintOverride.b, tintOverrideAmount)
                            : (mat ? mat.tintVector : Qt.vector4d(1, 1, 1, 0))
    property real adaptivity: mat ? mat.adaptivity : 0
    property real contrast: mat ? mat.contrast : 1
    property real saturation: mat ? mat.saturation : 1
    property real dpr: surface.devicePixelRatio
    property vector2d pressPoint: Qt.vector2d(pressAt.x + m, pressAt.y + m)
    property real debugView: GlassEngine.debugView
    property real shadowReach: m
    // Apple model blends (0 = original JadroGlass model, 1 = measured iOS 27 model).
    property real rimProfile: mat ? mat.rimProfile : 1
    property real cornerSmoothing: mat ? mat.cornerSmoothing : 1
    property real hairline: mat ? mat.hairline : 1
    property real tintLayer: mat ? mat.tintLayer : 1

    property var sharpTex: bd ? bd.sharpTexture : null
    property var blurTex: bd ? bd.blurTexture : null
    property var wideTex: bd ? bd.wideTexture : null
}
