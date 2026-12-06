// SPDX-License-Identifier: MIT
// Morph & Merge: smooth-union merging of glass shapes, shape morphing and elastic springs.
import QtQuick
import Jadro.Glass
import JadroGlassLab

Item {
    id: page
    property var lab
    readonly property GlassMaterial mat: GlassEngine.defaultMaterial
    property real mergeDistance: 32

    component Caption: Text {
        color: "white"
        style: Text.Raised
        styleColor: "#50000000"
        font.family: GlassStyle.fontFamily
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }

    // --------------------------------------------------------- 1. draggable merging blobs
    Caption { x: 12; y: 4; text: qsTr("Drag the shapes together: one glass body, smooth-union merged in the shader") }
    GlassContainer {
        id: blobs
        x: 12
        y: 28
        width: page.width * 0.58
        height: page.height * 0.52
        spacing: page.mergeDistance
        effectMargin: 30

        component Blob: GlassShape {
            id: blob
            DragHandler { cursorShape: Qt.SizeAllCursor }
        }
        Blob { x: 30; y: 40; width: 120; height: 120; radius: 60 }
        Blob { x: 190; y: 60; width: 96; height: 96; radius: 48 }
        Blob { x: 70; y: 200; width: 180; height: 72; radius: 36 }
        Blob { x: 320; y: 150; width: 110; height: 110; radius: 30 }
    }

    // --------------------------------------------------------- 2. splitting toolbar
    Caption { x: page.width * 0.62; y: 4; text: qsTr("A toolbar that splits and re-merges") }
    property bool split: false
    GlassSpring { id: splitSpring; target: page.split ? 1 : 0; stiffness: page.mat.springStiffness; damping: page.mat.springDamping }
    GlassContainer {
        x: page.width * 0.62
        y: 34
        width: page.width * 0.36
        height: 80
        spacing: 30
        GlassShape {
            id: leftPart
            x: 0
            y: 14
            height: 52
            width: parent.width * (0.62 - 0.16 * splitSpring.value)
            radius: 26
            Row {
                anchors.centerIn: parent
                spacing: 14
                Repeater {
                    model: ["chevronLeft", "chevronRight", "share", "copy"]
                    delegate: GlassIcon { required property var modelData; name: modelData; width: 18; height: 18 }
                }
            }
        }
        GlassShape {
            x: leftPart.width + 6 + 40 * splitSpring.value - 6 * (1 - splitSpring.value)
            y: 14
            height: 52
            width: parent.width - x
            radius: 26
            GlassIcon { anchors.centerIn: parent; name: "search"; width: 18; height: 18 }
        }
    }
    GlassButton {
        x: page.width * 0.62
        y: 124
        text: page.split ? qsTr("Merge") : qsTr("Split")
        onClicked: page.split = !page.split
    }

    // --------------------------------------------------------- 3. shape morph
    Caption { x: page.width * 0.62; y: 184; text: qsTr("Shape morph (spring-driven size and radius)") }
    property int morphState: 0
    readonly property var morphs: [
        { w: 80, h: 80, r: 40 }, { w: 220, h: 64, r: 32 }, { w: 150, h: 150, r: 28 }, { w: 260, h: 170, r: 44 }
    ]
    GlassSpring { id: mw; target: page.morphs[page.morphState].w; stiffness: page.mat.springStiffness; damping: page.mat.springDamping; Component.onCompleted: snap(80) }
    GlassSpring { id: mh; target: page.morphs[page.morphState].h; stiffness: page.mat.springStiffness; damping: page.mat.springDamping; Component.onCompleted: snap(80) }
    GlassSpring { id: mr; target: page.morphs[page.morphState].r; stiffness: page.mat.springStiffness; damping: page.mat.springDamping; Component.onCompleted: snap(40) }
    GlassSurface {
        x: page.width * 0.62 + 140 - width / 2
        y: 214 + 90 - height / 2
        width: Math.max(10, mw.value)
        height: Math.max(10, mh.value)
        radius: Math.max(0, mr.value)
        TapHandler { onTapped: page.morphState = (page.morphState + 1) % page.morphs.length }
    }
    GlassButton {
        x: page.width * 0.62
        y: 404
        text: qsTr("Morph")
        iconName: "drop"
        onClicked: page.morphState = (page.morphState + 1) % page.morphs.length
    }

    // --------------------------------------------------------- 4. elastic spring ball
    Caption { x: 12; y: blobs.y + blobs.height + 18; text: qsTr("Fling the ball: it springs home (stiffness %1, damping %2, ζ = %3)").arg(page.mat.springStiffness.toFixed(0)).arg(page.mat.springDamping.toFixed(1)).arg(springX.dampingRatio.toFixed(2)) }
    Item {
        id: arena
        x: 12
        y: blobs.y + blobs.height + 44
        width: page.width * 0.58
        height: Math.max(120, page.height - y - 10)
        GlassSpring { id: springX; target: ballDrag.active ? ball.dragX : arena.width / 2 - 45; stiffness: page.mat.springStiffness; damping: page.mat.springDamping; Component.onCompleted: snap(arena.width / 2 - 45) }
        GlassSpring { id: springY; target: ballDrag.active ? ball.dragY : arena.height / 2 - 45; stiffness: page.mat.springStiffness; damping: page.mat.springDamping; Component.onCompleted: snap(arena.height / 2 - 45) }
        GlassSurface {
            id: ball
            property real dragX: 0
            property real dragY: 0
            x: springX.value
            y: springY.value
            width: 90
            height: 90
            circular: true
            // Squash and stretch from velocity.
            transform: Scale {
                origin.x: 45; origin.y: 45
                xScale: 1 + Math.min(0.35, Math.abs(springX.velocity) / 4000) - Math.min(0.2, Math.abs(springY.velocity) / 6000)
                yScale: 1 + Math.min(0.35, Math.abs(springY.velocity) / 4000) - Math.min(0.2, Math.abs(springX.velocity) / 6000)
            }
            property real startX: 0
            property real startY: 0
            DragHandler {
                id: ballDrag
                target: null
                cursorShape: Qt.ClosedHandCursor
                onActiveChanged: if (active) { ball.startX = springX.value; ball.startY = springY.value; }
                onTranslationChanged: {
                    ball.dragX = Math.max(0, Math.min(arena.width - 90, ball.startX + translation.x));
                    ball.dragY = Math.max(0, Math.min(arena.height - 90, ball.startY + translation.y));
                }
            }
        }
    }

    // --------------------------------------------------------- merge distance control
    Column {
        x: page.width * 0.62
        y: 470
        width: page.width * 0.34
        spacing: 4
        Caption { text: qsTr("Merge distance (GlassContainer.spacing): %1 px").arg(page.mergeDistance.toFixed(0)) }
        GlassSlider {
            width: parent.width
            from: 0; to: 120
            value: page.mergeDistance
            onMoved: (v) => page.mergeDistance = v
        }
    }
}
