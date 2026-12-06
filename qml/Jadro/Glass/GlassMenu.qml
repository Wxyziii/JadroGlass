// SPDX-License-Identifier: MIT
// GlassMenu: a glass popover listing actions. `model` entries are strings or objects
// { text, icon, shortcut, separator, destructive }.
import QtQuick
import Jadro.Glass

GlassPopover {
    id: root

    property var model: []
    property real menuWidth: 220

    signal triggered(int index, string text)

    padding: 6
    radius: 16
    panelWidth: menuWidth + 2 * padding
    panelHeight: column.implicitHeight + 2 * padding

    Column {
        id: column
        width: root.menuWidth
        Repeater {
            model: root.model
            delegate: Item {
                id: item
                required property int index
                required property var modelData
                readonly property var entry: typeof modelData === "string" ? ({ text: modelData }) : modelData
                readonly property bool isSeparator: entry.separator === true
                width: column.width
                height: isSeparator ? 9 : 30

                Rectangle {
                    visible: item.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                    x: 10
                    width: parent.width - 20
                    height: 1
                    color: GlassStyle.separator
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 8
                    visible: !item.isSeparator
                    color: item.entry.destructive ? GlassStyle.destructive : GlassStyle.accent
                    opacity: area.containsMouse ? 0.85 : 0
                }
                Row {
                    visible: !item.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                    x: 10
                    spacing: 9
                    GlassIcon {
                        visible: (item.entry.icon ?? "") !== ""
                        name: item.entry.icon ?? "circle"
                        width: 15; height: 15
                        anchors.verticalCenter: parent.verticalCenter
                        color: GlassStyle.label
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.entry.text ?? ""
                        color: item.entry.destructive && !area.containsMouse ? GlassStyle.destructive : GlassStyle.label
                        font.family: GlassStyle.fontFamily
                        font.pixelSize: GlassStyle.bodySize
                    }
                }
                Text {
                    visible: !item.isSeparator && (item.entry.shortcut ?? "") !== ""
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: item.entry.shortcut ?? ""
                    color: GlassStyle.secondaryLabel
                    font.family: GlassStyle.fontFamily
                    font.pixelSize: GlassStyle.calloutSize
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    enabled: !item.isSeparator
                    hoverEnabled: true
                    onClicked: {
                        root.triggered(item.index, item.entry.text ?? "");
                        root.close();
                    }
                }
            }
        }
    }
}
