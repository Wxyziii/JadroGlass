// SPDX-License-Identifier: MIT
// Status bar with live diagnostics. Plain text on an opaque strip: diagnostics are
// information, not a control, so they are not glass. "measured" values come from the OS or
// render-thread timestamps; texture memory is an engine estimate and is labelled as such.
import QtQuick
import Jadro.Glass

Rectangle {
    id: root

    readonly property alias diagnostics: diag

    color: "#1A1A1C"

    Rectangle { width: parent.width; height: 1; color: "#26FFFFFF" }

    GlassDiagnostics {
        id: diag
        active: root.visible
        sampleInterval: 1000
    }

    component Metric: Row {
        property string label
        property string value
        property color valueColor: GlassStyle.secondaryLabel
        spacing: 5
        Text {
            text: parent.label
            visible: text.length > 0
            color: GlassStyle.tertiaryLabel
            font.family: GlassStyle.fontFamily
            font.pixelSize: 11
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: parent.value
            color: parent.valueColor
            font.family: GlassStyle.fontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        x: 14
        spacing: 18
        Metric {
            label: "FPS"
            value: diag.idle ? "idle" : diag.fps.toFixed(0)
            valueColor: diag.idle ? GlassStyle.success : GlassStyle.secondaryLabel
        }
        Metric { label: "frame"; value: diag.frameTimeAvg.toFixed(1) + " ms · p95 " + diag.frameTimeP95.toFixed(1) }
        Metric { label: "render CPU"; value: diag.renderCpuAvg.toFixed(2) + " ms" }
        Metric { label: "RAM"; value: diag.residentMB.toFixed(0) + " MB" }
        Metric { label: "CPU"; value: diag.cpuPercent.toFixed(1) + " %" }
        Metric { label: "glass tex (est.)"; value: diag.estimatedTextureMB.toFixed(1) + " MB" }
    }
    Row {
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 14
        spacing: 18
        Metric { value: diag.graphicsApi }
        Metric {
            value: GlassEngine.qualityName + (GlassEngine.realRefraction ? "" : " (fallback: blur only)")
            valueColor: GlassEngine.realRefraction ? GlassStyle.secondaryLabel : GlassStyle.warning
        }
    }
}
