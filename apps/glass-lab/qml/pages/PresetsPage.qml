// SPDX-License-Identifier: MIT
// Presets: apply, save, export, import and reset material presets.
import QtQuick
import QtQuick.Dialogs
import Jadro.Glass
import JadroGlassLab

Item {
    id: page
    property var lab
    readonly property GlassMaterial mat: GlassEngine.defaultMaterial

    GlassPresetStore { id: store }

    LabCard {
        id: listPanel
        width: Math.min(page.width * 0.55, 540)
        height: page.height
        radius: 16

        Text {
            x: 18; y: 16
            text: qsTr("Material presets")
            color: GlassStyle.label
            font.family: GlassStyle.fontFamily
            font.pixelSize: GlassStyle.title3Size
            font.weight: Font.Bold
        }

        ListView {
            anchors.fill: parent
            anchors.topMargin: 50
            anchors.margins: 12
            clip: true
            spacing: 6
            model: store.presets
            delegate: Item {
                id: entry
                required property var modelData
                width: ListView.view.width
                height: 62
                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: Qt.rgba(1, 1, 1, area.containsMouse ? 0.08 : 0.04)
                }
                Column {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 150
                    spacing: 2
                    Text {
                        text: entry.modelData.name + (entry.modelData.builtin ? "" : qsTr("  · user"))
                        color: GlassStyle.label
                        font.family: GlassStyle.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width
                        text: entry.modelData.description
                        elide: Text.ElideRight
                        color: GlassStyle.secondaryLabel
                        font.family: GlassStyle.fontFamily
                        font.pixelSize: 11
                    }
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    GlassButton {
                        height: 30
                        text: qsTr("Apply")
                        material: page.lab ? page.lab.chromeMat : null
                        onClicked: store.apply(entry.modelData.name, page.mat)
                    }
                    GlassIconButton {
                        width: 30; height: 30
                        visible: !entry.modelData.builtin
                        icon: "trash"
                        material: page.lab ? page.lab.chromeMat : null
                        onClicked: store.removeUserPreset(entry.modelData.name)
                    }
                }
            }
        }
    }

    LabCard {
        x: listPanel.width + 20
        width: page.width - x
        height: 330
        radius: 16

        Column {
            x: 18; y: 16
            width: parent.width - 36
            spacing: 10
            Text { text: qsTr("Current material"); color: GlassStyle.label; font.family: GlassStyle.fontFamily; font.pixelSize: GlassStyle.title3Size; font.weight: Font.Bold }
            Flow {
                width: parent.width
                spacing: 8
                GlassButton { text: qsTr("Reset to defaults"); iconName: "reset"; material: page.lab ? page.lab.chromeMat : null; onClicked: page.mat.reset() }
                GlassButton { text: qsTr("Export…"); iconName: "upload"; material: page.lab ? page.lab.chromeMat : null; onClicked: exportDialog.open() }
                GlassButton { text: qsTr("Import…"); iconName: "download"; material: page.lab ? page.lab.chromeMat : null; onClicked: importDialog.open() }
            }
            Text { text: qsTr("Save as user preset"); color: GlassStyle.secondaryLabel; font.family: GlassStyle.fontFamily; font.pixelSize: 12; topPadding: 6 }
            Row {
                spacing: 8
                GlassSearchBar {
                    id: nameField
                    width: 220
                    placeholderText: qsTr("Preset name")
                    material: page.lab ? page.lab.chromeMat : null
                    onAccepted: saveButton.clicked()
                }
                GlassButton {
                    id: saveButton
                    text: qsTr("Save")
                    prominent: true
                    material: page.lab ? page.lab.chromeMat : null
                    onClicked: {
                        if (store.saveUserPreset(nameField.text, qsTr("Saved from Glass Lab"), page.mat))
                            nameField.text = "";
                    }
                }
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: store.lastError.length > 0 ? store.lastError : qsTr("User presets are stored in %1").arg(store.userDirectory)
                color: store.lastError.length > 0 ? GlassStyle.warning : GlassStyle.tertiaryLabel
                font.family: GlassStyle.fontFamily
                font.pixelSize: 11
            }
            Text {
                text: qsTr("Variant: %1").arg(["Clear", "Regular", "Custom"][page.mat.variant])
                color: GlassStyle.secondaryLabel
                font.family: GlassStyle.fontFamily
                font.pixelSize: 12
            }
        }
    }

    FileDialog {
        id: exportDialog
        fileMode: FileDialog.SaveFile
        defaultSuffix: "json"
        nameFilters: [qsTr("JadroGlass material (*.json)")]
        onAccepted: store.exportTo(selectedFile, qsTr("Exported material"), page.mat)
    }
    FileDialog {
        id: importDialog
        fileMode: FileDialog.OpenFile
        nameFilters: [qsTr("JadroGlass material (*.json)")]
        onAccepted: store.importFrom(selectedFile, page.mat)
    }
}
