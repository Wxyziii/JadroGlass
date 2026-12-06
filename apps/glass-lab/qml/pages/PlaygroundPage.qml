// SPDX-License-Identifier: MIT
// Playground: glass used the way macOS uses it, as small functional elements floating
// above content (a toolbar, controls, a lens, a media pill, a dock), all driven by the
// material in the inspector. Everything is draggable or interactive.
import QtQuick
import Jadro.Glass
import JadroGlassLab

Item {
    id: page
    property var lab

    component Hint: Text {
        color: GlassStyle.label
        style: Text.Raised
        styleColor: "#66000000"
        font.family: GlassStyle.fontFamily
        font.pixelSize: 11
        font.weight: Font.DemiBold
    }

    // Floating toolbar: one glass capsule, borderless glyphs (they lens up when pressed).
    GlassToolbar {
        id: toolbar
        x: 0
        y: 0
        GlassIconButton { icon: "chevronLeft"; width: 34; height: 34 }
        GlassIconButton { icon: "chevronRight"; width: 34; height: 34 }
        Rectangle { width: 1; height: 20; color: GlassStyle.separator; anchors.verticalCenter: parent.verticalCenter }
        GlassIconButton { icon: "share"; width: 34; height: 34 }
        GlassIconButton { icon: "heart"; width: 34; height: 34; checkable: true }
        GlassIconButton { icon: "trash"; width: 34; height: 34 }
    }

    // Controls: separate glass buttons, a switch and a slider.
    Row {
        id: controls
        x: 0
        y: toolbar.y + toolbar.height + 22
        spacing: 12
        GlassButton {
            text: qsTr("Press me")
            iconName: "sparkles"
            height: 40
            forcePressed: page.lab ? page.lab.demoPress : false
        }
        GlassButton { text: qsTr("Prominent"); prominent: true; height: 40 }
        GlassIconButton { icon: "plus"; width: 40; height: 40 }
        GlassSwitch { anchors.verticalCenter: parent.verticalCenter; checked: true }
        GlassSlider { anchors.verticalCenter: parent.verticalCenter; width: 150; value: 0.4 }
    }

    // Draggable / resizable glass widget (resize from the corner grip).
    DragResizeGlass {
        id: widget
        x: 0
        y: Math.max(controls.y + controls.height + 40, page.height * 0.42)
        width: 280
        height: 112
        radius: page.lab ? Math.min(page.lab.cornerRadius, 56) : 28
        title: qsTr("Drag me")
        subtitle: qsTr("Resize from the corner")
    }

    // Lens: shows refraction and magnification best over detailed content.
    DragResizeGlass {
        id: lens
        x: Math.min(page.width - width - 8, widget.x + widget.width + 60)
        y: widget.y - 20
        width: 132
        height: 132
        circular: true
        minimumWidth: 40
        minimumHeight: 40
    }
    Hint { x: lens.x + lens.width / 2 - width / 2; y: lens.y + lens.height + 10; text: qsTr("Lens · drag over the content") }

    // Overlapping glass: the upper pill does not sample the lower one (glass never samples
    // glass, as in Apple's design); both refract the content.
    DragResizeGlass {
        id: mediaPill
        x: page.width - width - 8
        y: 4
        width: 236
        height: 60
        radius: 30
        minimumHeight: 40
        Row {
            anchors.verticalCenter: parent.verticalCenter
            x: 12
            spacing: 10
            Rectangle {
                width: 38; height: 38; radius: 10
                anchors.verticalCenter: parent.verticalCenter
                gradient: Gradient {
                    GradientStop { position: 0; color: "#FF8A5B" }
                    GradientStop { position: 1; color: "#C2357A" }
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: qsTr("Now Playing"); color: mediaPill.glyphColor; font.family: GlassStyle.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                Text { text: qsTr("Overlap me"); color: mediaPill.secondaryGlyphColor; font.family: GlassStyle.fontFamily; font.pixelSize: 11 }
            }
        }
    }
    GlassToolbar {
        x: mediaPill.x + 70
        y: mediaPill.y + mediaPill.height - 12
        GlassIconButton { icon: "chevronLeft"; width: 32; height: 32 }
        GlassIconButton { icon: "pause"; width: 32; height: 32 }
        GlassIconButton { icon: "chevronRight"; width: 32; height: 32 }
    }

    // Dock: a glass shelf with opaque app icons; icons magnify under the pointer.
    GlassSurface {
        id: dock
        readonly property var apps: [
            { c1: "#5AC8FA", c2: "#2A70E0", icon: "folder" },
            { c1: "#FFD86B", c2: "#FF9F0A", icon: "photo" },
            { c1: "#FF6B8A", c2: "#E0245E", icon: "music" },
            { c1: "#7BE495", c2: "#28A745", icon: "bubble" },
            { c1: "#C9A2FF", c2: "#7D4CDB", icon: "star" },
            { c1: "#B0B0B8", c2: "#5E5E66", icon: "gear" }
        ]
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        width: dockRow.width + 20
        height: 72
        radius: 26
        thicknessScale: 0.8

        Row {
            id: dockRow
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10
            spacing: 10
            Repeater {
                model: dock.apps
                delegate: Item {
                    id: app
                    required property var modelData
                    width: 52
                    height: 52
                    GlassSpring { id: mag; target: appHover.hovered ? 1 : 0; stiffness: 420; damping: 26 }
                    Rectangle {
                        width: 52; height: 52; radius: 13
                        transformOrigin: Item.Bottom
                        scale: 1 + 0.28 * mag.value
                        gradient: Gradient {
                            GradientStop { position: 0; color: app.modelData.c1 }
                            GradientStop { position: 1; color: app.modelData.c2 }
                        }
                        GlassIcon { anchors.centerIn: parent; name: app.modelData.icon; width: 24; height: 24; color: "white" }
                    }
                    HoverHandler { id: appHover }
                }
            }
        }
    }
}
