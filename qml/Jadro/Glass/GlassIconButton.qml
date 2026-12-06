// SPDX-License-Identifier: MIT
// GlassIconButton: circular glass button with a single icon.
import QtQuick
import Jadro.Glass

GlassButton {
    id: root
    property alias icon: root.iconName
    property string toolTip

    implicitWidth: GlassStyle.controlHeightLarge
    implicitHeight: GlassStyle.controlHeightLarge
    circular: true
    stretchAmount: 0.14
    Accessible.name: toolTip.length > 0 ? toolTip : iconName
}
