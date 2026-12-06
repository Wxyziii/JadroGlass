// SPDX-License-Identifier: MIT
// Components: every Jadro.Glass control in one place.
import QtQuick
import Jadro.Glass
import JadroGlassLab

Item {
    id: page
    property var lab

    component Caption: Text {
        color: "white"
        style: Text.Raised
        styleColor: "#50000000"
        font.family: GlassStyle.fontFamily
        font.pixelSize: 11
        font.weight: Font.DemiBold
        font.letterSpacing: 0.5
    }

    Flickable {
        anchors.fill: parent
        contentHeight: grid.height + 40
        clip: false
        boundsBehavior: Flickable.StopAtBounds

        Grid {
            id: grid
            x: 12
            y: 8
            columns: page.width > 900 ? 2 : 1
            columnSpacing: 40
            rowSpacing: 26

            Column {
                spacing: 8
                Caption { text: "GLASSBUTTON" }
                Row {
                    spacing: 10
                    GlassButton { text: qsTr("Default") }
                    GlassButton { text: qsTr("Prominent"); prominent: true }
                    GlassButton { text: qsTr("Toggle"); checkable: true }
                    GlassButton { text: qsTr("Delete"); prominent: true; accentColor: GlassStyle.destructive }
                }
            }
            Column {
                spacing: 8
                Caption { text: "GLASSICONBUTTON" }
                Row {
                    spacing: 10
                    Repeater {
                        model: ["play", "heart", "star", "gear", "bell", "plus"]
                        delegate: GlassIconButton { required property var modelData; icon: modelData }
                    }
                }
            }
            Column {
                spacing: 8
                Caption { text: "GLASSSWITCH" }
                Row {
                    spacing: 16
                    GlassSwitch { checked: true }
                    GlassSwitch { checked: false }
                    GlassSwitch { checked: true; onColor: GlassStyle.accent }
                }
            }
            Column {
                spacing: 8
                Caption { text: "GLASSSLIDER" }
                GlassSlider { width: 300; value: 0.35 }
                GlassSlider { width: 300; value: 0.7; fillColor: GlassStyle.warning }
            }
            Column {
                spacing: 8
                Caption { text: "GLASSSEGMENTEDCONTROL" }
                GlassSegmentedControl { width: 320; model: ["Day", "Week", "Month", "Year"]; currentIndex: 1 }
            }
            Column {
                spacing: 8
                Caption { text: "GLASSSEARCHBAR" }
                GlassSearchBar { width: 320 }
            }
            Column {
                spacing: 8
                Caption { text: "GLASSTOOLBAR" }
                GlassToolbar {
                    GlassIconButton { icon: "sidebar"; width: 36; height: 36 }
                    GlassIconButton { icon: "folder"; width: 36; height: 36 }
                    GlassIconButton { icon: "photo"; width: 36; height: 36 }
                    GlassIconButton { icon: "music"; width: 36; height: 36 }
                    GlassButton { text: qsTr("Done"); prominent: true; height: 36 }
                }
            }
            Column {
                spacing: 8
                Caption { text: "GLASSMENU · GLASSPOPOVER · GLASSDIALOG" }
                Row {
                    spacing: 10
                    GlassButton { id: menuButton; text: qsTr("Menu"); iconName: "chevronDown"; onClicked: menu.open() }
                    GlassButton { id: popButton; text: qsTr("Popover"); iconName: "info"; onClicked: popover.open() }
                    GlassButton { text: qsTr("Dialog"); iconName: "bubble"; onClicked: dialog.open() }
                }
            }
            Column {
                spacing: 8
                Caption { text: "GLASSSURFACE (rounded · capsule · circle)" }
                Row {
                    spacing: 14
                    GlassSurface { width: 140; height: 90; radius: page.lab ? page.lab.cornerRadius : 24 }
                    GlassSurface { width: 140; height: 56; radius: 28 }
                    GlassSurface { width: 90; height: 90; circular: true }
                }
            }
            Column {
                spacing: 8
                Caption { text: "GLASSCONTAINER (merged shapes)" }
                GlassContainer {
                    width: 300
                    height: 90
                    spacing: 26
                    GlassShape { x: 0; y: 13; width: 64; height: 64; radius: 32 }
                    GlassShape { x: 70; y: 13; width: 64; height: 64; radius: 32 }
                    GlassShape { x: 150; y: 20; width: 140; height: 50; radius: 25 }
                }
            }
            Column {
                spacing: 8
                Caption { text: "STANDARDSURFACE (content layer: translucent, then solid)" }
                Row {
                    spacing: 8
                    Repeater {
                        model: [
                            { k: StandardSurface.UltraThin, n: "Ultra-thin" }, { k: StandardSurface.Thin, n: "Thin" },
                            { k: StandardSurface.Regular, n: "Regular" }, { k: StandardSurface.Thick, n: "Thick" },
                            { k: StandardSurface.Chrome, n: "Chrome" }, { k: StandardSurface.WindowBackground, n: "Window" },
                            { k: StandardSurface.ContentBackground, n: "Content" }
                        ]
                        delegate: StandardSurface {
                            id: swatch
                            required property var modelData
                            width: 78; height: 64; radius: 12
                            kind: modelData.k
                            Text {
                                anchors.centerIn: parent
                                text: swatch.modelData.n
                                color: GlassStyle.label
                                font.family: GlassStyle.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }
            }
            Column {
                spacing: 8
                Caption { text: "GLASSSIDEBAR" }
                GlassSidebar {
                    width: 220
                    height: 220
                    title: qsTr("Library")
                    model: [
                        { section: qsTr("Favourites") },
                        { title: qsTr("Home"), icon: "house" },
                        { title: qsTr("Photos"), icon: "photo" },
                        { title: qsTr("Music"), icon: "music" },
                        { title: qsTr("Downloads"), icon: "download" }
                    ]
                    currentIndex: 1
                }
            }
        }
    }

    GlassMenu {
        id: menu
        parent: page
        anchors.fill: parent
        target: menuButton
        model: [
            { text: qsTr("New Window"), icon: "plus", shortcut: "Ctrl+N" },
            { text: qsTr("Duplicate"), icon: "copy", shortcut: "Ctrl+D" },
            { text: qsTr("Share…"), icon: "share" },
            { separator: true },
            { text: qsTr("Move to Trash"), icon: "trash", destructive: true }
        ]
    }

    GlassPopover {
        id: popover
        anchors.fill: parent
        target: popButton
        Column {
            spacing: 10
            width: 260
            Text {
                text: qsTr("Popover")
                color: GlassStyle.label
                font.family: GlassStyle.fontFamily
                font.pixelSize: GlassStyle.title3Size
                font.weight: Font.Bold
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: qsTr("Opens by materializing: the lensing ramps in with the spring instead of a plain fade.")
                color: GlassStyle.secondaryLabel
                font.family: GlassStyle.fontFamily
                font.pixelSize: GlassStyle.bodySize
            }
            GlassSlider { width: parent.width; value: 0.5 }
        }
    }

    GlassDialog {
        id: dialog
        parent: page.lab ? page.lab.contentItem : page
        anchors.fill: parent
        title: qsTr("Replace the material?")
        message: qsTr("The current material parameters will be overwritten by the preset. You can export them first from the Presets page.")
        buttons: [qsTr("Cancel"), qsTr("Replace")]
    }
}
