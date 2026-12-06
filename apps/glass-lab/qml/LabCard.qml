// SPDX-License-Identifier: MIT
// A content-layer panel (NOT Liquid Glass). Information-heavy surfaces belong to the content
// layer and use a STANDARD material: translucent (blur + fill, no refraction) or solid.
// Liquid Glass is reserved for the controls and navigation that float above them.
//
// The card owns a small GlassBackdrop over its own background, so glass controls placed on
// the card refract the card (GlassEngine picks the nearest backdrop), not the scene behind.
import QtQuick
import Jadro.Glass

Item {
    id: card

    property real radius: 16
    property int kind: StandardSurface.Thick
    property bool hairline: true
    default property alias content: body.data
    readonly property alias body: body

    StandardSurface {
        id: bg
        anchors.fill: parent
        radius: card.radius
        kind: card.kind
    }
    Rectangle {
        anchors.fill: parent
        visible: card.hairline
        radius: card.radius
        color: "transparent"
        border.width: 1
        border.color: "#14FFFFFF"
    }

    GlassBackdrop {
        sourceItem: bg
        regionOfInterest: true   // only the area under this card's glass controls is captured
        captureScale: 0.5
    }

    Item {
        id: body
        anchors.fill: parent
    }
}
