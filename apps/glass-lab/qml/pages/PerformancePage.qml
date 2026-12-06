// SPDX-License-Identifier: MIT
// Performance: quality profiles, diagnostics (measured vs estimated) and a stress test.
import QtQuick
import Jadro.Glass
import JadroGlassLab

Item {
    id: page
    property var lab

    GlassDiagnostics {
        id: diag
        active: page.visible
        sampleInterval: 500
    }

    component Row2: Item {
        property string label
        property string value
        property string kind: "measured"
        width: parent ? parent.width : 300
        height: 22
        Text {
            text: parent.label
            color: GlassStyle.secondaryLabel
            font.family: GlassStyle.fontFamily
            font.pixelSize: 12
        }
        Text {
            x: parent.width * 0.48
            text: parent.value
            color: GlassStyle.label
            font.family: GlassStyle.fontFamily
            font.pixelSize: 12
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }
        Text {
            anchors.right: parent.right
            text: parent.kind
            color: parent.kind === "measured" ? GlassStyle.success : (parent.kind === "estimate" ? GlassStyle.warning : GlassStyle.tertiaryLabel)
            font.family: GlassStyle.fontFamily
            font.pixelSize: 10
            font.weight: Font.DemiBold
        }
    }

    LabCard {
        id: left
        width: Math.min(page.width * 0.5 - 10, 470)
        height: page.height
        radius: 16

        Flickable {
            anchors.fill: parent
            anchors.margins: 18
            contentHeight: col.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: col
                width: parent.width
                spacing: 6

                Text { text: qsTr("Diagnostics"); color: GlassStyle.label; font.family: GlassStyle.fontFamily; font.pixelSize: GlassStyle.title3Size; font.weight: Font.Bold; bottomPadding: 4 }
                Row2 { label: qsTr("Presented frames/s"); value: diag.idle ? qsTr("0 (idle: nothing to render)") : diag.fps.toFixed(1) }
                Row2 { label: qsTr("Frame interval avg"); value: diag.frameTimeAvg.toFixed(2) + " ms" }
                Row2 { label: qsTr("Frame interval p95 / max"); value: diag.frameTimeP95.toFixed(2) + " / " + diag.frameTimeMax.toFixed(2) + " ms" }
                Row2 { label: qsTr("Render thread CPU / frame"); value: diag.renderCpuAvg.toFixed(3) + " ms" }
                Row2 { label: qsTr("Frames rendered (total)"); value: diag.framesTotal }
                Row2 { label: qsTr("Resident memory (RSS)"); value: diag.processStatsAvailable ? diag.residentMB.toFixed(1) + " MB" : qsTr("unavailable") }
                Row2 { label: qsTr("Private memory"); value: diag.processStatsAvailable ? diag.privateMB.toFixed(1) + " MB" : qsTr("unavailable") }
                Row2 { label: qsTr("CPU (one core / all cores)"); value: diag.cpuPercent.toFixed(2) + " % / " + diag.cpuPercentTotal.toFixed(2) + " %" }
                Row2 { label: qsTr("Glass textures"); value: diag.estimatedTextureMB.toFixed(2) + " MB"; kind: "estimate" }
                Row2 { label: qsTr("Graphics API"); value: diag.graphicsApi; kind: "reported" }
                Row2 { label: qsTr("Platform"); value: diag.platform; kind: "reported" }
                Row2 { label: qsTr("Device pixel ratio"); value: diag.devicePixelRatio.toFixed(2); kind: "reported" }
                Row2 { label: qsTr("Glass surfaces / backdrops"); value: GlassEngine.liveSurfaceCount + " / " + GlassEngine.liveBackdropCount; kind: "reported" }
                Row2 { label: qsTr("Animations"); value: GlassEngine.animationsEnabled ? qsTr("running") : (GlassEngine.windowHidden ? qsTr("paused (window hidden)") : qsTr("paused (idle)")); kind: "reported" }

                Text { text: qsTr("Frame interval (last 120 frames, ms)"); color: GlassStyle.secondaryLabel; font.family: GlassStyle.fontFamily; font.pixelSize: 11; topPadding: 10 }
                Item {
                    width: parent.width
                    height: 90
                    Rectangle { anchors.fill: parent; color: "#20000000"; radius: 8 }
                    Sparkline {
                        anchors.fill: parent
                        anchors.margins: 6
                        values: diag.frameHistory
                        guides: [16.67, 8.33]
                        lineColor: GlassStyle.success
                    }
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: GlassStyle.tertiaryLabel
                    font.family: GlassStyle.fontFamily
                    font.pixelSize: 10
                    text: qsTr("Guides: 16.7 ms (60 Hz) and 8.3 ms (120 Hz). Frame interval is wall time between presented frames. GPU execution time is not measured; render-thread CPU covers command recording only. This panel samples twice per second and therefore itself causes a redraw every 500 ms while visible.")
                }

                Text { text: qsTr("Backdrop texture budget"); color: GlassStyle.label; font.family: GlassStyle.fontFamily; font.pixelSize: 13; font.weight: Font.DemiBold; topPadding: 10 }
                Repeater {
                    model: {
                        void diag.framesTotal;
                        const b = GlassEngine.liveBackdropCount > 0 && page.lab ? page.lab.backdropBreakdown() : [];
                        return b;
                    }
                    delegate: Row2 {
                        required property var modelData
                        label: modelData.name
                        value: modelData.width + " × " + modelData.height + "  (" + (modelData.bytes / 1048576).toFixed(2) + " MB)"
                        kind: "estimate"
                    }
                }
            }
        }
    }

    LabCard {
        x: left.width + 20
        width: page.width - x
        height: 360
        radius: 16

        Column {
            x: 18; y: 16
            width: parent.width - 36
            spacing: 10
            Text { text: qsTr("Quality profile"); color: GlassStyle.label; font.family: GlassStyle.fontFamily; font.pixelSize: GlassStyle.title3Size; font.weight: Font.Bold }
            GlassSegmentedControl {
                width: parent.width
                material: page.lab ? page.lab.chromeMat : null
                model: ["Ultra", "High", "Balanced", "Low"]
                currentIndex: GlassEngine.quality
                onActivated: (i) => GlassEngine.quality = i
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: GlassEngine.qualitySummary
                color: GlassEngine.realRefraction ? GlassStyle.secondaryLabel : GlassStyle.warning
                font.family: GlassStyle.fontFamily
                font.pixelSize: 12
            }
            Text { text: qsTr("Stress test: %1 moving glass lenses").arg(page.lab ? page.lab.stressCount : 0); color: GlassStyle.label; font.family: GlassStyle.fontFamily; font.pixelSize: 12; topPadding: 8 }
            GlassSlider {
                width: parent.width
                from: 0; to: 40; stepSize: 1
                material: page.lab ? page.lab.chromeMat : null
                value: page.lab ? page.lab.stressCount : 0
                onMoved: (v) => page.lab.stressCount = v
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                color: GlassStyle.tertiaryLabel
                font.family: GlassStyle.fontFamily
                font.pixelSize: 11
                text: qsTr("All lenses share one backdrop capture and one blur pyramid; adding lenses costs fragment shading only, not texture memory. Run scripts/run-benchmarks.ps1 for the scripted idle / animated / stress measurement.")
            }
        }
    }
}
