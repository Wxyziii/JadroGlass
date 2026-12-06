// SPDX-License-Identifier: MIT
// A glass panel that can be dragged by its body and resized from the bottom-right grip.
import QtQuick
import Jadro.Glass

GlassSurface {
    id: root

    property string title
    property string subtitle
    property real minimumWidth: 80
    property real minimumHeight: 60

    GlassSpring { id: lift; target: drag.active || grip.pressed ? 1 : 0; stiffness: root.activeMaterial.springStiffness; damping: root.activeMaterial.springDamping }
    pressAmount: lift.value * 0.35
    scale: 1 + 0.015 * lift.value

    Column {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 18
        spacing: 4
        Text {
            text: root.title
            visible: text.length > 0
            color: root.glyphColor
            style: Text.Raised
            styleColor: GlassStyle.dark ? "#40000000" : "#00000000"
            font.family: GlassStyle.fontFamily
            font.pixelSize: GlassStyle.title2Size
            font.weight: Font.Bold
        }
        Text {
            text: root.subtitle
            visible: text.length > 0
            color: root.secondaryGlyphColor
            font.family: GlassStyle.fontFamily
            font.pixelSize: GlassStyle.calloutSize
        }
    }

    DragHandler {
        id: drag
        target: root
        cursorShape: Qt.SizeAllCursor
    }

    Item {
        id: gripArea
        width: 28; height: 28
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Math.max(4, root.effectiveRadius * 0.29 - 4)
        GlassIcon {
            anchors.centerIn: parent
            width: 14; height: 14
            name: "chevronRight"
            rotation: 45
            color: root.secondaryGlyphColor
        }
        MouseArea {
            id: grip
            anchors.fill: parent
            cursorShape: Qt.SizeFDiagCursor
            property point start
            property size startSize
            onPressed: (e) => {
                start = mapToItem(root.parent, e.x, e.y);
                startSize = Qt.size(root.width, root.height);
            }
            onPositionChanged: (e) => {
                const p = mapToItem(root.parent, e.x, e.y);
                root.width = Math.max(root.minimumWidth, startSize.width + p.x - start.x);
                root.height = Math.max(root.minimumHeight, startSize.height + p.y - start.y);
            }
        }
    }
}
