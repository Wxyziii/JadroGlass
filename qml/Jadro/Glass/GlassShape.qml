// SPDX-License-Identifier: MIT
// GlassShape: one member shape of a GlassContainer. Position it like any Item (relative to
// the container); shapes closer than the container's `spacing` melt into each other.
import QtQuick

Item {
    property real radius: 16
    readonly property bool isGlassShape: true
}
