// SPDX-License-Identifier: MIT
// Optics: the surface profile and displacement curve of the current material (computed by
// the CPU reference of the shader), plus GPU debug views of the real render.
import QtQuick
import Jadro.Glass
import JadroGlassLab

Item {
    id: page
    property var lab
    readonly property GlassMaterial mat: GlassEngine.defaultMaterial

    readonly property var profile: GlassOptics.profile(mat.thickness, mat.bezelWidth, mat.edgeCurvature,
                                                       mat.refractiveIndex, mat.refraction, 96, mat.rimProfile)
    readonly property real maxDisp: {
        let m = 0;
        for (const p of profile) m = Math.max(m, p.displacement);
        return m;
    }

    LabCard {
        id: chartPanel
        width: Math.min(page.width * 0.48, 520)
        height: 330
        radius: 16

        Column {
            x: 18; y: 14
            width: parent.width - 36
            spacing: 6
            Text {
                text: qsTr("Rim profile (from the edge inward, CPU reference of the shader)")
                color: GlassStyle.label
                font.family: GlassStyle.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
            Text {
                text: qsTr("height (blue) · displacement (orange, max %1 px) · fresnel (white)").arg(page.maxDisp.toFixed(1))
                color: GlassStyle.secondaryLabel
                font.family: GlassStyle.fontFamily
                font.pixelSize: 11
            }
            Item {
                width: parent.width
                height: 220
                Rectangle { anchors.fill: parent; color: "#20000000"; radius: 8 }
                Sparkline { anchors.fill: parent; anchors.margins: 8; values: page.profile; field: "height"; lineColor: "#5C9BFF" }
                Sparkline { anchors.fill: parent; anchors.margins: 8; values: page.profile; field: "displacement"; lineColor: "#FFA43A" }
                Sparkline { anchors.fill: parent; anchors.margins: 8; values: page.profile; field: "fresnel"; lineColor: "#E0FFFFFF"; maxValue: 1 }
                // Bezel boundary marker (profile spans 1.25 x bezel width).
                Rectangle { x: 8 + (parent.width - 16) / 1.25; y: 8; width: 1; height: parent.height - 16; color: "#60FFFFFF" }
                Text { x: 8 + (parent.width - 16) / 1.25 + 4; y: 10; text: qsTr("bezel end"); color: GlassStyle.secondaryLabel; font.pixelSize: 10 }
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: qsTr("n = %1 · thickness %2 px · bezel %3 px · curvature %4 · rim profile %5 (0 thin prism, 1 measured iOS 27 profile that mirrors the content inside the rim)").arg(page.mat.refractiveIndex.toFixed(2)).arg(page.mat.thickness.toFixed(0)).arg(page.mat.bezelWidth.toFixed(0)).arg(page.mat.edgeCurvature.toFixed(2)).arg(page.mat.rimProfile.toFixed(2))
                color: GlassStyle.secondaryLabel
                font.family: GlassStyle.fontFamily
                font.pixelSize: 11
            }
        }
    }

    Column {
        y: chartPanel.height + 20
        spacing: 8
        Text {
            text: qsTr("GPU debug view (applies to all glass)")
            color: "white"
            style: Text.Raised
            styleColor: "#50000000"
            font.family: GlassStyle.fontFamily
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        GlassSegmentedControl {
            width: 470
            model: [qsTr("Shaded"), qsTr("Displacement"), qsTr("Normals"), qsTr("Height/rim"), qsTr("Luminance")]
            currentIndex: GlassEngine.debugView
            onActivated: (i) => GlassEngine.debugView = i
        }
        Text {
            width: 470
            wrapMode: Text.WordWrap
            color: "white"
            style: Text.Raised
            styleColor: "#50000000"
            font.family: GlassStyle.fontFamily
            font.pixelSize: 11
            text: qsTr("Tip: switch the scene to Grid or Checkerboard; straight lines visibly bend inside the rim of the lens on the right. That bend is the displacement plotted above, produced on the GPU every frame.")
        }
    }

    DragResizeGlass {
        x: page.width * 0.55
        y: 20
        width: 300
        height: 170
        radius: page.lab ? page.lab.cornerRadius : 28
        title: qsTr("Inspect me")
    }
    DragResizeGlass {
        x: page.width * 0.62
        y: 230
        width: 150
        height: 150
        circular: true
    }
}
