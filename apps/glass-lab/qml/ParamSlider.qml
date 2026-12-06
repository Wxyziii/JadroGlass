// SPDX-License-Identifier: MIT
// Labelled slider bound to a numeric property. Either `target`+`property` (any QObject) or
// `material`+`key` (a GlassMaterial parameter, with its documented range).
import QtQuick
import Jadro.Glass

Column {
    id: root

    property GlassMaterial material: null
    property string key
    property QtObject target: null
    property string prop
    property string label
    property real from: 0
    property real to: 1
    property real stepSize: 0
    property int decimals: 2
    property string unit
    property string summary
    property GlassMaterial sliderMaterial: null

    readonly property real current: material ? (material[key] ?? 0) : (target ? (target[prop] ?? 0) : 0)

    spacing: 2
    width: parent ? parent.width : 200

    function write(v: real) {
        if (material)
            material.set(key, v);
        else if (target)
            target[prop] = v;
    }

    Item {
        width: parent.width
        height: 16
        Text {
            text: root.label
            color: GlassStyle.label
            font.family: GlassStyle.fontFamily
            font.pixelSize: 12
        }
        Text {
            anchors.right: parent.right
            text: root.current.toFixed(root.decimals) + (root.unit.length ? " " + root.unit : "")
            color: GlassStyle.secondaryLabel
            font.family: GlassStyle.fontFamily
            font.pixelSize: 11
            font.features: { "tnum": 1 }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            id: hover
        }
    }
    GlassSlider {
        id: slider
        width: parent.width
        height: 20
        from: root.from
        to: root.to
        stepSize: root.stepSize
        material: root.sliderMaterial
        onMoved: (v) => root.write(v)
        Binding on value {
            value: root.current
            when: !slider.pressed
            restoreMode: Binding.RestoreNone
        }
    }
}
