// SPDX-License-Identifier: MIT
// GlassSwitch: capsule track with a knob. While pressed or dragged the solid knob turns into
// a liquid glass lens (it magnifies and refracts the track beneath), springs between states
// and stretches in the direction of travel.
import QtQuick
import Jadro.Glass

Item {
    id: root

    property bool checked: false
    property color onColor: GlassStyle.success
    property GlassMaterial material: null
    readonly property bool pressed: mouse.pressed
    readonly property GlassMaterial mat: material ?? GlassEngine.defaultMaterial

    signal toggled()

    implicitWidth: 64
    implicitHeight: 28

    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: checked
    Keys.onSpacePressed: toggle()

    function toggle() {
        checked = !checked;
        toggled();
    }

    readonly property real knobWidth: height * 1.35
    readonly property real travel: width - knobWidth - 4
    readonly property real dragTarget: mouse.pressed && mouse.dragging
                                       ? Math.max(0, Math.min(travel, mouse.mouseX - mouse.grab))
                                       : (checked ? travel : 0)

    GlassSpring {
        id: pos
        target: root.dragTarget
        stiffness: root.mat.springStiffness
        damping: root.mat.springDamping
        Component.onCompleted: snap(root.checked ? root.travel : 0)
    }
    GlassSpring {
        id: lift
        target: mouse.pressed ? 1 : 0
        stiffness: root.mat.springStiffness
        damping: root.mat.springDamping
    }

    // Track
    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: GlassStyle.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.10)
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.onColor
            opacity: root.travel > 0 ? pos.value / root.travel : 0
        }
    }

    // Solid knob (resting state)
    Rectangle {
        id: knob
        x: 2 + pos.value
        y: 2
        width: root.knobWidth
        height: root.height - 4
        radius: height / 2
        color: "white"
        border.width: GlassStyle.dark ? 0 : 0.5
        border.color: Qt.rgba(0, 0, 0, 0.18)
        opacity: 1 - lift.value
        visible: opacity > 0.01
    }

    // Glass knob (pressed state): grows out of the solid knob.
    GlassSurface {
        x: knob.x - (width - knob.width) / 2
        y: knob.y - (height - knob.height) / 2
        width: knob.width * (1 + 0.35 * lift.value)
        height: knob.height * (1 + 0.45 * lift.value)
        circular: true
        material: root.material
        thicknessScale: 0.7
        presence: lift.value
        pressAmount: lift.value * 0.6
        effectMargin: 16
        visible: lift.value > 0.01
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -GlassStyle.focusRingWidth
        radius: height / 2
        color: "transparent"
        border.color: GlassStyle.focusRing
        border.width: GlassStyle.focusRingWidth
        visible: root.activeFocus
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        property real grab: 0
        property bool dragging: false
        onPressed: (e) => {
            grab = e.x - knob.x + 6;
            dragging = false;
        }
        onPositionChanged: (e) => {
            if (pressed && Math.abs(e.x - (knob.x + grab - 6)) > 3)
                dragging = true;
        }
        onReleased: {
            const wasDragging = dragging;
            dragging = false;
            if (wasDragging) {
                const on = pos.value > root.travel / 2;
                if (on !== root.checked) {
                    root.checked = on;
                    root.toggled();
                }
            } else {
                root.toggle();
            }
        }
    }
}
