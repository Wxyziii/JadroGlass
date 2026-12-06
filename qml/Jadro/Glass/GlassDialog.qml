// SPDX-License-Identifier: MIT
// GlassDialog: modal glass panel with a dimming scrim. Fill an overlay with it:
//   GlassDialog { anchors.fill: parent; title: "Delete?"; buttons: ["Cancel", "Delete"] }
import QtQuick
import Jadro.Glass

Item {
    id: root

    property string title
    property string message
    property var buttons: [qsTr("OK")]
    property int defaultButton: buttons.length - 1
    property int destructiveButton: -1
    property real panelWidth: 380
    property GlassMaterial material: null
    default property alias contentData: extra.data
    readonly property bool opened: _open
    readonly property GlassMaterial mat: material ?? GlassEngine.defaultMaterial
    property bool _open: false

    signal buttonClicked(int index, string text)
    signal rejected()

    function open() { _open = true; forceActiveFocus(); }
    function close() { _open = false; }

    visible: appear.value > 0.001 || _open
    z: 2000
    Keys.onEscapePressed: { close(); rejected(); }
    Keys.onReturnPressed: {
        if (defaultButton >= 0 && defaultButton < buttons.length) {
            buttonClicked(defaultButton, buttons[defaultButton]);
            close();
        }
    }

    GlassSpring {
        id: appear
        target: root._open ? 1 : 0
        stiffness: root.mat.springStiffness * 0.8
        damping: root.mat.springDamping
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.28 * Math.max(0, Math.min(1, appear.value))
        MouseArea {
            anchors.fill: parent
            enabled: root._open
            onClicked: {}
        }
    }

    GlassSurface {
        id: panel
        anchors.centerIn: parent
        width: root.panelWidth
        height: col.implicitHeight + 40
        radius: 26
        material: root.material
        presence: Math.max(0, Math.min(1, appear.value))
        scale: 0.86 + 0.14 * appear.value
        Accessible.role: Accessible.Dialog
        Accessible.name: root.title

        Column {
            id: col
            x: 22
            y: 20
            width: parent.width - 44
            spacing: 12
            Text {
                width: parent.width
                text: root.title
                visible: text.length > 0
                color: GlassStyle.label
                wrapMode: Text.WordWrap
                font.family: GlassStyle.fontFamily
                font.pixelSize: GlassStyle.title3Size
                font.weight: Font.Bold
            }
            Text {
                width: parent.width
                text: root.message
                visible: text.length > 0
                color: GlassStyle.secondaryLabel
                wrapMode: Text.WordWrap
                font.family: GlassStyle.fontFamily
                font.pixelSize: GlassStyle.bodySize
                lineHeight: 1.2
            }
            Item {
                id: extra
                width: parent.width
                height: childrenRect.height
                visible: children.length > 0
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                topPadding: 6
                Repeater {
                    model: root.buttons
                    delegate: GlassButton {
                        required property int index
                        required property var modelData
                        text: modelData
                        material: root.material
                        prominent: index === root.defaultButton
                        accentColor: index === root.destructiveButton ? GlassStyle.destructive : GlassStyle.accent
                        implicitWidth: Math.max(88, implicitHeight + 40)
                        onClicked: {
                            root.buttonClicked(index, modelData);
                            root.close();
                        }
                    }
                }
            }
        }
    }
}
