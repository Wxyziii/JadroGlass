// SPDX-License-Identifier: MIT
// Glass Lab test patterns: high-contrast checkerboard, grid, stripes and concentric rings.
// Crisp lines make refraction (bent lines) and dispersion (colour fringes) easy to judge.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;        // item size, logical px
    float time;       // seconds
    float cell;       // cell size, px
    float mode;       // 0 checker, 1 grid, 2 stripes, 3 rings
    float speed;      // scroll speed px/s
    vec4 colorA;
    vec4 colorB;
    vec4 colorLine;
};

void main()
{
    vec2 p = qt_TexCoord0 * size + vec2(time * speed, time * speed * 0.35);
    vec3 c;
    if (mode < 0.5) {
        vec2 q = floor(p / cell);
        float chk = mod(q.x + q.y, 2.0);
        c = mix(colorA.rgb, colorB.rgb, chk);
    } else if (mode < 1.5) {
        vec2 g = abs(fract(p / cell - 0.5) - 0.5) * cell;
        float line = 1.0 - smoothstep(0.6, 1.6, min(g.x, g.y));
        vec2 g4 = abs(fract(p / (cell * 4.0) - 0.5) - 0.5) * cell * 4.0;
        float major = 1.0 - smoothstep(1.0, 2.2, min(g4.x, g4.y));
        c = mix(colorA.rgb, colorLine.rgb, max(line * 0.55, major));
    } else if (mode < 2.5) {
        float s = step(0.5, fract((p.x + p.y * 0.0) / cell));
        float hue = fract(floor((p.x) / cell) * 0.137);
        vec3 rainbow = 0.55 + 0.45 * cos(6.28318 * (hue + vec3(0.0, 0.33, 0.67)));
        c = mix(colorA.rgb, rainbow, s);
    } else {
        vec2 ctr = size * 0.5;
        float r = length(qt_TexCoord0 * size - ctr) - time * speed;
        float ring = step(0.5, fract(r / cell));
        c = mix(colorA.rgb, colorB.rgb, ring);
    }
    fragColor = vec4(c, 1.0) * qt_Opacity;
}
