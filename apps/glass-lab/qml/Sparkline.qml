// SPDX-License-Identifier: MIT
// Minimal line chart (frame times, optics profiles).
import QtQuick
import Jadro.Glass

Canvas {
    id: root
    property var values: []           // numbers, or objects with `field`
    property string field: ""
    property real minValue: 0
    property real maxValue: -1        // < 0: auto
    property color lineColor: GlassStyle.accent
    property var guides: []           // horizontal guide values
    property color guideColor: "#40FFFFFF"

    onValuesChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    function valueAt(i) {
        const v = values[i];
        return field.length ? v[field] : v;
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const n = values.length;
        if (n < 2)
            return;
        let max = maxValue;
        if (max < 0) {
            max = minValue + 1e-6;
            for (let i = 0; i < n; ++i)
                max = Math.max(max, valueAt(i));
            for (const g of guides)
                max = Math.max(max, g);
            max *= 1.1;
        }
        const yOf = v => height - (v - minValue) / (max - minValue) * height;
        ctx.strokeStyle = guideColor;
        ctx.lineWidth = 1;
        for (const g of guides) {
            ctx.beginPath();
            ctx.moveTo(0, yOf(g));
            ctx.lineTo(width, yOf(g));
            ctx.stroke();
        }
        ctx.strokeStyle = lineColor;
        ctx.lineWidth = 2;
        ctx.beginPath();
        for (let i = 0; i < n; ++i) {
            const x = i / (n - 1) * width;
            const y = yOf(valueAt(i));
            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
        }
        ctx.stroke();
    }
}
