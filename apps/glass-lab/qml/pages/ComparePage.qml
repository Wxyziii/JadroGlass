// SPDX-License-Identifier: MIT
// Compare: the same moving content under (1) an ordinary blur panel built from stock Qt
// Quick Effects, (2) JadroGlass Liquid Glass, (3) a reference image of your choice.
// Each column owns its content and its own GlassBackdrop (several backdrops per window).
import QtQuick
import QtQuick.Effects
import QtQuick.Dialogs
import Jadro.Glass
import JadroGlassLab

Item {
    id: page
    property var lab
    property url referenceImage: ""
    property int contentMode: 0       // 0 grid+objects, 1 text, 2 photo
    property real lensX: 0.5
    property real lensY: 0.45

    readonly property real colWidth: (width - 2 * 16) / 3

    component MiniScene: Item {
        id: mini
        property real time: 0
        clip: true
        Rectangle { anchors.fill: parent; color: "#0E1424" }
        ShaderEffect {
            anchors.fill: parent
            visible: page.contentMode === 0
            property vector2d size: Qt.vector2d(width, height)
            property real time: mini.time
            property real cell: 22
            property real mode: 1
            property real speed: 16
            property vector4d colorA: Qt.vector4d(0.06, 0.08, 0.14, 1)
            property vector4d colorB: Qt.vector4d(0, 0, 0, 1)
            property vector4d colorLine: Qt.vector4d(0.4, 0.66, 1.0, 1)
            fragmentShader: "qrc:/glasslab/shaders/pattern.frag.qsb"
        }
        Text {
            visible: page.contentMode === 1
            x: 14
            y: 10 - (mini.time * 14) % 300
            width: parent.width - 28
            wrapMode: Text.WordWrap
            color: "#F2F2F4"
            font.family: GlassStyle.fontFamily
            font.pixelSize: 17
            lineHeight: 1.25
            text: "Refraction bends straight lines. Blur only softens them. Move the lens across these words and the letters near the rim curve and stretch, while a blurred panel merely smears them. ".repeat(10)
        }
        Image {
            visible: page.contentMode === 2
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            source: "qrc:/qt/qml/JadroGlassLab/assets/orbits.svg"
            sourceSize: Qt.size(1000, 1000)
            x: Math.sin(mini.time * 0.3) * 20
        }
        Repeater {
            model: page.contentMode === 0 ? 3 : 0
            delegate: Rectangle {
                required property int index
                width: 54; height: 54; radius: index === 1 ? 10 : 27
                color: ["#FF5A4E", "#F5BE4F", "#4CC860"][index]
                x: mini.width / 2 - 27 + Math.sin(mini.time * (0.7 + index * 0.2) + index * 2) * mini.width * 0.35
                y: mini.height / 2 - 27 + Math.cos(mini.time * (0.5 + index * 0.15) + index) * mini.height * 0.3
            }
        }
    }

    component Column3: Item {
        id: colItem
        property string title
        property string note
        width: page.colWidth
        height: page.height - 70
        Text {
            id: t
            text: colItem.title
            color: "white"
            style: Text.Raised
            styleColor: "#50000000"
            font.family: GlassStyle.fontFamily
            font.pixelSize: 14
            font.weight: Font.Bold
        }
        Text {
            anchors.top: t.bottom
            width: parent.width
            text: colItem.note
            color: Qt.rgba(1, 1, 1, 0.75)
            wrapMode: Text.WordWrap
            font.family: GlassStyle.fontFamily
            font.pixelSize: 11
        }
    }

    readonly property real lensW: Math.min(colWidth * 0.62, 220)
    readonly property real lensH: lensW * 0.62

    Row {
        id: header
        spacing: 10
        GlassSegmentedControl {
            width: 300
            model: [qsTr("Grid"), qsTr("Text"), qsTr("Rings")]
            currentIndex: page.contentMode
            onActivated: (i) => page.contentMode = i
        }
        GlassButton { text: qsTr("Load reference image…"); iconName: "photo"; onClicked: fileDialog.open() }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("Drag inside any column to move all three lenses")
            color: "white"
            style: Text.Raised
            styleColor: "#50000000"
            font.family: GlassStyle.fontFamily
            font.pixelSize: 12
        }
    }

    Row {
        y: 56
        spacing: 16

        // (1) ordinary blur
        Column3 {
            title: qsTr("Ordinary blur (Qt MultiEffect)")
            note: qsTr("Gaussian blur + tint + border. No refraction, no rim optics.")
            MiniScene { id: sceneA; y: 44; width: parent.width; height: parent.height - 44; time: clock.time }
            Item {
                id: blurLens
                x: page.lensX * sceneA.width - page.lensW / 2
                y: 44 + page.lensY * sceneA.height - page.lensH / 2
                width: page.lensW
                height: page.lensH
                ShaderEffectSource {
                    id: blurSrc
                    anchors.fill: parent
                    sourceItem: sceneA
                    sourceRect: Qt.rect(blurLens.x, blurLens.y - 44, blurLens.width, blurLens.height)
                    visible: false
                }
                Rectangle {
                    id: maskRect
                    anchors.fill: parent
                    radius: page.lab ? Math.min(page.lab.cornerRadius, height / 2) : 28
                    layer.enabled: true
                    visible: false
                }
                MultiEffect {
                    anchors.fill: parent
                    source: blurSrc
                    blurEnabled: true
                    blur: 1.0
                    blurMax: 40
                    saturation: 0.25
                    maskEnabled: true
                    maskSource: maskRect
                }
                Rectangle {
                    anchors.fill: parent
                    radius: maskRect.radius
                    color: Qt.rgba(1, 1, 1, 0.10)
                    border.color: Qt.rgba(1, 1, 1, 0.35)
                    border.width: 1
                }
            }
        }

        // (2) JadroGlass
        Column3 {
            title: qsTr("JadroGlass Liquid Glass")
            note: GlassEngine.realRefraction ? qsTr("Refraction, rim lensing, Fresnel, specular, dispersion (%1).").arg(GlassEngine.qualityName)
                                             : qsTr("Low profile active: this column shows the explicit blur FALLBACK.")
            MiniScene { id: sceneB; y: 44; width: parent.width; height: parent.height - 44; time: clock.time }
            GlassBackdrop { id: backdropB; sourceItem: sceneB }
            GlassSurface {
                backdrop: backdropB
                x: page.lensX * sceneB.width - page.lensW / 2
                y: 44 + page.lensY * sceneB.height - page.lensH / 2
                width: page.lensW
                height: page.lensH
                radius: page.lab ? page.lab.cornerRadius : 28
            }
        }

        // (3) reference
        Column3 {
            title: qsTr("Reference material")
            note: qsTr("No Apple assets are bundled. Load your own screenshot or recording frame for side-by-side judgement.")
            Rectangle {
                y: 44
                width: parent.width
                height: parent.height - 44
                color: "#16161A"
                radius: 4
                Image {
                    anchors.fill: parent
                    source: page.referenceImage
                    fillMode: Image.PreserveAspectFit
                    visible: page.referenceImage.toString().length > 0
                }
                Column {
                    anchors.centerIn: parent
                    width: parent.width - 40
                    spacing: 10
                    visible: page.referenceImage.toString().length === 0
                    GlassIcon { anchors.horizontalCenter: parent.horizontalCenter; name: "photo"; width: 34; height: 34; color: GlassStyle.secondaryLabel }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        color: GlassStyle.secondaryLabel
                        font.family: GlassStyle.fontFamily
                        font.pixelSize: 12
                        text: qsTr("Reference: Apple WWDC25 session 219 \"Meet Liquid Glass\" and the SwiftUI glassEffect documentation.")
                    }
                    GlassButton {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: qsTr("Open WWDC25 session")
                        onClicked: Qt.openUrlExternally("https://developer.apple.com/videos/play/wwdc2025/219/")
                    }
                }
            }
        }
    }

    // Shared lens control: drag anywhere in the columns.
    MouseArea {
        y: 100
        width: parent.width
        height: parent.height - 100
        cursorShape: Qt.SizeAllCursor
        function update(mx, my) {
            const colIdx = Math.floor(mx / (page.colWidth + 16));
            const lx = mx - colIdx * (page.colWidth + 16);
            page.lensX = Math.max(0, Math.min(1, lx / page.colWidth));
            page.lensY = Math.max(0, Math.min(1, my / (height - 14)));
        }
        onPressed: (e) => update(e.x, e.y)
        onPositionChanged: (e) => { if (pressed) update(e.x, e.y); }
    }

    // Shared time base so all columns show identical content.
    GlassFrameClock { id: clock; running: page.lab ? page.lab.animate : true }

    FileDialog {
        id: fileDialog
        title: qsTr("Choose a reference image")
        nameFilters: [qsTr("Images (*.png *.jpg *.jpeg *.webp *.bmp)")]
        onAccepted: page.referenceImage = selectedFile
    }
}
