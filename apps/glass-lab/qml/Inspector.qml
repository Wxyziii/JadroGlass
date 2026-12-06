// SPDX-License-Identifier: MIT
// Material inspector: every engine parameter, live. A SOLID side panel: a dense form is
// content, so it is opaque; only its controls (buttons, slider thumbs, switches) are glass.
import QtQuick
import Jadro.Glass

LabCard {
    id: root

    property var lab
    property GlassMaterial material: null
    readonly property GlassMaterial target: GlassEngine.defaultMaterial
    readonly property var params: target.parameterInfo()

    radius: 0
    hairline: false
    kind: StandardSurface.WindowBackground

    Rectangle { width: 1; height: parent.height; color: "#2CFFFFFF" }

    function paramsIn(group) {
        return params.filter(p => p.group === group);
    }

    Text {
        id: heading
        x: 16
        y: 14
        text: qsTr("Material")
        color: GlassStyle.label
        font.family: GlassStyle.fontFamily
        font.pixelSize: GlassStyle.title3Size
        font.weight: Font.Bold
    }
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 12
        y: 10
        spacing: 6
        GlassButton {
            height: 28
            text: qsTr("Clear")
            material: root.material
            onClicked: root.target.applyVariant(GlassMaterial.Clear)
        }
        GlassButton {
            height: 28
            text: qsTr("Regular")
            material: root.material
            onClicked: root.target.applyVariant(GlassMaterial.Regular)
        }
        GlassIconButton {
            width: 28; height: 28
            icon: "reset"
            toolTip: qsTr("Reset to defaults")
            material: root.material
            onClicked: root.target.reset()
        }
    }

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.topMargin: 50
        anchors.bottomMargin: 10
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        contentHeight: col.height + 20
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            width: flick.width
            spacing: 14

            Repeater {
                model: ["Optics", "Surface", "Lighting", "Color", "Motion"]
                delegate: LabSection {
                    required property var modelData
                    width: col.width
                    title: modelData
                    Repeater {
                        model: root.paramsIn(modelData)
                        delegate: ParamSlider {
                            required property var modelData
                            material: root.target
                            sliderMaterial: root.material
                            key: modelData.key
                            label: modelData.label
                            from: modelData.minimum
                            to: modelData.maximum
                            unit: modelData.unit
                            decimals: modelData.step >= 1 ? 0 : (modelData.step >= 0.1 ? 1 : 2)
                        }
                    }
                }
            }

            LabSection {
                width: col.width
                title: qsTr("Tint colour")
                Flow {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: ["#FFFFFF", "#2A70E0", "#4CC860", "#FFA43A", "#FF5A4E", "#A46BE8", "#1E1E22", "#000000"]
                        delegate: Rectangle {
                            required property var modelData
                            width: 26; height: 26; radius: 13
                            color: modelData
                            border.width: Qt.colorEqual(root.target.tint, modelData) ? 3 : 1
                            border.color: Qt.colorEqual(root.target.tint, modelData) ? GlassStyle.accent : "#40FFFFFF"
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.target.tint = parent.modelData;
                                    if (root.target.tintAmount < 0.05)
                                        root.target.tintAmount = 0.35;
                                }
                            }
                        }
                    }
                }
            }

            LabSection {
                width: col.width
                title: qsTr("Shape")
                ParamSlider {
                    target: root.lab; prop: "cornerRadius"
                    label: qsTr("Corner radius"); from: 0; to: 120; unit: "px"; decimals: 0
                    sliderMaterial: root.material
                }
            }

            LabSection {
                width: col.width
                title: qsTr("Rendering")
                ParamSlider {
                    target: GlassEngine; prop: "captureScale"
                    label: qsTr("Rendering resolution (capture scale)"); from: 0.25; to: 1.0
                    sliderMaterial: root.material
                }
                ParamSlider {
                    target: root.lab; prop: "sceneSpeed"
                    label: qsTr("Scene animation speed"); from: 0; to: 3; decimals: 1
                    sliderMaterial: root.material
                }
                Text {
                    text: qsTr("Animation frame-rate limit")
                    color: GlassStyle.label
                    font.family: GlassStyle.fontFamily
                    font.pixelSize: 12
                }
                GlassSegmentedControl {
                    width: parent.width
                    height: 28
                    material: root.material
                    readonly property var values: [0, 30, 60, 120]
                    model: ["VSync", "30", "60", "120"]
                    currentIndex: Math.max(0, values.indexOf(GlassEngine.frameRateLimit))
                    onActivated: (i) => GlassEngine.frameRateLimit = values[i]
                }
                Row {
                    spacing: 10
                    GlassSwitch {
                        id: lightSwitch
                        checked: root.lab ? root.lab.lightFollowsPointer : false
                        material: root.material
                        onToggled: root.lab.lightFollowsPointer = checked
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Light follows pointer")
                        color: GlassStyle.label
                        font.family: GlassStyle.fontFamily
                        font.pixelSize: 12
                    }
                }
                Row {
                    spacing: 10
                    GlassSwitch {
                        checked: root.lab ? root.lab.chromeUsesDemoMaterial : false
                        material: root.material
                        onToggled: root.lab.chromeUsesDemoMaterial = checked
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Apply material to Lab chrome")
                        color: GlassStyle.label
                        font.family: GlassStyle.fontFamily
                        font.pixelSize: 12
                    }
                }
                Row {
                    spacing: 10
                    GlassSwitch {
                        checked: GlassEngine.reduceTransparency
                        material: root.material
                        onToggled: GlassEngine.reduceTransparency = checked
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Reduce transparency")
                        color: GlassStyle.label
                        font.family: GlassStyle.fontFamily
                        font.pixelSize: 12
                    }
                }
                Row {
                    spacing: 10
                    GlassSwitch {
                        checked: GlassEngine.increaseContrast
                        material: root.material
                        onToggled: GlassEngine.increaseContrast = checked
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Increase contrast")
                        color: GlassStyle.label
                        font.family: GlassStyle.fontFamily
                        font.pixelSize: 12
                    }
                }
                Row {
                    spacing: 10
                    GlassSwitch {
                        checked: GlassEngine.autoPauseWhenIdle
                        material: root.material
                        onToggled: GlassEngine.autoPauseWhenIdle = checked
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Pause animation when idle (%1 s)").arg(GlassEngine.idleTimeout)
                        color: GlassStyle.label
                        font.family: GlassStyle.fontFamily
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}
