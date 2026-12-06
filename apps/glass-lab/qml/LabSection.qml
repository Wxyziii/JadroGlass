// SPDX-License-Identifier: MIT
// Collapsible titled group used in the inspector and pages.
import QtQuick
import Jadro.Glass

Column {
    id: root
    property string title
    property bool expanded: true
    default property alias items: body.data
    spacing: 6

    Item {
        width: parent.width
        height: 26
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.title.toUpperCase()
            color: GlassStyle.secondaryLabel
            font.family: GlassStyle.fontFamily
            font.pixelSize: 11
            font.weight: Font.Bold
            font.letterSpacing: 0.6
        }
        GlassIcon {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 13; height: 13
            name: root.expanded ? "chevronDown" : "chevronRight"
            color: GlassStyle.secondaryLabel
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }
    Column {
        id: body
        width: parent.width
        spacing: 8
        visible: root.expanded
    }
}
