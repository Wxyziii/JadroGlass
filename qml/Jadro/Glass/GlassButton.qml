// SPDX-License-Identifier: MIT
// GlassButton: capsule glass button. Pressing it swells the glass (elastic spring),
// raises a lens bulge under the pointer, lights the glass where it is touched and lets the
// shape stretch toward the pointer while dragging.
import QtQuick
import Jadro.Glass

GlassSurface {
    id: root

    property string text
    property string iconName
    property bool prominent: false
    property color accentColor: GlassStyle.accent
    property bool checkable: false
    property bool checked: false
    property real stretchAmount: 0.10
    // Holds the pressed look without a pointer (demos, screenshots, keyboard activation).
    property bool forcePressed: false
    // false: borderless item for use INSIDE a glass toolbar or container. It has no glass of
    // its own at rest (no glass-on-glass); the lens materializes only while it is pressed.
    property bool bordered: true
    readonly property bool hovered: mouse.containsMouse
    readonly property bool pressed: mouse.pressed
    readonly property GlassMaterial mat: activeMaterial

    signal clicked()

    implicitHeight: GlassStyle.controlHeight
    implicitWidth: Math.max(implicitHeight, row.implicitWidth + (text.length > 0 ? 36 : 0))
    radius: height / 2
    thicknessScale: 0.55
    effectMargin: 22
    tintColor: accentColor
    tintAmount: prominent || (bordered && checkable && checked) ? 0.6 : 0
    pressAmount: press.value
    glassPresence: bordered ? presence : presence * Math.min(1, Math.max(0, press.value) * 1.6)
    pressPoint: Qt.point(mouse.mouseX, mouse.mouseY)

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: text.length > 0 ? text : iconName
    Accessible.onPressAction: root.activate()
    Keys.onSpacePressed: root.activate()
    Keys.onReturnPressed: root.activate()

    function activate() {
        if (checkable)
            checked = !checked;
        clicked();
        press.impulse(8);
    }

    GlassSpring {
        id: press
        target: mouse.pressed || root.forcePressed ? 1 : 0
        stiffness: root.mat ? root.mat.springStiffness : 320
        damping: root.mat ? root.mat.springDamping : 24
    }
    GlassSpring {
        id: stretchX
        target: mouse.pressed ? Math.max(-1, Math.min(1, (mouse.mouseX - mouse.pressX) / Math.max(1, root.width))) : 0
        stiffness: root.mat ? root.mat.springStiffness : 320
        damping: root.mat ? root.mat.springDamping : 24
    }
    GlassSpring {
        id: stretchY
        target: mouse.pressed ? Math.max(-1, Math.min(1, (mouse.mouseY - mouse.pressY) / Math.max(1, root.height))) : 0
        stiffness: root.mat ? root.mat.springStiffness : 320
        damping: root.mat ? root.mat.springDamping : 24
    }

    transform: Scale {
        origin.x: root.width / 2
        origin.y: root.height / 2
        xScale: 1 + 0.07 * press.value + root.stretchAmount * Math.abs(stretchX.value) - 0.04 * Math.abs(stretchY.value)
        yScale: 1 + 0.07 * press.value + root.stretchAmount * Math.abs(stretchY.value) - 0.04 * Math.abs(stretchX.value)
    }

    // Selection fill for borderless checked items (bordered ones use the tint instead).
    Rectangle {
        anchors.fill: parent
        radius: root.effectiveRadius
        color: "white"
        visible: !root.bordered && root.checkable && root.checked
        opacity: 0.16
    }

    Rectangle {
        anchors.fill: parent
        radius: root.effectiveRadius
        color: "white"
        opacity: root.hovered && !root.pressed ? (root.bordered ? 0.06 : 0.10) : 0
        Behavior on opacity { NumberAnimation { duration: GlassStyle.durationFast } }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -GlassStyle.focusRingWidth
        radius: root.effectiveRadius + GlassStyle.focusRingWidth
        color: "transparent"
        border.color: GlassStyle.focusRing
        border.width: GlassStyle.focusRingWidth
        visible: root.activeFocus
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        GlassIcon {
            name: root.iconName
            visible: root.iconName.length > 0
            anchors.verticalCenter: parent.verticalCenter
            width: 16; height: 16
            color: root.prominent || (root.bordered && root.checkable && root.checked) ? "white" : root.glyphColor
        }
        Text {
            text: root.text
            visible: root.text.length > 0
            anchors.verticalCenter: parent.verticalCenter
            color: root.prominent || (root.bordered && root.checkable && root.checked) ? "white" : root.glyphColor
            font.family: GlassStyle.fontFamily
            font.pixelSize: GlassStyle.bodySize
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.checkable)
                root.checked = !root.checked;
            root.clicked();
        }
    }
}
