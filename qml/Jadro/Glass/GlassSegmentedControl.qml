// SPDX-License-Identifier: MIT
// GlassSegmentedControl: a glass capsule with a selection pill that springs between
// segments. Pressing or dragging the pill lifts it into its own glass lens.
import QtQuick
import Jadro.Glass

GlassSurface {
    id: root

    property var model: []
    property int currentIndex: 0
    readonly property int count: model.length
    readonly property real segmentWidth: count > 0 ? (width - 8) / count : width
    readonly property GlassMaterial mat: activeMaterial

    signal activated(int index)

    implicitHeight: GlassStyle.controlHeight
    implicitWidth: Math.max(160, count * 84)
    radius: height / 2
    thicknessScale: 0.5
    effectMargin: 18

    activeFocusOnTab: true
    Accessible.role: Accessible.PageTabList
    Keys.onLeftPressed: select(Math.max(0, currentIndex - 1))
    Keys.onRightPressed: select(Math.min(count - 1, currentIndex + 1))

    function select(i: int) {
        if (i < 0 || i >= count)
            return;
        if (i !== currentIndex) {
            currentIndex = i;
            activated(i);
        }
    }

    GlassSpring {
        id: pill
        target: mouse.pressed ? Math.max(0, Math.min(root.width - 8 - root.segmentWidth, mouse.mouseX - root.segmentWidth / 2 - 4))
                              : root.currentIndex * root.segmentWidth
        stiffness: root.mat ? root.mat.springStiffness : 320
        damping: root.mat ? root.mat.springDamping : 24
        Component.onCompleted: snap(root.currentIndex * root.segmentWidth)
    }
    GlassSpring {
        id: lift
        target: mouse.pressed ? 1 : 0
        stiffness: root.mat ? root.mat.springStiffness : 320
        damping: root.mat ? root.mat.springDamping : 24
    }

    Rectangle {
        id: pillRect
        x: 4 + pill.value
        y: 4
        width: root.segmentWidth
        height: root.height - 8
        radius: height / 2
        color: Qt.rgba(1, 1, 1, 0.20)
        opacity: 1 - lift.value
    }

    Row {
        anchors.fill: parent
        anchors.margins: 4
        Repeater {
            model: root.model
            delegate: Item {
                required property int index
                required property var modelData
                width: root.segmentWidth
                height: parent.height
                Text {
                    anchors.centerIn: parent
                    text: parent.modelData
                    color: root.glyphColor
                    opacity: index === root.currentIndex ? 1 : 0.72
                    font.family: GlassStyle.fontFamily
                    font.pixelSize: GlassStyle.bodySize
                    font.weight: index === root.currentIndex ? Font.DemiBold : Font.Normal
                }
            }
        }
    }

    // The lifted pill: glass on glass is not sampled (Apple's rule), so the lens refracts
    // the window content behind the control, which reads as the pill floating above it.
    GlassSurface {
        x: pillRect.x - (width - pillRect.width) / 2
        y: pillRect.y - (height - pillRect.height) / 2
        width: pillRect.width * (1 + 0.12 * lift.value)
        height: pillRect.height * (1 + 0.5 * lift.value)
        circular: true
        thicknessScale: 0.6
        presence: lift.value
        effectMargin: 12
        visible: lift.value > 0.01
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onReleased: (e) => root.select(Math.max(0, Math.min(root.count - 1, Math.floor((e.x - 4) / root.segmentWidth))))
    }
}
