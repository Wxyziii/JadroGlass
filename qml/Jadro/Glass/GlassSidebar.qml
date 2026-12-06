// SPDX-License-Identifier: MIT
// GlassSidebar: navigation sidebar on Liquid Glass. `model` is a list of
// { title, icon, section } objects; entries with only `section` render as headers.
//
// Two placements:
//   floating     - inset from the window edges with all corners rounded (macOS 26 style).
//   edge-to-edge - macOS 27: the sidebar runs to the window's leading, top and bottom edges
//                  and content flows behind it. Place the item so it overhangs those edges
//                  by `bleed` px (clipped by the window) and set the matching insets; only
//                  the trailing edge then shows a rim.
import QtQuick
import Jadro.Glass

GlassSurface {
    id: root

    property var model: []
    property int currentIndex: 0
    property string title
    property alias header: headerSlot.data
    property alias footer: footerSlot.data
    readonly property GlassMaterial mat: activeMaterial
    // Content insets for edge-to-edge placement (the part of the glass outside the window).
    property real insetLeft: 0
    property real insetTop: 0
    property real insetBottom: 0

    signal activated(int index)

    implicitWidth: 220
    adaptiveGlyphs: false   // large element: follows the appearance, adapts tone only
    radius: 22
    Accessible.role: Accessible.List
    Accessible.name: title

    Column {
        id: headerSlot
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 14 + root.insetTop
        anchors.leftMargin: 14 + root.insetLeft
        anchors.rightMargin: 14
        Text {
            visible: root.title.length > 0
            text: root.title
            color: GlassStyle.label
            font.family: GlassStyle.fontFamily
            font.pixelSize: GlassStyle.title3Size
            font.weight: Font.Bold
            bottomPadding: 10
        }
    }

    ListView {
        id: list
        anchors.top: headerSlot.bottom
        anchors.bottom: footerSlot.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 8
        anchors.leftMargin: 8 + root.insetLeft
        clip: true
        interactive: contentHeight > height
        model: root.model
        currentIndex: root.currentIndex
        highlightFollowsCurrentItem: false
        boundsBehavior: Flickable.StopAtBounds

        GlassSpring {
            id: hlY
            target: list.currentItem ? list.currentItem.y : 0
            stiffness: root.mat ? root.mat.springStiffness : 320
            damping: root.mat ? root.mat.springDamping : 24
        }

        highlight: Rectangle {
            width: list.width
            height: list.currentItem ? list.currentItem.height : 0
            y: hlY.value
            radius: 9
            color: Qt.rgba(1, 1, 1, 0.16)
            z: 0
        }

        delegate: Item {
            id: entry
            required property int index
            required property var modelData
            readonly property bool isSection: (modelData.title ?? "") === "" && (modelData.section ?? "") !== ""
            width: list.width
            height: isSection ? 30 : 34

            Text {
                visible: entry.isSection
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 4
                text: entry.modelData.section ?? ""
                color: GlassStyle.secondaryLabel
                font.family: GlassStyle.fontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }
            Rectangle {
                anchors.fill: parent
                radius: 9
                color: "white"
                opacity: !entry.isSection && hover.containsMouse && entry.index !== root.currentIndex ? 0.06 : 0
            }
            Row {
                visible: !entry.isSection
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 10
                spacing: 10
                GlassIcon {
                    name: entry.modelData.icon ?? "circle"
                    width: 17; height: 17
                    anchors.verticalCenter: parent.verticalCenter
                    color: entry.index === root.currentIndex ? GlassStyle.label : GlassStyle.secondaryLabel
                }
                Text {
                    text: entry.modelData.title ?? ""
                    anchors.verticalCenter: parent.verticalCenter
                    color: GlassStyle.label
                    font.family: GlassStyle.fontFamily
                    font.pixelSize: GlassStyle.bodySize
                    font.weight: entry.index === root.currentIndex ? Font.DemiBold : Font.Normal
                }
            }
            MouseArea {
                id: hover
                anchors.fill: parent
                enabled: !entry.isSection
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.currentIndex = entry.index;
                    root.activated(entry.index);
                }
            }
        }
    }

    Column {
        id: footerSlot
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 12
        anchors.bottomMargin: 12 + root.insetBottom
        anchors.leftMargin: 12 + root.insetLeft
        spacing: 6
    }
}
