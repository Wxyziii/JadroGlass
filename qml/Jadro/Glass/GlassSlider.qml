// SPDX-License-Identifier: MIT
// GlassSlider: thin track with a capsule thumb that becomes a magnifying glass lens while it
// is held, like Liquid Glass sliders. Supports keyboard stepping and wheel input.
import QtQuick
import Jadro.Glass

Item {
    id: root

    property real from: 0
    property real to: 1
    property real value: 0
    property real stepSize: 0
    property color fillColor: GlassStyle.accent
    property GlassMaterial material: null
    readonly property bool pressed: mouse.pressed
    readonly property real position: to > from ? (value - from) / (to - from) : 0
    readonly property GlassMaterial mat: material ?? GlassEngine.defaultMaterial

    signal moved(real value)

    implicitWidth: 200
    implicitHeight: 24

    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Keys.onLeftPressed: setValue(value - (stepSize > 0 ? stepSize : (to - from) / 50))
    Keys.onRightPressed: setValue(value + (stepSize > 0 ? stepSize : (to - from) / 50))

    function setValue(v: real) {
        v = Math.max(Math.min(from, to), Math.min(Math.max(from, to), v));
        if (stepSize > 0)
            v = from + Math.round((v - from) / stepSize) * stepSize;
        if (v !== value) {
            value = v;
            moved(v);
        }
    }

    readonly property real thumbWidth: 26
    readonly property real thumbHeight: 18
    readonly property real usable: width - thumbWidth

    GlassSpring {
        id: lift
        target: mouse.pressed ? 1 : 0
        stiffness: root.mat.springStiffness
        damping: root.mat.springDamping
    }

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        x: root.thumbWidth / 2
        width: root.usable
        height: 5
        radius: 2.5
        color: GlassStyle.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.10)
        Rectangle {
            width: root.position * parent.width
            height: parent.height
            radius: parent.radius
            color: root.fillColor
        }
    }

    Rectangle {
        id: thumb
        x: root.position * root.usable
        anchors.verticalCenter: parent.verticalCenter
        width: root.thumbWidth
        height: root.thumbHeight
        radius: height / 2
        color: "white"
        border.width: GlassStyle.dark ? 0 : 0.5
        border.color: Qt.rgba(0, 0, 0, 0.18)
        opacity: 1 - lift.value
        visible: opacity > 0.01
    }

    GlassSurface {
        x: thumb.x - (width - thumb.width) / 2
        y: thumb.y - (height - thumb.height) / 2
        width: thumb.width * (1 + 0.55 * lift.value)
        height: thumb.height * (1 + 0.75 * lift.value)
        circular: true
        material: root.material
        thicknessScale: 0.65
        presence: lift.value
        effectMargin: 14
        visible: lift.value > 0.01
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function update(x: real) {
            const p = Math.max(0, Math.min(1, (x - root.thumbWidth / 2) / Math.max(1, root.usable)));
            root.setValue(root.from + p * (root.to - root.from));
        }
        onPressed: (e) => update(e.x)
        onPositionChanged: (e) => { if (pressed) update(e.x); }
        onWheel: (w) => root.setValue(root.value + (w.angleDelta.y > 0 ? 1 : -1) * (root.stepSize > 0 ? root.stepSize : (root.to - root.from) / 50))
    }
}
