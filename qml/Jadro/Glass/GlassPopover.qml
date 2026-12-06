// SPDX-License-Identifier: MIT
// GlassPopover: a glass panel anchored to a target item. Opening "materializes" the glass:
// a spring drives scale from the anchor point while the lensing (thickness, refraction)
// ramps in, instead of a plain fade. Place it in a full-window overlay item:
//
//   GlassPopover { id: pop; anchors.fill: parent; target: someButton; GlassButton {...} }
import QtQuick
import Jadro.Glass

Item {
    id: root

    property Item target: null
    property int placement: Qt.AlignBottom          // AlignBottom | AlignTop | AlignLeft | AlignRight
    property real gap: 10
    property real padding: 12
    property real radius: 20
    property bool dismissOnOutsideClick: true
    property GlassMaterial material: null
    property real panelWidth: content.childrenRect.width + 2 * padding
    property real panelHeight: content.childrenRect.height + 2 * padding
    readonly property bool opened: _open
    readonly property real presence: appear.value
    readonly property alias panel: panel
    default property alias contentData: content.data
    readonly property GlassMaterial mat: material ?? GlassEngine.defaultMaterial

    property bool _open: false

    signal aboutToOpen()
    signal closed()

    function open() {
        if (_open)
            return;
        aboutToOpen();
        _open = true;
    }
    function close() {
        if (!_open)
            return;
        _open = false;
        closed();
    }
    function toggle() { _open ? close() : open(); }

    visible: appear.value > 0.001 || _open
    z: 1000

    GlassSpring {
        id: appear
        target: root._open ? 1 : 0
        stiffness: root.mat.springStiffness * 0.9
        damping: root.mat.springDamping * 1.05
    }

    // Anchor geometry, recomputed whenever the target moves.
    readonly property point anchorPoint: {
        if (!target)
            return Qt.point(width / 2, height / 2);
        // Depend on geometry so the binding refreshes.
        void (target.x + target.y + target.width + target.height + width + height);
        const p = target.mapToItem(root, 0, 0);
        switch (placement) {
        case Qt.AlignTop: return Qt.point(p.x + target.width / 2, p.y - gap);
        case Qt.AlignLeft: return Qt.point(p.x - gap, p.y + target.height / 2);
        case Qt.AlignRight: return Qt.point(p.x + target.width + gap, p.y + target.height / 2);
        default: return Qt.point(p.x + target.width / 2, p.y + target.height + gap);
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root._open && root.dismissOnOutsideClick
        onPressed: root.close()
    }

    GlassSurface {
        id: panel
        width: root.panelWidth
        height: root.panelHeight
        radius: root.radius
        material: root.material
        presence: Math.max(0, Math.min(1, appear.value))
        x: {
            const a = root.anchorPoint;
            let px = root.placement === Qt.AlignLeft ? a.x - width
                   : root.placement === Qt.AlignRight ? a.x : a.x - width / 2;
            return Math.max(8, Math.min(root.width - width - 8, px));
        }
        y: {
            const a = root.anchorPoint;
            let py = root.placement === Qt.AlignTop ? a.y - height
                   : root.placement === Qt.AlignBottom ? a.y : a.y - height / 2;
            return Math.max(8, Math.min(root.height - height - 8, py));
        }
        transform: Scale {
            origin.x: Math.max(0, Math.min(panel.width, root.anchorPoint.x - panel.x))
            origin.y: Math.max(0, Math.min(panel.height, root.anchorPoint.y - panel.y))
            xScale: 0.6 + 0.4 * appear.value
            yScale: 0.5 + 0.5 * appear.value
        }

        MouseArea { anchors.fill: parent }   // swallow clicks inside the panel

        Item {
            id: content
            x: root.padding
            y: root.padding
            width: panel.width - 2 * root.padding
            height: panel.height - 2 * root.padding
        }
    }
}
