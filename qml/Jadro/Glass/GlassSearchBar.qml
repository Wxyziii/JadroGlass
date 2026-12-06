// SPDX-License-Identifier: MIT
// GlassSearchBar: capsule glass text field with search glyph and a clear button.
import QtQuick
import Jadro.Glass

GlassSurface {
    id: root

    property alias text: input.text
    property string placeholderText: qsTr("Search")
    readonly property bool hasFocus: input.activeFocus

    signal accepted(string text)

    implicitWidth: 260
    implicitHeight: GlassStyle.controlHeight
    radius: height / 2
    thicknessScale: 0.55
    effectMargin: 18
    pressAmount: focusSpring.value * 0.25
    Accessible.role: Accessible.EditableText
    Accessible.name: placeholderText

    GlassSpring {
        id: focusSpring
        target: input.activeFocus ? 1 : 0
        stiffness: root.activeMaterial ? root.activeMaterial.springStiffness : 320
        damping: root.activeMaterial ? root.activeMaterial.springDamping : 24
    }

    transform: Scale {
        origin.x: root.width / 2
        origin.y: root.height / 2
        xScale: 1 + 0.02 * focusSpring.value
        yScale: 1 + 0.04 * focusSpring.value
    }

    GlassIcon {
        id: glyph
        name: "search"
        width: 16; height: 16
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        color: root.secondaryGlyphColor
    }

    TextInput {
        id: input
        anchors.left: glyph.right
        anchors.leftMargin: 8
        anchors.right: clear.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        color: root.glyphColor
        selectionColor: GlassStyle.accent
        selectedTextColor: "white"
        font.family: GlassStyle.fontFamily
        font.pixelSize: GlassStyle.bodySize
        clip: true
        selectByMouse: true
        onAccepted: root.accepted(text)
        Keys.onEscapePressed: { text = ""; focus = false; }

        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            text: root.placeholderText
            color: root.secondaryGlyphColor
            font: input.font
            visible: input.text.length === 0
        }
    }

    Item {
        id: clear
        width: input.text.length > 0 ? 22 : 0
        height: 22
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        visible: width > 0
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Qt.rgba(1, 1, 1, clearArea.containsMouse ? 0.3 : 0.18)
        }
        GlassIcon {
            anchors.centerIn: parent
            name: "close"
            width: 11; height: 11
            lineWidth: 2
        }
        MouseArea {
            id: clearArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: input.text = ""
        }
    }

    MouseArea {
        anchors.fill: input
        cursorShape: Qt.IBeamCursor
        acceptedButtons: Qt.NoButton
    }
    TapHandler {
        onTapped: input.forceActiveFocus()
    }
}
