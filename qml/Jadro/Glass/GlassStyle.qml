// SPDX-License-Identifier: MIT
// Visual tokens for Jadro.Glass controls. Values mirror JadroOS desktop/design-system/
// tokens.json (dark appearance) so the glass components drop into JadroOS unchanged.
pragma Singleton
import QtQuick

QtObject {
    property bool dark: true

    // Colors (tokens.json -> color.*)
    readonly property color label: dark ? "#F2F2F4" : "#1C1C1E"
    readonly property color secondaryLabel: dark ? "#A6A6AD" : "#5C5C62"
    readonly property color tertiaryLabel: dark ? "#76767C" : "#8E8E94"
    readonly property color separator: dark ? "#1FFFFFFF" : "#1F000000"
    readonly property color controlFill: dark ? "#17FFFFFF" : "#0D000000"
    readonly property color controlFillHover: dark ? "#24FFFFFF" : "#17000000"
    readonly property color controlFillPressed: dark ? "#33FFFFFF" : "#24000000"
    readonly property color accent: dark ? "#2A70E0" : "#1F6AE0"
    readonly property color accentForeground: "#FFFFFF"
    readonly property color focusRing: dark ? "#B35C9BFF" : "#D91F6AE0"
    readonly property color destructive: dark ? "#FF5A4E" : "#D93A30"
    readonly property color success: dark ? "#4CC860" : "#2E8A3E"
    readonly property color warning: dark ? "#FFA43A" : "#C96A00"
    readonly property color windowBackground: dark ? "#2A2A2D" : "#ECECEE"
    readonly property color contentBackground: dark ? "#1E1E20" : "#FFFFFF"

    // Radii, spacing (tokens.json -> radius.*, spacing.*)
    readonly property real radiusSmall: 6
    readonly property real radiusMedium: 10
    readonly property real radiusLarge: 16
    readonly property real radiusXLarge: 24
    readonly property real spacingXXS: 4
    readonly property real spacingXS: 8
    readonly property real spacingS: 12
    readonly property real spacingM: 16
    readonly property real spacingL: 24

    // Sizes
    readonly property real controlHeight: 36
    readonly property real controlHeightLarge: 44
    readonly property real focusRingWidth: 3

    // Typography (tokens.json -> typography; Inter, falling back to the platform UI font)
    readonly property string fontFamily: Qt.platform.os === "windows" ? "Segoe UI Variable Text" : "Inter"
    readonly property int bodySize: 13
    readonly property int calloutSize: 12
    readonly property int headlineSize: 13
    readonly property int title3Size: 15
    readonly property int title2Size: 17
    readonly property int title1Size: 22
    readonly property int largeTitleSize: 26

    // Motion (tokens.json -> motion.duration)
    readonly property int durationFast: 150
    readonly property int durationNormal: 200
    readonly property int durationSlow: 250
}
