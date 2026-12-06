// SPDX-License-Identifier: MIT
// GlassBackdrop: the shared live capture behind all glass in a window.
//
//   Window {
//       Item { id: content }                       // what the glass refracts
//       GlassBackdrop { sourceItem: content }     // one per window (or per layer)
//       GlassButton { ... }                        // anywhere outside `content`
//   }
//
// Pass graph (GPU, all offscreen, re-rendered only when `sourceItem` changes):
//   capture (L0) -> down1 (L1) -> down2 (L2) -> down3 ... downN
//   blurSmall = up(down2) at L1          (light frost)
//   wide      = up(...up(downN)) at L2   (heavy frost, adaptive luminance, reflections)
// Levels halve the resolution; see GlassBackdropItem for sizes and the texture budget.
import QtQuick
import Jadro.Glass

GlassBackdropBase {
    id: root

    width: 0
    height: 0

    sharpTexture: capture
    blurTexture: blurSmall.texture
    wideTexture: wide.texture

    readonly property var _sizes: root.levelSizes

    component KawasePass: Item {
        id: pass
        property Item input
        property size inputSize: Qt.size(1, 1)
        property size outputSize: Qt.size(1, 1)
        property bool up: false
        readonly property alias texture: output

        ShaderEffect {
            id: effect
            width: Math.max(1, pass.outputSize.width)
            height: Math.max(1, pass.outputSize.height)
            property Item source: pass.input
            property vector2d texel: Qt.vector2d(1 / Math.max(1, pass.inputSize.width),
                                                 1 / Math.max(1, pass.inputSize.height))
            property real offset: root.blurSpread
            fragmentShader: pass.up ? "qrc:/jadroglass/shaders/kawase_up.frag.qsb"
                                    : "qrc:/jadroglass/shaders/kawase_down.frag.qsb"
        }
        ShaderEffectSource {
            id: output
            visible: false
            sourceItem: effect
            hideSource: true
            live: true
            smooth: true
            textureSize: pass.outputSize
            wrapMode: ShaderEffectSource.ClampToEdge
        }
    }

    ShaderEffectSource {
        id: capture
        visible: false
        sourceItem: root.sourceItem
        sourceRect: root.captureRect
        textureSize: root.captureTextureSize
        live: true
        hideSource: false
        recursive: false
        smooth: true
        wrapMode: ShaderEffectSource.ClampToEdge
    }

    KawasePass { id: down1; input: capture; inputSize: root._sizes[0]; outputSize: root._sizes[1] }
    KawasePass { id: down2; input: down1.texture; inputSize: root._sizes[1]; outputSize: root._sizes[2] }
    KawasePass { id: down3; input: down2.texture; inputSize: root._sizes[2]; outputSize: root._sizes[3] }
    KawasePass { id: down4; input: down3.texture; inputSize: root._sizes[3]; outputSize: root._sizes[4] }
    KawasePass { id: down5; input: down4.texture; inputSize: root._sizes[4]; outputSize: root._sizes[5] }

    KawasePass { id: blurSmall; up: true; input: down2.texture; inputSize: root._sizes[2]; outputSize: root._sizes[1] }

    KawasePass { id: up4; up: true; input: down5.texture; inputSize: root._sizes[5]; outputSize: root._sizes[4] }
    KawasePass {
        id: up3; up: true
        input: root.blurLevels >= 5 ? up4.texture : down4.texture
        inputSize: root._sizes[4]; outputSize: root._sizes[3]
    }
    KawasePass {
        id: wide; up: true
        input: root.blurLevels >= 4 ? up3.texture : down3.texture
        inputSize: root._sizes[3]; outputSize: root._sizes[2]
    }
}
