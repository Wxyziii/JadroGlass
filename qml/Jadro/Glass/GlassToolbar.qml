// SPDX-License-Identifier: MIT
// GlassToolbar: a floating capsule that sizes itself to its items (laid out in a Row).
import QtQuick
import Jadro.Glass

GlassSurface {
    id: root

    property real padding: 6
    // Toolbar buttons are borderless glyphs inside the one glass capsule (as on macOS), not
    // separate glass bubbles; each lenses up only while pressed. Set false to keep borders.
    property bool borderlessItems: true
    property alias spacing: row.spacing
    default property alias items: row.data

    implicitWidth: row.implicitWidth + 2 * padding
    implicitHeight: Math.max(GlassStyle.controlHeightLarge, row.implicitHeight + 2 * padding)
    radius: height / 2
    thicknessScale: 0.8
    Accessible.role: Accessible.ToolBar

    function _applyItemStyle() {
        for (let i = 0; i < row.children.length; ++i) {
            const c = row.children[i];
            if (c.bordered !== undefined)
                c.bordered = !root.borderlessItems;
            // Borderless items share the toolbar's ink: a group flips dark/light as one.
            if (root.borderlessItems && c.glyphColor !== undefined)
                c.glyphColor = Qt.binding(() => root.glyphColor);
        }
    }
    onBorderlessItemsChanged: _applyItemStyle()

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 4
        onChildrenChanged: root._applyItemStyle()
    }
}
